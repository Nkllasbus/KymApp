import Foundation
import Observation
import FirebaseDatabase
import UserNotifications
import UIKit
import WidgetKit

/// Trainingsdaten live aus Firebase (gleich wie die Webseite):
/// users/<uid>/spaces/gym → spaces/<sid>/{exercises, templates, workouts, sessions, cals, meta/activeCal}
struct CalInfo: Identifiable, Hashable { let id: String; let name: String }

@MainActor
@Observable
final class GymStore {
    var sid: String?
    var loaded = false
    var exercises: [String: Exercise] = [:]
    var templates: [String: WorkoutTemplate] = [:]
    var plan: [String: PlanItem] = [:]
    var sessions: [String: TrainingSession] = [:]
    var cals: [CalInfo] = [CalInfo(id: "main", name: "Mein Plan")]
    var activeCal: String = UserDefaults.standard.string(forKey: "gym.activeCal") ?? "main" {
        didSet { UserDefaults.standard.set(activeCal, forKey: "gym.activeCal") }
    }
    /// Pause nach jedem Satz in Sekunden (0 = aus)
    var restSeconds: Int = UserDefaults.standard.object(forKey: "gym.rest") as? Int ?? 90 {
        didSet { UserDefaults.standard.set(restSeconds, forKey: "gym.rest") }
    }
    var restEnd: Date?
    /// Farben fürs Widget (setzt die Oberfläche)
    @ObservationIgnored var widgetTheme = Theme.all[0] { didSet { syncWidget() } }

    private(set) var uid = ""
    @ObservationIgnored private var handles: [(DatabaseReference, DatabaseHandle)] = []
    @ObservationIgnored private var widgetTask: Task<Void, Never>?
    @ObservationIgnored private var lastWidget = ""
    /// Widget-Daten zuletzt erfolgreich übers Internet abgelegt
    var widgetWeb: Bool?
    private var db: DatabaseReference { DB.root }

    // MARK: Laden

    func start(uid: String) async {
        guard self.uid != uid else { return }
        self.uid = uid
        let snap = await db.child("users/\(uid)/spaces/gym").cached()
        if let s = snap?.value as? String, !s.isEmpty { attach(s) } else { loaded = true }
    }

    private func attach(_ sid: String) {
        stop()
        self.sid = sid
        let base = db.child("spaces/\(sid)")
        base.keepSynced(true)
        observe(base.child("exercises")) { s, v in s.exercises = Dictionary(uniqueKeysWithValues: DB.dict(v).compactMap { k, x in Exercise.parse(k, x).map { (k, $0) } }) }
        observe(base.child("templates")) { s, v in
            s.templates = Dictionary(uniqueKeysWithValues: DB.dict(v).compactMap { k, x in WorkoutTemplate.parse(k, x).map { (k, $0) } })
            s.syncWidget()
        }
        observe(base.child("workouts")) { s, v in
            s.plan = Dictionary(uniqueKeysWithValues: DB.dict(v).compactMap { k, x in PlanItem.parse(k, x).map { (k, $0) } })
            s.syncWidget()
        }
        observe(base.child("sessions")) { s, v in
            s.sessions = Dictionary(uniqueKeysWithValues: DB.dict(v).compactMap { k, x in TrainingSession.parse(k, x).map { (k, $0) } })
            s.loaded = true
            UIApplication.shared.isIdleTimerDisabled = s.activeSession != nil
            s.syncWidget()
        }
        observe(base.child("cals")) { s, v in
            var l: [(String, String, Double)] = DB.dict(v).compactMap { k, x in
                let c = DB.dict(x)
                if (c["gone"] as? Bool) == true { return nil }
                return (k, c["name"] as? String ?? "Kalender", DB.num(c["at"]))
            }
            if !l.contains(where: { $0.0 == "main" }) { l.append(("main", "Mein Plan", 0)) }
            s.cals = l.sorted { $0.2 < $1.2 }.map { CalInfo(id: $0.0, name: $0.1) }
        }
        observe(base.child("meta/activeCal")) { s, v in
            if let c = v as? String, !c.isEmpty, c != s.activeCal { s.activeCal = c; s.syncWidget() }
        }
    }

    private func observe(_ ref: DatabaseReference, _ apply: @escaping (GymStore, Any?) -> Void) {
        let h = ref.observe(.value, with: { [weak self] snap in
            let v = snap.value
            Task { @MainActor in if let self { apply(self, v) } }
        }, withCancel: { [weak self] _ in
            Task { @MainActor in self?.loaded = true }
        })
        handles.append((ref, h))
    }

    func reload() async {
        if let s = sid { attach(s) } else {
            let snap = await db.child("users/\(uid)/spaces/gym").cached()
            if let s = snap?.value as? String, !s.isEmpty { attach(s) }
        }
        try? await Task.sleep(nanoseconds: 400_000_000)
    }

    func stop() {
        for (r, h) in handles { r.removeObserver(withHandle: h) }
        handles = []
    }

    /// Eigenen Trainingsbereich anlegen (wie auf der Webseite)
    func createSpace() {
        let sid = DB.randomID()
        db.child("spaces/\(sid)/access/\(uid)").put("owner")
        db.child("spaces/\(sid)/meta").put(["type": "gym", "owner": uid, "createdAt": DB.nowMs])
        db.child("users/\(uid)/spaces/gym").put(sid)
        attach(sid)
    }

    private func ref(_ path: String) -> DatabaseReference? {
        guard let sid else { return nil }
        return db.child("spaces/\(sid)/\(path)")
    }

    // MARK: Abfragen

    var calName: String { cals.first { $0.id == activeCal }?.name ?? "Mein Plan" }
    /// eigene Workouts zum Auswählen (ohne Mannschaft/Spiel)
    var templateList: [WorkoutTemplate] { templates.values.filter { !$0.team && !$0.game }.sorted { $0.at < $1.at } }
    var mySessions: [TrainingSession] { sessions.values.filter { $0.by == uid } }
    var activeSession: TrainingSession? { mySessions.first { $0.start > 0 && $0.isActive } }

    func exercises(of item: PlanItem) -> [Exercise] {
        let ids = item.ex.isEmpty ? (templates[item.tpl]?.ex ?? []) : item.ex
        return ids.compactMap { exercises[$0] }
    }
    func exercises(in s: TrainingSession) -> [Exercise] {
        (s.ex ?? templates[s.tpl]?.ex ?? []).compactMap { exercises[$0] }
    }
    func title(of item: PlanItem) -> String { templates[item.tpl]?.shownTitle ?? "Workout" }
    func kind(of item: PlanItem) -> String { templates[item.tpl]?.kind ?? "gym" }
    func title(of s: TrainingSession) -> String {
        if let t = templates[s.tpl] { return t.shownTitle }
        return s.sport != nil ? Sports.name(s.sport) : "Training"
    }

    /// Termine an einem Tag im aktiven Kalender (wie onDate() der Webseite)
    func items(on day: String) -> [PlanItem] {
        plan.values.filter { item in
            guard item.cal == activeCal, item.occurs(on: day) else { return false }
            let t = templates[item.tpl]
            return !exercises(of: item).isEmpty || (t?.team ?? false) || (t?.game ?? false)
        }
        .sorted { ($0.time ?? "99") < ($1.time ?? "99") }
    }

    func done(_ item: PlanItem, on day: String) -> TrainingSession? {
        mySessions.first { !$0.isActive && $0.date == day && ($0.plan == item.id || (!item.tpl.isEmpty && $0.tpl == item.tpl)) }
    }

    /// die nächsten Termine ab heute (ohne heute bereits erledigte)
    func upcoming(limit: Int, days: Int = 21) -> [(day: String, item: PlanItem)] {
        var out: [(String, PlanItem)] = []
        var d = Gym.today
        for _ in 0..<days {
            for it in items(on: d) where done(it, on: d) == nil { out.append((d, it)) }
            if out.count >= limit { break }
            d = Gym.addDays(d, 1)
        }
        return Array(out.prefix(limit)).map { (day: $0.0, item: $0.1) }
    }

    func last(for exId: String, before: Double) -> TrainingSession? {
        mySessions.filter { !$0.isActive && $0.start < before && !$0.doneSets(exId).isEmpty }.max { $0.start < $1.start }
    }
    func setCount(_ s: TrainingSession, _ x: Exercise) -> Int {
        let lastN = last(for: x.id, before: s.start)?.doneSets(x.id).count ?? 0
        return max(s.setsFor(x.id).count, s.extra[x.id] ?? 0, x.sets ?? 0, lastN, x.isCardio ? 1 : 3)
    }
    func value(_ s: TrainingSession, _ x: Exercise, _ k: Int, reps: Bool) -> Double {
        let cur = s.setsFor(x.id)
        if k < cur.count, let v = reps ? cur[k].r : cur[k].kg { return v }
        if let l = last(for: x.id, before: s.start) {
            let ls = l.doneSets(x.id)
            let e = k < ls.count ? ls[k] : ls.last
            if let v = reps ? e?.r : e?.kg { return v }
        }
        if reps { return x.isCardio ? 20 : Double(Int(x.reps?.prefix { $0.isNumber } ?? "") ?? 10) }
        return x.kg ?? 0
    }
    func step(_ x: Exercise, reps: Bool, at v: Double) -> Double { reps ? (x.isCardio ? 5 : 1) : (v < 20 ? 1 : 2.5) }
    func lastText(_ s: TrainingSession, _ x: Exercise) -> String? {
        guard let l = last(for: x.id, before: s.start) else { return nil }
        return l.doneSets(x.id).map { x.isCardio ? "\(Int($0.r ?? 0)) min" : "\(Int($0.r ?? 0))×\(Gym.fmtKg($0.kg ?? 0)) kg" }.joined(separator: ", ")
    }

    // MARK: Training

    /// Starten wie auf der Webseite: Mannschaft ohne Übungen = Sport-Training
    func start(_ item: PlanItem) {
        guard activeSession == nil, let r = ref("sessions"), let t = templates[item.tpl] else { return }
        let id = r.childByAutoId().key ?? DB.randomID()
        var data: [String: Any] = ["date": Gym.today, "start": DB.nowMs, "by": uid, "v": 2, "plan": item.id]
        if (t.team || t.game) && t.ex.isEmpty {
            data["sport"] = t.sport ?? "fussball"
        } else {
            data["tpl"] = t.id
            if !item.ex.isEmpty { data["ex"] = item.ex }
        }
        if let s = TrainingSession.parse(id, data) { sessions[id] = s }
        r.child(id).put(data)
        UIApplication.shared.isIdleTimerDisabled = true
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    func saveSet(_ s: TrainingSession, _ x: Exercise, _ k: Int, r: Double? = nil, kg: Double? = nil, done: Bool? = nil) {
        guard var cur = sessions[s.id] else { return }
        var list = cur.sets[x.id] ?? []
        while list.count <= k { list.append(SetEntry(r: nil, kg: nil, done: false)) }
        if let r { list[k].r = r }
        if let kg { list[k].kg = kg }
        if let done { list[k].done = done }
        cur.sets[x.id] = list
        sessions[s.id] = cur
        var upd: [String: Any] = ["d": list[k].done]
        if let r = list[k].r { upd["r"] = r }
        if let kg = list[k].kg { upd["kg"] = kg }
        ref("sessions/\(s.id)/sets/\(x.id)/\(k)")?.merge(upd)
    }

    func toggleDone(_ s: TrainingSession, _ x: Exercise, _ k: Int) {
        let cur = s.setsFor(x.id)
        let wasDone = k < cur.count && cur[k].done
        let r = value(s, x, k, reps: true), kg = x.isCardio ? nil : value(s, x, k, reps: false)
        saveSet(s, x, k, r: r, kg: kg, done: !wasDone)
        if !wasDone && !x.isCardio && restSeconds > 0 { startRest() } else if wasDone { stopRest() }
    }

    func addSet(_ s: TrainingSession, _ x: Exercise) {
        let n = setCount(s, x) + 1
        sessions[s.id]?.extra[x.id] = n
        ref("sessions/\(s.id)/n/\(x.id)")?.put(n)
    }

    func endTraining(_ s: TrainingSession) {
        let end = DB.nowMs, dur = ((end - s.start) / 1000).rounded()
        var vol = 0.0
        for x in exercises(in: s) { vol += s.doneSets(x.id).reduce(0) { $0 + ($1.r ?? 0) * ($1.kg ?? 0) } }
        sessions[s.id]?.end = end
        sessions[s.id]?.dur = dur
        ref("sessions/\(s.id)")?.merge(["end": end, "dur": dur, "vol": vol.rounded()])
        stopRest()
        UIApplication.shared.isIdleTimerDisabled = false
        syncWidget()
    }

    func cancelTraining(_ s: TrainingSession) {
        sessions[s.id] = nil
        ref("sessions/\(s.id)")?.drop()
        stopRest()
        UIApplication.shared.isIdleTimerDisabled = false
    }

    func startRest() {
        restEnd = Date().addingTimeInterval(TimeInterval(restSeconds))
        let c = UNMutableNotificationContent()
        c.title = "Pause vorbei"
        c.body = "Weiter mit dem nächsten Satz 💪"
        c.sound = .default
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "gym.rest", content: c,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(max(1, restSeconds)), repeats: false)))
    }
    func stopRest() {
        restEnd = nil
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["gym.rest"])
    }

    // MARK: Plan bearbeiten

    func savePlan(id: String?, tpl: String, time: String?, dur: Int, rep: PlanRepeat) {
        let isNew = id == nil
        let id = id ?? (ref("workouts")?.childByAutoId().key ?? DB.randomID())
        var data: [String: Any] = ["tpl": tpl, "dur": dur, "rep": rep.firebase]
        if let time { data["time"] = time } else { data["time"] = NSNull() }
        if isNew {
            data["at"] = DB.nowMs
            if activeCal != "main" { data["cal"] = activeCal }
            plan[id] = PlanItem(id: id, tpl: tpl, time: time, dur: dur, rep: rep, skip: [], cal: activeCal, ex: [], at: DB.nowMs)
            ref("workouts/\(id)")?.put(data.filter { !($0.value is NSNull) })
        } else {
            if var p = plan[id] {
                if p.tpl != tpl { p.ex = []; data["ex"] = NSNull() }
                p.tpl = tpl; p.time = time; p.dur = dur; p.rep = rep
                plan[id] = p
            }
            ref("workouts/\(id)")?.merge(data)
        }
        syncWidget()
    }

    func skip(_ item: PlanItem, on day: String) {
        plan[item.id]?.skip.insert(day)
        ref("workouts/\(item.id)/skip/\(day)")?.put(true)
        syncWidget()
    }

    func deletePlan(_ item: PlanItem) {
        plan[item.id] = nil
        ref("workouts/\(item.id)")?.drop()
        syncWidget()
    }

    func setActiveCal(_ id: String) {
        activeCal = id
        ref("meta/activeCal")?.put(id)
        syncWidget()
    }

    // MARK: Widget

    /// Plan der nächsten 14 Tage in die App Group legen und das Widget neu laden
    func syncWidget() {
        widgetTask?.cancel()
        widgetTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 300_000_000)
            guard let self, !Task.isCancelled else { return }
            var days: [WDay] = []
            var d = Gym.today
            for _ in 0..<14 {
                let items = self.items(on: d).map { it in
                    WItem(n: self.title(of: it), t: it.time ?? "", dur: it.dur, k: self.kind(of: it),
                          ok: self.done(it, on: d) != nil, ex: self.exercises(of: it).count)
                }
                days.append(WDay(d: d, items: items))
                d = Gym.addDays(d, 1)
            }
            let th = self.widgetTheme
            let p = WPlan(v: 1, c: th.widgetColors, dark: th.dark, days: days)
            let j = p.json
            guard j != self.lastWidget else { return }
            self.lastWidget = j
            p.save()
            // zweiter Weg übers Internet, falls die App Group nach dem Signieren fehlt
            if let k = Shared.webKey, !self.uid.isEmpty {
                DB.root.child("widget/\(k)").setValue(["u": self.uid, "at": DB.nowMs, "j": j]) { err, _ in
                    Task { @MainActor [weak self] in
                        if err != nil { self?.lastWidget = ""; self?.widgetWeb = false } else { self?.widgetWeb = true }
                        WidgetCenter.shared.reloadAllTimelines()
                    }
                }
            }
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
}
