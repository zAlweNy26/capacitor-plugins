import Capacitor
import Foundation

@objc(CameraInfoPlugin)
public class CameraInfoPlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "CameraInfoPlugin"
    public let jsName = "CameraInfo"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "getInfos", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "setTorch", returnType: CAPPluginReturnPromise)
    ]

    private let implementation = CameraInfo()
    private let torch = Torch()

    @objc func getInfos(_ call: CAPPluginCall) {
        call.resolve(implementation.getInfos())
    }

    @objc func setTorch(_ call: CAPPluginCall) {
        guard let id = call.getString("id"), let enabled = call.getBool("enabled") else {
            call.reject("Both id and enabled are required.")
            return
        }

        do {
            try torch.set(id: id, enabled: enabled)
            call.resolve()
        } catch let error as TorchError {
            call.reject(error.message, "unavailable", error)
        } catch {
            call.reject(error.localizedDescription, "failed", error)
        }
    }
}
