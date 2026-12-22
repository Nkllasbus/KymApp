import Foundation
import SwiftUI
import UIKit
import CryptoKit

/// Gemeinsame Daten von App und Widget. Die App schreibt den Plan der nächsten 14 Tage, das Widget liest ihn:
/// 1. über die App Group (Name aus dem Signaturprofil, Sideloadly kann ihn ändern)
/// 2. sonst über das Internet: Firebase widget/<schlüssel> (Schlüssel aus der Geräte-ID des Herstellers, gleich für App und Widget)
enum Shared {
    static let defaultGroup = "group.de.nkllasbus.kym"
    static let dbURL = "https://oursapp-ff4cf-default-rtdb.europe-west1.firebasedatabase.app"

    /// tatsächliche App Group aus embedded.mobileprovision (sonst der eingetragene Name)
    static let group: String = {
        guard let url = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"),
              let data = try? Data(contentsOf: url),
              let start = data.range(of: Data("<?xml".utf8)),
              let end = data.range(of: Data("</plist>".utf8), in: start.lowerBound..<data.endIndex) else { return defaultGroup }
        let plistData = data.subdata(in: start.lowerBound..<end.upperBound)
        guard let pl = try? PropertyListSerialization.propertyList(from: plistData, format: nil) as? [String: Any],
              let ent = pl["Entitlements"] as? [String: Any],
              let groups = ent["com.apple.security.application-groups"] as? [String] else { return defaultGroup }
        return groups.first { $0.contains("kym") } ?? groups.first ?? defaultGroup
    }()

    /// ob der gemeinsame Ordner wirklich da ist
    static var groupWorks: Bool { FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group) != nil }

    /// Schlüssel für den Weg übers Internet (nicht zu erraten, gleich in App und Widget)
    static var webKey: String? {
        guard let v = UIDevice.current.identifierForVendor?.uuidString else { return nil }
        let h = SHA256.hash(data: Data(("kym-widget-" + v).utf8))
        return h.map { String(format: "%02x", $0) }.joined().prefix(32).description
    }
}

struct WColors: Codable, Hashable {
    var bg = "#0A0B0C", card = "#17191b", ink = "#f2f6f8", muted = "#8d9aa2", tint = "#B0303A", on = "#ffffff"
    var gym = "#C2E1F1", akt = "#7FA6BA", team = "#6b7780", game = "#B0303A"
}
struct WItem: Codable, Hashable {
    var n: String
    var t: String
    var dur: Int
    var k: String
    var ok: Bool
    var ex: Int
}
struct WDay: Codable, Hashable {
    var d: String
    var items: [WItem]
}
struct WPlan: Codable {
    var v: Int = 1
    var c = WColors()
    var dark = true
    var days: [WDay] = []

    private static var fileURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: Shared.group)?.appendingPathComponent("plan.json")
    }

    /// Plan übers Internet (Firebase widget/<schlüssel>.j)
    static func loadWeb() async -> WPlan? {
        guard let k = Shared.webKey, let url = URL(string: "\(Shared.dbURL)/widget/\(k)/j.json") else { return nil }
        var req = URLRequest(url: url); req.timeoutInterval = 12; req.cachePolicy = .reloadIgnoringLocalCacheData
        guard let (data, _) = try? await URLSession.shared.data(for: req),
              let str = try? JSONDecoder().decode(String.self, from: data),
              let d = str.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(WPlan.self, from: d)
    }

    var json: String { (try? JSONEncoder().encode(self)).flatMap { String(data: $0, encoding: .utf8) } ?? "" }

    static func load() -> WPlan? {
        var raw: Data?
        if let u = fileURL { raw = try? Data(contentsOf: u) }
        if raw == nil, let s = UserDefaults(suiteName: Shared.group)?.string(forKey: "plan") { raw = s.data(using: .utf8) }
        guard let data = raw else { return nil }
        return try? JSONDecoder().decode(WPlan.self, from: data)
    }

    /// true, wenn sich etwas geändert hat
    @discardableResult
    func save() -> Bool {
        guard let data = try? JSONEncoder().encode(self) else { return false }
        let str = String(data: data, encoding: .utf8) ?? ""
        let d = UserDefaults(suiteName: Shared.group)
        if d?.string(forKey: "plan") == str { return false }
        d?.set(str, forKey: "plan")
        if let u = WPlan.fileURL { try? data.write(to: u, options: .atomic) }
        return true
    }
}

extension Color {
    init(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespaces)
        if s.hasPrefix("#") { s.removeFirst() }
        if s.count == 3 { s = s.map { "\($0)\($0)" }.joined() }
        let v = UInt64(s, radix: 16) ?? 0
        self.init(.sRGB, red: Double((v >> 16) & 255) / 255, green: Double((v >> 8) & 255) / 255, blue: Double(v & 255) / 255, opacity: 1)
    }
}
