[CmdletBinding()]
param([switch]$SimulateCorruption)
$ErrorActionPreference='Stop'
$work=$null
try {
    $temp=[IO.Path]::GetFullPath([IO.Path]::GetTempPath())
    $drive=[IO.DriveInfo]::new([IO.Path]::GetPathRoot($temp))
    if($drive.AvailableFreeSpace -lt 5GB) { throw 'Insufficient free space; no fixture created.' }
    $work=Join-Path $temp ('integrity-fixture-'+[Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $work | Out-Null
    $names=@('synthetic-original.txt','synthetic-copy.txt','synthetic-restored.txt')
    $files=@($names | ForEach-Object {Join-Path $work $_})
    [IO.File]::WriteAllText($files[0],"Synthetic integrity test only.`r`n",[Text.Encoding]::UTF8)
    Copy-Item -LiteralPath $files[0] -Destination $files[1]
    Copy-Item -LiteralPath $files[1] -Destination $files[2]
    if($SimulateCorruption) { [IO.File]::AppendAllText($files[2],'Intentional negative control.') }
    $hashes=@($files | ForEach-Object {(Get-FileHash -LiteralPath $_ -Algorithm SHA256).Hash})
    $identical=@($hashes | Select-Object -Unique).Count -eq 1
    [pscustomobject]@{Algorithm='SHA256'; Originals=1; Copies=1; Restores=1; Identical=$identical; Hashes=$hashes} | ConvertTo-Json -Compress
    if(-not $identical) {exit 3}
    exit 0
} catch { [Console]::Error.WriteLine('Integrity example failed: '+$_.Exception.GetType().Name); exit 2 }
finally {
    if($work -and $work.StartsWith($temp,[StringComparison]::OrdinalIgnoreCase) -and [IO.Path]::GetFileName($work) -match '^integrity-fixture-[0-9a-f]{32}$') {
        foreach($name in @('synthetic-original.txt','synthetic-copy.txt','synthetic-restored.txt')) {
            $file=Join-Path $work $name
            if(Test-Path -LiteralPath $file -PathType Leaf) {Remove-Item -LiteralPath $file -ErrorAction SilentlyContinue}
        }
        if(Test-Path -LiteralPath $work -PathType Container){ Remove-Item -LiteralPath $work -ErrorAction SilentlyContinue }
    }
}
