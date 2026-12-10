import Carbon.HIToolbox

/// Global hotkey via Carbon RegisterEventHotKey — needs no Accessibility permission
/// and costs nothing while idle (no event tap, no polling).
final class HotKey {
    private var ref: EventHotKeyRef?
    private static var handler: (() -> Void)?

    init?(keyCode: UInt32, modifiers: UInt32, action: @escaping () -> Void) {
        HotKey.handler = action
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in
            HotKey.handler?()
            return noErr
        }, 1, &spec, nil, nil)
        let id = EventHotKeyID(signature: OSType(0x4C53_5054), id: 1)   // 'LSPT'
        let st = RegisterEventHotKey(keyCode, modifiers, id, GetApplicationEventTarget(), 0, &ref)
        if st != noErr { NSLog("LightSpot: RegisterEventHotKey failed (\(st)) — is Spotlight still using Cmd+Space?"); return nil }
    }
}
