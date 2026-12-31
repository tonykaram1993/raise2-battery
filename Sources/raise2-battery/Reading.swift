/// The battery of one half of the keyboard.
struct Half: Equatable, Sendable {
    enum State: Sendable { case discharging, charging, full, error }

    let percent: Int
    let state: State

    var isLow: Bool { state == .discharging && percent <= Reading.lowPercent }
}

/// What the keyboard last said about its batteries.
enum Reading: Equatable, Sendable {
    static let lowPercent = 15

    /// Over Bluetooth, macOS only knows the level of the emptier half.
    case lowest(Int)
    /// Over USB, each half reports for itself. One that is off or disconnected is nil, never both.
    case halves(left: Half?, right: Half?)

    var isLow: Bool {
        switch self {
        case .lowest(let percent): percent <= Self.lowPercent
        case .halves(let left, let right): left?.isLow ?? false || right?.isLow ?? false
        }
    }
}

/// The keyboard's answer about one half, before it is trusted.
enum HalfReport: Equatable, Sendable {
    case battery(Half)
    case disconnected
    /// Empty or impossible values, which the keyboard sends while a half sleeps or wakes.
    case unknown

    init(level: String, status: String) {
        let state: Half.State
        switch status {
        case "0": state = .discharging
        case "1": state = .charging
        case "2": state = .full
        case "3": state = .error
        case "4": self = .disconnected; return
        default: self = .unknown; return
        }
        // A half that runs on its battery cannot be at 0%.
        guard let percent = Int(level), (0...100).contains(percent), percent > 0 || state == .charging else {
            self = .unknown
            return
        }
        self = .battery(Half(percent: percent, state: state))
    }

    /// The keyboard says 100% for a few seconds when a half disconnects, before it says so.
    func isDoubtful(after previous: Half?) -> Bool {
        guard case .battery(let half) = self else { return false }
        return half.percent == 100 && previous?.percent != 100
    }

    /// The half to show, keeping what was known if this report says nothing.
    func half(after previous: Half?) -> Half? {
        switch self {
        case .battery(let half): half
        case .disconnected: nil
        case .unknown: previous
        }
    }
}
