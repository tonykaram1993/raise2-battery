import AppKit
import ServiceManagement

/// The menu bar item and its menu.
@MainActor
final class StatusItem: NSObject, NSMenuDelegate {
    private let monitor: BatteryMonitor
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let menu = NSMenu()

    init(monitor: BatteryMonitor) {
        self.monitor = monitor
        super.init()
        menu.delegate = self
        item.menu = menu
        monitor.onChange = { [weak self] in self?.update() }
        update()
    }

    private func update() {
        guard let button = item.button else { return }
        Self.draw(monitor.reading, in: button)
        button.setAccessibilityLabel("Keyboard battery: \(Self.describe(monitor.reading).joined(separator: ". "))")
        rebuildMenu()
    }

    static func draw(_ reading: Reading?, in button: NSStatusBarButton) {
        switch reading {
        case .halves(let left, let right):
            button.image = ItemImage.halves(left: left, right: right)
            button.imagePosition = .imageOnly
        case .lowest(let percent):
            drawKeyboard(with: "\(percent)%", isLow: percent <= Reading.lowPercent, in: button)
        case nil:
            drawKeyboard(with: "–", isLow: false, in: button)
        }
    }

    private static func drawKeyboard(with text: String, isLow: Bool, in button: NSStatusBarButton) {
        var attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
        ]
        if isLow { attributes[.foregroundColor] = NSColor.systemRed }
        button.image = ItemImage.keyboard(isLow: isLow)
        button.attributedTitle = NSAttributedString(string: " " + text, attributes: attributes)
        button.imagePosition = .imageLeading
    }

    static func describe(_ reading: Reading?) -> [String] {
        switch reading {
        case .halves(let left, let right): ["Left: \(describe(left))", "Right: \(describe(right))"]
        case .lowest(let percent): ["Lowest half: \(percent)%"]
        case nil: ["Waiting for the keyboard"]
        }
    }

    private static func describe(_ half: Half?) -> String {
        guard let half else { return "not connected" }
        switch half.state {
        case .discharging: return "\(half.percent)%"
        case .charging: return "\(half.percent)%, charging"
        case .full: return "\(half.percent)%, fully charged"
        case .error: return "\(half.percent)%, charging problem"
        }
    }

    // MARK: Menu

    func menuNeedsUpdate(_ menu: NSMenu) { rebuildMenu() }

    func menuWillOpen(_ menu: NSMenu) { monitor.refresh() }

    private func rebuildMenu() {
        menu.removeAllItems()
        menu.addItem(.sectionHeader(title: "Raise 2"))
        Self.describe(monitor.reading).forEach { menu.addItem(label($0)) }
        if let updated = monitor.updated {
            menu.addItem(label("Updated at \(updated.formatted(date: .omitted, time: .shortened))"))
        }
        if monitor.isPaused { menu.addItem(label("Paused while Bazecor is open")) }
        menu.addItem(.separator())
        let login = NSMenuItem(title: "Start at Login", action: #selector(toggleLogin), keyEquivalent: "")
        login.target = self
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(login)
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(NSApplication.terminate), keyEquivalent: "q"))
    }

    private func label(_ title: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.isEnabled = false
        return item
    }

    @objc private func toggleLogin() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled { try service.unregister() } else { try service.register() }
        } catch {
            NSApp.activate()
            NSAlert(error: error).runModal()
        }
        if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
    }
}
