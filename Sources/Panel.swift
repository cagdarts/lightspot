import AppKit

final class SearchPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    /// Launcher-level ⌘ shortcuts (⌘1…9, ⌘W, ⌘Q); return true if handled.
    var onCommandKey: ((String) -> Bool)?

    /// The app has no main menu, so the standard Edit-menu key equivalents never
    /// reach the field editor. Route them to the first responder ourselves.
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        guard flags.contains(.command), !flags.contains(.control),
              let key = event.charactersIgnoringModifiers?.lowercased() else {
            return super.performKeyEquivalent(with: event)
        }
        let shift = flags.contains(.shift)
        let action: Selector? = switch key {
        case "a": #selector(NSResponder.selectAll(_:))
        case "c": #selector(NSText.copy(_:))
        case "x": #selector(NSText.cut(_:))
        case "v": shift ? #selector(NSTextView.pasteAsPlainText(_:)) : #selector(NSText.paste(_:))
        case "z": shift ? Selector(("redo:")) : Selector(("undo:"))
        default: nil
        }
        if let action, NSApp.sendAction(action, to: nil, from: self) { return true }
        if onCommandKey?(key) == true { return true }
        return super.performKeyEquivalent(with: event)
    }
}

final class SearchField: NSTextField {
    // Remove the focus ring and keep the field visually "naked" on the glass.
    override var focusRingType: NSFocusRingType { get { .none } set {} }
}

final class RowView: NSView {
    let icon = NSImageView()
    let title = NSTextField(labelWithString: "")
    let subtitle = NSTextField(labelWithString: "")
    let hint = NSTextField(labelWithString: "")
    var onClick: (() -> Void)?
    var index = 0
    var primaryHint = "Open ↩"
    var selected = false { didSet { needsDisplay = true; updateColors() } }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        icon.imageScaling = .scaleProportionallyUpOrDown
        title.font = .systemFont(ofSize: 15, weight: .medium)
        title.lineBreakMode = .byTruncatingTail
        subtitle.font = .systemFont(ofSize: 11.5)
        hint.font = .systemFont(ofSize: 11.5, weight: .medium)
        hint.alignment = .right
        for v in [icon, title, subtitle, hint] as [NSView] {
            v.translatesAutoresizingMaskIntoConstraints = false
            addSubview(v)
        }
        NSLayoutConstraint.activate([
            icon.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            icon.centerYAnchor.constraint(equalTo: centerYAnchor),
            icon.widthAnchor.constraint(equalToConstant: 30),
            icon.heightAnchor.constraint(equalToConstant: 30),
            title.leadingAnchor.constraint(equalTo: icon.trailingAnchor, constant: 11),
            title.topAnchor.constraint(equalTo: topAnchor, constant: 5),
            title.trailingAnchor.constraint(lessThanOrEqualTo: hint.leadingAnchor, constant: -8),
            subtitle.leadingAnchor.constraint(equalTo: title.leadingAnchor),
            subtitle.topAnchor.constraint(equalTo: title.bottomAnchor, constant: 0),
            hint.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -14),
            hint.centerYAnchor.constraint(equalTo: centerYAnchor),
        ])
        hint.setContentCompressionResistancePriority(.required, for: .horizontal)
        updateColors()
    }
    required init?(coder: NSCoder) { fatalError() }

    private func updateColors() {
        title.textColor = .labelColor
        subtitle.textColor = .secondaryLabelColor
        hint.textColor = .tertiaryLabelColor
        hint.stringValue = selected ? primaryHint : "⌘\(index + 1)"
        hint.textColor = selected ? .secondaryLabelColor : .tertiaryLabelColor
    }

    override func draw(_ dirtyRect: NSRect) {
        guard selected else { return }
        let p = NSBezierPath(roundedRect: bounds.insetBy(dx: 6, dy: 1), xRadius: 12, yRadius: 12)
        NSColor.labelColor.withAlphaComponent(0.11).setFill()
        p.fill()
    }

    override func mouseDown(with event: NSEvent) { onClick?() }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

final class LauncherController: NSObject, NSTextFieldDelegate, NSWindowDelegate {
    private let width: CGFloat = 680
    private let fieldH: CGFloat = 58
    private let rowH: CGFloat = 46
    private let maxRows = 8
    private let shadowMargin: CGFloat = 40

    private let panel: SearchPanel
    private let glass = NSGlassEffectView()
    private let field = SearchField()
    private let separator = NSBox()
    private var rows: [RowView] = []

    private var apps: [Item] = []
    private var lastScan = Date.distantPast
    private var scanning = false
    private let usage = Usage()
    private var results: [Item] = []
    private var sel = 0
    private var icons: [String: NSImage] = [:]
    private lazy var settingsIcon = NSWorkspace.shared.icon(forFile: "/System/Applications/System Settings.app")
    private lazy var calcIcon = NSWorkspace.shared.icon(forFile: "/System/Applications/Calculator.app")

    override init() {
        panel = SearchPanel(contentRect: NSRect(x: 0, y: 0, width: 680, height: 58),
                            styleMask: [.borderless, .nonactivatingPanel, .fullSizeContentView],
                            backing: .buffered, defer: true)
        super.init()
        panel.isFloatingPanel = true
        panel.level = .modalPanel
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false   // the glass draws its own; a window shadow adds a square hairline
        panel.hidesOnDeactivate = false
        panel.isMovableByWindowBackground = false
        panel.animationBehavior = .utilityWindow
        panel.delegate = self
        panel.onCommandKey = { [weak self] key in
            guard let self else { return false }
            switch key {
            case "w", "q", ".": self.hide(); return true          // never quit by accident
            case "1"..."9":
                let i = Int(key)! - 1
                guard i < self.results.count else { return true }
                self.sel = i; self.open(reveal: false); return true
            default: return false
            }
        }

        glass.cornerRadius = 26
        glass.style = .regular
        let content = NSView()
        glass.contentView = content
        // Transparent root, glass inside it: with the glass as the root view the window
        // keeps a faint square edge outside the rounded corners.
        let root = NSView()
        root.wantsLayer = true
        root.layer?.backgroundColor = .clear
        root.addSubview(glass)
        panel.contentView = root

        let mag = NSImageView(image: NSImage(systemSymbolName: "magnifyingglass", accessibilityDescription: nil)!)
        mag.symbolConfiguration = .init(pointSize: 19, weight: .regular)
        mag.contentTintColor = .secondaryLabelColor
        mag.frame = NSRect(x: 20, y: 0, width: 24, height: fieldH)
        mag.autoresizingMask = [.minYMargin]
        content.addSubview(mag)

        field.isBordered = false
        field.drawsBackground = false
        field.font = .systemFont(ofSize: 22, weight: .regular)
        field.placeholderString = "Search Apps"
        field.cell?.usesSingleLineMode = true
        field.cell?.isScrollable = true
        field.cell?.wraps = false
        field.delegate = self
        field.autoresizingMask = [.width, .minYMargin]
        content.addSubview(field)

        separator.boxType = .separator
        separator.autoresizingMask = [.width, .minYMargin]
        content.addSubview(separator)

        for i in 0..<maxRows {
            let r = RowView()
            r.index = i
            r.autoresizingMask = [.width, .minYMargin]
            r.onClick = { [weak self] in self?.sel = i; self?.open(reveal: false) }
            r.isHidden = true
            content.addSubview(r)
            rows.append(r)
        }
        rescanIfNeeded(force: true)
    }

    // MARK: show / hide

    func toggle() { panel.isVisible ? hide() : show() }

    func show() {
        rescanIfNeeded(force: false)
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main
        guard let vf = screen?.visibleFrame else { return }
        topY = vf.maxY - vf.height * 0.2
        centerX = vf.midX
        update()
        layout()
        panel.makeKeyAndOrderFront(nil)
        panel.makeFirstResponder(field)
        field.currentEditor()?.selectAll(nil)   // like Spotlight: retype replaces last query
    }

    /// Test hook: `LightSpot --show --query saf`
    func setQuery(_ q: String) {
        field.stringValue = q; sel = 0; update(); layout()
        field.currentEditor()?.selectedRange = NSRange(location: (q as NSString).length, length: 0)
    }

    func hide() {
        panel.orderOut(nil)
        if icons.count > 120 { icons.removeAll() }   // keep memory flat
    }

    func windowDidResignKey(_ notification: Notification) { hide() }

    // MARK: layout

    private var topY: CGFloat = 0
    private var centerX: CGFloat = 0

    private func layout() {
        let n = results.count
        let listH = n > 0 ? CGFloat(n) * rowH + 13 : 0
        let h = fieldH + listH
        // The window is larger than the glass by `shadowMargin` on every side, so the glass's
        // own soft shadow fades out instead of being cut off at a square window edge.
        let m = shadowMargin
        panel.setFrame(NSRect(x: (centerX - width / 2).rounded() - m, y: (topY - h).rounded() - m,
                              width: width + 2 * m, height: h + 2 * m), display: true)
        let content = glass.contentView!
        glass.frame = panel.contentView!.bounds.insetBy(dx: m, dy: m)
        content.frame = glass.bounds
        let H = content.bounds.height
        let fh: CGFloat = 30
        field.frame = NSRect(x: 52, y: H - fieldH / 2 - fh / 2 - 1, width: width - 72, height: fh)
        content.subviews.first { $0 is NSImageView }?.frame = NSRect(x: 18, y: H - fieldH, width: 26, height: fieldH)
        separator.isHidden = n == 0
        separator.frame = NSRect(x: 0, y: H - fieldH - 1, width: width, height: 1)
        for (i, r) in rows.enumerated() {
            r.isHidden = i >= n
            r.frame = NSRect(x: 0, y: H - fieldH - 7 - CGFloat(i + 1) * rowH, width: width, height: rowH)
        }
    }

    // MARK: search

    private func rescanIfNeeded(force: Bool) {
        guard !scanning, force || Date().timeIntervalSince(lastScan) > 20 else { return }
        scanning = true
        DispatchQueue.global(qos: .userInitiated).async {
            let found = AppIndex.scan()
            DispatchQueue.main.async { [self] in
                apps = found + SettingsIndex.items
                lastScan = Date()
                scanning = false
                if panel.isVisible { update(); layout() }
            }
        }
    }

    func controlTextDidChange(_ obj: Notification) { sel = 0; update(); layout() }

    private func update() {
        let q = field.stringValue
        var r: [Item] = []
        if let v = Calc.evaluate(q) {
            let it = Item(kind: .calc, name: "= " + Calc.format(v), subtitle: "Calculator",
                          key: "calc", url: URL(fileURLWithPath: "/"))
            it.value = Calc.plain(v)
            r.append(it)
        }
        r += Search.run(q, items: apps, usage: usage, limit: maxRows - r.count)
        results = r
        sel = min(sel, max(0, r.count - 1))
        for (i, it) in r.enumerated() {
            let row = rows[i]
            row.title.stringValue = it.name
            row.subtitle.stringValue = it.subtitle
            row.icon.image = icon(for: it)
            row.primaryHint = it.kind == .calc ? "Copy ↩" : "Open ↩"
            row.selected = i == sel
        }
    }

    private func icon(for it: Item) -> NSImage {
        switch it.kind {
        case .setting: return settingsIcon
        case .calc: return calcIcon
        case .app:
            if let i = icons[it.key] { return i }
            let i = NSWorkspace.shared.icon(forFile: it.url.resolvingSymlinksInPath().path)
            i.size = NSSize(width: 30, height: 30)
            icons[it.key] = i
            return i
        }
    }

    private func move(_ d: Int) {
        guard !results.isEmpty else { return }
        sel = (sel + d + results.count) % results.count
        for (i, r) in rows.enumerated() where i < results.count { r.selected = i == sel }
    }

    private func open(reveal: Bool) {
        guard sel < results.count else { return }
        let it = results[sel]
        switch it.kind {
        case .calc:
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(it.value, forType: .string)
        case .setting:
            usage.record(it.key, query: field.stringValue)
            NSWorkspace.shared.open(it.url)
        case .app:
            usage.record(it.key, query: field.stringValue)
            if reveal {
                NSWorkspace.shared.activateFileViewerSelecting([it.url])
            } else {
                let cfg = NSWorkspace.OpenConfiguration()
                cfg.activates = true
                NSWorkspace.shared.openApplication(at: it.url, configuration: cfg)
            }
        }
        hide()
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy sel: Selector) -> Bool {
        switch sel {
        case #selector(NSResponder.moveDown(_:)), #selector(NSResponder.insertTab(_:)): move(1); return true
        case #selector(NSResponder.moveUp(_:)), #selector(NSResponder.insertBacktab(_:)): move(-1); return true
        case #selector(NSResponder.insertNewline(_:)):
            open(reveal: NSEvent.modifierFlags.contains(.command)); return true
        case #selector(NSResponder.cancelOperation(_:)):
            if field.stringValue.isEmpty { hide() } else { field.stringValue = ""; controlTextDidChange(Notification(name: .init(""))) }
            return true
        default: return false
        }
    }
}
