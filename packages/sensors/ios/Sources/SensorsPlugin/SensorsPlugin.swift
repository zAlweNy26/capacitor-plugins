import Foundation
import Capacitor

/**
 * Please read the Capacitor iOS Plugin Development Guide
 * here: https://capacitorjs.com/docs/plugins/ios
 */
@objc(SensorsPlugin)
public class SensorsPlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "SensorsPlugin"
    public let jsName = "Sensors"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "init", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "getAvailableSensors", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "checkPermissions", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "requestPermissions", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "start", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "stop", returnType: CAPPluginReturnPromise)
    ]
    private lazy var implementation = Sensors(notify: { [weak self] type, data in
        DispatchQueue.main.async {
            self?.notifyListeners(type.rawValue, data: data, retainUntilConsumed: true)
        }
    })

    @objc(init:)
    public func initialize(_ call: CAPPluginCall) {
        do {
            let result = try implementation.initSensor(type: call.getString("type"), delay: call.getString("delay"))
            if let result {
                call.resolve(result)
            } else {
                call.resolve()
            }
        } catch {
            call.reject(error.localizedDescription)
        }
    }

    @objc func getAvailableSensors(_ call: CAPPluginCall) {
        call.resolve(implementation.getAvailableSensors())
    }

    @objc override public func checkPermissions(_ call: CAPPluginCall) {
        call.resolve(implementation.getPermissions())
    }

    @objc override public func requestPermissions(_ call: CAPPluginCall) {
        implementation.requestPermissions { status in
            call.resolve(status)
        }
    }

    @objc func start(_ call: CAPPluginCall) {
        do {
            try implementation.start(type: call.getString("type"))
            call.resolve()
        } catch {
            call.reject(error.localizedDescription)
        }
    }

    @objc func stop(_ call: CAPPluginCall) {
        do {
            try implementation.stop(type: call.getString("type"))
            call.resolve()
        } catch {
            call.reject(error.localizedDescription)
        }
    }

    @objc override public func removeAllListeners(_ call: CAPPluginCall) {
        implementation.removeAll()
        super.removeAllListeners(call)
    }
}
