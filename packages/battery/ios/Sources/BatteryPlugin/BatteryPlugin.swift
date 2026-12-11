import Foundation
import Capacitor

/**
 * Please read the Capacitor iOS Plugin Development Guide
 * here: https://capacitorjs.com/docs/plugins/ios
 */
@objc(BatteryPlugin)
public class BatteryPlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "BatteryPlugin"
    public let jsName = "Battery"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "getInfos", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "start", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "stop", returnType: CAPPluginReturnPromise)
    ]
    private let implementation = Battery()

    @objc func getInfos(_ call: CAPPluginCall) {
        call.resolve(implementation.getInfos())
    }

    @objc func start(_ call: CAPPluginCall) {
        implementation.start()
        call.resolve()
    }

    @objc func stop(_ call: CAPPluginCall) {
        implementation.stop()
        call.resolve()
    }
}
