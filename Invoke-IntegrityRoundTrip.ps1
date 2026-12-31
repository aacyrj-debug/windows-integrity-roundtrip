[CmdletBinding()]
param(
    [switch]$FromCmd,
    [switch]$SimulateCorruption,
    [ValidateSet('Reference','Empty','Binary','Accents','Canary')]
    [string]$Fixture = 'Reference',
    [ValidatePattern('^[a-f0-9]{32}$')]
    [string]$Canary
)
$ErrorActionPreference = 'Stop'
if ($FromCmd) {
    if ($PSBoundParameters.Count -ne 1) { exit 2 }
    $option = [string]$env:INTEGRITY_CMD_OPTIONS
    if ($option.Length) {
        if (-not ($option.Equals('--negative') -or $option.Equals('"--negative"'))) { exit 2 }
        $SimulateCorruption = $true
    }
}
$work = $null
$owned = [Collections.Generic.List[string]]::new()
$code = 2
$result = $null
try {
    if (-not $IsWindows -or $PSVersionTable.PSVersion.Major -lt 7) { throw 'Platform' }
    if (($Fixture -eq 'Canary') -ne $PSBoundParameters.ContainsKey('Canary')) { throw 'Canary' }
    $temp = [IO.Path]::GetTempPath()
    if ($temp -notmatch '^[A-Za-z]:\\' -or -not [IO.Directory]::Exists($temp)) { throw 'Temp' }
    $drive = [IO.DriveInfo]::new([IO.Path]::GetPathRoot($temp))
    if ($drive.DriveType -ne 'Fixed' -or $drive.AvailableFreeSpace -lt 5GB) { throw 'Capacity' }
    [byte[]]$bytes = @()
    switch ($Fixture) {
        Reference {
            $bytes = [Text.Encoding]::UTF8.GetPreamble() +
                [Text.Encoding]::UTF8.GetBytes("Synthetic integrity test only.`r`n")
        }
        Empty   { $bytes = [byte[]]@() }
        Binary  { $bytes = [byte[]](0,255,13,10,128,1) }
        Accents { $bytes = [Text.Encoding]::UTF8.GetBytes('ação café') }
        Canary  { $bytes = [Text.Encoding]::ASCII.GetBytes($Canary) }
    }
    # Record ownership only after successful creation. Never replace a destination.
    $folder = Join-Path $temp ('integrity-fixture-' + [guid]::NewGuid().ToString('N'))
    $work = (New-Item -ItemType Directory -Path $folder -ErrorAction Stop).FullName
    $files = @('synthetic-original.txt','synthetic-copy.txt','synthetic-restored.txt') |
        ForEach-Object { Join-Path $work $_ }
    $stream = [IO.File]::Open($files[0], 'CreateNew', 'Write', 'None')
    try {
        $owned.Add($files[0])
        $stream.Write($bytes,0,$bytes.Length)
    } finally { $stream.Dispose() }
    foreach ($i in 1,2) {
        [IO.File]::Copy($files[$i-1], $files[$i], $false)
        $owned.Add($files[$i])
    }
    [byte[]]$restored = $bytes
    if ($SimulateCorruption) {
        $suffix = 'Intentional negative control.'
        [IO.File]::AppendAllText($files[2],$suffix,[Text.UTF8Encoding]::new($false))
        $restored = $bytes + [Text.Encoding]::ASCII.GetBytes($suffix)
    }
    $code = 4
    foreach ($i in 0,1,2) {
        $expected = $bytes
        if ($i -eq 2) { $expected = $restored }
        if (-not [Collections.StructuralComparisons]::StructuralEqualityComparer.Equals(
            [IO.File]::ReadAllBytes($files[$i]), $expected)) { throw 'Byte mismatch' }
    }
    $hashes = @($files | ForEach-Object { (Get-FileHash -LiteralPath $_ -Algorithm SHA256).Hash })
    $identical = $hashes[0] -ceq $hashes[2]
    if ($hashes[0] -cne $hashes[1] -or $identical -eq [bool]$SimulateCorruption) { throw 'Digest mismatch' }
    $result = [ordered]@{Algorithm='SHA256'; Originals=1; Copies=1; Restores=1; Identical=$identical; Hashes=$hashes} |
        ConvertTo-Json -Compress
    $code = if ($SimulateCorruption) { 3 } else { 0 }
} catch {
    [Console]::Error.WriteLine('Round-trip failed: ' + $_.Exception.GetType().Name)
} finally {
    foreach ($path in $owned) {
        try { [IO.File]::Delete($path) } catch { $code = 5 }
    }
    if ($work) {
        try { [IO.Directory]::Delete($work,$false) } catch { $code = 5 }
    }
}
if ($code -eq 5) { [Console]::Error.WriteLine('Fixture cleanup incomplete.') }
if ($code -in 0,3) { $result }
exit $code
