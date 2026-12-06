# EgeBEST Remote privacy information

Maintainer and contact: Bora Uğur, ugurarob@gmail.com. This page describes the EgeBEST Windows release candidate, not stock RustDesk. EgeBEST Remote is based on [RustDesk](https://github.com/rustdesk/rustdesk); upstream policies do not replace the disclosures below.

## Requested remote support

Opening the customer application connects to EgeBEST's configured service. An authorized technician additionally needs the customer's support ID and temporary password to control the desktop. A session can include screen viewing, keyboard/mouse control, clipboard, file transfer and chat. Share credentials only with the intended technician. Closing the portable customer ends its processes; it does not install a service or start automatically with Windows. Local configuration, logs and extracted files can remain after exit.

The admission service processes device public keys, network addresses, temporary IDs and authenticated technician sessions. Technicians send login credentials over HTTPS. Customer session passwords belong to the remote-support protocol, not the web inventory. Publishing source code does not authorize third parties to use EgeBEST accounts or hosted infrastructure.

## Device status and announcements

Optional device reporting is off until the user selects “Cihaz durumunu EgeBEST ile paylaş” in the customer or technician window. It can be disabled in the same place. Disabling it stops subsequent status requests and announcements; a request already in flight may finish. Remote-support authentication and update checks remain available. Previously stored inventory is not automatically erased by disabling reporting.

When enabled, the candidate reports a generated device identifier, a hashed machine correlation identifier, device name, platform, role, application version, installation state, update state and active connection count. The server observes the source IP address. Reporting normally occurs once per minute while running; failed enrollment uses a longer retry interval. The inventory does not collect screenshots, file contents, chat content or temporary support passwords. It returns support announcements. Local logs may contain operational details.

The web control implementation limits audit events to 90 days and 100,000 rows. Device inventory has a separate lifecycle; no blanket automatic deletion period is asserted. Contact the maintainer for deletion requests and deployment-specific backup retention. Do not install or operate remote-support software on another person's device without their authorization.

## Updates

The portable customer checks its HTTPS update channel when opened. It verifies the release manifest's Ed25519 signature, package hash, size and validity before replacing its executable. These update signatures are not Windows Authenticode signatures. Installed technician updates have a separate release channel and installation lifecycle. Candidate builds remain unsigned until code-signing approval and artifact verification are completed.

## Review status

Signing approval has not been obtained. Candidate test results and remaining signing coverage limitations are reported separately from this description of data handling.
