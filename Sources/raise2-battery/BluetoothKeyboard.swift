import Foundation
import IOKit.ps

/// Reads the level macOS already has for a keyboard connected over Bluetooth.
enum BluetoothKeyboard {
    private typealias CopySources = @convention(c) (Int32) -> Unmanaged<CFTypeRef>?
    /// Bluetooth accessories, as opposed to the Mac's own battery.
    private static let accessories: Int32 = 4

    /// The public IOKit calls leave accessories out. This one is not documented, so it may be missing one day.
    private static let copySources: CopySources? = {
        guard let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "IOPSCopyPowerSourcesByType") else { return nil }
        return unsafeBitCast(symbol, to: CopySources.self)
    }()

    /// The level of the emptier half, or nil if the keyboard is not connected over Bluetooth.
    static func percent() -> Int? {
        guard let info = copySources?(accessories)?.takeRetainedValue(),
              let sources = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] else { return nil }
        return sources.lazy
            .compactMap { IOPSGetPowerSourceDescription(info, $0)?.takeUnretainedValue() as? [String: Any] }
            .compactMap(percent(from:))
            .first
    }

    static func percent(from source: [String: Any]) -> Int? {
        guard source["Vendor ID"] as? Int == Raise2.vendorID,
              source["Product ID"] as? Int == Raise2.productID,
              let percent = source[kIOPSCurrentCapacityKey] as? Int, (1...100).contains(percent) else { return nil }
        return percent
    }
}
