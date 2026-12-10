# LightSpot — agent guide

A lightweight app launcher for macOS 26 that replaces Spotlight on `⌘Space`. It searches apps, System Settings panes and does arithmetic. Plain AppKit, no dependencies: a borderless, non-activating `NSPanel` with an `NSGlassEffectView` (Liquid Glass). No Dock icon, no menu bar icon.

## Build, run, install

```bash
./scripts/make-app.sh      # → build/LightSpot.app (ad-hoc, this Mac's arch)
./scripts/bundle.sh        # build, install ~/Applications/LightSpot.app, start it
./scripts/release.sh       # universal, Developer ID signed, notarized → build/LightSpot.zip
./scripts/screenshots.sh   # retake docs/*.png with demo data
```

- Built with `swiftc` directly (no SPM, no Xcode project). Swift 5 language mode, macOS 26 minimum (`NSGlassEffectView`).
- The installed app runs at login. After a code change: `./scripts/bundle.sh` (it kills the running copy first).
- Only one copy runs (bundle-ID check in `main.swift`).
- Quit: `pkill -x LightSpot`. There is no menu.
- There are no tests. Verify by building and with the launch flags below.

### Launch flags (development only)

- `--show` opens the panel at launch. `--query <text>` types into it.
- `--demo` uses a fixed list of Apple apps and never reads or writes the launch history. Use it for screenshots, so no personal apps appear.
- `--backdrop <image>` puts a wallpaper window under the panel on the pointer's screen, so captures show the glass over a neutral desktop.
- Screenshots: `screencapture -R` of the panel rect (window layer 8, owner "LightSpot", from `CGWindowListCopyWindowInfo`). A window-only capture (`-l`) shows the glass as dark because nothing is behind it. Add `-AppleLocale en_US -AppleLanguages "(en)"` for English number formatting.

## Releasing

Public repo `cagdarts/lightspot`, MIT. README's download link is `https://github.com/cagdarts/lightspot/releases/latest/download/LightSpot.zip`, so the release asset must always be named exactly **`LightSpot.zip`**. Publishing is public: confirm with the user before pushing, tagging or creating a release.

1. Bump `VERSION` / `BUILD_NUMBER` in `scripts/make-app.sh`, commit.
2. `./scripts/release.sh`: universal build (must print `Architectures: x86_64 arm64`), Developer ID signing with hardened runtime (no entitlements), notarization with the keychain profile `prog-player-notary` (team `FDH6MWPL9X`, shared with the user's other apps), staple, `spctl` check (must say `source=Notarized Developer ID`), and a `ditto` zip. The user creates or renews the profile with `xcrun notarytool store-credentials` in their own terminal. Never ask for, type or store the password.
3. `gh release create vX.Y.Z build/LightSpot.zip -R cagdarts/lightspot --target "$(git rev-parse HEAD)" --title "LightSpot X.Y.Z" --notes-file <notes.md>` (the full SHA).
4. Check the public link: `curl -sSL -o /dev/null -w '%{http_code} %{size_download}\n' https://github.com/cagdarts/lightspot/releases/latest/download/LightSpot.zip`.
5. The app is listed on cagdasagirtas.com (`~/CodTemp/cagdasagirtas-nextjs`: `app/Components/projects.js`, JSON-LD in `app/page.js`, `public/llms.txt`, `public/images/projects/lightspot-panel.jpg`). Update its size and meta line when they change.

The app makes no network connections. If a feature ever does, update `PRIVACY.md` and the README's Privacy section.

## Code (`Sources/`)

| File | Role |
|---|---|
| `main.swift` | Single-instance guard, `.accessory` policy, `⌘Space` hotkey, Login Items (`SMAppService.mainApp`, only when run from an Applications folder), dev flags |
| `Panel.swift` | `SearchPanel` (routes ⌘A/C/X/V/Z and ⌘1–9/⌘W/⌘Q, since there is no Edit menu), `RowView`, `LauncherController` (show/hide, layout, keys, opening) |
| `Index.swift` | `AppIndex.scan()` walks app folders by hand (FileManager's enumerator skips symlinked bundles like Safari); `SettingsIndex` pane list (`x-apple.systempreferences:<id>`) |
| `Search.swift` | Scoring: exact > prefix > word start > initials > substring > subsequence; usage boost; remembered pick per query (+500) |
| `Calc.swift` | Recursive-descent evaluator. Don't use `NSExpression`: it throws uncatchable ObjC exceptions on bad input |
| `HotKey.swift` | Carbon `RegisterEventHotKey` (no Accessibility permission) |
| `Model.swift` | `Item`, `fold()` (case/diacritic-insensitive), `Usage` (launch history JSON), `demoMode` |

## Behaviour that must not regress

- **Idle cost ≈ 0:** no timers, no polling, no file watchers. The app folders are rescanned on panel open when the last scan is over 20 s old, in the background. Keep the idle footprint around 16 MB.
- **Window shape:** the window is larger than the glass by `shadowMargin` (40 pt) on every side and `hasShadow` is false. The glass draws its own soft shadow; with a tight window, or the glass as the window's root view, a faint square edge shows around the rounded corners.
- **Focus:** the panel is non-activating, so the app you were in stays active. Losing key status hides the panel.
- **Esc** clears text first, then closes. **⌘Q** hides, never quits.
- **Demo mode** must never touch `usage.json` or register the login item.

## Product decisions (from the user)

- Apps only (plus Settings panes and the calculator). No files, no web, no plugins.
- Same Liquid Glass look as Spotlight on macOS 26. No menu bar icon, no Dock icon, no settings window.
- UI strings are English.

## Conventions

- Commit only when the user asks. Branch: `main`. Remote: `cagdarts/lightspot` (public).
- Keep `README.md` (user-facing), `PRIVACY.md` and this file in sync when behaviour changes.
