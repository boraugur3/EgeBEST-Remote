# Customer compatibility installer, Test 13

## Evidence and change

Both customer packages were parsed without execution, decompressed, and every embedded file checksum verified. Build 10 contains 92 files; build 12 contains 93. The only differences are the client EXE, `librustdesk.dll`, `data/app.so`, and the new payload manifest. Both versions' project EXE and DLL are NotSigned. No existing publisher signature was removed by the build-12 change.

The build-10 EXE/DLL hashes match the other computer's earlier diagnostic report. That proves this is the previously opening client, not that it remains allowed by the other computer's current application-control policy. The latest screenshot identifies a Windows policy rejection; it is not evidence of compressed-file corruption.

Original DLL SHA-256: `3709da6a7125ada396adbdb95d1f7b8e7f2a08298678ffc5c3ae3a759f8ad67e`.
Build-12 DLL SHA-256: `7718e750f03c5a72b954680584ad68f7b91e9242672df95ecc4ed6156664365c`.

The compatibility MSI uses the original matched build-10 EXE, DLLs and UI together. None are rebuilt, renamed internally, patched or signed. Native Windows Installer File/RemoveFile/ServiceInstall/ServiceControl actions replace the extraction-and-client-driven installation path. The missing customer service is created automatically with `--service` and automatic startup; service start failure is fatal and installation rolls back. There are no executable/script custom actions, security exclusions, altered Windows trust settings or live-server changes.

## Cleanup scope and limitations

The installer stops/removes the two known legacy customer services, replaces files in the known default customer payload directories, removes legacy uninstall registrations, resets current-user customer configuration files, and installs a desktop shortcut. EgeBEST technician installations are excluded. Unknown custom installations, arbitrary Downloads files, other users' profiles and retained service-account settings/logs are not recursively erased. It must not be described as erasing every file with EgeBEST in its name.

The MSI is an internal compatibility test, not a signed production release. MSI format does not bypass Windows application-control policy; if the original DLL is now also denied on the other computer, this package cannot fix that trust decision. Automatic signed MSI/EXE migration and rollback are not accepted by this test.

## Verification

- Build-10 customer health check returned 0.
- MSI built using official WiX 3.14.1 binaries. Native MSI validation passed; seven ICE60 language-metadata warnings from unchanged third-party binaries remain.
- Final MSI extracted using WiX dark; all 92 payload SHA-256 values match original build 10.
- Decompiled MSI contains native customer ServiceInstall/ServiceControl actions and no executable CustomAction entries.
- Local retry installation completed with exit code 0. All 92 installed file hashes match original build 10; installed customer health returned 0. EgebestRemoteTest service is Running at the expected Program Files executable with --service. Native UI visibly displays ready state, a support ID and temporary password. Update status says it will retry later; automatic-update acceptance remains pending.
- Other Windows 11 computer, remote session, transfer/chat and two-operator acceptance pending.

## Regression surface

Only additive offline tools are changed for this compatibility package: `scripts/compare-customer-packages.py` and `scripts/build-customer-compat-msi.py`. Existing Rust, Flutter, authorization and server paths are not altered. MSI replaces only installation and file/service management for this artifact; the application payload is unchanged.

