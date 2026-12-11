import Foundation

@objc public class Battery: NSObject {
    @objc public func getInfos() -> [String: Any] {
        return [
            "totalCapacity": 0,
            "technology": "",
            "hasBattery": false
        ]
    }

    @objc public func start() {}

    @objc public func stop() {}
}
