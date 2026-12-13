import Cocoa
import Carbon

final class HotkeyManager {
    private let stateLock = NSLock()
    private var tapThread: Thread?
    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var runLoop: CFRunLoop?
    private var onKeyDown: (() -> Void)?
    private var onKeyUp: (() -> Void)?
    private var onKeyWhileHeld: ((Int) -> Bool)?
    private var isKeyDown = false
    private var generation: UInt = 0

    /// Current hotkey config — can be updated at runtime
    private var _config = HotkeyConfig()
    var config: HotkeyConfig {
        get {
            stateLock.lock()
            defer { stateLock.unlock() }
            return _config
        }
        set {
            stateLock.lock()
            _config = newValue
            stateLock.unlock()
        }
    }

    var isTrusted: Bool {
        AXIsProcessTrusted()
    }

    /// Explicitly check trust including prompt if needed
    func checkTrust(prompt: Bool) -> Bool {
        let options = [kAXTrustedCheckOptionPrompt.takeRetainedValue(): prompt] as CFDictionary
        return AXIsProcessTrustedWithOptions(options)
    }

    deinit {
        stop()
    }

    func start(
        promptUser: Bool = false,
        onKeyDown: @escaping () -> Void,
        onKeyUp: @escaping () -> Void,
        onKeyWhileHeld: ((Int) -> Bool)? = nil
    ) {
        stop()

        let options = [kAXTrustedCheckOptionPrompt.takeRetainedValue(): promptUser] as CFDictionary
        guard AXIsProcessTrustedWithOptions(options) else {
            if promptUser {
                print("⚠️ Accessibility permission required for global hotkeys")
            }
            return
        }

        stateLock.lock()
        self.onKeyDown = onKeyDown
        self.onKeyUp = onKeyUp
        self.onKeyWhileHeld = onKeyWhileHeld
        let expectedGeneration = self.generation
        stateLock.unlock()

        // Run CGEventTap on a dedicated high-priority thread with its own CFRunLoop
        // so UI/MainActor work can NEVER stall system keyboard input.
        let thread = Thread { [weak self] in
            guard let self else { return }
            self.runEventTapLoop(expectedGeneration: expectedGeneration)
        }
        thread.name = "com.whisperkiller.hotkey-tap"
        thread.qualityOfService = .userInteractive
        stateLock.lock()
        self.tapThread = thread
        stateLock.unlock()
        thread.start()
    }

    private func runEventTapLoop(expectedGeneration: UInt) {
        let eventMask: CGEventMask = (1 << CGEventType.keyDown.rawValue) |
                                    (1 << CGEventType.keyUp.rawValue) |
                                    (1 << CGEventType.flagsChanged.rawValue)

        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: eventMask,
            callback: { proxy, type, event, refcon -> Unmanaged<CGEvent>? in
                guard let refcon = refcon else { return Unmanaged.passUnretained(event) }
                let manager = Unmanaged<HotkeyManager>.fromOpaque(refcon).takeUnretainedValue()
                return manager.handleEvent(proxy: proxy, type: type, event: event)
            },
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else {
            print("❌ Failed to create event tap. Check accessibility permissions.")
            return
        }

        let currentRunLoop = CFRunLoopGetCurrent()
        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)

        stateLock.lock()
        guard self.generation == expectedGeneration else {
            stateLock.unlock()
            CFMachPortInvalidate(tap)
            return
        }
        self.eventTap = tap
        self.runLoopSource = source
        self.runLoop = currentRunLoop
        stateLock.unlock()

        CFRunLoopAddSource(currentRunLoop, source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)

        CFRunLoopRun()

        // Clean up after CFRunLoopStop
        CGEvent.tapEnable(tap: tap, enable: false)
        CFMachPortInvalidate(tap)
        if let source {
            CFRunLoopRemoveSource(currentRunLoop, source, .commonModes)
            CFRunLoopSourceInvalidate(source)
        }
    }

    func stop() {
        stateLock.lock()
        generation &+= 1
        let tap = eventTap
        let rl = runLoop
        eventTap = nil
        runLoopSource = nil
        runLoop = nil
        tapThread = nil
        onKeyDown = nil
        onKeyUp = nil
        onKeyWhileHeld = nil
        isKeyDown = false
        stateLock.unlock()

        if let tap {
            CGEvent.tapEnable(tap: tap, enable: false)
        }
        if let rl {
            CFRunLoopStop(rl)
        }
    }

    private func notify(_ action: @escaping (HotkeyManager) -> Void) {
        stateLock.lock()
        let currentGen = self.generation
        stateLock.unlock()

        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.stateLock.lock()
            let valid = (self.generation == currentGen)
            self.stateLock.unlock()
            guard valid else { return }
            action(self)
        }
    }

    private func handleEvent(proxy: CGEventTapProxy, type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        // Strict fail-open when macOS disables interception so system keyboard input can NEVER hang.
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            stop()
            return Unmanaged.passUnretained(event)
        }

        let pass = Unmanaged.passUnretained(event)
        let consume: Unmanaged<CGEvent>? = nil
        let cfg = self.config

        // ── STATE A: No hotkey held ──────────────────────────────────
        if !isKeyDown {
            guard type == .keyDown else { return pass }
            let kc = Int(event.getIntegerValueField(.keyboardEventKeycode))
            guard kc == cfg.keyCode && checkModifiers(event.flags, config: cfg) else { return pass }

            isKeyDown = true
            notify { $0.onKeyDown?() }
            return consume
        }

        // ── STATE B: Hotkey IS held ──────────────────────────────────
        // Safety watchdog: verify required modifiers are still physically held via HID state.
        let physicalFlags = CGEventSource.flagsState(.hidSystemState)
        if !hotkeyModifiersStillHeld(physicalFlags, config: cfg) {
            isKeyDown = false
            notify { $0.onKeyUp?() }
            return pass
        }

        if type == .flagsChanged {
            if hotkeyModifiersStillHeld(event.flags, config: cfg) { return pass }
            isKeyDown = false
            notify { $0.onKeyUp?() }
            return pass
        }

        if type == .keyUp {
            let kc = Int(event.getIntegerValueField(.keyboardEventKeycode))
            if kc == cfg.keyCode {
                isKeyDown = false
                notify { $0.onKeyUp?() }
                return consume
            }
            return pass
        }

        if type == .keyDown {
            let kc = Int(event.getIntegerValueField(.keyboardEventKeycode))
            if kc == cfg.keyCode {
                return consume
            }
            stateLock.lock()
            let heldHandler = self.onKeyWhileHeld
            stateLock.unlock()
            if let heldHandler, heldHandler(kc) {
                return consume
            }
            return pass
        }

        return pass
    }

    private func checkModifiers(_ flags: CGEventFlags, config: HotkeyConfig) -> Bool {
        let needOption  = config.useOption
        let needCommand = config.useCommand
        let needControl = config.useControl
        let needShift   = config.useShift

        let hasOption  = flags.contains(.maskAlternate)
        let hasCommand = flags.contains(.maskCommand)
        let hasControl = flags.contains(.maskControl)
        let hasShift   = flags.contains(.maskShift)

        return (needOption == hasOption) &&
               (needCommand == hasCommand) &&
               (needControl == hasControl) &&
               (needShift == hasShift)
    }

    private func hotkeyModifiersStillHeld(_ flags: CGEventFlags, config: HotkeyConfig) -> Bool {
        if config.useOption  && !flags.contains(.maskAlternate) { return false }
        if config.useCommand && !flags.contains(.maskCommand)   { return false }
        if config.useControl && !flags.contains(.maskControl)   { return false }
        if config.useShift   && !flags.contains(.maskShift)     { return false }
        return true
    }
}
