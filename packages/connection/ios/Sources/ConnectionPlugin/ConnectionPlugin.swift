import Foundation
import Capacitor

/**
 * Please read the Capacitor iOS Plugin Development Guide
 * here: https://capacitorjs.com/docs/plugins/ios
 */
@objc(ConnectionPlugin)
public class ConnectionPlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "ConnectionPlugin"
    public let jsName = "Connection"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "getInfos", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "checkPermissions", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "requestPermissions", returnType: CAPPluginReturnPromise)
    ]
    private let implementation = Connection()

    @objc func getInfos(_ call: CAPPluginCall) {
        call.resolve(implementation.getInfos())
    }

    @objc override public func checkPermissions(_ call: CAPPluginCall) {
        call.resolve(implementation.getPermissions())
    }

    @objc override public func requestPermissions(_ call: CAPPluginCall) {
        call.resolve(implementation.getPermissions())
    }
}
