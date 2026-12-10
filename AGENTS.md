# LightSpot — agent guide

A lightweight app launcher for macOS 26 that replaces Spotlight on `⌘Space`. It searches apps, System Settings panes and does arithmetic. Plain AppKit, no dependencies: a borderless, non-activating `NSPanel` with an `NSGlassEffectView` (Liquid Glass). No Dock icon, no menu bar icon.

**Status:** 1.0.0 released 2026-12-10 (notarized, universal), public at https://github.com/cagdarts/lightspot and listed on cagdasagirtas.com.

**This Mac's setup:** the notarized 1.0.0 build is installed at `~/Applications/LightSpot.app` and runs at login. Spotlight's `⌘Space` shortcut and Spotlight indexing are both off (`scripts/disable-spotlight.sh`). Login Items may still list an old dev entry with bundle ID `local.lightspot` (no developer name): it's stale, and the user turns it off in System Settings.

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
- There are no tests. Verify by building and with the launch flags below. Keystrokes (⌘Space, ⌘A…) can't be injected here, so ask the user to try them.
- Launch history: `~/Library/Application Support/LightSpot/usage.json` (`counts` per item key, `picks` per typed query).
- `⌘Space` only reaches the app when Spotlight's shortcut is off (symbolic hotkey 64). `scripts/disable-spotlight.sh` / `enable-spotlight.sh` turn the shortcut and indexing off and on; the `mdutil` step needs `sudo`, so the user runs them.
- Icon: `Resources/icon-art.png` is full-bleed art (made with Codex CLI image generation). `scripts/make-icon.swift` masks it to the macOS squircle grid, then `iconutil -c icns` makes `Resources/AppIcon.icns`.

### Claude Code sandbox

These fail inside the Bash sandbox and need to run unsandboxed: `git init` (it can't create `.git`), `iconutil`, `sips` writing new files, launching the GUI app, `screencapture`, `release.sh` (keychain and network), `gh`, and writes to `~/CodTemp/cagdasagirtas-nextjs`. `open` (Launch Services) also only works unsandboxed. `swiftc` prints harmless `couldn't create cache file` errors in the sandbox.

### Launch flags (development only)

- `--show` opens the panel at launch. `--query <text>` types into it.
- `--demo` uses a fixed list of Apple apps and never reads or writes the launch history. Use it for screenshots, so no personal apps appear.
- `--backdrop <image>` puts a wallpaper window under the panel on the pointer's screen, so captures show the glass over a neutral desktop.
- Screenshots (`scripts/screenshots.sh`): `screencapture -R` of the panel rect (window layer 8, owner "LightSpot", from `CGWindowListCopyWindowInfo`). A window-only capture (`-l`) shows the glass as dark because nothing is behind it. Add `-AppleLocale en_US -AppleLanguages "(en)"` for English number formatting. Don't draw the backdrop from a separate helper process: it takes focus and the panel hides on resign-key. Look at every capture before committing it.

## Releasing

Public repo `cagdarts/lightspot`, MIT. README's download link is `https://github.com/cagdarts/lightspot/releases/latest/download/LightSpot.zip`, so the release asset must always be named exactly **`LightSpot.zip`**. Publishing is public: confirm with the user before pushing, tagging or creating a release.

1. Bump `VERSION` / `BUILD_NUMBER` in `scripts/make-app.sh`, commit.
2. `./scripts/release.sh`: universal build (must print `Architectures: x86_64 arm64`), Developer ID signing with hardened runtime (no entitlements), notarization with the keychain profile `prog-player-notary` (team `FDH6MWPL9X`, shared with the user's other apps), staple, `spctl` check (must say `source=Notarized Developer ID`), and a `ditto` zip. The user creates or renews the profile with `xcrun notarytool store-credentials` in their own terminal. Never ask for, type or store the password.
3. `gh release create vX.Y.Z build/LightSpot.zip -R cagdarts/lightspot --target "$(git rev-parse HEAD)" --title "LightSpot X.Y.Z" --notes-file <notes.md>` (the full SHA).
4. Install the notarized build locally: `pkill -x LightSpot; rm -rf ~/Applications/LightSpot.app && ditto -x -k build/LightSpot.zip ~/Applications/`, then start it.
5. Check the public link: `curl -sSL -o /dev/null -w '%{http_code} %{size_download}\n' https://github.com/cagdarts/lightspot/releases/latest/download/LightSpot.zip`.
6. The app is listed on cagdasagirtas.com (`~/CodTemp/cagdasagirtas-nextjs`: `app/Components/projects.js`, JSON-LD in `app/page.js`, `public/llms.txt`, `public/images/projects/lightspot-panel.jpg`). Update its size (now 1.6 MB) and meta line when they change. Every push to that repo's `main` deploys; commit only the files you changed (it has unrelated untracked files). Don't request a new image URL before the deploy finishes: Cloudflare caches the 404 for 4 hours, and the only fix is a new file name.

The same flow for any Mac app is in the user's `productize-mac-app` skill.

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
- UI strings, README and site copy are English. The user chats in Turkish.
- Login item registration is automatic on first run from an Applications folder (the user wants it to run at login without a settings window).

## Conventions

- Commit only when the user asks. Branch: `main`. Remote: `cagdarts/lightspot` (public).
- Keep `README.md` (user-facing), `PRIVACY.md` and this file in sync when behaviour changes.
