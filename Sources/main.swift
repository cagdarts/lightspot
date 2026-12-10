import AppKit
import Carbon.HIToolbox
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var controller: LauncherController!
    private var hotKey: HotKey?

    func applicationDidFinishLaunching(_ n: Notification) {
        controller = LauncherController()
        hotKey = HotKey(keyCode: UInt32(kVK_Space), modifiers: UInt32(cmdKey)) { [weak self] in
            self?.controller.toggle()
        }
        if !demoMode { registerLoginItem() }
        let args = CommandLine.arguments
        if let i = args.firstIndex(of: "--backdrop"), i + 1 < args.count { showBackdrop(args[i + 1]) }
        if args.contains("--show") { controller.show() }
        if let i = args.firstIndex(of: "--query"), i + 1 < args.count {
            let q = args[i + 1]
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self.controller.setQuery(q) }
        }
    }

    // Launching the app again (e.g. from Finder) just opens the search panel.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        controller.show(); return false
    }

    /// Screenshot aid (`--backdrop <image>`): a wallpaper window under the panel on the
    /// pointer's screen, so captures show the glass over a neutral desktop.
    private var backdrop: NSWindow?
    private func showBackdrop(_ path: String) {
        let mouse = NSEvent.mouseLocation
        guard let image = NSImage(contentsOfFile: path),
              let screen = NSScreen.screens.first(where: { NSMouseInRect(mouse, $0.frame, false) }) ?? NSScreen.main
        else { return }
        let w = NSWindow(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
        let v = NSView(frame: NSRect(origin: .zero, size: screen.frame.size))
        v.wantsLayer = true
        v.layer?.contents = image
        v.layer?.contentsGravity = .resizeAspectFill
        w.contentView = v
        w.level = .floating          // below the panel's .modalPanel level
        w.ignoresMouseEvents = true
        w.orderFrontRegardless()
        backdrop = w
    }

    private func registerLoginItem() {
        // Only when installed, so dev builds in build/ never become login items.
        let path = Bundle.main.bundlePath
        guard path.hasPrefix("/Applications/") || path.hasPrefix(NSHomeDirectory() + "/Applications/") else { return }
        let svc = SMAppService.mainApp
        guard svc.status != .enabled else { return }
        do { try svc.register() } catch { NSLog("LightSpot: login item registration failed: \(error)") }
    }
}

// Single instance: a second launch (login item + manual open) just exits.
if let id = Bundle.main.bundleIdentifier,
   NSRunningApplication.runningApplications(withBundleIdentifier: id)
       .contains(where: { $0.processIdentifier != getpid() }) {
    exit(0)
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)   // no Dock icon, no menu bar
let delegate = AppDelegate()
app.delegate = delegate
app.run()
