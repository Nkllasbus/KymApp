import Foundation
import SwiftUI

/// Gemeinsame Daten von App und Widget (App Group). Die App schreibt den Plan der nächsten 14 Tage, das Widget liest ihn.
enum Shared {
    static let group = "group.de.nkllasbus.kym"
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
