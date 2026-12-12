import CoreMotion
import Foundation
import UIKit

protocol SensorInstance: AnyObject {
    var type: SensorType { get }
    var delay: SensorDelay { get }
    func start()
    func stop()
}

final class CoreMotionSensor: SensorInstance {
    static let standardGravity = 9.80665

    let type: SensorType
    let delay: SensorDelay

    private let notify: SensorNotifier
    private let motionManager = CMMotionManager()
    private let queue: OperationQueue
    private let stateLock = NSLock()
    private var running = false

    private var isRunning: Bool {
        get {
            stateLock.lock()
            defer { stateLock.unlock() }
            return running
        }
        set {
            stateLock.lock()
            defer { stateLock.unlock() }
            running = newValue
        }
    }

    init(type: SensorType, delay: SensorDelay, notify: @escaping SensorNotifier) {
        self.type = type
        self.delay = delay
        self.notify = notify

        let queue = OperationQueue()
        queue.name = "Sensors.\(type.rawValue)"
        queue.maxConcurrentOperationCount = 1
        self.queue = queue

        switch type {
        case .ACCELEROMETER:
            motionManager.accelerometerUpdateInterval = delay.updateInterval
        case .GYROSCOPE:
            motionManager.gyroUpdateInterval = delay.updateInterval
        case .MAGNETOMETER:
            motionManager.magnetometerUpdateInterval = delay.updateInterval
        default:
            motionManager.deviceMotionUpdateInterval = delay.updateInterval
        }
    }

    func start() {
        guard !isRunning else { return }
        isRunning = true

        switch type {
        case .ACCELEROMETER:
            motionManager.startAccelerometerUpdates(to: queue) { [weak self] data, _ in
                guard let self, let data else { return }
                let acceleration = data.acceleration
                self.emit(
                    values: Self.accelerationValues(
                        x: acceleration.x,
                        y: acceleration.y,
                        z: acceleration.z
                    ),
                    timestamp: data.timestamp
                )
            }
        case .GYROSCOPE:
            motionManager.startGyroUpdates(to: queue) { [weak self] data, _ in
                guard let self, let data else { return }
                let rotation = data.rotationRate
                self.emit(values: [rotation.x, rotation.y, rotation.z], timestamp: data.timestamp)
            }
        case .MAGNETOMETER:
            motionManager.startMagnetometerUpdates(to: queue) { [weak self] data, _ in
                guard let self, let data else { return }
                let field = data.magneticField
                self.emit(values: [field.x, field.y, field.z], timestamp: data.timestamp)
            }
        default:
            guard let frame = type.attitudeReferenceFrame else {
                isRunning = false
                return
            }
            motionManager.startDeviceMotionUpdates(using: frame, to: queue) { [weak self] motion, _ in
                guard let self, let motion else { return }
                self.emit(values: Self.values(for: self.type, motion: motion), timestamp: motion.timestamp)
            }
        }
    }

    func stop() {
        motionManager.stopAccelerometerUpdates()
        motionManager.stopGyroUpdates()
        motionManager.stopMagnetometerUpdates()
        motionManager.stopDeviceMotionUpdates()
        isRunning = false
    }

    static func metersPerSecondSquared(fromG value: Double) -> Double {
        return -value * standardGravity
    }

    static func accelerationValues(x: Double, y: Double, z: Double) -> [Double] {
        return [x, y, z].map { metersPerSecondSquared(fromG: $0) }
    }

    static func orientationValues(yaw: Double, pitch: Double, roll: Double) -> [Double] {
        return [wrapAngle(-yaw - .pi / 2), -pitch, roll]
    }

    static func wrapAngle(_ angle: Double) -> Double {
        let fullTurn = 2 * Double.pi
        var wrapped = angle.truncatingRemainder(dividingBy: fullTurn)
        if wrapped > Double.pi {
            wrapped -= fullTurn
        } else if wrapped < -Double.pi {
            wrapped += fullTurn
        }
        return wrapped
    }

    static func values(for type: SensorType, motion: CMDeviceMotion) -> [Double] {
        switch type {
        case .GRAVITY:
            let gravity = motion.gravity
            return accelerationValues(x: gravity.x, y: gravity.y, z: gravity.z)
        case .LINEAR_ACCELERATION:
            let acceleration = motion.userAcceleration
            return accelerationValues(x: acceleration.x, y: acceleration.y, z: acceleration.z)
        case .ABSOLUTE_ORIENTATION, .RELATIVE_ORIENTATION:
            let attitude = motion.attitude
            return orientationValues(yaw: attitude.yaw, pitch: attitude.pitch, roll: attitude.roll)
        default:
            let quaternion = motion.attitude.quaternion
            return [quaternion.x, quaternion.y, quaternion.z, quaternion.w]
        }
    }

    private func emit(values: [Double], timestamp: TimeInterval) {
        guard isRunning else { return }
        notify(type, Sensors.sensorResult(values: values, timestamp: timestamp))
    }
}

final class AltimeterSensor: SensorInstance {
    let type: SensorType = .PRESSURE
    let delay: SensorDelay

    private let notify: SensorNotifier
    private let altimeter = CMAltimeter()
    private var isRunning = false

    init(delay: SensorDelay, notify: @escaping SensorNotifier) {
        self.delay = delay
        self.notify = notify
    }

    func start() {
        guard !isRunning, CMAltimeter.isRelativeAltitudeAvailable() else { return }
        isRunning = true

        altimeter.startRelativeAltitudeUpdates(to: .main) { [weak self] data, _ in
            guard let self, self.isRunning, let data else { return }
            self.notify(self.type, Sensors.sensorResult(
                values: [Self.hectopascals(fromKilopascals: data.pressure.doubleValue)],
                timestamp: data.timestamp
            ))
        }
    }

    func stop() {
        altimeter.stopRelativeAltitudeUpdates()
        isRunning = false
    }

    static func hectopascals(fromKilopascals value: Double) -> Double {
        return value * 10
    }
}

final class PedometerSensor: SensorInstance {
    let type: SensorType
    let delay: SensorDelay

    private let notify: SensorNotifier
    private let pedometer = CMPedometer()
    private var isRunning = false
    private var lastSteps = 0

    init(type: SensorType, delay: SensorDelay, notify: @escaping SensorNotifier) {
        self.type = type
        self.delay = delay
        self.notify = notify
    }

    func start() {
        guard !isRunning, CMPedometer.isStepCountingAvailable() else { return }
        isRunning = true
        lastSteps = 0

        pedometer.startUpdates(from: Date()) { [weak self] data, _ in
            guard let self, let data else { return }
            DispatchQueue.main.async {
                self.handle(data)
            }
        }
    }

    func stop() {
        pedometer.stopUpdates()
        isRunning = false
        lastSteps = 0
    }

    private func handle(_ data: CMPedometerData) {
        guard isRunning else { return }
        let steps = data.numberOfSteps.intValue

        switch type {
        case .STEP_COUNTER:
            notify(type, Sensors.sensorResult(values: [Double(steps)], timestamp: Self.currentUptime))
        case .STEP_DETECTOR:
            let delta = steps - lastSteps
            lastSteps = steps
            guard delta > 0 else { return }
            notify(type, Sensors.sensorResult(values: [Double(delta)], timestamp: Self.currentUptime))
        default:
            break
        }
    }

    private static var currentUptime: TimeInterval {
        return ProcessInfo.processInfo.systemUptime
    }
}

final class ActivitySensor: SensorInstance {
    let type: SensorType
    let delay: SensorDelay

    private let notify: SensorNotifier
    private let manager = CMMotionActivityManager()
    private var isRunning = false
    private var wasMoving = false
    private var wasStationary = false
    private var hasSignaled = false

    init(type: SensorType, delay: SensorDelay, notify: @escaping SensorNotifier) {
        self.type = type
        self.delay = delay
        self.notify = notify
    }

    func start() {
        guard !isRunning, CMMotionActivityManager.isActivityAvailable() else { return }
        isRunning = true
        wasMoving = false
        wasStationary = false
        hasSignaled = false

        manager.startActivityUpdates(to: .main) { [weak self] activity in
            guard let self, let activity else { return }
            self.handle(activity)
        }
    }

    func stop() {
        manager.stopActivityUpdates()
        isRunning = false
        wasMoving = false
        wasStationary = false
        hasSignaled = false
    }

    private func handle(_ activity: CMMotionActivity) {
        guard isRunning else { return }

        let moving = activity.walking || activity.running || activity.cycling || activity.automotive
        var triggered = false

        switch type {
        case .MOTION_DETECTOR:
            triggered = moving && !wasMoving
        case .STATIONARY_DETECTOR:
            triggered = activity.stationary && !wasStationary
        case .SIGNIFICANT_MOTION:
            triggered = moving && !hasSignaled
            if triggered {
                hasSignaled = true
            }
        default:
            break
        }

        wasMoving = moving
        wasStationary = activity.stationary

        guard triggered else { return }
        notify(type, Sensors.sensorResult(values: [1], timestamp: activity.timestamp))
    }
}

final class ProximitySensor: NSObject, SensorInstance {
    let type: SensorType = .PROXIMITY
    let delay: SensorDelay

    private let notify: SensorNotifier
    private var isRunning = false

    init(delay: SensorDelay, notify: @escaping SensorNotifier) {
        self.delay = delay
        self.notify = notify
        super.init()
    }

    func start() {
        guard !isRunning else { return }

        let device = UIDevice.current
        device.isProximityMonitoringEnabled = true
        guard device.isProximityMonitoringEnabled else { return }

        isRunning = true
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(proximityDidChange),
            name: UIDevice.proximityStateDidChangeNotification,
            object: nil
        )
        emit()
    }

    func stop() {
        guard isRunning else { return }
        NotificationCenter.default.removeObserver(
            self,
            name: UIDevice.proximityStateDidChangeNotification,
            object: nil
        )
        UIDevice.current.isProximityMonitoringEnabled = false
        isRunning = false
    }

    @objc private func proximityDidChange() {
        emit()
    }

    private func emit() {
        notify(type, Sensors.sensorResult(
            values: [UIDevice.current.proximityState ? 1 : 0],
            timestamp: ProcessInfo.processInfo.systemUptime
        ))
    }
}
