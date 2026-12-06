# Test 14: retained stop-service option

The other Windows computer's report established that the original build-10 EXE, DLL and UI hashes were correct, the customer service was Running, staging HTTPS was reachable, and the current-user Config2 file retained `stop-service=Y`. The customer admission loop explicitly waits instead of enrolling while this option is set. MeshCentral's EgebestDestek service is a separate program; no evidence justified blaming or removing it for this failure.

Test 13 cleaned user configuration but omitted service-profile configuration. The Windows RustDesk configuration path maps SYSTEM's systemprofile location to LocalService. Test 14 adds native MSI RemoveFile entries for exactly EgebestRemote2.toml/EgebestRemoteTest2.toml within the known LocalService and systemprofile application config directories. Service stop/delete precedes RemoveFiles; installation/service start follows it. Technician settings and Windows security settings are excluded. EXE/DLL/UI remain original build 10.

## Actual local regression

1. Stopped only the EgebestRemoteTest service/processes and seeded `stop-service=Y` in both user and LocalService Config2 files.
2. Upgraded to MSI 1.5.14 using Windows elevation approved by the user. MSI returned 0; the service was Running and its stop flag was absent.
3. The first test asserted the user flag immediately and failed: the user copy still contained Y before opening the client. This intermediate result is retained in `artifacts/customer-compat-msi/reset-test14.json`; it must not be misrepresented as an immediate two-profile cleanup pass.
4. Opened the installed client. Its existing server-to-user configuration synchronization cleared the user stop flag. Read-only verification confirmed userStop=false and service Running. Native UI showed ready state, populated ID and temporary password.
5. All 92 installed payload files match the original build-10 SHA-256 values. No application binaries were rebuilt.

## Scope / limits

Changes are limited to `scripts/build-customer-compat-msi.py` (new MSI version and four exact service-option-file cleanup entries), the local regression script and documentation. No Rust/Flutter/network authorization code changes; no live deployment, security exclusions, or signing claims. The customer must open the newly installed desktop shortcut so its user configuration synchronizes. The other PC's installation, remote desktop, transfer/chat and two-technician tests remain pending. This remains an unsigned staging package.
