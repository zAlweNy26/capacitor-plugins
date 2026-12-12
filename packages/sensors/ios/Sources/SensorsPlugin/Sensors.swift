import CoreMotion
import Foundation
import UIKit

enum SensorType: String, CaseIterable {
    case AMBIENT_LIGHT
    case ACCELEROMETER
    case TEMPERATURE
    case GAME_ROTATION_VECTOR
    case GEOMAGNETIC_ROTATION_VECTOR
    case GRAVITY
    case GYROSCOPE
    case HEART_BEAT
    case HEART_RATE
    case LINEAR_ACCELERATION
    case MAGNETOMETER
    case MOTION_DETECTOR
    case POSE_6DOF
    case PRESSURE
    case PROXIMITY
    case RELATIVE_HUMIDITY
    case ROTATION_VECTOR
    case SIGNIFICANT_MOTION
    case STATIONARY_DETECTOR
    case STEP_COUNTER
    case STEP_DETECTOR
    case ABSOLUTE_ORIENTATION
    case RELATIVE_ORIENTATION

    var isSupportedOnIOS: Bool {
        switch self {
        case .AMBIENT_LIGHT, .TEMPERATURE, .HEART_BEAT, .HEART_RATE, .RELATIVE_HUMIDITY, .POSE_6DOF:
            return false
        default:
            return true
        }
    }

    var attitudeReferenceFrame: CMAttitudeReferenceFrame? {
        switch self {
        case .ROTATION_VECTOR:
            return .xArbitraryCorrectedZVertical
        case .GAME_ROTATION_VECTOR:
            return .xArbitraryZVertical
        case .GEOMAGNETIC_ROTATION_VECTOR, .ABSOLUTE_ORIENTATION, .RELATIVE_ORIENTATION:
            return .xMagneticNorthZVertical
        case .GRAVITY, .LINEAR_ACCELERATION:
            return .xArbitraryZVertical
        default:
            return nil
        }
    }
}

enum SensorDelay: String {
    case FASTEST
    case GAME
    case UI
    case NORMAL

    var updateInterval: TimeInterval {
        switch self {
        case .FASTEST:
            return 0.01
        case .GAME:
            return 0.02
        case .UI:
            return 0.0625
        case .NORMAL:
            return 0.2
        }
    }

    init(name: String?) {
        self = name.flatMap(SensorDelay.init(rawValue:)) ?? .NORMAL
    }
}

struct MotionCapabilities {
    var accelerometer = false
    var gyroscope = false
    var magnetometer = false
    var deviceMotion = false
    var arbitraryZVertical = false
    var arbitraryCorrectedZVertical = false
    var magneticNorthZVertical = false
    var altimeter = false
    var pedometer = false
    var activity = false
    var proximity = false

    static func current() -> MotionCapabilities {
        let manager = CMMotionManager()
        let frames = CMMotionManager.availableAttitudeReferenceFrames()

        return MotionCapabilities(
            accelerometer: manager.isAccelerometerAvailable,
            gyroscope: manager.isGyroAvailable,
            magnetometer: manager.isMagnetometerAvailable,
            deviceMotion: manager.isDeviceMotionAvailable,
            arbitraryZVertical: frames.contains(.xArbitraryZVertical),
            arbitraryCorrectedZVertical: frames.contains(.xArbitraryCorrectedZVertical),
            magneticNorthZVertical: frames.contains(.xMagneticNorthZVertical),
            altimeter: CMAltimeter.isRelativeAltitudeAvailable(),
            pedometer: CMPedometer.isStepCountingAvailable(),
            activity: CMMotionActivityManager.isActivityAvailable(),
            proximity: isProximityMonitoringAvailable()
        )
    }

    var availableTypes: [SensorType] {
        SensorType.allCases.filter(supports)
    }

    func supports(_ type: SensorType) -> Bool {
        switch type {
        case .ACCELEROMETER:
            return accelerometer
        case .GYROSCOPE:
            return gyroscope
        case .MAGNETOMETER:
            return magnetometer
        case .GRAVITY, .LINEAR_ACCELERATION:
            return deviceMotion
        case .ROTATION_VECTOR:
            return deviceMotion && arbitraryCorrectedZVertical
        case .GAME_ROTATION_VECTOR:
            return deviceMotion && arbitraryZVertical
        case .GEOMAGNETIC_ROTATION_VECTOR, .ABSOLUTE_ORIENTATION, .RELATIVE_ORIENTATION:
            return deviceMotion && magneticNorthZVertical
        case .PRESSURE:
            return altimeter
        case .STEP_COUNTER, .STEP_DETECTOR:
            return pedometer
        case .MOTION_DETECTOR, .SIGNIFICANT_MOTION, .STATIONARY_DETECTOR:
            return activity
        case .PROXIMITY:
            return proximity
        case .AMBIENT_LIGHT, .TEMPERATURE, .HEART_BEAT, .HEART_RATE, .RELATIVE_HUMIDITY, .POSE_6DOF:
            return false
        }
    }

    private static func isProximityMonitoringAvailable() -> Bool {
        let device = UIDevice.current
        let wasEnabled = device.isProximityMonitoringEnabled
        device.isProximityMonitoringEnabled = true
        let available = device.isProximityMonitoringEnabled
        device.isProximityMonitoringEnabled = wasEnabled
        return available
    }
}

enum SensorsError: LocalizedError {
    case invalidType
    case unsupportedOnIOS(SensorType)
    case notInitialized(SensorType)

    var errorDescription: String? {
        switch self {
        case .invalidType:
            return "Invalid sensor type."
        case .unsupportedOnIOS(let type):
            return "Sensor \(type.rawValue) is not supported on iOS."
        case .notInitialized(let type):
            return "Sensor \(type.rawValue) not initialized. Call init() first."
        }
    }
}

typealias SensorNotifier = (SensorType, [String: Any]) -> Void
typealias SensorFactory = (SensorType, SensorDelay, @escaping SensorNotifier) -> SensorInstance

@objc public class Sensors: NSObject {
    private let capabilities: () -> MotionCapabilities
    private let factory: SensorFactory
    private let notify: SensorNotifier
    private var instances: [SensorType: SensorInstance] = [:]
    private var permissionPedometer: CMPedometer?
    private var permissionActivityManager: CMMotionActivityManager?

    init(
        capabilities: @escaping () -> MotionCapabilities = { MotionCapabilities.current() },
        factory: @escaping SensorFactory = Sensors.makeSensor,
        notify: @escaping SensorNotifier = { _, _ in }
    ) {
        self.capabilities = capabilities
        self.factory = factory
        self.notify = notify
        super.init()
    }

    func initSensor(type typeName: String?, delay delayName: String?) throws -> [String: Any]? {
        let type = try sensorType(from: typeName)
        guard type.isSupportedOnIOS else {
            throw SensorsError.unsupportedOnIOS(type)
        }
        let delay = SensorDelay(name: delayName)

        if let existing = instances[type] {
            return ["type": type.rawValue, "delay": existing.delay.rawValue]
        }
        guard capabilities().supports(type) else {
            return nil
        }

        instances[type] = factory(type, delay, notify)
        return ["type": type.rawValue, "delay": delay.rawValue]
    }

    func start(type typeName: String?) throws {
        let type = try sensorType(from: typeName)
        guard let instance = instances[type] else {
            throw SensorsError.notInitialized(type)
        }
        instance.start()
    }

    func stop(type typeName: String?) throws {
        let type = try sensorType(from: typeName)
        guard let instance = instances[type] else {
            throw SensorsError.notInitialized(type)
        }
        instance.stop()
    }

    func getAvailableSensors() -> [String: Any] {
        return ["sensors": capabilities().availableTypes.map(\.rawValue)]
    }

    func getPermissions() -> [String: Any] {
        return ["sensors": Self.permissionState(from: CMMotionActivityManager.authorizationStatus())]
    }

    func requestPermissions(_ completion: @escaping ([String: Any]) -> Void) {
        let status = CMMotionActivityManager.authorizationStatus()
        guard status == .notDetermined else {
            completion(["sensors": Self.permissionState(from: status)])
            return
        }

        let finish = { [weak self] in
            self?.permissionPedometer = nil
            self?.permissionActivityManager = nil
            completion(["sensors": Self.permissionState(from: CMMotionActivityManager.authorizationStatus())])
        }

        if CMPedometer.isStepCountingAvailable() {
            let pedometer = CMPedometer()
            permissionPedometer = pedometer
            pedometer.queryPedometerData(from: Date().addingTimeInterval(-60), to: Date()) { _, _ in
                DispatchQueue.main.async(execute: finish)
            }
            return
        }

        if CMMotionActivityManager.isActivityAvailable() {
            let manager = CMMotionActivityManager()
            permissionActivityManager = manager
            let now = Date()
            manager.queryActivityStarting(from: now.addingTimeInterval(-60), to: now, to: .main) { _, _ in
                finish()
            }
            return
        }

        completion(["sensors": Self.permissionState(from: status)])
    }

    func removeAll() {
        for instance in instances.values {
            instance.stop()
        }
        instances.removeAll()
    }

    static func makeSensor(type: SensorType, delay: SensorDelay, notify: @escaping SensorNotifier) -> SensorInstance {
        switch type {
        case .PRESSURE:
            return AltimeterSensor(delay: delay, notify: notify)
        case .STEP_COUNTER, .STEP_DETECTOR:
            return PedometerSensor(type: type, delay: delay, notify: notify)
        case .MOTION_DETECTOR, .SIGNIFICANT_MOTION, .STATIONARY_DETECTOR:
            return ActivitySensor(type: type, delay: delay, notify: notify)
        case .PROXIMITY:
            return ProximitySensor(delay: delay, notify: notify)
        default:
            return CoreMotionSensor(type: type, delay: delay, notify: notify)
        }
    }

    static func permissionState(from status: CMAuthorizationStatus) -> String {
        switch status {
        case .authorized:
            return "granted"
        case .denied, .restricted:
            return "denied"
        case .notDetermined:
            return "prompt"
        @unknown default:
            return "prompt"
        }
    }

    static func nanoseconds(fromBootSeconds seconds: TimeInterval) -> Int64 {
        return Int64((seconds * 1_000_000_000).rounded())
    }

    static func sensorResult(values: [Double], timestamp: TimeInterval) -> [String: Any] {
        return [
            "timestamp": nanoseconds(fromBootSeconds: timestamp),
            "values": values
        ]
    }

    private func sensorType(from name: String?) throws -> SensorType {
        guard let name, let type = SensorType(rawValue: name) else {
            throw SensorsError.invalidType
        }
        return type
    }
}
