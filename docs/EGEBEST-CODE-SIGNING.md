# Code signing policy — EgeBEST Remote

Status: preparation for a SignPath Foundation application. No application acceptance, certificate allocation or signed EgeBEST release is claimed.

EgeBEST Remote is a modified RustDesk client with separate customer and technician interfaces. The existing AGPL-3.0 licence and upstream copyright notices are retained. The intended public repository must visibly identify its relationship to https://github.com/rustdesk/rustdesk.

## Signing scope

The complete signing scope includes native DLLs, not just the outer installer EXE. Sign project-owned EXE/DLL payloads before packing; preserve and verify third-party signatures; sign the final installer after packing. Verify every executable payload and test on Windows with application control enforced before customer distribution. Existing self-extracting setup scripts must also be assessed against that policy; signing only the wrapper does not establish trust for extracted code.

2026-11-09 build-12 customer acceptance blocker: the other Windows PC reported `librustdesk.dll` with `0xC0E90002`. The installed Windows SDK defines this as `STATUS_SYSTEM_INTEGRITY_POLICY_VIOLATION` (Application Control blocked the file). The locally packaged DLL is NotSigned. The exact enforcement policy on the other computer has not been read; do not claim Smart App Control specifically was confirmed from the screenshot alone. Clean reinstall cannot resolve this trust-policy block. Do not claim the build is customer-ready or recommend disabling endpoint protections as the customer flow.

The request concerns Windows x64 customer and technician executables built from this project's reviewed source. It does not request use of PURSLANE's certificate. Existing locally built EgeBEST executables are unsigned. An application signature is not authorization to use the EgeBEST rendezvous/relay service and is not a guarantee against every Windows warning.

## Responsible people

Repository owner and designated signing approver: Bora Uğur, https://github.com/boraugur3 . The owner confirmed GitHub MFA on 2026-11-09. SignPath account MFA remains to be configured; author/reviewer assignments and actual release reviews must be recorded before signing. All participating accounts must satisfy SignPath's MFA requirements. Signing requests require an authorized human approver; pull-request builds must not receive signing secrets.

## Build provenance

Release binaries must be produced by an auditable build from an identified commit in the project repository. Local prebuilt binaries must not be passed off as CI-generated artifacts. The EgeBEST Windows release candidate workflow builds customer and operator roles on GitHub-hosted Windows runners. It uses public configuration committed under config/production-public.json and committed generated bridge sources originally produced with flutter_rust_bridge_codegen 1.80.1. Build results must be checked before any signing request. Dependencies, submodule commits, generated sources, product names and version metadata must be verified before signing integration is enabled.

## Privacy and service boundary

See [Privacy information](EGEBEST-PRIVACY.md). Production private keys, passwords, deployment tokens, databases and customer session passwords are excluded from source releases. The rendezvous/relay hostname and public key are not secrets. Service authorization must be enforced on the server; hiding configuration in source or executables does not provide access control.

## Foundation attribution

The Foundation's required attribution will be placed on the project home and release/download pages after acceptance. It must not imply that the Foundation already sponsors or signs this project. This policy must be reviewed against the current terms before submission:

- https://signpath.org/terms.html
- https://signpath.org/apply
