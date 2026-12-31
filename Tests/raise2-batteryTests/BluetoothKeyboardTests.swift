import Testing

@testable import raise2_battery

struct BluetoothKeyboardTests {
    @Test func findsOnlyTheRaise2AmongBluetoothAccessories() {
        let keyboard: [String: Any] = ["Vendor ID": 0x35EF, "Product ID": 0x21, "Current Capacity": 79]
        #expect(BluetoothKeyboard.percent(from: keyboard) == 79)
        #expect(BluetoothKeyboard.percent(from: keyboard.merging(["Product ID": 0x12]) { $1 }) == nil)
        #expect(BluetoothKeyboard.percent(from: keyboard.merging(["Current Capacity": 0]) { $1 }) == nil)
        #expect(BluetoothKeyboard.percent(from: ["Name": "AirPods", "Current Capacity": 80]) == nil)
    }
}
