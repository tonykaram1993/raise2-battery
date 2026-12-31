import Foundation
import Testing

@testable import raise2_battery

/// Runs the real serial code against a keyboard made of a pseudo-terminal.
struct USBKeyboardTests {
    @Test func readsBothHalves() throws {
        let report = try report(answers: [
            "wireless.battery.left.level": "82 ", "wireless.battery.left.status": "0 ",
            "wireless.battery.right.level": "46 ", "wireless.battery.right.status": "1 ",
        ])
        #expect(report?.left == .battery(Half(percent: 82, state: .discharging)))
        #expect(report?.right == .battery(Half(percent: 46, state: .charging)))
    }

    @Test func givesUpWhenTheKeyboardStopsAnswering() throws {
        #expect(try report(answers: ["wireless.battery.left.level": "82 "]) == nil)
    }

    @Test func givesUpWithoutAPort() {
        #expect(USBKeyboard.read(from: "/dev/cu.no-such-keyboard") == nil)
    }

    @Test func ignoresAKeyboardWithoutHalves() {
        let half = HalfReport.battery(Half(percent: 82, state: .charging))
        #expect(!USBKeyboard.Report(left: .disconnected, right: .disconnected).hasBattery)
        #expect(!USBKeyboard.Report(left: .unknown, right: .unknown).hasBattery)
        #expect(USBKeyboard.Report(left: half, right: .disconnected).hasBattery)
    }

    @Test func waitsForTheClosingDot() {
        #expect(USBKeyboard.text(of: Array("82 \r\n".utf8)) == nil)
        #expect(USBKeyboard.text(of: Array("82 \r\n.".utf8)) == nil)
        #expect(USBKeyboard.text(of: Array("82 \r\n.\r\n".utf8)) == "82")
        #expect(USBKeyboard.text(of: Array("\r\n.\r\n".utf8)) == "")
        #expect(USBKeyboard.text(of: Array(".\r\n".utf8)) == "")
    }

    private func report(answers: [String: String]) throws -> USBKeyboard.Report? {
        var keyboard: Int32 = 0
        var computer: Int32 = 0
        var path = [CChar](repeating: 0, count: 128)
        try #require(openpty(&keyboard, &computer, &path, nil, nil) == 0)
        let descriptor = keyboard
        let done = DispatchSemaphore(value: 0)
        Thread.detachNewThread {
            answer(on: descriptor, with: answers)
            done.signal()
        }
        let report = USBKeyboard.read(from: String(cString: path))
        close(computer)
        done.wait()
        close(keyboard)
        return report
    }
}

/// Sends each answer in two pieces, as a real port may. Returns when the computer side closes.
private func answer(on descriptor: Int32, with answers: [String: String]) {
    var received = ""
    var byte: UInt8 = 0
    while read(descriptor, &byte, 1) == 1 {
        guard byte == UInt8(ascii: "\n") else {
            received.append(Character(UnicodeScalar(byte)))
            continue
        }
        if let text = answers[received] {
            for piece in [text + "\r", "\n.\r\n"] {
                _ = piece.withCString { write(descriptor, $0, strlen($0)) }
                usleep(2_000)
            }
        }
        received = ""
    }
}
