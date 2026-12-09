//
//  ShortcutRecorder.swift
//  BeverageDirector
//

import Carbon.HIToolbox
import SwiftUI

/// A button that records the next key combination as the toggle shortcut. Esc cancels, Delete removes it.
struct ShortcutRecorder: View {
    @Environment(ToggleShortcut.self) private var shortcut

    @State private var isRecording = false
    /// The `NSEvent` local monitor while recording. SwiftUI's `onKeyPress` doesn't report the virtual key code
    /// a system-wide hot key needs.
    @State private var monitor: Any?

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Button(title, action: toggleRecording)
            if shortcut.hotKey != nil, !isRecording {
                Button("Remove Shortcut", systemImage: "xmark.circle.fill", action: removeShortcut)
                    .labelStyle(.iconOnly)
                    .buttonStyle(.borderless)
                    .foregroundStyle(.secondary)
            }
        }
        .onChange(of: isRecording, recordingChanged)
        .onDisappear(perform: stopRecording)
    }

    private var title: String {
        if isRecording {
            String(localized: "Type Shortcut…")
        } else {
            shortcut.hotKey?.displayName ?? String(localized: "Record Shortcut")
        }
    }

    private func toggleRecording() {
        isRecording.toggle()
    }

    private func removeShortcut() {
        shortcut.hotKey = nil
    }

    private func stopRecording() {
        isRecording = false
    }

    private func recordingChanged() {
        shortcut.isSuspended = isRecording
        if isRecording, monitor == nil {
            monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
                let (keyCode, modifierFlags, characters) = (event.keyCode, event.modifierFlags, event.charactersIgnoringModifiers)
                // Local monitors run on the main thread. Every key press is swallowed while recording.
                MainActor.assumeIsolated {
                    handleKey(keyCode: keyCode, modifierFlags: modifierFlags, characters: characters)
                }
                return nil
            }
        } else if !isRecording, let monitor {
            NSEvent.removeMonitor(monitor)
            self.monitor = nil
        }
    }

    private func handleKey(keyCode: UInt16, modifierFlags: NSEvent.ModifierFlags, characters: String?) {
        let modifiers = modifierFlags.intersection([.control, .option, .shift, .command])
        switch Int(keyCode) {
        case kVK_Escape where modifiers.isEmpty:
            isRecording = false
        case kVK_Delete where modifiers.isEmpty, kVK_ForwardDelete where modifiers.isEmpty:
            shortcut.hotKey = nil
            isRecording = false
        default:
            if let hotKey = HotKey(keyCode: keyCode, modifierFlags: modifierFlags, characters: characters) {
                shortcut.hotKey = hotKey
                isRecording = false
            } else {
                // Needs ⌃, ⌥ or ⌘, or it would swallow ordinary typing in every app.
                NSSound.beep()
            }
        }
    }
}

#Preview {
    ShortcutRecorder()
        .scenePadding()
        .previewEnvironment()
}
