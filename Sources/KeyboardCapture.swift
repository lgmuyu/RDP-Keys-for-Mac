import Cocoa
import Carbon.HIToolbox

// All calls, including the Quartz callback and workspace notification, run on the main loop.
final class KeyboardCapture {
    private var state = ModifierState(mappingMode)
    private var recipient: pid_t?
    private var tap: CFMachPort?
    private var source: CFRunLoopSource?
    private var focusObserver: NSObjectProtocol?
    private var menuOpen = false
    var running: Bool { tap.map { CGEvent.tapIsEnabled(tap: $0) } ?? false }

    func setMenuOpen(_ open: Bool) {
        menuOpen = open
        if open { releaseRecipient() }
    }

    private func releaseRecipient() {
        guard let pid = recipient else { return }
        recipient = nil
        for event in state.releaseEvents() { post(event, to: pid) }
    }

    func start() -> Bool {
        if running { return true }
        stop()
        let mask: CGEventMask = (1 << CGEventType.keyDown.rawValue)
            | (1 << CGEventType.keyUp.rawValue) | (1 << CGEventType.flagsChanged.rawValue)
        guard let port = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap,
            options: .defaultTap, eventsOfInterest: mask, callback: { _, type, event, context in
                guard let context else { return Unmanaged.passUnretained(event) }
                let capture = Unmanaged<KeyboardCapture>.fromOpaque(context).takeUnretainedValue()
                return capture.handle(type, event)
            }, userInfo: Unmanaged.passUnretained(self).toOpaque()) else { return false }
        guard let runSource = CFMachPortCreateRunLoopSource(nil, port, 0) else {
            CFMachPortInvalidate(port)
            return false
        }
        tap = port
        source = runSource
        CFRunLoopAddSource(CFRunLoopGetMain(), runSource, .commonModes)
        CGEvent.tapEnable(tap: port, enable: true)
        guard running else { stop(); return false }
        focusObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didDeactivateApplicationNotification, object: nil,
            queue: .main) { [weak self] note in
                guard let self,
                      let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                      app.processIdentifier == self.recipient else { return }
                self.releaseRecipient()
            }
        return true
    }

    func stop() {
        if let port = tap { CGEvent.tapEnable(tap: port, enable: false) }
        releaseRecipient()
        if let focusObserver { NSWorkspace.shared.notificationCenter.removeObserver(focusObserver) }
        focusObserver = nil
        if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes) }
        if let tap { CFMachPortInvalidate(tap) }
        source = nil
        tap = nil
    }

    private func handle(_ type: CGEventType, _ event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            releaseRecipient()
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            return Unmanaged.passUnretained(event)
        }
        if menuOpen || event.getIntegerValueField(.eventSourceUserData) == magicTag {
            return Unmanaged.passUnretained(event)
        }
        guard let app = NSWorkspace.shared.frontmostApplication,
              app.bundleIdentifier == targetBundleID else {
            releaseRecipient()
            return Unmanaged.passUnretained(event)
        }
        let pid = app.processIdentifier
        if recipient != pid {
            releaseRecipient()
            recipient = pid
        }
        if type == .keyDown, event.getIntegerValueField(.keyboardEventKeycode) == Int64(kVK_ANSI_W),
           event.flags.contains([.maskControl, .maskAlternate]) {
            releaseRecipient()
            DispatchQueue.main.async {
                NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first?.activate()
            }
            return nil
        }
        if state.prepare(event) { post(event, to: pid) }
        return nil
    }
}
