import XCTest
import CoreMotion
@testable import SensorsPlugin

final class SensorsTests: XCTestCase {
    private final class FakeSensor: SensorInstance {
        let type: SensorType
        let delay: SensorDelay
        private(set) var startCount = 0
        private(set) var stopCount = 0

        init(type: SensorType, delay: SensorDelay) {
            self.type = type
            self.delay = delay
        }

        func start() {
            startCount += 1
        }

        func stop() {
            stopCount += 1
        }
    }

    private func makeSensors(
        _ capabilities: MotionCapabilities,
        onFactory: @escaping (FakeSensor) -> Void = { _ in }
    ) -> Sensors {
        return Sensors(capabilities: { capabilities }, factory: { type, delay, _ in
            let sensor = FakeSensor(type: type, delay: delay)
            onFactory(sensor)
            return sensor
        })
    }

    func testDelayUpdateIntervals() {
        XCTAssertEqual(SensorDelay.FASTEST.updateInterval, 0.01, accuracy: 1e-9)
        XCTAssertEqual(SensorDelay.GAME.updateInterval, 0.02, accuracy: 1e-9)
        XCTAssertEqual(SensorDelay.UI.updateInterval, 0.0625, accuracy: 1e-9)
        XCTAssertEqual(SensorDelay.NORMAL.updateInterval, 0.2, accuracy: 1e-9)
    }

    func testDelayParsing() {
        XCTAssertEqual(SensorDelay(name: "FASTEST"), .FASTEST)
        XCTAssertEqual(SensorDelay(name: "GAME"), .GAME)
        XCTAssertEqual(SensorDelay(name: "UI"), .UI)
        XCTAssertEqual(SensorDelay(name: "NORMAL"), .NORMAL)
        XCTAssertEqual(SensorDelay(name: nil), .NORMAL)
        XCTAssertEqual(SensorDelay(name: "INVALID"), .NORMAL)
    }

    func testUnsupportedSensorsAreNeverAvailable() {
        var capabilities = MotionCapabilities()
        capabilities.accelerometer = true
        capabilities.gyroscope = true
        capabilities.magnetometer = true
        capabilities.deviceMotion = true
        capabilities.arbitraryZVertical = true
        capabilities.arbitraryCorrectedZVertical = true
        capabilities.magneticNorthZVertical = true
        capabilities.altimeter = true
        capabilities.pedometer = true
        capabilities.activity = true
        capabilities.proximity = true

        let unsupported: [SensorType] = [
            .AMBIENT_LIGHT,
            .TEMPERATURE,
            .HEART_BEAT,
            .HEART_RATE,
            .RELATIVE_HUMIDITY,
            .POSE_6DOF
        ]

        for type in unsupported {
            XCTAssertFalse(capabilities.supports(type), "\(type.rawValue) is not supported on iOS")
            XCTAssertFalse(capabilities.availableTypes.contains(type))
        }
        XCTAssertEqual(capabilities.availableTypes.count, SensorType.allCases.count - unsupported.count)
    }

    func testFrameworkAvailabilityMapping() {
        var capabilities = MotionCapabilities()
        XCTAssertFalse(capabilities.supports(.ACCELEROMETER))
        XCTAssertTrue(capabilities.availableTypes.isEmpty)

        capabilities.accelerometer = true
        XCTAssertTrue(capabilities.supports(.ACCELEROMETER))
        XCTAssertFalse(capabilities.supports(.GYROSCOPE))
        XCTAssertFalse(capabilities.supports(.GRAVITY))

        capabilities.deviceMotion = true
        capabilities.arbitraryZVertical = true
        XCTAssertTrue(capabilities.supports(.GAME_ROTATION_VECTOR))
        XCTAssertFalse(capabilities.supports(.RELATIVE_ORIENTATION))
        XCTAssertFalse(capabilities.supports(.ROTATION_VECTOR))
        XCTAssertFalse(capabilities.supports(.GEOMAGNETIC_ROTATION_VECTOR))
        XCTAssertFalse(capabilities.supports(.ABSOLUTE_ORIENTATION))

        capabilities.arbitraryCorrectedZVertical = true
        capabilities.magneticNorthZVertical = true
        XCTAssertTrue(capabilities.supports(.ROTATION_VECTOR))
        XCTAssertTrue(capabilities.supports(.GEOMAGNETIC_ROTATION_VECTOR))
        XCTAssertTrue(capabilities.supports(.ABSOLUTE_ORIENTATION))
        XCTAssertTrue(capabilities.supports(.RELATIVE_ORIENTATION))

        capabilities.gyroscope = true
        capabilities.magnetometer = true
        XCTAssertTrue(capabilities.supports(.GYROSCOPE))
        XCTAssertTrue(capabilities.supports(.MAGNETOMETER))

        capabilities.altimeter = true
        capabilities.pedometer = true
        capabilities.activity = true
        capabilities.proximity = true
        XCTAssertTrue(capabilities.supports(.PRESSURE))
        XCTAssertTrue(capabilities.supports(.STEP_COUNTER))
        XCTAssertTrue(capabilities.supports(.STEP_DETECTOR))
        XCTAssertTrue(capabilities.supports(.MOTION_DETECTOR))
        XCTAssertTrue(capabilities.supports(.SIGNIFICANT_MOTION))
        XCTAssertTrue(capabilities.supports(.STATIONARY_DETECTOR))
        XCTAssertTrue(capabilities.supports(.PROXIMITY))
    }

    func testOrientationReferenceFrames() {
        XCTAssertEqual(SensorType.ABSOLUTE_ORIENTATION.attitudeReferenceFrame, .xMagneticNorthZVertical)
        XCTAssertEqual(SensorType.RELATIVE_ORIENTATION.attitudeReferenceFrame, .xMagneticNorthZVertical)
        XCTAssertEqual(SensorType.GAME_ROTATION_VECTOR.attitudeReferenceFrame, .xArbitraryZVertical)
        XCTAssertEqual(SensorType.ROTATION_VECTOR.attitudeReferenceFrame, .xArbitraryCorrectedZVertical)
    }

    func testInitRejectsUnsupportedSensors() {
        var capabilities = MotionCapabilities()
        capabilities.accelerometer = true
        let sensors = makeSensors(capabilities)

        let unsupported = ["AMBIENT_LIGHT", "TEMPERATURE", "HEART_BEAT", "HEART_RATE", "RELATIVE_HUMIDITY", "POSE_6DOF"]
        for name in unsupported {
            XCTAssertThrowsError(try sensors.initSensor(type: name, delay: nil)) { error in
                XCTAssertTrue(error.localizedDescription.contains(name))
                XCTAssertTrue(error.localizedDescription.contains("iOS"))
            }
        }
    }

    func testInitRejectsInvalidType() {
        let sensors = makeSensors(MotionCapabilities())

        for name in ["NOT_A_SENSOR", nil] as [String?] {
            XCTAssertThrowsError(try sensors.initSensor(type: name, delay: nil)) { error in
                XCTAssertEqual(error.localizedDescription, "Invalid sensor type.")
            }
        }
    }

    func testInitReturnsNilWhenFrameworkIsUnavailable() throws {
        let sensors = makeSensors(MotionCapabilities())

        XCTAssertNil(try sensors.initSensor(type: "ACCELEROMETER", delay: nil))
        XCTAssertThrowsError(try sensors.start(type: "ACCELEROMETER"))
    }

    func testInitReturnsTypeAndDelayWithoutInfos() throws {
        var capabilities = MotionCapabilities()
        capabilities.accelerometer = true
        let sensors = makeSensors(capabilities)

        let data = try XCTUnwrap(sensors.initSensor(type: "ACCELEROMETER", delay: "GAME"))

        XCTAssertEqual(data["type"] as? String, "ACCELEROMETER")
        XCTAssertEqual(data["delay"] as? String, "GAME")
        XCTAssertNil(data["infos"])
        XCTAssertEqual(data.count, 2)
    }

    func testInitReusesExistingSensor() throws {
        var capabilities = MotionCapabilities()
        capabilities.accelerometer = true

        var created: [FakeSensor] = []
        let sensors = makeSensors(capabilities) { created.append($0) }

        let first = try XCTUnwrap(sensors.initSensor(type: "ACCELEROMETER", delay: "FASTEST"))
        let second = try XCTUnwrap(sensors.initSensor(type: "ACCELEROMETER", delay: "NORMAL"))

        XCTAssertEqual(first["delay"] as? String, "FASTEST")
        XCTAssertEqual(second["delay"] as? String, "FASTEST")
        XCTAssertEqual(created.count, 1)
    }

    func testStartAndStopRejectUninitializedSensor() {
        let sensors = makeSensors(MotionCapabilities())

        XCTAssertThrowsError(try sensors.start(type: "ACCELEROMETER")) { error in
            XCTAssertTrue(error.localizedDescription.contains("ACCELEROMETER"))
            XCTAssertTrue(error.localizedDescription.contains("init()"))
        }
        XCTAssertThrowsError(try sensors.stop(type: "ACCELEROMETER")) { error in
            XCTAssertTrue(error.localizedDescription.contains("ACCELEROMETER"))
            XCTAssertTrue(error.localizedDescription.contains("init()"))
        }
        XCTAssertThrowsError(try sensors.start(type: "NOT_A_SENSOR")) { error in
            XCTAssertEqual(error.localizedDescription, "Invalid sensor type.")
        }
    }

    func testStartAndStopOnlyAffectRequestedSensor() throws {
        var capabilities = MotionCapabilities()
        capabilities.accelerometer = true
        capabilities.gyroscope = true

        var created: [FakeSensor] = []
        let sensors = makeSensors(capabilities) { created.append($0) }

        _ = try sensors.initSensor(type: "ACCELEROMETER", delay: nil)
        _ = try sensors.initSensor(type: "GYROSCOPE", delay: nil)

        let accelerometer = try XCTUnwrap(created.first { $0.type == .ACCELEROMETER })
        let gyroscope = try XCTUnwrap(created.first { $0.type == .GYROSCOPE })

        try sensors.start(type: "ACCELEROMETER")
        XCTAssertEqual(accelerometer.startCount, 1)
        XCTAssertEqual(gyroscope.startCount, 0)

        try sensors.start(type: "GYROSCOPE")
        XCTAssertEqual(accelerometer.startCount, 1)
        XCTAssertEqual(gyroscope.startCount, 1)

        try sensors.stop(type: "ACCELEROMETER")
        XCTAssertEqual(accelerometer.stopCount, 1)
        XCTAssertEqual(gyroscope.stopCount, 0)

        try sensors.stop(type: "GYROSCOPE")
        XCTAssertEqual(gyroscope.stopCount, 1)
    }

    func testRemoveAllStopsEverySensor() throws {
        var capabilities = MotionCapabilities()
        capabilities.accelerometer = true
        capabilities.gyroscope = true

        var created: [FakeSensor] = []
        let sensors = makeSensors(capabilities) { created.append($0) }

        _ = try sensors.initSensor(type: "ACCELEROMETER", delay: nil)
        _ = try sensors.initSensor(type: "GYROSCOPE", delay: nil)

        sensors.removeAll()

        XCTAssertEqual(created.count, 2)
        XCTAssertTrue(created.allSatisfy { $0.stopCount == 1 })
        XCTAssertThrowsError(try sensors.start(type: "ACCELEROMETER"))
    }

    func testGetAvailableSensorsUsesFrameworkCapabilities() {
        var capabilities = MotionCapabilities()
        capabilities.accelerometer = true
        capabilities.proximity = true
        let sensors = makeSensors(capabilities)

        let result = sensors.getAvailableSensors()

        XCTAssertEqual(result["sensors"] as? [String], ["ACCELEROMETER", "PROXIMITY"])
    }

    func testPermissionStateMapping() {
        XCTAssertEqual(Sensors.permissionState(from: .authorized), "granted")
        XCTAssertEqual(Sensors.permissionState(from: .denied), "denied")
        XCTAssertEqual(Sensors.permissionState(from: .restricted), "denied")
        XCTAssertEqual(Sensors.permissionState(from: .notDetermined), "prompt")
    }

    func testSensorResultOmitsAccuracyAndUsesNanoseconds() {
        let result = Sensors.sensorResult(values: [1, 2, 3], timestamp: 2.5)

        XCTAssertEqual(result["timestamp"] as? Int64, 2_500_000_000)
        XCTAssertEqual(result["values"] as? [Double], [1, 2, 3])
        XCTAssertNil(result["accuracy"])
        XCTAssertEqual(result.count, 2)
    }

    func testPressureConversion() {
        XCTAssertEqual(AltimeterSensor.hectopascals(fromKilopascals: 101.325), 1013.25, accuracy: 1e-9)
    }

    func testAccelerationConversionMatchesAndroidSignConvention() {
        let faceUpGravity = CoreMotionSensor.accelerationValues(x: 0, y: 0, z: -1)
        XCTAssertEqual(faceUpGravity[0], 0, accuracy: 1e-9)
        XCTAssertEqual(faceUpGravity[1], 0, accuracy: 1e-9)
        XCTAssertEqual(faceUpGravity[2], 9.80665, accuracy: 1e-9)

        XCTAssertEqual(CoreMotionSensor.metersPerSecondSquared(fromG: 1), -9.80665, accuracy: 1e-9)
        XCTAssertEqual(CoreMotionSensor.metersPerSecondSquared(fromG: 0), 0, accuracy: 1e-9)
        XCTAssertEqual(CoreMotionSensor.metersPerSecondSquared(fromG: -1), 9.80665, accuracy: 1e-9)
    }

    func testOrientationConversionMatchesAndroidConvention() {
        let north = CoreMotionSensor.orientationValues(yaw: -.pi / 2, pitch: 0, roll: 0)
        XCTAssertEqual(north[0], 0, accuracy: 1e-9)
        XCTAssertEqual(north[1], 0, accuracy: 1e-9)
        XCTAssertEqual(north[2], 0, accuracy: 1e-9)

        let tilted = CoreMotionSensor.orientationValues(yaw: .pi / 2, pitch: .pi / 4, roll: -0.25)
        XCTAssertEqual(tilted[0], -.pi, accuracy: 1e-9)
        XCTAssertEqual(tilted[1], -.pi / 4, accuracy: 1e-9)
        XCTAssertEqual(tilted[2], -0.25, accuracy: 1e-9)

        let wrapped = CoreMotionSensor.orientationValues(yaw: .pi, pitch: 0, roll: 0)
        XCTAssertEqual(wrapped[0], .pi / 2, accuracy: 1e-9)
    }
}
