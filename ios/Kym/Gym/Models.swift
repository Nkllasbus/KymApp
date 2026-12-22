import Foundation
import SwiftUI

/// Muskelgruppen wie auf der Webseite (gym.html → GROUPS)
struct MuscleGroup: Identifiable, Hashable {
    let id: String
    let name: String
    let emoji: String

    static let all: [MuscleGroup] = [
        .init(id: "brust", name: "Brust", emoji: "🏋️"), .init(id: "ruecken", name: "Rücken", emoji: "🧗"),
        .init(id: "schulter", name: "Schultern", emoji: "🙆"), .init(id: "bizeps", name: "Bizeps", emoji: "💪"),
        .init(id: "trizeps", name: "Trizeps", emoji: "🦾"), .init(id: "bauch", name: "Bauch", emoji: "🔥"),
        .init(id: "quads", name: "Oberschenkel vorne", emoji: "🦵"), .init(id: "hams", name: "Oberschenkel hinten", emoji: "🦵"),
        .init(id: "po", name: "Po", emoji: "🍑"), .init(id: "waden", name: "Waden", emoji: "🦶"),
        .init(id: "unterarme", name: "Unterarme", emoji: "✊"), .init(id: "cardio", name: "Cardio", emoji: "🏃"),
    ]
    static func of(_ id: String) -> MuscleGroup { all.first { $0.id == id } ?? all[0] }
    static func index(_ id: String) -> Int { all.firstIndex { $0.id == id } ?? 99 }
}

/// Übung (spaces/<gym>/exercises/<id>): {name, group, sets, reps, kg, img, at}
struct Exercise: Identifiable, Hashable {
    let id: String
    var name: String
    var group: String
    var sets: Int?
    var reps: String?
    var kg: Double?
    var img: String?

    var isCardio: Bool { group == "cardio" }
    var detail: String {
        var p: [String] = []
        if sets != nil || reps != nil { p.append("\(sets.map(String.init) ?? "?") × \(reps ?? "?")") }
        if let kg, kg > 0 { p.append("\(Gym.fmtKg(kg)) kg") }
        return p.isEmpty ? MuscleGroup.of(group).name : p.joined(separator: " · ")
    }
    /// Gemini-Animation (wie auf der Webseite), sonst Startfoto
    func imageURL(animated: Bool) -> URL? {
        guard let img, !img.isEmpty else { return nil }
        let e = img.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? img
        return URL(string: animated ? "https://nkllasbus.github.io/KymApp/gym-anim/\(e).webp" : "https://nkllasbus.github.io/KymApp/gym-img/\(e)-1.jpg")
    }

    static func parse(_ id: String, _ raw: Any?) -> Exercise? {
        let v = DB.dict(raw)
        guard let name = v["name"] as? String, !name.isEmpty else { return nil }
        let s = DB.num(v["sets"]), kg = DB.num(v["kg"])
        let reps: String? = (v["reps"] as? String) ?? ((v["reps"] as? NSNumber).map { $0.stringValue })
        return Exercise(id: id, name: name, group: v["group"] as? String ?? "brust", sets: s > 0 ? Int(s) : nil,
                        reps: reps, kg: kg > 0 ? kg : nil, img: v["img"] as? String)
    }
}

/// Workout-Vorlage (templates/<id>): {title, ex:[ids], at, team, game, akt, sport}
struct WorkoutTemplate: Identifiable, Hashable {
    let id: String
    var title: String
    var ex: [String]
    var at: Double
    var team = false
    var game = false
    var akt = false
    var sport: String?

    /// Art für Farben: game / team / akt / gym
    var kind: String { game ? "game" : team ? "team" : akt ? "akt" : "gym" }
    var shownTitle: String { game ? "Spiel" : team ? "Mannschaft" : title }

    static func parse(_ id: String, _ raw: Any?) -> WorkoutTemplate? {
        let v = DB.dict(raw)
        guard let title = v["title"] as? String, !title.isEmpty else { return nil }
        return WorkoutTemplate(id: id, title: title, ex: Gym.stringList(v["ex"]), at: DB.num(v["at"]),
                               team: v["team"] as? Bool ?? false, game: v["game"] as? Bool ?? false, akt: v["akt"] as? Bool ?? false,
                               sport: v["sport"] as? String)
    }
}

/// Wiederholung eines Plan-Eintrags (rep): {type once|weekly|every, date, days, wn, n, start, until}
struct PlanRepeat: Hashable {
    enum Kind: String { case once, weekly, every }
    var type: Kind
    var date = ""
    var days: [Int] = []
    var wn = 1
    var n = 2
    var start = ""
    var until: String?

    var text: String {
        switch type {
        case .once: return "einmalig"
        case .weekly:
            let d = days.sorted()
            let pre = wn > 1 ? "alle \(wn) Wochen " : ""
            if d.count == 7 { return pre + "jeden Tag" }
            return pre + (d.isEmpty ? "wöchentlich" : (wn > 1 ? "" : "jeden ") + d.map { Gym.dayShort[$0] }.joined(separator: ", "))
        case .every: return n == 1 ? "jeden Tag" : "alle \(n) Tage"
        }
    }

    var firebase: [String: Any] {
        var r: [String: Any] = ["type": type.rawValue]
        switch type {
        case .once: r["date"] = date
        case .weekly:
            r["days"] = days.sorted()
            if wn > 1 { r["wn"] = wn; r["start"] = start }
        case .every: r["n"] = n; r["start"] = start
        }
        if let until, type != .once { r["until"] = until }
        return r
    }

    static func parse(_ raw: Any?) -> PlanRepeat? {
        let r = DB.dict(raw)
        guard let t = Kind(rawValue: r["type"] as? String ?? "") else { return nil }
        let wn = Int(DB.num(r["wn"])), n = Int(DB.num(r["n"]))
        return PlanRepeat(type: t, date: r["date"] as? String ?? "", days: Gym.intList(r["days"]), wn: max(1, wn),
                          n: n > 0 ? n : 2, start: r["start"] as? String ?? "", until: r["until"] as? String)
    }
}

/// Eintrag im Plan (workouts/<id>): {tpl, time, dur, rep, skip, cal, ex, at, …}
struct PlanItem: Identifiable, Hashable {
    let id: String
    var tpl: String
    var time: String?
    var dur: Int
    var rep: PlanRepeat
    var skip: Set<String>
    var cal: String
    var ex: [String]
    var at: Double

    /// wie occurs() auf der Webseite
    func occurs(on day: String) -> Bool {
        if skip.contains(day) { return false }
        let r = rep
        if r.type == .once { return r.date == day }
        if let u = r.until, !u.isEmpty, day > u { return false }
        switch r.type {
        case .weekly:
            guard r.days.contains(Gym.weekday(day)) else { return false }
            if r.wn > 1 {
                let s = r.start.isEmpty ? day : r.start
                let w0 = Gym.dayNumber(s) - Gym.weekday(s)
                let wk = Int(floor(Double(Gym.dayNumber(day) - w0) / 7))
                return wk >= 0 && wk % r.wn == 0
            }
            return true
        case .every:
            let s = r.start.isEmpty ? day : r.start
            let d = Gym.dayNumber(day) - Gym.dayNumber(s)
            return d >= 0 && d % max(1, r.n) == 0
        case .once: return false
        }
    }

    static func parse(_ id: String, _ raw: Any?) -> PlanItem? {
        let v = DB.dict(raw)
        guard let tpl = v["tpl"] as? String, let rep = PlanRepeat.parse(v["rep"]) else { return nil }
        let t = v["time"] as? String, dur = Int(DB.num(v["dur"]))
        let skip = Set(DB.dict(v["skip"]).compactMap { k, x in (x as? Bool) == false ? nil : k })
        return PlanItem(id: id, tpl: tpl, time: (t?.count == 5) ? t : nil, dur: dur > 0 ? dur : 60, rep: rep, skip: skip,
                        cal: (v["cal"] as? String) ?? "main", ex: Gym.stringList(v["ex"]), at: DB.num(v["at"]))
    }
}

/// Ein Satz: Wiederholungen (bei Cardio Minuten), Gewicht, erledigt
struct SetEntry: Hashable {
    var r: Double?
    var kg: Double?
    var done: Bool
}

/// Training (sessions/<id>): {tpl | sport, plan, date, start, end, dur, by, v:2, sets, n, ex, vol, kcal}
struct TrainingSession: Identifiable, Hashable {
    let id: String
    var tpl: String
    var sport: String?
    var plan: String?
    var date: String
    var start: Double
    var end: Double?
    var dur: Double
    var by: String
    var v2: Bool
    var sets: [String: [SetEntry]]
    var extra: [String: Int]
    var ex: [String]?

    var isActive: Bool { end == nil }

    func setsFor(_ exId: String) -> [SetEntry] { sets[exId] ?? [] }
    func doneSets(_ exId: String) -> [SetEntry] { setsFor(exId).filter { ($0.r ?? 0) > 0 && ($0.done || !v2) } }

    static func parse(_ id: String, _ raw: Any?) -> TrainingSession? {
        let v = DB.dict(raw)
        guard let by = v["by"] as? String else { return nil }
        let v2 = DB.num(v["v"]) == 2
        var sets: [String: [SetEntry]] = [:]
        for (exId, rawSets) in DB.dict(v["sets"]) {
            var list: [Int: SetEntry] = [:]
            let pairs: [(Int, Any)]
            if let arr = rawSets as? [Any] { pairs = arr.enumerated().map { ($0.offset, $0.element) } }
            else { pairs = DB.dict(rawSets).compactMap { k, x in Int(k).map { ($0, x) } } }
            for (k, x) in pairs {
                let s = DB.dict(x)
                if s.isEmpty { continue }
                list[k] = SetEntry(r: s["r"].map { DB.num($0) }, kg: s["kg"].map { DB.num($0) }, done: (s["d"] as? Bool) ?? false)
            }
            if let maxK = list.keys.max() { sets[exId] = (0...maxK).map { list[$0] ?? SetEntry(r: nil, kg: nil, done: false) } }
        }
        var extra: [String: Int] = [:]
        for (k, n) in DB.dict(v["n"]) { extra[k] = Int(DB.num(n)) }
        let endV = DB.num(v["end"])
        return TrainingSession(id: id, tpl: v["tpl"] as? String ?? "", sport: v["sport"] as? String, plan: v["plan"] as? String,
                               date: v["date"] as? String ?? "", start: DB.num(v["start"]), end: endV > 0 ? endV : nil,
                               dur: DB.num(v["dur"]), by: by, v2: v2, sets: sets, extra: extra,
                               ex: v["ex"] == nil ? nil : Gym.stringList(v["ex"]))
    }
}

/// Sportarten (Auszug aus SPORTS der Webseite) für Titel von Sport-Trainings
enum Sports {
    static let names: [String: String] = [
        "fussball": "Fußball", "basketball": "Basketball", "handball": "Handball", "football": "American Football", "tennis": "Tennis",
        "laufen": "Laufen", "gehen": "Gehen", "wandern": "Wandern", "rad": "Radfahren", "schwimmen": "Schwimmen", "yoga": "Yoga",
        "hiit": "HIIT", "dehnen": "Dehnen", "volleyball": "Volleyball", "boxen": "Boxen",
    ]
    static func name(_ id: String?) -> String { id.flatMap { names[$0] } ?? "Sport" }
}

/// Hilfsfunktionen
enum Gym {
    static let dayShort = ["Mo", "Di", "Mi", "Do", "Fr", "Sa", "So"]
    static let dayLong = ["Montag", "Dienstag", "Mittwoch", "Donnerstag", "Freitag", "Samstag", "Sonntag"]

    static func fmtKg(_ v: Double) -> String {
        let r = (v * 10).rounded() / 10
        return r == r.rounded() ? String(Int(r)) : String(format: "%.1f", r).replacingOccurrences(of: ".", with: ",")
    }
    static func fmtDur(_ sec: Double) -> String {
        let s = max(0, Int(sec.rounded()))
        let h = s / 3600, m = s % 3600 / 60, x = s % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, x) : String(format: "%d:%02d", m, x)
    }

    static let isoFormatter: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()
    static func iso(_ d: Date) -> String { isoFormatter.string(from: d) }
    static func date(_ s: String) -> Date { isoFormatter.date(from: s) ?? Date() }
    static func addDays(_ s: String, _ n: Int) -> String { iso(Calendar.current.date(byAdding: .day, value: n, to: date(s)) ?? Date()) }
    /// 0 = Montag
    static func weekday(_ s: String) -> Int { (Calendar(identifier: .gregorian).component(.weekday, from: date(s)) + 5) % 7 }
    static func dayNumber(_ s: String) -> Int {
        let p = s.split(separator: "-").compactMap { Int($0) }
        guard p.count == 3 else { return 0 }
        var c = DateComponents(); c.year = p[0]; c.month = p[1]; c.day = p[2]
        var cal = Calendar(identifier: .gregorian); cal.timeZone = TimeZone(identifier: "UTC")!
        return Int(((cal.date(from: c)?.timeIntervalSince1970 ?? 0) / 86400).rounded())
    }
    static func monday(of s: String) -> String { addDays(s, -weekday(s)) }
    static var today: String { iso(Date()) }

    static func dayTitle(_ s: String) -> String {
        if s == today { return "Heute" }
        if s == addDays(today, 1) { return "Morgen" }
        if s == addDays(today, -1) { return "Gestern" }
        let f = DateFormatter(); f.locale = Locale(identifier: "de_DE"); f.dateFormat = "EEEE, d. MMMM"
        return f.string(from: date(s))
    }

    static func stringList(_ raw: Any?) -> [String] {
        if let a = raw as? [Any] { return a.compactMap { $0 as? String } }
        return DB.dict(raw).sorted { (Int($0.key) ?? 0) < (Int($1.key) ?? 0) }.compactMap { $0.value as? String }
    }
    static func intList(_ raw: Any?) -> [Int] {
        if let a = raw as? [Any] { return a.compactMap { ($0 as? NSNumber)?.intValue } }
        return DB.dict(raw).sorted { (Int($0.key) ?? 0) < (Int($1.key) ?? 0) }.compactMap { ($0.value as? NSNumber)?.intValue }
    }
}
