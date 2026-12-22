import Foundation
import Capacitor
import WidgetKit

// Nimmt den Plan von der Webseite entgegen und legt ihn für das Widget in die gemeinsame App Group.
@objc(WidgetBridgePlugin)
public class WidgetBridgePlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "WidgetBridgePlugin"
    public let jsName = "WidgetBridge"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "set", returnType: CAPPluginReturnPromise)
    ]

    @objc func set(_ call: CAPPluginCall) {
        let json = call.getString("json") ?? ""
        let store = UserDefaults(suiteName: "group.de.nkllasbus.kym")
        store?.set(json, forKey: "plan")
        // zusätzlich als Datei im gemeinsamen Ordner (falls UserDefaults der Gruppe nicht greift)
        if let dir = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.de.nkllasbus.kym") {
            try? json.data(using: .utf8)?.write(to: dir.appendingPathComponent("plan.json"), options: .atomic)
        }
        WidgetCenter.shared.reloadAllTimelines()
        call.resolve(["ok": store != nil])
    }
}
