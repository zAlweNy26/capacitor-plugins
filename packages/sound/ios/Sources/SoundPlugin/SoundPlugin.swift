import Foundation
import Capacitor

@objc(SoundPlugin)
public class SoundPlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "SoundPlugin"
    public let jsName = "Sound"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "checkPermissions", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "requestPermissions", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "start", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "stop", returnType: CAPPluginReturnPromise)
    ]
    private lazy var implementation = Sound(notify: { [weak self] event, data in
        DispatchQueue.main.async {
            self?.notifyListeners(event, data: data, retainUntilConsumed: true)
        }
    })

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
            try implementation.start(interval: SoundCalculator.interval(milliseconds: call.getInt("interval")))
            call.resolve()
        } catch {
            call.reject(error.localizedDescription)
        }
    }

    @objc func stop(_ call: CAPPluginCall) {
        implementation.stop()
        call.resolve()
    }

    @objc override public func removeAllListeners(_ call: CAPPluginCall) {
        implementation.removeAll()
        super.removeAllListeners(call)
    }
}
