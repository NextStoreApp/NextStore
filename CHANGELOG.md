# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- Add OLED Mode in Theme Manager on iOS 17 and later. It uses pure black for neutral backgrounds in Dark Mode.
- Set up automatic app refresh through Shortcuts using Settings > Refreshing Apps > Automatic Refresh.

### Fixed
- Make expiry badges easier to read by using deeper status colors.
- Keep Browse > New & Updated from leaving an empty gap when only one app is shown.
- Align Browse section headers with the cards below them.
- Keep filled button labels white regardless of the selected accent.
- Give the Sources button in Browse more room for its icon and label on iOS, and keep the Sources add button from jumping in size when the screen opens on iOS 26 and later.
- Open the main tabs as soon as the local database is ready, without the empty launch tab or a separate loading screen.
- Device endpoint: recover automatically when the RemotePairing port changes or the device endpoint was cleared, instead of requiring a reboot.
- Device endpoint: find the RemotePairing port this iPhone actually advertises after it moves away from 49152. Discovery now reads the port from the Bonjour SRV record, as Network Discovery does, and ignores other Apple devices on the network, so refresh no longer fails with DeviceEndpointNotInitialized until a reboot.
- Wait for app startup before checking device readiness so a cold-start Shortcut does not fail just because minimuxer is still starting.
- Pairing: with both files present and nothing preferred, Remote Pairing is chosen on iOS 17+ (Lockdown below).
- Pairing: a combined pairing file (Remote Pairing + Lockdown, as iLoader writes) is accepted instead of failing with "The pairing file format is ambiguous".
- Pairing: load an existing pairing file at launch even when no protocol is marked preferred (no more prompt on every launch).
- Apple ID sign-in: new anisette defaults (Mac server, Mac OS X client info), automatic client-info normalization, automatic adi.pb re-provisioning when the client identity changes, and Mac-only server failover.
- Theme Manager shows the actual default accent and resets reliably; notifications use readable foreground colors.
- Apply the selected accent to active tab titles and icons, View App IDs, and controls that previously used the default accent.
- Keep the Settings navigation title visible on iOS 26 and later, including while holding a back swipe from a Settings subpage.
- Use the standard iOS grouped row colors for Settings rows in Dark Mode: rows no longer look muddy gray in the Settings menu, Theme Manager, Change App Icon, and Support the team, and no longer blend into the graphite background on Settings subpages when OLED Mode is off.

### Changed
- Use native grouped forms, switches, pickers, and action rows in iOS Settings subpages, including App Options, Theme Manager, Connection & Servers, Backup & Restore, Pairing File Management, and Diagnostics.
- Use native grouped rows, separators, and disclosure indicators in the main Settings menu on iOS.
- Move the My Apps add button to the top right.
- Let My Apps section headers follow the system text size.
- Use continuous rounded corners and capsule onboarding buttons.
- Use a chevron for the Updates expand control.
- Show an icon on error notifications.
- Give the empty Sources screen an icon and a prominent View Recommended Sources button.
- Use graphite or OLED black page backgrounds throughout Settings on iOS, including Theme Manager, How it works, and Support the team. The selected accent still colors controls.
- Make My Apps the first and default tab on iOS.
- Use consistent system icons for News, Browse, My Apps, and Settings on iOS.
- Improve large-text and VoiceOver support in Theme Manager and onboarding, and respect Reduce Motion in onboarding.
- Move Disable Idle Timeout to Techy Things > App Options. The setting remains enabled by default.
- Group Settings by purpose and move Anisette servers under Connection & Servers > Anisette.
- On iOS, manage sources from the Sources button in Browse instead of a separate tab.
- Add a system icon alongside the Sources button label in Browse on iOS.
- Pairing File Management: Set as Preferred button at the bottom of each card, with a confirmation that warns when the protocol is not recommended for this iOS version.
- Pairing File Management: the protocol recommended for this iOS version is now listed first (Remote Pairing on iOS 17+, Lockdown on older versions).
- Release channels: rolling Nightly, numbered Beta, Stable promoted from a tested beta.
- Upstream watch: the weekly issue now also digests 14 related repositories (AltStore, iloader, isideload, SideInstaller, pymobiledevice3, anisette servers and others), not just new SideStore commits.
- Forked from SideStore develop @ 4f3d18d9 (2026-11-06).

### Removed
- Upstream agent policy files.
- Remove the unused Background Refresh setting and always-on Keep Alive. Long installs may need to be retried if you leave the app.
- Remove the legacy Allow Siri To Refresh Apps setup row. The Refresh All Apps action remains available in Shortcuts.
