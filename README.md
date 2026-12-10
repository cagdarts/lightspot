<p align="center">
  <img src="docs/icon.png" width="128" height="128" alt="LightSpot icon">
</p>

<h1 align="center">LightSpot</h1>

<p align="center">
  A tiny, instant app launcher for macOS, in Liquid Glass.
</p>

<p align="center">
  <a href="https://github.com/cagdarts/lightspot/releases/latest/download/LightSpot.zip"><b>⬇ Download LightSpot for macOS</b></a><br>
  Free · Open source (MIT) · Notarized by Apple · macOS 26 or later · Apple silicon and Intel
</p>

<p align="center">
  <img src="docs/apps.png" width="680" alt="LightSpot over a desktop wallpaper: typing s lists Safari, Stocks, Shortcuts and System Settings panes">
</p>

## Why LightSpot

- **Just apps, instantly.** Press `⌘Space`, type a few letters, press `↩`. LightSpot only finds apps and settings, so the right result is at the top instead of buried under files, mail and web suggestions.
- **Learns what you mean.** It remembers which app you open for which letters. Open Safari with `s` a couple of times and `s` means Safari from then on.
- **Featherweight.** About 16 MB of memory and 0% CPU while it waits. No background indexing and no menu bar icon. It reads your Applications folders directly, so it doesn't need Spotlight's index at all.
- **Looks like it belongs.** A native Liquid Glass panel that matches macOS 26.
- **Private.** No network connections, no accounts, no analytics. Your launch history stays in one small file on your Mac.

## Screenshots

**Apps and settings:** fuzzy matching, so `vsc` finds Visual Studio Code and `sys set` finds System Settings. `⌘1` to `⌘9` open a result directly.

<img src="docs/apps.png" width="560" alt="Results for s: Safari, Stocks, Shortcuts, System Settings and settings panes, with ⌘2 to ⌘8 shortcuts">

**System Settings panes:** type what you're looking for, like `wifi`, `dark mode` or `bluetooth`.

<img src="docs/settings.png" width="560" alt="Typing dark finds the Appearance pane in System Settings">

**Calculator:** type a sum and press `↩` to copy the result.

<img src="docs/calculator.png" width="560" alt="Typing 1280*0.18+42/3 shows = 244.4">

## Download and install

1. [Download `LightSpot.zip`](https://github.com/cagdarts/lightspot/releases/latest/download/LightSpot.zip) from the latest release.
2. Unzip it and move **LightSpot.app** to your **Applications** folder.
3. Free up `⌘Space` (see below).
4. Open LightSpot. It's signed and notarized, so macOS opens it without security warnings. It adds itself to **Login Items** so it starts with your Mac, and you can turn that off in **System Settings → General → Login Items**.

All versions are on the [Releases page](https://github.com/cagdarts/lightspot/releases).

### Free up ⌘Space

Spotlight owns `⌘Space` by default, and macOS gives the shortcut to Spotlight first. Turn Spotlight's shortcut off:

**System Settings → Keyboard → Keyboard Shortcuts… → Spotlight →** uncheck **Show Spotlight search**.

Or from Terminal:

```bash
defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 64 "<dict><key>enabled</key><false/><key>value</key><dict><key>parameters</key><array><integer>32</integer><integer>49</integer><integer>1048576</integer></array><key>type</key><string>standard</string></dict></dict>"
/System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u
```

If `⌘Space` still opens Spotlight, log out and back in.

### Optional: turn off Spotlight indexing

LightSpot doesn't use Spotlight's index, so you can turn indexing off to save background CPU and disk activity:

```bash
sudo mdutil -a -i off
```

Search in Finder, Mail and some other apps gets much weaker without the index. Turn it back on with `sudo mdutil -a -i on`. The repo has [`scripts/disable-spotlight.sh`](scripts/disable-spotlight.sh) and [`scripts/enable-spotlight.sh`](scripts/enable-spotlight.sh) that do both steps.

## Features

- **Keys:** `⌘Space` opens and closes the panel. `↑` `↓` or `Tab` move, `↩` opens, `⌘↩` shows the app in Finder, `⌘1`…`⌘9` open a result directly, and `esc` clears the text, then closes. A click outside also closes it.
- **Standard editing shortcuts:** `⌘A`, `⌘C`, `⌘X`, `⌘V`, `⌘Z` and `⇧⌘Z` work in the search field. `⌘W` and `⌘Q` close the panel, so you can't quit LightSpot by accident.
- **Where it looks:** `/Applications` (including subfolders like Utilities), `/System/Applications`, `~/Applications` and Apple's system utilities like Finder and Archive Utility. New apps show up on their own.
- **Fuzzy search:** matches the start of a name, the start of any word, initials (`vsc`), anything inside a name, and letters in order. Accents are ignored, so `cafe` finds `Café`.
- **Ranking that learns:** apps you open often move up, and the app you picked for exactly what you typed goes to the top.
- **System Settings:** about 40 panes, with common keywords (`wifi`, `dark mode`, `trackpad`, `battery`, `printer` and more).
- **Calculator:** `+ - * / % ^` and parentheses. `↩` copies the result.
- **Multiple displays:** the panel opens on the screen with your pointer.
- **No Dock icon, no menu bar icon.** Opening LightSpot again from Finder shows the panel.

### Quit or uninstall

LightSpot has no menu, so quit it from Terminal (or Activity Monitor):

```bash
pkill -x LightSpot
```

To uninstall, quit it, turn it off in **Login Items**, and delete **LightSpot.app** and `~/Library/Application Support/LightSpot`. To give `⌘Space` back to Spotlight, check **Show Spotlight search** again.

## Privacy

LightSpot collects nothing, sends nothing and tracks nothing.

- It never goes online: no network connections, accounts, analytics, telemetry or third-party SDKs.
- Your launch counts are kept in `~/Library/Application Support/LightSpot/usage.json` on your Mac.
- No special permissions: no Accessibility, no Screen Recording, no Full Disk Access.

Read the full [privacy policy](PRIVACY.md).

## Build from source

Requires macOS 26 and the Swift 6 toolchain (Command Line Tools are enough; no Xcode project).

```bash
git clone https://github.com/cagdarts/lightspot.git
cd lightspot
./scripts/bundle.sh   # builds, installs ~/Applications/LightSpot.app (ad-hoc signed) and starts it
```

To make a signed, notarized release zip (needs a Developer ID certificate and a `notarytool` keychain profile):

```bash
./scripts/release.sh   # → build/LightSpot.zip
```

### Project structure

- `Sources/`: the app, plain AppKit with no dependencies
  - `main.swift`: app setup, `⌘Space` hotkey, Login Items
  - `Panel.swift`: the glass panel, results list and keyboard handling
  - `Index.swift`: app folder scan and the System Settings pane list
  - `Search.swift`: fuzzy matching and ranking
  - `Calc.swift`: the calculator
  - `HotKey.swift`: global hotkey through Carbon `RegisterEventHotKey` (needs no Accessibility permission)
  - `Model.swift`: result items and the launch history file
- `scripts/make-app.sh`: builds the `.app` bundle. `bundle.sh` installs it locally, and `release.sh` signs, notarizes and zips it.
- `scripts/screenshots.sh`: retakes the screenshots in `docs/` with demo data
- `scripts/make-icon.swift`: turns `Resources/icon-art.png` into the app icon

## License

[MIT](LICENSE) © 2026 Çağdaş Ağırtaş
