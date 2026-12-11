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
    private let implementation = Sensors()

    @objc(init:)
    public func initialize(_ call: CAPPluginCall) {
        call.resolve(implementation.initSensor(call))
    }

    @objc func getAvailableSensors(_ call: CAPPluginCall) {
        call.resolve(implementation.getAvailableSensors())
    }

    @objc override public func checkPermissions(_ call: CAPPluginCall) {
        call.resolve(implementation.getPermissions())
    }

    @objc override public func requestPermissions(_ call: CAPPluginCall) {
        call.resolve(implementation.getPermissions())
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
