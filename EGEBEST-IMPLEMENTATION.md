# Egebest Remote customer client

Working branch: `codex/egebest-customer-client`. Upstream 1.5.1 source commit:
`23e5bb471a040d62f0a6ad52591fb30784265b73`.

This is a source implementation in progress, NOT an approved installer.
The existing signed RustDesk installation and MeshCentral pilot are untouched.

## Customer contract

- Dedicated app identity `EgebestRemote`, incoming-only, Egebest ID/relay/key built in.
- ID and an 8-character random temporary password; no permanent password login.
- Keyboard/mouse and clipboard enabled in this build; customer sees the access explanation.
- Explicit customer disconnect, visible session status. After the last authenticated
  connection ends, the same password is valid for 180 seconds. Reconnecting within
  that window cancels expiry; the next final disconnect starts a new 180 seconds.
- No idle timeout during an active session. ID remains stable.
- Expiry is enforced in the server process on credential read and authentication;
  it does not depend on the Flutter countdown. The stock recent-session password
  cache is not accepted as an alternative credential in this build.
- Wrong-password rate limits and emergency password rotation are preserved.
- Every authenticated connection is counted (including ancillary file-transfer
  connections); an open ancillary connection delays the final-disconnect countdown.
  Real-device acceptance must verify desired behavior with those connections.

## Release and notification channel

Portal companion: `../egebest-remote-next`, signed release envelope and fixed `/download`.
`EGEBEST_RELEASE_URL` and `EGEBEST_RELEASE_PUBLIC_KEY` are compile-time values.
The key is a **separate release Ed25519 public key**, base64 raw 32 bytes; it is not
the RustDesk server's key. Missing values disable the release monitor.

One daemon thread checks HTTPS every 15 minutes, timeout 15 seconds, no redirects,
manifest limited to 64 KiB. It verifies Ed25519, expiry and nondecreasing sequence.
It sends no machine ID, password, inventory or session content to the release feed.
Notifications contain plain text only and expire; no HTML, scripts or commands.
The UI displays them as dismissible in-app cards, not modal dialogs.

Automatic installation code is present but **disabled in test builds**. Enabling it
requires compile-time `EGEBEST_AUTO_UPDATE=1`, `EGEBEST_BUILD_SEQUENCE` and the pinned
`EGEBEST_PUBLISHER_THUMBPRINT`, in addition to the release URL/key. It only runs on
installed copies, waits for all connections and the 180-second grace period, then
blocks new admissions while downloading/installing. It verifies size, SHA-256,
expiry and Windows Authenticode publisher, and hands the file to upstream protected
installer staging (which verifies the hash again). Failed checks release the admission
gate without running the file. A completed installer/rollback acceptance test is still
required. Never use stock updates, which would replace this custom client.

## Build

The upstream Windows Flutter build uses Flutter 3.24.5, Rust/MSVC, LLVM 15.0.6,
Visual Studio C++ tools, Python and the pinned vcpkg baseline from `vcpkg.json`.
Generated native bridge files are not committed upstream. The user explicitly
authorized a local exception to AGENTS.md on 2026-11-08, and the native bridge was
successfully generated with upstream-pinned flutter_rust_bridge_codegen 1.80.1
and cargo-expand 1.0.95. No new FFI signatures were added by this feature.

After tools, bridge and native dependencies are available:

    python build.py --flutter --portable --egebest-customer --hwcodec

Local repeatable environment wrapper: `python scripts/build-egebest.py`.
Flutter 3.24.5, MSVC Build Tools 17.14.44/Windows SDK, Rust 1.75.0 and stable,
Python 3.12.10, LLVM 15.0.6 and pinned vcpkg are installed on the developer PC.
The four standalone Rust lifecycle/admission tests passed; new Flutter widget
source analysis passed. This does not substitute for a complete Windows build.

Latest local checkpoint (2026-11-08): the native Rust release library compiled
successfully. Flutter initially stopped because plugin symlinks require elevation
on this Windows configuration. The elevated rebuild now succeeds through Flutter:
the Windows application reports version 1.5.1 with exit code 0, has Egebest Remote
product metadata, and is unsigned. Single-file packaging completed successfully:
`Egebest-Destek.exe` is 25,548,288 bytes; its own `--version` smoke test exits 0
and reports 1.5.1 after extracting into the separate Egebest local directory.
Nothing has been installed as a service or published. The latest
customer/brand/installer Dart analysis and four lifecycle tests pass. Customer
disconnect now sends the existing no-retry close message before closing the session.
The feature-specific packager names the result `Egebest-Destek.exe` and uses a
separate `EgebestRemote.exe` extraction identity.

Visual acceptance update: the developer PC already had an Egebest installation.
The existing main window was inspected, then the new build and actual installer
window were opened separately. Corrected low-contrast controls, switched visible
branding to EgeBEST with charcoal REMOTE and red support/notification icons, and
made the Egebest installer 480x620. Both native windows were visually inspected;
the installer button and text fit without clipping. The updated widget test and
Dart analysis pass. The build-directory main window displayed connecting, so
this visual check does not establish new-build network readiness or remote input.

Pure lifecycle tests can run without native dependencies:

    rustc --edition 2021 --test src/egebest_policy.rs -o artifacts/egebest-policy-tests.exe
    artifacts/egebest-policy-tests.exe

Retain upstream LICENSE and attribution; distribute corresponding modified source
with a customer release as required by that license. The old PURSLANE signature
does not carry over to a modified executable. Windows signing and UAC are separate.

## Regression surface

- Cargo/lib/build.py: opt-in customer feature; stock builds keep their paths.
- Windows runner resources/CMake and portable/build.rs: Egebest name/icon only when
  EGEBEST_CUSTOMER=1; upstream branding remains for standard builds.
- core_main: configure isolated Egebest identity and defaults before configuration loads.
- connection.rs: feature-only credential lifetime, auth/drop hooks, disconnect command;
  no protocol or input-injection rewrite.
- ipc/ui_interface/flutter_ffi: feature-only local status/command plumbing via existing FFI.
- server.rs: feature-only release monitor in server process.
- Flutter main/server_page/install_page: choose customer/installer screens only for
  the Egebest build, with existing install path validation and native installation.

## Acceptance gates before distribution

Windows compilation and packed version smoke test passed. Still test clean VM installation and upgrade; confirm ID,
temporary password, keyboard/mouse, UAC behavior; disconnect at 179/180 seconds;
sleep/resume and restart; cached credentials rejected after expiry; two technicians
on distinct customers; force-relay transfer; verify installer signature; test signed
update/rejection/rollback and notifications; measure idle CPU/RAM/network. None of
these device tests is implied by the portal tests or Dart static analysis.


## 9 November technician / control panel increment

Separate egebest-operator Windows build (EgebestTechnician profile) uses the
same embedded server/key, outgoing-only. Its main dashboard keeps the original
DesktopHomePage init/dispose and multiwindow routing. Remote toolbar, file
transfer, scaling/quality controls retain the upstream implementation.
The customer CM now renders a branded chat view inside the existing
ConnectionManager lifecycle, with per-connection chat selection. It preserves
remote-control blocking of the customer controls. No alternate chat protocol.
Customer main close sends disconnect, waits for reported active connections to
end, then closes the window. This does not uninstall the installed service.

New feature-only presence worker reports a UUID, role, name, platform, version,
and active customer connection count over HTTPS every 60s (300s on unregistered
failure). Tokens are random, locally encrypted and sent only as bearer auth.
It never sends remote ID/password, chat text or file contents. Panel announcements
are bounded plain text received via HTTPS; they cannot install updates or execute
commands. Release packages still require the independent signed-release checks.
Customer notification state is returned through existing local status IPC.

Additional necessary existing paths changed:
- common.dart: branded accent, window titles, icon, disable stock update notices.
- desktop_home_page.dart: branded operator body only, retain original lifecycle.
- server_page.dart: customer CM view only, retain model/init/close callbacks.
- chat_model.dart/server_model.dart: show customer chat without old sidepanel
  resize or 3-second auto-minimize; stock behavior unchanged.
- main.dart: customer main/installer/CM sizing and screen selection.
- runner/main.cpp and core_main URI dispatch: match exact branded window title;
  internal configuration/service identifiers stay stable for upgrade continuity.
- build.py/runner resources/portable resources: distinct roles, executable names,
  native icon/title, deterministic role bundles. No submodule revision change.
- server.rs/core_main.rs: start presence in customer server/operator main only.
All native hooks are feature-gated; brand Dart code is opt-in.

Checks: Node portal 11 tests pass (including four independent device registrations
with two customer active counts, not a real remote-session test). Flutter analysis
of three new pages and installer widget test pass. Customer native/Flutter build
and GUI close button tested. Main window showed ready and exact EgeBEST casing.
Operator first preview exposed low-contrast captions and old icon/title; patched
before final operator build. Real two-device chat/file/input, relay, concurrent
technicians, UAC, update install and clean-machine upgrade remain acceptance tests.

Central portal deployment is pending hosting access/ENV and release signing.
The user retired MeshCentral; its data is to be backed up before replacing the
remote web project. RustDesk relay/ID services remain unchanged.

Final operator build completed 9 November 00:14 local time. Both Windows builds
completed successfully. Final operator bundle was opened: EgeBEST title/icon,
readable captions and empty-ID validation verified. Customer installer view
was also opened and closed without installation; contents fit the window.
Customer test installer SHA-256:
FF8D56A9B4CF7F922781984F8C45D71438A632771C7E8FAF19BA7E847633D94E.
Operator test EXE SHA-256:
B5E8C86D4B98375DD0B9BE66A8E28836328FC7D52DFD2AEE6E16FA0E2BB688FA.
Both Authenticode statuses are NotSigned. The -install.exe customer alias forces
the existing installer flow when upgrading an older installed service.

## Reported startup failure on Windows 11

The customer reports a gray Loading window followed by exit and an unidentified
Windows Defender notice. The notice category/detection name is still unknown;
this is not established as a false positive, missing runtime, or resolved crash.
PE dependency inspection found no MSVC runtime DLL import in this bundle, so no
runtime DLLs were added speculatively. Do not disable protection or add exclusions.

The portable launcher was silently discarding extraction errors and some spawn
errors. EgeBEST builds now use checked extraction (decompression, digest, path,
directory/write errors) and show a Windows error dialog plus a local
EgeBEST-startup.log on failure. They observe the child for 3 seconds and report
early nonzero exits, except code 1 which the existing-window activation path uses.
The temporary Loading UI may remain during that short observation period.
This does not catch a process terminated before the launcher runs or later hangs.

Regression surface: libs/portable/src/bin_reader.rs adds a separate checked
extraction method; main.rs invokes it only for EGEBEST_CUSTOMER=1 and adds
feature-only launch diagnostics. Default stock extraction/launch remains intact.
Two regression tests cover corrupt payload/path rejection, exact extracted bytes,
and filesystem write failure; the 7-test portable suite passed.
EgeBEST-Destek-Tani-install.exe is a diagnostic test artifact, not a new approved
production release. Connection/chat/file acceptance testing is paused until the
other machine starts successfully and its Defender notice is understood.
