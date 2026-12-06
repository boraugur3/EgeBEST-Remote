# Current application status — 2026-12-06

**Prepared; awaiting the maintainer's final terms acceptance before submission. No approval or certificate has been received.**

- The repository now contains the custom EgeBEST source on default branch `codex/signpath-release-20261206`; it is no longer upstream-only.
- Public unsigned review release: https://github.com/boraugur3/EgeBEST-Remote/releases/tag/v1.5.20-signing-review
- Exact candidate source: `5c14f06d4e25e28995c0c7937a22af62dcaea1fd`.
- Customer built locally and opened successfully with the EgeBEST design, connected status, ID and temporary password. Version metadata and portable health check passed.
- GitHub-hosted customer/operator verification is still in progress: https://github.com/boraugur3/EgeBEST-Remote/actions/runs/47670126095 . Local results do not substitute for CI provenance.
- Optional inventory reporting defaults off and has an in-app consent control. See [current privacy policy](EGEBEST-PRIVACY.md).
- The form includes the real public source/release/privacy links and explicitly describes a new commercially used AGPL fork. Eligibility and coverage of bundled native DLLs/portable packaging remain for Foundation review.
- No production deployment or auto-update was performed during this preparation.
- The release includes the detailed test report and known limitations. Signing acceptance is not guaranteed.

The following November record is historical and does not describe the current public repository or deployment state.

---
# SignPath Foundation application preparation

Prepared 2026-11-09. Not submitted. No source uploaded by this preparation.

## Application text (English)

Project: EgeBEST Remote

Maintainer: Bora Uğur
GitHub owner: https://github.com/boraugur3
Contact email: retained in the local application record; not included in the public source draft.

EgeBEST Remote is an AGPL-3.0 RustDesk derivative developed for a computer repair business in Turkey. We maintain a simplified customer interface and a separate technician interface, with authenticated remote desktop support, file transfer and two-way chat. We intend to publish our modifications and build scripts in a clearly identified public fork of RustDesk and preserve upstream licensing and attribution.

We are requesting eligibility review for free Windows x64 code signing for our own modified binaries. We are not requesting access to RustDesk/PURSLANE's signing certificate. Our custom development executables are currently unsigned. The commercial support service and its server infrastructure are separate from the open-source client code; production credentials and private keys will not be published.

We understand that open-source publication does not guarantee acceptance, that build provenance and project reputation must be evaluated, and that signing approval is separate from authorization to use our hosted relay service. We will provide the public fork, release/download links, named signing roles, MFA compliance, reviewed privacy disclosures and a verifiable build pipeline before representing the project as ready for signing. Please advise whether a newly maintained RustDesk fork used for a commercial repair service is eligible under the Foundation's current conditions.

## Information still required

- GitHub CLI access verified as boraugur3. The owner confirmed GitHub 2FA and accepted the signing approver role. SignPath account MFA is not yet configured.
- Public upstream fork created: https://github.com/boraugur3/EgeBEST-Remote . It currently contains only upstream code, not the custom EgeBEST changes. GitHub Actions are disabled until the build workflow is reviewed. The local egebest remote points here; origin remains upstream. A custom source/release commit is still required.
- Roles and MFA verification by the actual account holders.
- Public release/download page for the custom application. The isolated test portal has customer/operator release channels, but both remain closed because no approved Authenticode-signed candidate has been published. It is not a public custom release.
- Successful clean CI builds for both roles; local builds alone are not CI provenance.
- Review the device-status disclosure and its lawful deployment process. Both installers now disclose the background service, automatic updates, device name, version, IP and online status; telemetry is enabled in the test builds. See EGEBEST-PRIVACY-DRAFT.md before public distribution.
- Verify installation, uninstallation and product/version metadata on the candidate.
- An isolated test gateway and feature-gated customer/operator clients have been implemented. Technician authentication, device-bound one-use tickets and gateway pairing are enforced together. HTTPS/WSS pairing and a native encrypted transport test passed; two-physical-device desktop/file/chat acceptance and retirement of the legacy public relay remain incomplete. The production service is not protected by this candidate.

## Current infrastructure boundary

Do not modify the hosting project, RustDesk services, NAT, firewall or private keys as part of signing preparation. The current live OSS relay public-key check is not per-technician authorization. The local candidate uses a separate gateway that enforces signed tickets and device-key proof on the TCP connection, rather than relying on a web-only check. Admission-enabled clients disable the old rendezvous/direct/relay paths. The gateway uses its own authority key; no existing RustDesk private key is read. See the web project's ADMISSION-SETUP.md for the staging and coordinated cutover requirements.

## Next actions

1. GitHub connection completed as boraugur3; no credentials are included in this document.
2. Prepare a reviewable public fork/release, run the source credential gate on the exact snapshot and review publication scope. Respect the owner's requirement to protect the hosted service before public rollout.
3. Establish clean build provenance and complete privacy/install checks.
4. Submit the application at https://signpath.org/apply with truthful project links and maintainer details.
5. If accepted, configure the supplied SignPath project/policy identifiers and approval process; sign candidate artifacts and verify Authenticode before customer delivery.

Acceptance and turnaround time are controlled by SignPath Foundation. No same-day signing promise is made.

## Form inspection result (2026-11-09)

The live form requires repository URL, homepage, project name, tagline, category, description, reputation, build system and maintainer/contact/discovery fields. Download URL is optional in the form, but the terms still require a release in the form to be signed. Privacy policy URL is required when collecting user data. There is no separate eligibility-only route in this form. It was inspected read-only; nothing was submitted. A local field-by-field draft is stored under ignored artifacts/signpath-application-fields.json; it must not be submitted while it describes an upstream-only fork as the project release.

