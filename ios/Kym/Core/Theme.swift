import SwiftUI
import Observation
import FirebaseDatabase

/// Farbdesigns wie auf der Webseite (auth.js → THEMES). Gespeichert wie dort: users/<uid>/settings/look/gym/theme
struct Theme: Identifiable, Hashable {
    let id: String
    let name: String
    let dark: Bool
    let bg: String, surface: String, surface2: String, ink: String, muted: String, line: String, acc: String
    var onAcc: String = "#ffffff"
    let kinds: [String]   // gym, akt, team, game

    var bgC: Color { Color(hex: bg) }
    var surfaceC: Color { Color(hex: surface) }
    var surface2C: Color { Color(hex: surface2) }
    var inkC: Color { Color(hex: ink) }
    var mutedC: Color { Color(hex: muted) }
    var lineC: Color { Color(hex: line) }
    var accC: Color { Color(hex: acc) }
    var onAccC: Color { Color(hex: onAcc) }

    func kind(_ k: String) -> Color {
        switch k { case "akt": return Color(hex: kinds[1]); case "team": return Color(hex: kinds[2]); case "game": return Color(hex: kinds[3]); default: return Color(hex: kinds[0]) }
    }

    static let all: [Theme] = [
        Theme(id: "signal", name: "Signal", dark: true, bg: "#0A0B0C", surface: "#17191b", surface2: "#22262a", ink: "#f2f6f8", muted: "#8d9aa2", line: "#25292c", acc: "#B0303A", kinds: ["#C2E1F1", "#7FA6BA", "#6b7780", "#B0303A"]),
        Theme(id: "ruhe", name: "Ruhe & Violett", dark: false, bg: "#E4DAC4", surface: "#f3eee2", surface2: "#ebe3d2", ink: "#3f4a3a", muted: "#63725D", line: "#d4c9b1", acc: "#7C3CED", kinds: ["#63725D", "#B79B6A", "#9AA88F", "#7C3CED"]),
        Theme(id: "wald", name: "Wald & Kupfer", dark: true, bg: "#1F3A2E", surface: "#284638", surface2: "#315443", ink: "#EDE6D6", muted: "#a9b8ad", line: "#33523f", acc: "#C26A3D", kinds: ["#EDE6D6", "#D9A066", "#6E8F7B", "#C26A3D"]),
        Theme(id: "ozean", name: "Ozean & Koralle", dark: true, bg: "#0E1B2C", surface: "#16263b", surface2: "#1e3149", ink: "#eef3f7", muted: "#93a3b4", line: "#22364f", acc: "#FF6B57", kinds: ["#8FB8DE", "#F2B880", "#4F6A86", "#FF6B57"]),
        Theme(id: "sand", name: "Sand & Terrakotta", dark: false, bg: "#EFE6D8", surface: "#f8f3ea", surface2: "#efe6d6", ink: "#3B2A22", muted: "#7d6a5c", line: "#e0d4c1", acc: "#C1583A", kinds: ["#3B2A22", "#D99A5B", "#A08C7A", "#C1583A"]),
        Theme(id: "graphit", name: "Graphit & Lime", dark: true, bg: "#16181D", surface: "#1f2228", surface2: "#282c33", ink: "#f1f3f5", muted: "#9aa1ab", line: "#2b2f36", acc: "#A9D13E", onAcc: "#16181D", kinds: ["#C9CED6", "#E5C55A", "#5d6570", "#A9D13E"]),
        Theme(id: "gletscher", name: "Gletscher & Kobalt", dark: false, bg: "#F6F8FA", surface: "#ffffff", surface2: "#eef2f6", ink: "#2F3B45", muted: "#6b7883", line: "#e3e8ee", acc: "#2F5BEA", kinds: ["#2F5BEA", "#F2A93B", "#8A99A6", "#E5484D"]),
    ]
    static func of(_ id: String?) -> Theme { all.first { $0.id == id } ?? all[0] }

    /// Farben für das Widget
    var widgetColors: WColors {
        WColors(bg: bg, card: surface, ink: ink, muted: muted, tint: acc, on: onAcc, gym: kinds[0], akt: kinds[1], team: kinds[2], game: kinds[3])
    }
}

@MainActor
@Observable
final class Looks {
    var theme: Theme = Theme.of(UserDefaults.standard.string(forKey: "look.theme")) {
        didSet { UserDefaults.standard.set(theme.id, forKey: "look.theme") }
    }
    private var uid: String?
    private var handle: DatabaseHandle?

    func start(uid: String) {
        guard self.uid != uid else { return }
        self.uid = uid
        let ref = DB.root.child("users/\(uid)/settings/look/gym/theme")
        handle = ref.observe(.value) { [weak self] snap in
            let v = snap.value as? String
            Task { @MainActor in if let self, let v, v != self.theme.id { self.theme = Theme.of(v) } }
        }
    }

    func set(_ t: Theme) {
        theme = t
        guard let uid else { return }
        DB.root.child("users/\(uid)/settings/look/gym").merge(["theme": t.id, "v": 3])
    }
}

// MARK: - Bausteine im Apple-Stil mit den Farben des Designs

struct ThemeKey: EnvironmentKey { static let defaultValue = Theme.all[0] }
extension EnvironmentValues {
    var theme: Theme {
        get { self[ThemeKey.self] }
        set { self[ThemeKey.self] = newValue }
    }
}

/// Karte mit Fläche des Designs
struct Card<Content: View>: View {
    @Environment(\.theme) private var th
    var padding: CGFloat = 14
    @ViewBuilder var content: Content
    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(th.surfaceC, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

/// Kapsel-Knopf in der Akzentfarbe
struct PillButtonStyle: ButtonStyle {
    @Environment(\.theme) private var th
    var filled = true
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .padding(.horizontal, 16).padding(.vertical, 10)
            .foregroundStyle(filled ? th.onAccC : th.inkC)
            .background(filled ? th.accC : th.surface2C, in: Capsule())
            .opacity(configuration.isPressed ? 0.7 : 1)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
    }
}

/// Abschnittsüberschrift
struct SectionLabel: View {
    @Environment(\.theme) private var th
    let text: String
    var body: some View {
        Text(text.uppercased()).font(.caption.weight(.bold)).foregroundStyle(th.mutedC).padding(.leading, 4)
    }
}
