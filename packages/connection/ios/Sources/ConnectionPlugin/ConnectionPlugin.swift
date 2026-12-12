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
        CAPPluginMethod(name: "start", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "stop", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "checkPermissions", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "requestPermissions", returnType: CAPPluginReturnPromise)
    ]
    private lazy var implementation = Connection { [weak self] data in
        self?.notifyListeners(Connection.connectionChangeEvent, data: data, retainUntilConsumed: true)
    }

    @objc override public func load() {
        super.load()
        // Instantiate eagerly so the path monitor is warm before the first
        // getInfos() call, which is served from the last known path cache.
        _ = implementation
    }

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

    @objc override public func checkPermissions(_ call: CAPPluginCall) {
        call.resolve(implementation.getPermissions())
    }

    @objc override public func requestPermissions(_ call: CAPPluginCall) {
        call.resolve(implementation.getPermissions())
    }

    @objc override public func removeAllListeners(_ call: CAPPluginCall) {
        implementation.stop()
        super.removeAllListeners(call)
    }
}
