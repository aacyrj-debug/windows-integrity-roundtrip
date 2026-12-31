# Windows integrity round-trip

A small reproducible **PowerShell 7 / CMD demonstration** of file integrity: require 5 GiB free, create one local synthetic fixture, copy, restore, compare the three SHA-256 digests and detect intentional corruption. This is not a backup system or a clinical tool.

## Provenance

This is a newly written implementation of the documented method from a 29 December 2026 synthetic Orion03 recovery test. The exact historical runner was not recovered. The CMD design is informed by the user's existing Windows project launchers; their source, private paths, configurations and data are not distributed. Only this new example is MIT-licensed.

## Run on Windows

Prerequisite: PowerShell 7 (`pwsh.exe`) available in PATH with a local execution policy that permits scripts. No administrative privileges or policy changes are required or recommended. Windows PowerShell 5.1 is not the targeted runtime. If your policy blocks scripts, respect the policy and consult your administrator.

Run from a trusted checkout in a Windows terminal with a local, writable TEMP directory on a fixed drive. The free space check uses the drive root and requires at least 5 GiB. Use a trusted PATH and an ordinary local directory without redirected mount points. The default command keeps the original one-file example.

    cmd.exe /d /c Run-Example.cmd
    cmd.exe /d /c Run-Example.cmd --negative
    cmd.exe /d /c Test-Integrity.cmd
    pwsh.exe -NoProfile -NonInteractive -File .\Invoke-IntegrityRoundTrip.ps1

## What counts as a pass

The harness calls the real CMD entry point in fresh processes. It requires one exact compact JSON line for each valid case, including the field order and types, three counts of one, the comparison flag and all three digests. Invalid arguments must produce code 2 without a result. An unexpected diagnostic on stderr fails the test. Direct PowerShell cases exercise additional inputs. Each subprocess has a 30-second wait limit including output capture. The suite shares a 180-second wait budget within the five-minute job. Startup, checkout, cleanup and runner delays still count toward the job timeout. A timeout can interrupt cleanup. The final success line requires eight named cases in order, with no omissions or duplicates.

Use only the literal CMD forms above. The example also accepts one fully quoted "--negative". Case, punctuation and extra arguments matter. CMD processes shell syntax before the script can inspect it. Do not construct a command from untrusted text. The option is never forwarded as PowerShell source or used to select a path. The direct PowerShell fixture parameters are for local tests only.

| Input | Independent reference |
|---|---|
| Normal | UTF-8 BOM, ASCII text "Synthetic integrity test only." and CRLF |
| Negative | The same original and copy. Only the restored bytes gain ASCII "Intentional negative control." |
| Empty | Zero bytes |
| Binary | Hex 00 FF 0D 0A 80 01 |
| Accents | UTF-8 text "ação café" without BOM or newline |
| Canary | A fresh 32-character lowercase GUID without separators, encoded as ASCII |

The fixture script checks byte equality on disk before hashing. The harness uses fixed external expectations for the first five cases and computes the canary digest in memory. It checks the private temporary directory after every call. The negative example returns 3 only for the deliberate change. A clean suite returns 0 after cleanup.

| Code | Meaning |
|---|---|
| 0 | Valid normal result or complete passing suite |
| 2 | Invalid CMD arguments or setup/environment failure |
| 3 | Expected changed restore in the negative example |
| 4 | Unexpected byte or hash failure in the example |
| 5 | Cleanup failed or unexpected files remained |
| 10–13 | Harness rejected normal, negative, unknown or extra argument behavior respectively |
| 14–15 | Harness rejected an additional fixed fixture or the canary |
| 16 | The completed case sequence differs from the expected eight |

Host startup failures and parameter binding errors can also return native nonzero codes. Stop on the first error and retain its log. A later successful run does not erase that failure.

The manual workflow uses a fixed checkout action, read-only repository contents, no persisted credentials and a five-minute job timeout. Its harness reports the PowerShell version, TEMP drive format and runner image metadata when available. Verify the actual run log. Do not infer a filesystem from the runner label.

The example uses temporary synthetic files without accepting a destination path. Cleanup is deliberately nonrecursive. Unexpected fixture entries are preserved and reported as a failure. The test assumes no outside process replaces files or redirects paths while it runs. It does not protect against hostile concurrent changes. Process termination can leave temporary files. This experiment covers a same-drive copy, without validating backup retention, metadata, recovery after interruption, storage durability or production restores. See TEST-RESULTS.md for the original run.

## License scope
The existing MIT grant covers the newly authored demonstration software listed in LICENSE-SCOPE.md. The historical method, unpublished original runner, private records and third-party runtime are not redistributed or relicensed.
