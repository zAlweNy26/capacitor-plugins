import Foundation

@objc public class Connection: NSObject {
    @objc public func getInfos() -> [String: Any] {
        return ["sims": []]
    }

    @objc public func getPermissions() -> [String: Any] {
        return [
            "connection": "granted"
        ]
    }

    @objc public func start() {}

    @objc public func stop() {}
}
