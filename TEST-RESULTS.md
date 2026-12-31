> Historical record for the original 0.1.0 release candidate. The expanded harness has separate results. No hosted run is claimed here.

# Test evidence — Windows

30 December 2026, 12:27:13 BRT. Existing PowerShell 7.7.0 and CMD, no administrator elevation or execution-policy modification.

| Case | Expected | Observed |
|---|---:|---:|
| Positive copy/restore with three identical SHA-256 digests | 0 | 0 |
| Intentional corruption in restored synthetic file | 3 | 3 |
| Unknown argument | 2 | 2 |
| Extra argument | 2 | 2 |
| Full test harness | 0 | 0 |

PowerShell parse check: 0 syntax errors. Synthetic expected SHA-256: 686B6E7222395C845A21BFCC87109F0A4C928EEBC41ADC9A1331E3FA613EEEF8. Corrupted restore SHA-256: E87B6A096FFBC52A26BA7B39DC41291D2992B20DFA9DCD1ADCA286D0E29B63E2.

Initial Windows PowerShell 5.1 invocation did not execute: its default policy blocked script execution. No policy was changed. The separately installed PowerShell 7, already configured to RemoteSigned and used by the workstation, was selected as the explicit supported runtime. No clinical data, original project files, production destinations or network services were accessed; fixtures were generated for this test only.

Limitations: insufficient capacity not experimentally induced; no test across physical disks or backup media; no claim of production restore reliability.
