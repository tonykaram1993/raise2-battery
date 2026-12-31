import Foundation
import IOKit.serial

enum Raise2 {
    static let vendorID = 0x35EF
    static let productID = 0x0021
}

/// Asks a keyboard on its USB cable for the battery of each half.
///
/// It speaks Focus, Dygma's own protocol: a line of text over a serial port, answered by lines that end with a dot.
enum USBKeyboard {
    struct Report: Sendable {
        let left: HalfReport
        let right: HalfReport

        /// For a while after the cable is plugged in, the keyboard says that both halves are disconnected.
        var hasBattery: Bool {
            if case .battery = left { return true }
            if case .battery = right { return true }
            return false
        }
    }

    private static let timeout = Duration.seconds(2)

    /// The path of the keyboard's serial port, or nil if it is not connected over USB.
    static func port() -> String? {
        var iterator: io_iterator_t = 0
        let matching = IOServiceMatching(kIOSerialBSDServiceValue)
        guard IOServiceGetMatchingServices(kIOMainPortDefault, matching, &iterator) == KERN_SUCCESS else { return nil }
        defer { IOObjectRelease(iterator) }
        while case let service = IOIteratorNext(iterator), service != 0 {
            defer { IOObjectRelease(service) }
            if property("idVendor", of: service) as? Int == Raise2.vendorID,
               property("idProduct", of: service) as? Int == Raise2.productID {
                return property(kIOCalloutDeviceKey, of: service) as? String
            }
        }
        return nil
    }

    /// Looks on the serial port itself, then on the USB device it belongs to.
    private static func property(_ name: String, of service: io_service_t) -> Any? {
        IORegistryEntrySearchCFProperty(
            service, kIOServicePlane, name as CFString, kCFAllocatorDefault,
            IOOptionBits(kIORegistryIterateRecursively | kIORegistryIterateParents))
    }

    /// Blocks until the keyboard answers. Returns nil if it does not, or if another app uses the port.
    static func read(from path: String) -> Report? {
        let port = open(path, O_RDWR | O_NOCTTY | O_NONBLOCK)
        guard port >= 0 else { return nil }
        defer { close(port) }
        guard configure(port),
              let leftLevel = ask("wireless.battery.left.level", on: port),
              let leftStatus = ask("wireless.battery.left.status", on: port),
              let rightLevel = ask("wireless.battery.right.level", on: port),
              let rightStatus = ask("wireless.battery.right.status", on: port) else { return nil }
        return Report(
            left: HalfReport(level: leftLevel, status: leftStatus),
            right: HalfReport(level: rightLevel, status: rightStatus))
    }

    private static func configure(_ port: Int32) -> Bool {
        var settings = termios()
        guard tcgetattr(port, &settings) == 0 else { return false }
        cfmakeraw(&settings)
        cfsetspeed(&settings, speed_t(B115200))
        settings.c_cflag |= tcflag_t(CLOCAL | CREAD)
        return tcsetattr(port, TCSANOW, &settings) == 0 && tcflush(port, TCIOFLUSH) == 0
    }

    private static func ask(_ command: String, on port: Int32) -> String? {
        let request = Array((command + "\n").utf8)
        guard write(port, request, request.count) == request.count else { return nil }

        var answer: [UInt8] = []
        var buffer = [UInt8](repeating: 0, count: 256)
        let deadline = ContinuousClock.now + timeout
        while ContinuousClock.now < deadline {
            var descriptor = pollfd(fd: port, events: Int16(POLLIN), revents: 0)
            guard poll(&descriptor, 1, 100) >= 0 else { return nil }
            guard descriptor.revents != 0 else { continue }
            let count = Darwin.read(port, &buffer, buffer.count)
            guard count > 0 else { return nil }
            answer += buffer[..<count]
            if let text = text(of: answer) { return text }
        }
        return nil
    }

    /// The text of a complete answer, or nil while its closing dot is still missing.
    static func text(of answer: [UInt8]) -> String? {
        let lines = String(decoding: answer, as: UTF8.self).split(separator: "\r\n", omittingEmptySubsequences: false)
        guard lines.count >= 2, lines[lines.count - 2] == ".", lines.last == "" else { return nil }
        return lines.dropLast(2).joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
