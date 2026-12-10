import AppKit

/// Scans application folders directly (no Spotlight / mdfind dependency).
enum AppIndex {
    static let roots: [String] = [
        "/Applications",
        "/System/Applications",
        NSHomeDirectory() + "/Applications",
        "/System/Library/CoreServices/Applications",
    ]
    static let singles: [String] = [
        "/System/Library/CoreServices/Finder.app",
    ]

    /// `--demo`: a fixed set of Apple apps, for screenshots without personal data.
    static let demoApps = ["Safari", "Notes", "Music", "Maps", "Mail", "Messages", "Photos",
                           "Calendar", "Reminders", "Podcasts", "Preview", "Stocks", "Shortcuts",
                           "System Settings", "Calculator", "Weather", "Freeform", "Passwords"]

    static func scan() -> [Item] {
        let fm = FileManager.default
        var seen = Set<String>()
        var out: [Item] = []

        func add(_ url: URL) {
            let real = url.resolvingSymlinksInPath().path
            guard seen.insert(real).inserted else { return }
            let file = url.deletingPathExtension().lastPathComponent
            var name = fm.displayName(atPath: url.path)
            if name.hasSuffix(".app") { name = String(name.dropLast(4)) }
            out.append(Item(kind: .app, name: name, subtitle: "Application",
                            key: url.path, url: url, extra: [file]))
        }

        // Manual walk: FileManager.enumerator skips symlinked bundles (e.g. Safari -> Cryptex).
        func walk(_ dir: URL, depth: Int) {
            guard let names = try? fm.contentsOfDirectory(atPath: dir.path) else { return }
            for n in names where !n.hasPrefix(".") {
                let url = dir.appendingPathComponent(n)
                if n.hasSuffix(".app") { add(url); continue }
                var isDir: ObjCBool = false
                if depth < 3, fm.fileExists(atPath: url.path, isDirectory: &isDir), isDir.boolValue,
                   (try? url.resourceValues(forKeys: [.isSymbolicLinkKey]).isSymbolicLink) != true {
                    walk(url, depth: depth + 1)
                }
            }
        }
        if demoMode {
            for n in demoApps {
                for dir in ["/Applications", "/System/Applications"] where fm.fileExists(atPath: "\(dir)/\(n).app") {
                    add(URL(fileURLWithPath: "\(dir)/\(n).app")); break
                }
            }
            return out
        }
        for root in roots { walk(URL(fileURLWithPath: root, isDirectory: true), depth: 1) }
        for p in singles where fm.fileExists(atPath: p) { add(URL(fileURLWithPath: p)) }
        return out
    }
}

/// System Settings panes, opened via x-apple.systempreferences:<id>.
enum SettingsIndex {
    private static let panes: [(String, String, [String])] = [
        ("Wi-Fi", "com.apple.wifi-settings-extension", ["wifi", "wireless", "internet"]),
        ("Bluetooth", "com.apple.BluetoothSettings", ["bt", "airpods"]),
        ("Network", "com.apple.Network-Settings.extension", ["ethernet", "proxy", "dns"]),
        ("VPN", "com.apple.NetworkExtensionSettingsUI.NESettingsUIExtension", []),
        ("Notifications", "com.apple.Notifications-Settings.extension", []),
        ("Sound", "com.apple.Sound-Settings.extension", ["volume", "audio", "output", "microphone"]),
        ("Focus", "com.apple.Focus-Settings.extension", ["do not disturb", "dnd"]),
        ("Screen Time", "com.apple.Screen-Time-Settings.extension", []),
        ("General", "com.apple.systempreferences.GeneralSettings", []),
        ("About This Mac", "com.apple.SystemProfiler.AboutExtension", ["about", "serial", "version"]),
        ("Software Update", "com.apple.Software-Update-Settings.extension", ["update", "upgrade"]),
        ("Storage", "com.apple.settings.Storage", ["disk", "space"]),
        ("AirDrop & Handoff", "com.apple.AirDrop-Handoff-Settings.extension", ["airdrop", "handoff"]),
        ("Login Items", "com.apple.LoginItems-Settings.extension", ["startup", "background"]),
        ("Language & Region", "com.apple.Localization-Settings.extension", ["language", "region", "locale"]),
        ("Date & Time", "com.apple.Date-Time-Settings.extension", ["date", "time", "clock", "timezone"]),
        ("Sharing", "com.apple.Sharing-Settings.extension", ["file sharing", "remote", "hostname"]),
        ("Time Machine", "com.apple.Time-Machine-Settings.extension", ["backup"]),
        ("Transfer or Reset", "com.apple.Transfer-Reset-Settings.extension", ["erase", "reset"]),
        ("Startup Disk", "com.apple.Startup-Disk-Settings.extension", []),
        ("Appearance", "com.apple.Appearance-Settings.extension", ["dark mode", "light mode", "theme", "accent"]),
        ("Accessibility", "com.apple.Accessibility-Settings.extension", ["a11y", "zoom", "voiceover"]),
        ("Control Center", "com.apple.ControlCenter-Settings.extension", ["menu bar", "menubar"]),
        ("Siri", "com.apple.Siri-Settings.extension", ["apple intelligence"]),
        ("Spotlight", "com.apple.Spotlight-Settings.extension", []),
        ("Privacy & Security", "com.apple.settings.PrivacySecurity.extension", ["privacy", "security", "permissions", "filevault"]),
        ("Desktop & Dock", "com.apple.Desktop-Settings.extension", ["dock", "desktop", "mission control", "stage manager", "hot corners"]),
        ("Displays", "com.apple.Displays-Settings.extension", ["monitor", "resolution", "brightness", "night shift"]),
        ("Wallpaper", "com.apple.Wallpaper-Settings.extension", ["background"]),
        ("Battery", "com.apple.Battery-Settings.extension", ["power", "energy"]),
        ("Lock Screen", "com.apple.Lock-Screen-Settings.extension", ["screen saver", "sleep"]),
        ("Touch ID & Password", "com.apple.Touch-ID-Settings.extension", ["touch id", "password", "fingerprint"]),
        ("Users & Groups", "com.apple.Users-Groups-Settings.extension", ["users", "accounts"]),
        ("Internet Accounts", "com.apple.Internet-Accounts-Settings.extension", ["mail accounts"]),
        ("Game Center", "com.apple.Game-Center-Settings.extension", []),
        ("Wallet & Apple Pay", "com.apple.WalletSettingsExtension", ["apple pay"]),
        ("Keyboard", "com.apple.Keyboard-Settings.extension", ["shortcuts", "input sources", "dictation"]),
        ("Mouse", "com.apple.Mouse-Settings.extension", ["scroll"]),
        ("Trackpad", "com.apple.Trackpad-Settings.extension", ["gestures", "tap to click"]),
        ("Printers & Scanners", "com.apple.Print-Scan-Settings.extension", ["printer", "scanner"]),
        ("Apple Account", "com.apple.systempreferences.AppleIDSettings", ["apple id", "icloud"]),
        ("Family", "com.apple.Family-Settings.extension", []),
    ]

    static let items: [Item] = panes.compactMap { name, id, extra in
        guard let url = URL(string: "x-apple.systempreferences:" + id) else { return nil }
        return Item(kind: .setting, name: name, subtitle: "System Settings",
                    key: "settings:" + id, url: url, extra: extra)
    }
}
