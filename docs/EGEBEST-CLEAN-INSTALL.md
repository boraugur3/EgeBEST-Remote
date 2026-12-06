# EgeBEST customer full installer — build 12

The customer's diagnostic report showed no EgebestRemoteTest Windows service, despite matching build-10 EXE/DLL/assets. The cause of the missing service was not proven. This package forces a complete customer installation and verifies the service before reporting success.

## Cleanup contract

Explicit full installation removes the two known customer installations, EgebestRemote and EgebestRemoteTest: default Program Files payload, Windows services, exact uninstall/file-association keys, exact shortcuts, current-user and service-account application settings. This resets customer identity/settings. Technician installations are preserved. Unknown/custom install locations, MSI migrations and junctions are refused, rather than broadly deleting directories. Other users' profiles and arbitrary downloaded installers are not searched or removed. The running extraction directory is preserved while it is in use.

The installer restores the required service even if the old configuration had stop-service set. New executable role/build health and Running service state are mandatory. Missing service or setup failure is an installation error, not successful setup.

Automatic updates preserve settings. After successful payload health and service verification, files absent from the new payload manifest are pruned from the exact installation directory. Existing signed-update transaction backup/rollback remains in force. The clean-reset switch is not used by --egebest-update. Unsigned test builds cannot pass the public automatic-update signature gate.

## Regression surface / minimization

- `src/platform/windows.rs`: thin EgeBEST-only installation/update hooks; customer full install clears stop-service and suppresses redundant legacy uninstall because the bounded cleanup owns it. Feature-disabled behavior remains unchanged.
- `src/platform/windows/egebest_install.{rs,ps1}`: isolated protected installation plan, narrowly bounded cleanup and health verification.
- `build.py`: EgeBEST packaging emits a payload file manifest and recreates only its exact artifact directory; clean-install UI build flag.
- `scripts/build-test-updates.ps1`: explicit build sequence and clean-install flag.
- `.github/workflows/flutter-build.yml`: runs bounded cleanup regression on the Windows x64 job.
- `flutter/lib/desktop/widgets/egebest_install_screen.dart`: visible clean-reset disclosure for customer full install only.

## Verification

- Cleanup helper regression: obsolete files removed, retained payload intact, neighboring data intact, junction refusal. Passed on PowerShell 7 and Windows PowerShell 5.1.
- Flutter installer tests: 2 passed with clean-install flag, including 480x620 layout and working installation button.
- Native release build passed; 93 payload files verified. Single EXE is 25,253,376 bytes. Packed build-12 customer health returned 0; wrong operator role returned 1 as required.
- Real local silent reinstall requested Windows elevation; that prompt later disappeared and old installations remained unchanged. Approval/cancellation outcome is unconfirmed; no successful reinstall/service replacement is claimed. The delivered full EXE was then opened interactively and its complete branded clean-install screen was visually verified; it remains open at “Kur ve başla”.
- Other Windows computer, real remote desktop, transfer/chat, signed upgrade/rollback: pending. No live web/server changes.
- Package remains NotSigned; this change does not resolve Windows signing restrictions.

Delivery: `C:\Users\ladybiggie\Downloads\EgeBEST-Test-12\EgeBEST-Destek-Tam-Kurulum-install.exe`

SHA-256: `4fcbc1d3c5de1df48db792319e8435061e31be0b7921f71112ead75c1346147b`
