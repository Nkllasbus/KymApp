import WidgetKit
import SwiftUI

// MARK: - Daten (legt die App über WidgetBridge in die App Group)

let appGroup = "group.de.nkllasbus.kym"

struct WColors: Decodable {
    var bg = "#0b0b0d", card = "#1c1c1f", ink = "#f2f2f7", muted = "#8e8e93", tint = "#B0303A", on = "#ffffff"
    var gym = "#5f75ad", akt = "#bf8f4a", team = "#55896c", game = "#b5555b"
}
struct WItem: Decodable, Hashable {
    var n: String
    var t: String
    var dur: Int
    var k: String
    var ok: Bool
    var ex: Int
}
struct WDay: Decodable, Hashable {
    var d: String
    var items: [WItem]
}
struct WPlan: Decodable {
    var v: Int = 1
    var c = WColors()
    var dark = true
    var days: [WDay] = []
}

func loadPlan() -> WPlan? {
    var raw: Data?
    if let dir = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup) {
        raw = try? Data(contentsOf: dir.appendingPathComponent("plan.json"))
    }
    if raw == nil, let s = UserDefaults(suiteName: appGroup)?.string(forKey: "plan") { raw = s.data(using: .utf8) }
    guard let data = raw else { return nil }
    return try? JSONDecoder().decode(WPlan.self, from: data)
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

let isoFmt: DateFormatter = {
    let f = DateFormatter(); f.calendar = Calendar(identifier: .gregorian); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd"; return f
}()
func deFmt(_ pattern: String) -> DateFormatter {
    let f = DateFormatter(); f.locale = Locale(identifier: "de_DE"); f.dateFormat = pattern; return f
}

// Ein Termin mit Datum für die Anzeige
struct Slot: Hashable {
    var day: Date
    var item: WItem
    var start: Date? {
        let p = item.t.split(separator: ":").compactMap { Int($0) }
        guard p.count == 2 else { return nil }
        return Calendar.current.date(bySettingHour: p[0], minute: p[1], second: 0, of: day)
    }
    var end: Date? { start.map { $0.addingTimeInterval(Double(max(item.dur, 1)) * 60) } }
}

// MARK: - Zeitleiste

struct PlanEntry: TimelineEntry {
    let date: Date
    let plan: WPlan?
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> PlanEntry { PlanEntry(date: Date(), plan: samplePlan()) }
    func getSnapshot(in context: Context, completion: @escaping (PlanEntry) -> Void) {
        completion(PlanEntry(date: Date(), plan: loadPlan() ?? (context.isPreview ? samplePlan() : nil)))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<PlanEntry>) -> Void) {
        let plan = loadPlan(), now = Date(), cal = Calendar.current
        var dates: [Date] = [now]
        // nach jedem Training des Tages weiterschalten, außerdem jede Mitternacht
        if let p = plan {
            for s in slots(p, from: now, days: 2) { if let e = s.end, e > now { dates.append(e) } }
        }
        var mid = cal.startOfDay(for: now)
        for _ in 0..<7 { mid = cal.date(byAdding: .day, value: 1, to: mid)!; dates.append(mid.addingTimeInterval(5)) }
        let entries = Array(Set(dates)).sorted().map { PlanEntry(date: $0, plan: plan) }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

func slots(_ p: WPlan, from now: Date, days: Int) -> [Slot] {
    let today = Calendar.current.startOfDay(for: now)
    var out: [Slot] = []
    for d in p.days {
        guard let day = isoFmt.date(from: d.d) else { continue }
        let sd = Calendar.current.startOfDay(for: day)
        guard sd >= today, let lim = Calendar.current.date(byAdding: .day, value: days, to: today), sd < lim else { continue }
        for it in d.items { out.append(Slot(day: sd, item: it)) }
    }
    return out
}

func samplePlan() -> WPlan {
    let t = isoFmt.string(from: Date())
    let m = isoFmt.string(from: Calendar.current.date(byAdding: .day, value: 1, to: Date())!)
    let u = isoFmt.string(from: Calendar.current.date(byAdding: .day, value: 2, to: Date())!)
    var p = WPlan()
    p.days = [
        WDay(d: t, items: [WItem(n: "Oberkörper", t: "18:00", dur: 60, k: "gym", ok: false, ex: 6)]),
        WDay(d: m, items: [WItem(n: "Mannschaft", t: "19:30", dur: 90, k: "team", ok: false, ex: 0)]),
        WDay(d: u, items: [WItem(n: "Beine", t: "17:00", dur: 60, k: "gym", ok: false, ex: 5)])
    ]
    return p
}

// MARK: - Darstellung

struct Look {
    let c: WColors
    var bg: Color { Color(hex: c.bg) }
    var card: Color { Color(hex: c.card) }
    var ink: Color { Color(hex: c.ink) }
    var muted: Color { Color(hex: c.muted) }
    var tint: Color { Color(hex: c.tint) }
    func kind(_ k: String) -> Color {
        switch k { case "akt": return Color(hex: c.akt); case "team": return Color(hex: c.team); case "game": return Color(hex: c.game); default: return Color(hex: c.gym) }
    }
}

func dayLabel(_ d: Date, now: Date) -> String {
    let cal = Calendar.current
    if cal.isDate(d, inSameDayAs: now) { return "Heute" }
    if let t = cal.date(byAdding: .day, value: 1, to: now), cal.isDate(d, inSameDayAs: t) { return "Morgen" }
    return deFmt("EEEE").string(from: d)
}
func timeText(_ s: Slot) -> String {
    s.item.t.isEmpty ? "\(s.item.dur) Min." : "\(s.item.t) · \(s.item.dur) Min."
}

struct Bar: View {
    let color: Color
    var body: some View { RoundedRectangle(cornerRadius: 2, style: .continuous).fill(color).frame(width: 4) }
}

// Eine Terminzeile
struct Row: View {
    let s: Slot; let look: Look; let now: Date; var showDay = false; var compact = false
    var body: some View {
        HStack(spacing: 8) {
            Bar(color: look.kind(s.item.k))
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 4) {
                    Text(s.item.n).font(.system(size: compact ? 13 : 14, weight: .semibold)).foregroundColor(look.ink).lineLimit(1)
                    if s.item.ok { Image(systemName: "checkmark.circle.fill").font(.system(size: 11, weight: .bold)).foregroundColor(look.tint) }
                }
                Text(showDay ? "\(dayLabel(s.day, now: now)) · \(s.item.t.isEmpty ? "\(s.item.dur) Min." : s.item.t)" : timeText(s))
                    .font(.system(size: compact ? 11 : 12, weight: .medium)).foregroundColor(look.muted).lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .frame(height: compact ? 30 : 34)
        .opacity(s.item.ok ? 0.6 : 1)
    }
}

struct Header: View {
    let look: Look; let now: Date
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(deFmt("EEEE").string(from: now).uppercased()).font(.system(size: 11, weight: .bold)).foregroundColor(look.tint)
            Text(deFmt("d").string(from: now)).font(.system(size: 30, weight: .bold, design: .rounded)).foregroundColor(look.ink)
        }
    }
}

struct RestView: View {
    let look: Look
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "moon.zzz.fill").font(.system(size: 12, weight: .semibold)).foregroundColor(look.muted)
            Text("Ruhetag").font(.system(size: 14, weight: .semibold)).foregroundColor(look.muted)
        }
    }
}

struct NoData: View {
    let look: Look
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Image(systemName: "dumbbell.fill").font(.system(size: 18, weight: .semibold)).foregroundColor(look.tint)
            Spacer(minLength: 0)
            Text("Öffne die App einmal, dann erscheint hier dein Plan.").font(.system(size: 13, weight: .medium)).foregroundColor(look.ink)
        }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

struct SmallView: View {
    let p: WPlan; let now: Date; let look: Look
    var body: some View {
        let all = slots(p, from: now, days: 14)
        let today = all.filter { Calendar.current.isDate($0.day, inSameDayAs: now) }
        let next = today.first { !$0.item.ok && ($0.end ?? .distantFuture) > now } ?? today.first
        VStack(alignment: .leading, spacing: 6) {
            Header(look: look, now: now)
            Spacer(minLength: 0)
            if let s = next {
                Row(s: s, look: look, now: now)
                if today.count > 1 { Text("+\(today.count - 1) weiteres").font(.system(size: 11, weight: .medium)).foregroundColor(look.muted) }
            } else {
                RestView(look: look)
                if let n = all.first(where: { !Calendar.current.isDate($0.day, inSameDayAs: now) }) { Row(s: n, look: look, now: now, showDay: true, compact: true) }
            }
        }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

struct MediumView: View {
    let p: WPlan; let now: Date; let look: Look
    var body: some View {
        let all = slots(p, from: now, days: 14)
        let today = all.filter { Calendar.current.isDate($0.day, inSameDayAs: now) }
        let later = all.filter { !Calendar.current.isDate($0.day, inSameDayAs: now) }
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Header(look: look, now: now)
                Spacer(minLength: 0)
                Text(today.isEmpty ? "Ruhetag" : today.count == 1 ? "1 Training" : "\(today.count) Trainings")
                    .font(.system(size: 12, weight: .semibold)).foregroundColor(look.muted)
            }.frame(width: 82, alignment: .leading)
            VStack(alignment: .leading, spacing: 6) {
                ForEach(Array(today.prefix(3)), id: \.self) { Row(s: $0, look: look, now: now) }
                if today.count < 3 {
                    if !later.isEmpty { Text("ALS NÄCHSTES").font(.system(size: 10, weight: .bold)).foregroundColor(look.muted).padding(.top, today.isEmpty ? 0 : 2) }
                    ForEach(Array(later.prefix(today.isEmpty ? 3 : max(0, 2 - today.count))), id: \.self) {
                        Row(s: $0, look: look, now: now, showDay: true, compact: true)
                    }
                }
                Spacer(minLength: 0)
            }.frame(maxWidth: .infinity, alignment: .leading)
        }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

struct LargeView: View {
    let p: WPlan; let now: Date; let look: Look
    var body: some View {
        let cal = Calendar.current
        let start = cal.startOfDay(for: now)
        let week = (0..<7).map { cal.date(byAdding: .day, value: $0, to: start)! }
        let all = slots(p, from: now, days: 14)
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("Dein Plan").font(.system(size: 20, weight: .bold)).foregroundColor(look.ink)
                Spacer()
                Text(deFmt("d. MMMM").string(from: now)).font(.system(size: 13, weight: .semibold)).foregroundColor(look.muted)
            }
            // Wochenleiste mit Farbpunkten
            HStack(spacing: 0) {
                ForEach(week, id: \.self) { d in
                    let its = all.filter { cal.isDate($0.day, inSameDayAs: d) }
                    let isToday = cal.isDate(d, inSameDayAs: now)
                    VStack(spacing: 3) {
                        Text(deFmt("EEEEEE").string(from: d)).font(.system(size: 10, weight: .semibold)).foregroundColor(look.muted)
                        Text(deFmt("d").string(from: d)).font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundColor(isToday ? Color(hex: p.c.on) : look.ink)
                            .frame(width: 28, height: 28)
                            .background(Circle().fill(isToday ? look.tint : Color.clear))
                        HStack(spacing: 2) {
                            ForEach(Array(its.prefix(3).enumerated()), id: \.offset) { _, s in Circle().fill(look.kind(s.item.k)).frame(width: 5, height: 5) }
                        }.frame(height: 5)
                    }.frame(maxWidth: .infinity)
                }
            }
            .padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(look.card))
            if all.isEmpty {
                Spacer(minLength: 0)
                HStack { Spacer(); RestView(look: look); Spacer() }
                Spacer(minLength: 0)
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(Array(all.prefix(6)), id: \.self) { Row(s: $0, look: look, now: now, showDay: true) }
                }
                Spacer(minLength: 0)
            }
        }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

struct RectView: View {
    let p: WPlan; let now: Date
    var body: some View {
        let next = slots(p, from: now, days: 14).first { !$0.item.ok && ($0.end ?? .distantFuture) > now }
        VStack(alignment: .leading, spacing: 1) {
            HStack(spacing: 4) { Image(systemName: "dumbbell.fill"); Text(next.map { dayLabel($0.day, now: now) } ?? "Gym") }
                .font(.system(size: 12, weight: .bold))
            Text(next?.item.n ?? "Kein Training geplant").font(.system(size: 15, weight: .semibold)).lineLimit(1)
            if let s = next { Text(timeText(s)).font(.system(size: 12)).foregroundStyle(.secondary) }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct InlineView: View {
    let p: WPlan; let now: Date
    var body: some View {
        let next = slots(p, from: now, days: 14).first { !$0.item.ok && ($0.end ?? .distantFuture) > now }
        if let s = next {
            Text("\(Image(systemName: "dumbbell.fill")) \(s.item.n) · \(Calendar.current.isDate(s.day, inSameDayAs: now) ? (s.item.t.isEmpty ? "heute" : s.item.t) : dayLabel(s.day, now: now))")
        } else {
            Text("\(Image(systemName: "dumbbell.fill")) Kein Training geplant")
        }
    }
}

struct GymWidgetView: View {
    @Environment(\.widgetFamily) var family
    let entry: PlanEntry
    var body: some View {
        let p = entry.plan
        let look = Look(c: p?.c ?? WColors())
        Group {
            switch family {
            case .accessoryRectangular: RectView(p: p ?? WPlan(), now: entry.date)
            case .accessoryInline: InlineView(p: p ?? WPlan(), now: entry.date)
            default:
                if let p = p {
                    switch family {
                    case .systemMedium: MediumView(p: p, now: entry.date, look: look)
                    case .systemLarge: LargeView(p: p, now: entry.date, look: look)
                    default: SmallView(p: p, now: entry.date, look: look)
                    }
                } else { NoData(look: look) }
            }
        }
        .containerBackground(for: .widget) {
            if family == .accessoryRectangular || family == .accessoryInline { Color.clear } else { look.bg }
        }
    }
}

@main
struct GymWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "GymPlan", provider: Provider()) { entry in
            GymWidgetView(entry: entry)
        }
        .configurationDisplayName("Gym-Plan")
        .description("Deine nächsten Trainings.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular, .accessoryInline])
    }
}
