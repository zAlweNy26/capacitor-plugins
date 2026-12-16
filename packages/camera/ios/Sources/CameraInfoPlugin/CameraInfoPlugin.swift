import Capacitor
import Foundation

@objc(CameraInfoPlugin)
public class CameraInfoPlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "CameraInfoPlugin"
    public let jsName = "CameraInfo"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "getInfos", returnType: CAPPluginReturnPromise)
    ]

    private let implementation = CameraInfo()

    @objc func getInfos(_ call: CAPPluginCall) {
        call.resolve(implementation.getInfos())
    }
}
