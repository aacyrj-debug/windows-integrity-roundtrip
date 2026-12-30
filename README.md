# Windows integrity round-trip

A small reproducible **PowerShell 7 / CMD demonstration** of file integrity: require 5 GiB free, create one local synthetic fixture, copy, restore, compare the three SHA-256 digests and detect intentional corruption. This is not a backup system or a clinical tool.

## Provenance

This is a newly written implementation of the documented method from a 29 December 2026 synthetic Orion03 recovery test. The exact historical runner was not recovered. The CMD design is informed by the user's existing Windows project launchers; their source, private paths, configurations and data are not distributed. Only this new example is MIT-licensed.

## Run on Windows

Prerequisite: PowerShell 7 (`pwsh.exe`) available in PATH with a local execution policy that permits scripts. No administrative privileges or policy changes are required or recommended. Windows PowerShell 5.1 is not the targeted runtime. If your policy blocks scripts, respect the policy and consult your administrator.

From the candidate directory:

```powershell
pwsh.exe -NoProfile -NonInteractive -File .\Invoke-IntegrityRoundTrip.ps1
cmd.exe /c Run-Example.cmd
cmd.exe /c Run-Example.cmd --negative
cmd.exe /c Test-Integrity.cmd
```

Exit 0: all three digests match. Exit 3: an intentional negative control produced a mismatch. Exit 2: invalid argument or setup failure. Test runner exit 0 confirms expected exit codes, exit 10–13 identifies an unexpected case.

The process creates a uniquely named synthetic directory only in the OS temporary location, checks the drive's available capacity, and removes the three exact fixture files afterward. No user-provided restore path, vault, network, clinical or personal file is read. It does not validate metadata, retention, independent media, interrupted writes, concurrency, recovery after hardware failure, or production data integrity. Do not use it as a replacement for backup software.

## License scope
The existing MIT grant covers the newly authored demonstration software listed in LICENSE-SCOPE.md. The historical method, unpublished original runner, private records and third-party runtime are not redistributed or relicensed.
