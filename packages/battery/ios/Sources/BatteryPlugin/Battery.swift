import Foundation
import UIKit

@objc public class Battery: NSObject {
    static let batteryChangeEvent = "batteryChange"

    private let notify: ([String: Any]) -> Void

    init(notify: @escaping ([String: Any]) -> Void = { _ in }) {
        self.notify = notify
        super.init()
    }

    @objc public func getInfos() -> [String: Any] {
        let device = UIDevice.current
        device.isBatteryMonitoringEnabled = true

        return [
            "totalCapacity": 0,
            "technology": "Unknown",
            "hasBattery": device.batteryLevel >= 0
        ]
    }

    @objc public func start() {
        let device = UIDevice.current
        device.isBatteryMonitoringEnabled = true

        let center = NotificationCenter.default
        center.removeObserver(self, name: UIDevice.batteryLevelDidChangeNotification, object: nil)
        center.removeObserver(self, name: UIDevice.batteryStateDidChangeNotification, object: nil)
        center.addObserver(
            self,
            selector: #selector(batteryDidChange),
            name: UIDevice.batteryLevelDidChangeNotification,
            object: nil
        )
        center.addObserver(
            self,
            selector: #selector(batteryDidChange),
            name: UIDevice.batteryStateDidChangeNotification,
            object: nil
        )

        emitBatteryChange()
    }

    @objc public func stop() {
        let center = NotificationCenter.default
        center.removeObserver(self, name: UIDevice.batteryLevelDidChangeNotification, object: nil)
        center.removeObserver(self, name: UIDevice.batteryStateDidChangeNotification, object: nil)
        UIDevice.current.isBatteryMonitoringEnabled = false
    }

    @objc private func batteryDidChange() {
        emitBatteryChange()
    }

    private func emitBatteryChange() {
        let device = UIDevice.current
        notify(Battery.batteryData(level: device.batteryLevel, state: device.batteryState))
    }

    static func batteryData(level batteryLevel: Float, state: UIDevice.BatteryState) -> [String: Any] {
        return [
            "level": Self.level(from: batteryLevel),
            "isCharging": isCharging(from: state),
            "chargingTime": 0,
            "dischargingTime": 0,
            "status": status(from: state),
            "chargeMode": chargeMode(from: state)
        ]
    }

    static func level(from batteryLevel: Float) -> Int {
        return min(100, max(0, Int((batteryLevel * 100).rounded())))
    }

    static func isCharging(from state: UIDevice.BatteryState) -> Bool {
        return state == .charging || state == .full
    }

    static func status(from state: UIDevice.BatteryState) -> String {
        switch state {
        case .charging:
            return "CHARGING"
        case .full:
            return "FULL"
        case .unplugged:
            return "DISCHARGING"
        default:
            return "UNKNOWN"
        }
    }

    static func chargeMode(from state: UIDevice.BatteryState) -> String {
        return state == .unplugged ? "NONE" : "UNKNOWN"
    }
}
