import Foundation
import Capacitor

@objc public class Sensors: NSObject {
    @objc public func initSensor(_ call: CAPPluginCall) -> [String: Any] {
        return [
            "type": call.getString("type") ?? "",
            "delay": call.getString("delay") ?? "NORMAL"
        ]
    }

    @objc public func getAvailableSensors() -> [String: Any] {
        return ["sensors": []]
    }

    @objc public func getPermissions() -> [String: Any] {
        return ["sensors": "granted"]
    }

    @objc public func start() {}

    @objc public func stop() {}
}
