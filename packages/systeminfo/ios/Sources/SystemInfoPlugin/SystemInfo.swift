import Foundation

@objc public class SystemInfo: NSObject {
    @objc public func getInfos() -> [String: Any] {
        let processInfo = ProcessInfo.processInfo
        return [
            "osName": "iOS",
            "osVersion": processInfo.operatingSystemVersionString,
            "brandName": "Apple",
            "locales": Locale.preferredLanguages,
            "timezone": TimeZone.current.identifier,
            "totalHDD": 0,
            "totalRAM": processInfo.physicalMemory,
            "totalCores": processInfo.processorCount,
            "manufacturer": "Apple",
            "features": []
        ]
    }

    @objc public func start() {}

    @objc public func stop() {}
}
