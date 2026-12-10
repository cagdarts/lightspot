# LightSpot Privacy Policy

*Last updated: 10 December 2026*

LightSpot is a free, open-source app launcher for macOS. In short, **the app doesn't
collect, track or share anything.** Everything it knows stays on your Mac, and the
developer never receives any information about you or how you use it.

## What the app doesn't do

- No accounts, sign-ups or logins.
- No network connections. The app never goes online, not even to check for updates.
- No analytics, telemetry, crash reporting, advertising or tracking of any kind.
- No third-party SDKs. You can check the [source code](https://github.com/cagdarts/lightspot) yourself.

## What stays on your Mac

- **The list of apps** is read from your Applications folders each time you open the
  panel. It's kept in memory only and never written anywhere.
- **Your launch history** (how often you opened each app or settings pane, and which one
  you picked for what you typed) is saved in
  `~/Library/Application Support/LightSpot/usage.json`, so the results you use most come
  first. Delete that file to reset it.
- **Calculator results** are copied to the clipboard only when you press Return on one.

## Permissions

LightSpot needs no special permissions: no Accessibility, no Screen Recording, no Full
Disk Access. Its `⌘Space` shortcut uses the standard macOS hotkey API, which doesn't
let it see any other keys you press. It adds itself to Login Items so it starts with your
Mac. You can turn that off in System Settings → General → Login Items.

## Contact

Questions or concerns: open an issue at
[github.com/cagdarts/lightspot/issues](https://github.com/cagdarts/lightspot/issues).
