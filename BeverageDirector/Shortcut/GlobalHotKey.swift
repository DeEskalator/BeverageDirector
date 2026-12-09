//
//  GlobalHotKey.swift
//  BeverageDirector
//

import Carbon.HIToolbox
import os

/// Registers one system-wide hot key with Carbon's `RegisterEventHotKey`, which still is the way to receive a key
/// combination while another app is active. It needs no permission, unlike monitoring all key events.
/// Lives as long as the app, so it never unregisters its event handler.
final class GlobalHotKey {
    private let action: () -> Void
    private var hotKeyRef: EventHotKeyRef?
    private var handlerRef: EventHandlerRef?

    /// 'BDHK', so our hot key events can be told apart from anyone else's.
    nonisolated private static let signature: OSType = 0x4244_484B

    init(action: @escaping () -> Void) {
        self.action = action
        installHandler()
    }

    /// Replaces the current hot key; `nil` removes it.
    func register(_ hotKey: HotKey?) {
        if let hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
            self.hotKeyRef = nil
        }
        guard let hotKey else {
            Logger.shortcut.notice("Hot key removed")
            return
        }
        let id = EventHotKeyID(signature: Self.signature, id: 1)
        let status = RegisterEventHotKey(hotKey.keyCode, hotKey.carbonModifiers, id, GetEventDispatcherTarget(), 0, &hotKeyRef)
        Logger.shortcut.notice("Registered \(hotKey.displayName, privacy: .public): \(status)")
    }

    private func installHandler() {
        var pressed = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let status = InstallEventHandler(GetEventDispatcherTarget(), { _, event, userData in
            guard let event, let userData else { return OSStatus(eventNotHandledErr) }
            var id = EventHotKeyID()
            GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil, MemoryLayout<EventHotKeyID>.size, nil, &id)
            guard id.signature == GlobalHotKey.signature else { return OSStatus(eventNotHandledErr) }
            let hotKey = Unmanaged<GlobalHotKey>.fromOpaque(userData).takeUnretainedValue()
            // Carbon delivers hot key events on the main thread's event loop.
            MainActor.assumeIsolated {
                Logger.shortcut.notice("Hot key pressed")
                hotKey.action()
            }
            return noErr
        }, 1, &pressed, Unmanaged.passUnretained(self).toOpaque(), &handlerRef)
        Logger.shortcut.notice("Installed hot key handler: \(status)")
    }
}
