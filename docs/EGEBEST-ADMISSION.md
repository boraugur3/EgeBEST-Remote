# EgeBEST admission development candidate

This is a local, unshipped change. No live hosting, hbbs/hbbr, NAT, firewall or private key was changed. Existing installed applications and previously built executables do not contain this feature.

## Implementation

Build with `egebest-admission` plus exactly one EgeBEST role. Set `EGEBEST_ADMISSION_URL` to the HTTPS API ending in `/admission/v1`, and `EGEBEST_ADMISSION_PUBLIC_KEY` to the gateway's public Ed25519 key. These are public configuration, not shared secrets. Never embed a technician password, login token or private authority key.

Customer startup enrolls its device public key and displays a temporary ID; this pending registration cannot pair relay sockets. The technician UI requires account login. Each requested customer session receives two one-use, device-bound, signed role tickets. The TCP gateway checks its fresh challenge signature and pairs only opposite roles of the same session. Existing RustDesk encrypted desktop/file/chat processing follows the gateway handshake. Both ends require an encrypted stream, rather than silently accepting the upstream plaintext fallback.

The feature replaces the old rendezvous/direct/relay path; failure does not fall back to the legacy public service. Existing builds without this feature retain their previous transport. Active sessions continue after join-ticket expiry. Gateway restart invalidates in-memory registrations, sessions and logins. Technician login expires after eight hours; use **Girişi yenile** to authenticate again.

## Regression surface

- `src/client.rs`: early feature-gated transport selection and mandatory encryption, required to prevent legacy fallback.
- `src/rendezvous_mediator.rs`: feature-gated customer polling/operator idle loop, required to disable legacy registration/listeners.
- `src/server.rs`: feature-gated encryption check before accepting an incoming connection.
- `src/ui_interface.rs`: login/status options reuse the existing bridge; no generated bridge modifications needed for this feature.
- Operator Flutter page: account login and reauthentication controls; existing support functions remain.
- `Cargo.toml`, `src/lib.rs`, `build.py`: explicit opt-in feature and build configuration.

Server source is in the sibling web project under `admission/`; see its `ADMISSION-SETUP.md`. It is off by default and listens on loopback when enabled. It does not wrap or reconfigure existing hbbs/hbbr. The old publicly reachable relay remains a separate, unresolved exposure until an explicitly managed cutover.

## Verified locally (2026-11-09)

- Rust 1.75 `cargo check` passed for both `flutter,egebest-customer,egebest-admission,hwcodec` and `flutter,egebest-operator,egebest-admission,hwcodec`.
- Operator Dart analyzer passed.
- Windows release unit test `egebest_admission::tests::admission_wire_pair_encrypts_and_rejects_replay` passed against the separate local Node gateway. It validates signed device identity, real Rust framing, bidirectional encrypted payloads and replay rejection. It is not a screen/file UI or actual remote-device acceptance test.
- Web workspace: 20 tests passed, including independent simultaneous technician/customer pairs and invalid authorization rejection.
- Extracted staging ZIP: 18 passed, two existing official-binary distribution tests skipped because that candidate intentionally contains no Windows binaries.

## Acceptance still required

Actual Windows customer/operator builds against a verified staging HTTPS endpoint and authority; clean installation/uninstallation and isolation from existing services; full identity handshake/password check, desktop input, real file transfer with matching hashes, two-way chat, customer disconnect and two concurrent technicians on separate devices. Existing EXEs must not be presented as newly protected builds.

The test fixture's localhost endpoint/key are not release settings. Clean CI builds, the eventual custom public release and SignPath approval are still required. No signing request or source publication was performed by this implementation. This candidate is not represented as ready for customer distribution or a completed signing application.
