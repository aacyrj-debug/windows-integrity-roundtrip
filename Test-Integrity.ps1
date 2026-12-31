[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$reference = '686B6E7222395C845A21BFCC87109F0A4C928EEBC41ADC9A1331E3FA613EEEF8'
$corrupt = 'E87B6A096FFBC52A26BA7B39DC41291D2992B20DFA9DCD1ADCA286D0E29B63E2'

$expectedNames = @('reference','intentional change','unknown','extra','Empty','Binary','Accents','canary')
$completed = [Collections.Generic.List[string]]::new()
$childLimitMs = 30000
$suiteLimitMs = 180000
$clock = [Diagnostics.Stopwatch]::StartNew()

function Test-Case([string]$Name, [string]$Arguments, [int]$ExpectedExit, [string]$First,
                   [string]$Last, [int]$Failure, [switch]$Direct) {
    $script:stage = $Name
    $script:status = 2
    if ($clock.ElapsedMilliseconds -ge $suiteLimitMs) {
        $script:stage = 'suite budget'
        throw 'Time budget exhausted'
    }
    $start = [Diagnostics.ProcessStartInfo]::new()
    $start.WorkingDirectory = $PSScriptRoot
    $start.UseShellExecute = $false
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    $start.Environment['TEMP'] = $sandbox
    $start.Environment['TMP'] = $sandbox
    if ($Direct) {
        $start.FileName = Join-Path $PSHOME 'pwsh.exe'
        $start.Arguments = "-NoProfile -NonInteractive -File Invoke-IntegrityRoundTrip.ps1 $Arguments"
    } else {
        $start.FileName = Join-Path ([Environment]::SystemDirectory) 'cmd.exe'
        $start.Arguments = "/d /v:off /c Run-Example.cmd $Arguments"
    }
    $process = [Diagnostics.Process]::Start($start)
    try {
        $stdout = $process.StandardOutput.ReadToEndAsync()
        $stderr = $process.StandardError.ReadToEndAsync()
        $deadline = [Math]::Min([long]$suiteLimitMs, $clock.ElapsedMilliseconds + $childLimitMs)
        $remaining = [int][Math]::Max(0L, $deadline - $clock.ElapsedMilliseconds)
        if (-not $process.WaitForExit($remaining)) {
            $script:stage = "$Name timeout"
            $process.Kill($true)
            [void]$process.WaitForExit(2000)
            throw 'Child timeout'
        }
        $remaining = [int][Math]::Max(0L, $deadline - $clock.ElapsedMilliseconds)
        if (-not [Threading.Tasks.Task]::WaitAll([Threading.Tasks.Task[]]@($stdout,$stderr), $remaining)) {
            $script:stage = "$Name output timeout"
            throw 'Output timeout'
        }
        $actual = $process.ExitCode
        $text = $stdout.GetAwaiter().GetResult().TrimEnd([char[]](13,10))
        $errors = $stderr.GetAwaiter().GetResult()
    } finally { $process.Dispose() }
    if ([IO.Directory]::GetFileSystemEntries($sandbox).Length -ne 0 -or $actual -eq 5) {
        $script:status = 5
        throw 'Unclean fixture'
    }
    if ($actual -eq 2 -and $ExpectedExit -ne 2) { throw 'Setup failure' }
    $script:status = $Failure
    if ($actual -ne $ExpectedExit -or $errors) { throw 'Unexpected process status or stderr' }
    if ($ExpectedExit -eq 2) {
        if ($text) { throw 'Invalid arguments produced a result' }
    } else {
        # Require one compact record, with exact field names, values, types and order.
        $expected = [ordered]@{
            Algorithm='SHA256'; Originals=1; Copies=1; Restores=1
            Identical=($ExpectedExit -eq 0); Hashes=@($First,$First,$Last)
        } | ConvertTo-Json -Compress
        if (-not [string]::Equals($text,$expected,[StringComparison]::Ordinal)) {
            throw 'Unexpected JSON or digest'
        }
    }
    $completed.Add($Name)
    Write-Output "$Name OK (exit $actual, temporary directory empty)"
}

$status = 2
$stage = 'preflight'
$sandbox = $null
try {
    if (-not $IsWindows -or $PSVersionTable.PSVersion.Major -lt 7) { throw 'Unsupported host' }
    $temp = [IO.Path]::GetTempPath()
    if ($temp -notmatch '^[A-Za-z]:\\' -or -not [IO.Directory]::Exists($temp)) { throw 'Invalid TEMP' }
    $drive = [IO.DriveInfo]::new([IO.Path]::GetPathRoot($temp))
    if ($drive.DriveType -ne 'Fixed' -or $drive.AvailableFreeSpace -lt 5GB) { throw 'Capacity' }
    $image = 'local'
    if ($env:GITHUB_ACTIONS -eq 'true' -and $env:ImageOS -match '^[\w.-]+$' -and
        $env:ImageVersion -match '^[\d.]+$') { $image = "$env:ImageOS/$env:ImageVersion" }
    Write-Output "PowerShell $($PSVersionTable.PSVersion) | TEMP filesystem $($drive.DriveFormat) | image $image"
    $path = Join-Path $temp ('integrity-suite-' + [guid]::NewGuid().ToString('N'))
    $sandbox = (New-Item -ItemType Directory -Path $path -ErrorAction Stop).FullName
    Test-Case 'reference' '' 0 $reference $reference 10
    Test-Case 'intentional change' '--negative' 3 $reference $corrupt 11
    Test-Case 'unknown' '--unknown' 2 '' '' 12
    Test-Case 'extra' '--negative extra' 2 '' '' 13
    $fixtures = [ordered]@{
        Empty   = 'E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855'
        Binary  = 'A0ED0F459B2094E0C609F62DFA4DA8D4C80172534670CA2220F4F931A4F2C40D'
        Accents = '243FD46E14384E46407F507E3139ACF0ADE4A66E8E2C96938C38F39E60CA5325'
    }
    foreach ($name in $fixtures.Keys) {
        $digest = $fixtures[$name]
        Test-Case $name "-Fixture $name" 0 $digest $digest 14 -Direct
    }
    $nonce = [guid]::NewGuid().ToString('N')
    $hash = [Security.Cryptography.SHA256]::Create()
    try {
        $digest = [BitConverter]::ToString($hash.ComputeHash([Text.Encoding]::ASCII.GetBytes($nonce))).Replace('-','')
    } finally { $hash.Dispose() }
    Test-Case 'canary' "-Fixture Canary -Canary $nonce" 0 $digest $digest 15 -Direct
    $status = 16
    $stage = 'case coverage'
    if ($completed.Count -ne 8 -or $expectedNames.Count -ne 8) { throw 'Missing or extra case' }
    for ($i = 0; $i -lt 8; $i++) {
        if (-not $completed[$i].Equals($expectedNames[$i])) { throw 'Unexpected case sequence' }
    }
    $status = 0
} catch {
    [Console]::Error.WriteLine("Integrity check failed at $stage (exit $status).")
} finally {
    if ($sandbox) {
        try { [IO.Directory]::Delete($sandbox,$false) } catch { $status = 5 }
    }
}
if ($status -eq 0) { Write-Output '8/8 cases validated: exit codes, JSON, SHA-256, fixture bytes and cleanup.' }
exit $status
