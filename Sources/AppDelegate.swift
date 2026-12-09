import Cocoa
import ApplicationServices

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let capture = KeyboardCapture()
    private let preference = "mappingEnabled"
    private let defaults: UserDefaults
    private var statusItem: NSStatusItem?
    private var permissionTimer: Timer?
    private var enabled: Bool { defaults.bool(forKey: preference) }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        super.init()
        defaults.register(defaults: [preference: true])
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem = item
        if let button = item.button {
            button.target = self
            button.action = #selector(openMenu(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
        refresh()
    }

    func applicationWillTerminate(_ notification: Notification) {
        permissionTimer?.invalidate()
        capture.stop()
        if let statusItem { NSStatusBar.system.removeStatusItem(statusItem) }
    }

    private func refresh() {
        let trusted = AXIsProcessTrusted()
        if enabled && trusted { _ = capture.start() }
        else { capture.stop() }

        let waiting = enabled && !trusted
        if waiting && permissionTimer == nil {
            let timer = Timer(timeInterval: 2, repeats: true) { [weak self] _ in
                if AXIsProcessTrusted() { self?.refresh() }
            }
            timer.tolerance = 0.5
            RunLoop.main.add(timer, forMode: .common)
            permissionTimer = timer
        } else if !waiting {
            permissionTimer?.invalidate()
            permissionTimer = nil
        }

        let symbol: String
        let label: String
        if !enabled {
            symbol = "pause.circle"
            label = "键盘映射已暂停"
        } else if capture.running {
            symbol = "keyboard"
            label = "键盘映射已启用"
        } else {
            symbol = "exclamationmark.circle"
            label = waiting ? "需要辅助功能权限" : "键盘监听未启动"
        }
        guard let button = statusItem?.button else { return }
        button.image = NSImage(systemSymbolName: symbol, accessibilityDescription: label)
        button.image?.isTemplate = true
        button.toolTip = "RDP Keys · " + label
        button.setAccessibilityLabel("RDP Keys · " + label)
    }

    @objc private func openMenu(_ sender: NSStatusBarButton) {
        refresh()
        capture.setMenuOpen(true)
        sender.highlight(true)
        defer {
            sender.highlight(false)
            capture.setMenuOpen(false)
        }
        let menu = makeMenu()
        menu.popUp(positioning: nil, at: NSPoint(x: sender.bounds.minX, y: sender.bounds.minY),
                   in: sender)
    }

    func makeMenu() -> NSMenu {
        let menu = NSMenu()
        menu.autoenablesItems = false
        let toggle = NSMenuItem(title: "启用键盘映射", action: #selector(toggleMapping), keyEquivalent: "")
        toggle.target = self
        toggle.state = !enabled ? .off : (capture.running ? .on : .mixed)
        menu.addItem(toggle)
        if enabled && !capture.running {
            if AXIsProcessTrusted() {
                let retry = menu.addItem(withTitle: "监听未启动，重试", action: #selector(retry), keyEquivalent: "")
                retry.target = self
            } else {
                let grant = menu.addItem(withTitle: "授权辅助功能…", action: #selector(openPermissions), keyEquivalent: "")
                grant.target = self
            }
        }
        menu.addItem(.separator())
        let quit = menu.addItem(withTitle: "退出 RDP Keys", action: #selector(quitApp), keyEquivalent: "")
        quit.target = self
        return menu
    }

    @objc private func toggleMapping() {
        defaults.set(!enabled, forKey: preference)
        refresh()
    }

    @objc private func retry() { refresh() }

    @objc private func openPermissions() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
        if let settings = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(settings)
        }
    }

    @objc private func quitApp() { NSApp.terminate(nil) }
}
