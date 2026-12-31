import AppKit
import IOKit.serial

/// Finds the keyboard and keeps its battery reading current.
@MainActor
final class BatteryMonitor {
    private nonisolated static let bazecor = "com.dygmalab.bazecor"
    private static let pollInterval = Duration.seconds(300)
    /// Used until the keyboard answers.
    private static let retryInterval = Duration.seconds(30)
    /// Used while the halves may still be connecting. Bazecor asks this often too.
    private static let connectingInterval = Duration.seconds(5)
    /// How long the halves may need after the cable is plugged in or the Mac wakes.
    private static let connectingPeriod = Duration.seconds(60)
    /// Longer than the 3 seconds the keyboard takes to notice that a half disconnected.
    private static let doubtInterval = Duration.seconds(4)

    /// The last known reading. It stays while the keyboard sleeps, and clears when its USB cable is unplugged.
    private(set) var reading: Reading?
    private(set) var updated: Date?
    /// Only one app can use the USB connection, so readings wait while Bazecor is open.
    private(set) var isPaused = false
    var onChange: (() -> Void)?

    private let notifications = IONotificationPortCreate(kIOMainPortDefault)
    private var port: String?
    private var connectingUntil = ContinuousClock.now
    private var isRefreshing = false
    private var needsRefresh = false
    private var nextPoll: Task<Void, Never>?

    func start() {
        watchUSB()
        let center = NSWorkspace.shared.notificationCenter
        center.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { self.reconnected() }
        }
        for name in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification] {
            center.addObserver(forName: name, object: nil, queue: .main) { notification in
                let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
                guard app?.bundleIdentifier == Self.bazecor else { return }
                MainActor.assumeIsolated { self.refresh() }
            }
        }
        port = USBKeyboard.port()
        reconnected()
    }

    private func reconnected() {
        connectingUntil = .now + Self.connectingPeriod
        refresh()
    }

    /// Asks for a new reading now, then schedules the next one.
    func refresh() {
        guard !isRefreshing else {
            needsRefresh = true
            return
        }
        isRefreshing = true
        nextPoll?.cancel()
        Task {
            var interval = Self.retryInterval
            repeat {
                needsRefresh = false
                interval = await poll()
            } while needsRefresh
            isRefreshing = false
            schedulePoll(after: interval)
        }
    }

    private func schedulePoll(after interval: Duration) {
        nextPoll = Task {
            try? await Task.sleep(for: interval)
            if !Task.isCancelled { refresh() }
        }
    }

    /// Returns how long to wait before asking again.
    private func poll() async -> Duration {
        setPaused(port != nil && !NSRunningApplication.runningApplications(withBundleIdentifier: Self.bazecor).isEmpty)
        let isConnecting = port != nil && !isPaused && .now < connectingUntil
        let retry = isConnecting ? Self.connectingInterval : Self.retryInterval
        if let port {
            if !isPaused, let halves = await readHalves(from: port), port == self.port {
                update(.halves(left: halves.left, right: halves.right))
                let isComplete = halves.left != nil && halves.right != nil
                return isConnecting && !isComplete ? Self.connectingInterval : Self.pollInterval
            }
            // Both halves, even from a while ago, say more than the one number from Bluetooth.
            if case .halves = reading { return retry }
        }
        guard let percent = BluetoothKeyboard.percent() else { return retry }
        update(.lowest(percent))
        return port == nil ? Self.pollInterval : retry
    }

    private func readHalves(from port: String) async -> (left: Half?, right: Half?)? {
        var previous: (left: Half?, right: Half?)
        if case .halves(let left, let right) = reading { previous = (left, right) }
        guard var report = await Self.report(from: port) else { return nil }
        if report.left.isDoubtful(after: previous.left) || report.right.isDoubtful(after: previous.right) {
            try? await Task.sleep(for: Self.doubtInterval)
            guard let second = await Self.report(from: port) else { return nil }
            report = second
        }
        guard report.hasBattery else { return nil }
        return (report.left.half(after: previous.left), report.right.half(after: previous.right))
    }

    /// Reads away from the main thread, because it waits for the keyboard.
    private nonisolated static func report(from port: String) async -> USBKeyboard.Report? {
        await Task.detached { USBKeyboard.read(from: port) }.value
    }

    private func update(_ reading: Reading) {
        self.reading = reading
        updated = .now
        onChange?()
    }

    private func setPaused(_ paused: Bool) {
        guard isPaused != paused else { return }
        isPaused = paused
        onChange?()
    }

    // MARK: USB

    /// Reports serial ports that come and go, on the main queue.
    private func watchUSB() {
        IONotificationPortSetDispatchQueue(notifications, .main)
        // The monitor lives as long as the app, so an unretained pointer is safe here.
        let context = Unmanaged.passUnretained(self).toOpaque()
        for event in [kIOFirstMatchNotification, kIOTerminatedNotification] {
            var iterator: io_iterator_t = 0
            IOServiceAddMatchingNotification(
                notifications, event, IOServiceMatching(kIOSerialBSDServiceValue), { context, iterator in
                    BatteryMonitor.drain(iterator)
                    guard let context else { return }
                    let address = UInt(bitPattern: context)
                    MainActor.assumeIsolated {
                        guard let pointer = UnsafeRawPointer(bitPattern: address) else { return }
                        Unmanaged<BatteryMonitor>.fromOpaque(pointer).takeUnretainedValue().portsChanged()
                    }
                }, context, &iterator)
            Self.drain(iterator)
        }
    }

    /// The system sends the next notification only after this one's services are taken.
    private nonisolated static func drain(_ iterator: io_iterator_t) {
        while case let service = IOIteratorNext(iterator), service != 0 { IOObjectRelease(service) }
    }

    private func portsChanged() {
        let current = USBKeyboard.port()
        guard current != port else { return }
        port = current
        if current == nil {
            reading = nil
            updated = nil
            onChange?()
        }
        reconnected()
    }
}
