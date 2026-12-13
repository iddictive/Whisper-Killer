import Cocoa

final class AutoTyper {

    private struct PasteboardSnapshot {
        let items: [[NSPasteboard.PasteboardType: Data]]
    }

    /// Inserts text into the active application using the selected method without blocking the main actor.
    static func insert(text: String, method: InsertionMethod) {
        switch method {
        case .paste:
            simulatePaste(text: text)
        case .type:
            typeDirectly(text)
        }
    }

    /// Simulates Cmd+V to paste text and restores the user's previous clipboard contents afterward.
    static func simulatePaste(text: String? = nil, restoreClipboard: Bool = true) {
        let pasteboard = NSPasteboard.general
        let snapshot = (text != nil && restoreClipboard) ? capturePasteboard(pasteboard) : nil
        var expectedChangeCount: Int?

        if let text = text {
            pasteboard.clearContents()
            pasteboard.setString(text, forType: .string)
            expectedChangeCount = pasteboard.changeCount
        }

        DispatchQueue.global(qos: .userInteractive).asyncAfter(deadline: .now() + .milliseconds(45)) {
            // Use .privateState so physically held hotkey modifiers (e.g. Option) never leak into Cmd+V.
            let source = CGEventSource(stateID: .privateState)
            let keyDown = CGEvent(keyboardEventSource: source, virtualKey: 0x09, keyDown: true) // 'v'
            keyDown?.flags = .maskCommand
            let keyUp = CGEvent(keyboardEventSource: source, virtualKey: 0x09, keyDown: false)
            keyUp?.flags = .maskCommand

            keyDown?.post(tap: .cgAnnotatedSessionEventTap)
            keyUp?.post(tap: .cgAnnotatedSessionEventTap)

            if let snapshot, let expectedChangeCount {
                DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(240)) {
                    guard pasteboard.changeCount == expectedChangeCount else { return }
                    restorePasteboard(snapshot, to: pasteboard)
                }
            }
        }
    }

    /// Directly types text into the focused application without touching the clipboard.
    static func typeDirectly(_ text: String) {
        guard !text.isEmpty else { return }
        DispatchQueue.global(qos: .userInteractive).asyncAfter(deadline: .now() + .milliseconds(45)) {
            postUnicodeText(text)
        }
    }

    private static func postUnicodeText(_ text: String) {
        // Use .privateState and explicit empty flags so physically held modifiers (like Option during Hold-to-Stream)
        // never turn typed characters into Option+key shortcuts or special symbols.
        let source = CGEventSource(stateID: .privateState)
        // Many macOS apps treat \r as "newline without submitting" in text fields.
        let correctedText = text.replacingOccurrences(of: "\n", with: "\r")

        // Iterate by Swift Character (grapheme cluster) so UTF-16 surrogate pairs (emoji, CJK ext) stay intact.
        for character in correctedText {
            let utf16Chars = Array(String(character).utf16)
            guard !utf16Chars.isEmpty else { continue }

            let keyDown = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: true)
            let keyUp = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: false)

            keyDown?.flags = []
            keyUp?.flags = []
            keyDown?.keyboardSetUnicodeString(stringLength: utf16Chars.count, unicodeString: utf16Chars)
            keyUp?.keyboardSetUnicodeString(stringLength: utf16Chars.count, unicodeString: utf16Chars)

            keyDown?.post(tap: .cgAnnotatedSessionEventTap)
            keyUp?.post(tap: .cgAnnotatedSessionEventTap)
            usleep(600) // 0.6ms pacing prevents Electron/Chromium event queue drops
        }
    }

    /// Simulates pressing the Return (Enter) key.
    static func simulateReturn() {
        DispatchQueue.global(qos: .userInteractive).asyncAfter(deadline: .now() + .milliseconds(110)) {
            let source = CGEventSource(stateID: .privateState)
            let keyCode: CGKeyCode = 36 // Return key

            let keyDown = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: true)
            let keyUp = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: false)
            keyDown?.flags = []
            keyUp?.flags = []

            keyDown?.post(tap: .cgAnnotatedSessionEventTap)
            keyUp?.post(tap: .cgAnnotatedSessionEventTap)
        }
    }

    private static func capturePasteboard(_ pasteboard: NSPasteboard) -> PasteboardSnapshot? {
        guard let items = pasteboard.pasteboardItems, !items.isEmpty else { return nil }
        var captured: [[NSPasteboard.PasteboardType: Data]] = []
        for item in items {
            var dict: [NSPasteboard.PasteboardType: Data] = [:]
            for type in item.types {
                if let data = item.data(forType: type) {
                    dict[type] = data
                }
            }
            if !dict.isEmpty {
                captured.append(dict)
            }
        }
        return captured.isEmpty ? nil : PasteboardSnapshot(items: captured)
    }

    private static func restorePasteboard(_ snapshot: PasteboardSnapshot, to pasteboard: NSPasteboard) {
        pasteboard.clearContents()
        let restoredItems: [NSPasteboardItem] = snapshot.items.map { dict in
            let item = NSPasteboardItem()
            for (type, data) in dict {
                item.setData(data, forType: type)
            }
            return item
        }
        pasteboard.writeObjects(restoredItems)
    }
}
