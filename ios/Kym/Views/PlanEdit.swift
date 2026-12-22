import SwiftUI

/// Details eines Trainings im Plan: Übungen, Starten, Bearbeiten, Löschen
struct ItemDetail: View {
    @Environment(GymStore.self) private var gym
    @Environment(\.theme) private var th
    @Environment(\.dismiss) private var dismiss
    let target: DetailTarget
    let onEdit: (String) -> Void
    let onStart: () -> Void
    @State private var askDelete = false

    var body: some View {
        NavigationStack {
            if let item = gym.plan[target.id] {
                let ex = gym.exercises(of: item)
                let done = gym.done(item, on: target.day) != nil
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack(spacing: 10) {
                            Circle().fill(th.kind(gym.kind(of: item))).frame(width: 12, height: 12)
                            Text(gym.title(of: item)).font(.title.bold()).foregroundStyle(th.inkC)
                        }
                        Text(info(item)).font(.subheadline).foregroundStyle(th.mutedC)
                        HStack(spacing: 10) {
                            if target.day == Gym.today && !done && gym.activeSession == nil {
                                Button { gym.start(item); onStart() } label: { Label("Starten", systemImage: "play.fill") }
                                    .buttonStyle(PillButtonStyle())
                            }
                            Button { onEdit(item.id) } label: { Label("Bearbeiten", systemImage: "pencil") }
                                .buttonStyle(PillButtonStyle(filled: false))
                            Button(role: .destructive) { askDelete = true } label: { Image(systemName: "trash") }
                                .buttonStyle(PillButtonStyle(filled: false))
                                .accessibilityLabel("Löschen")
                        }
                        if done {
                            Label("Erledigt", systemImage: "checkmark.circle.fill").font(.headline).foregroundStyle(th.accC)
                        }
                        if !ex.isEmpty {
                            SectionLabel(text: ex.count == 1 ? "1 Übung" : "\(ex.count) Übungen")
                            VStack(spacing: 0) {
                                ForEach(Array(ex.enumerated()), id: \.offset) { i, x in
                                    HStack(spacing: 12) {
                                        ExerciseThumb(exercise: x, size: 44)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(x.name).font(.body.weight(.semibold)).foregroundStyle(th.inkC)
                                            Text(x.detail).font(.caption).foregroundStyle(th.mutedC)
                                        }
                                        Spacer()
                                    }
                                    .padding(.vertical, 8).padding(.horizontal, 12)
                                    if i < ex.count - 1 { Divider().overlay(th.lineC).padding(.leading, 68) }
                                }
                            }
                            .background(th.surfaceC, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }
                    }
                    .padding(20)
                }
                .background(th.bgC.ignoresSafeArea())
                .confirmationDialog("Training löschen?", isPresented: $askDelete, titleVisibility: .visible) {
                    if item.rep.type != .once {
                        Button("Nur an diesem Tag", role: .destructive) { gym.skip(item, on: target.day); dismiss() }
                        Button("Alle Termine", role: .destructive) { gym.deletePlan(item); dismiss() }
                    } else {
                        Button("Löschen", role: .destructive) { gym.deletePlan(item); dismiss() }
                    }
                }
            } else {
                ContentUnavailableView("Nicht mehr im Plan", systemImage: "calendar.badge.minus")
            }
        }
    }

    private func info(_ item: PlanItem) -> String {
        var p = [Gym.dayTitle(target.day)]
        if let t = item.time { p.append(t) }
        p.append("\(item.dur) Min.")
        p.append(item.rep.text)
        return p.joined(separator: " · ")
    }
}

/// Training planen oder ändern (iOS-Stil: Abbrechen · Titel · Sichern)
struct PlanEditView: View {
    @Environment(GymStore.self) private var gym
    @Environment(\.theme) private var th
    @Environment(\.dismiss) private var dismiss
    let target: EditTarget

    enum Rep: String, CaseIterable, Identifiable {
        case once = "Nie", week = "Jede Woche", w2 = "Alle 2 Wochen", w3 = "Alle 3 Wochen", w4 = "Alle 4 Wochen", days = "Alle … Tage"
        var id: String { rawValue }
    }

    @State private var tpl = ""
    @State private var date = Date()
    @State private var hasTime = true
    @State private var time = Calendar.current.date(bySettingHour: 18, minute: 0, second: 0, of: Date()) ?? Date()
    @State private var dur = 60
    @State private var rep: Rep = .week
    @State private var days: Set<Int> = []
    @State private var every = 2
    @State private var ends = false
    @State private var until = Date().addingTimeInterval(86400 * 56)
    @State private var ready = false

    private var choices: [WorkoutTemplate] {
        var l = gym.templateList
        if let cur = gym.templates[tpl], !l.contains(where: { $0.id == cur.id }) { l.insert(cur, at: 0) }
        return l
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    if choices.isEmpty {
                        Text("Leg zuerst ein Workout an (auf der Webseite unter Workouts).").foregroundStyle(th.mutedC)
                    } else {
                        Picker("Workout", selection: $tpl) {
                            ForEach(choices) { t in Text(t.shownTitle).tag(t.id) }
                        }
                    }
                }
                Section {
                    DatePicker("Datum", selection: $date, displayedComponents: .date)
                        .environment(\.locale, Locale(identifier: "de_DE"))
                    Toggle("Uhrzeit", isOn: $hasTime)
                    if hasTime {
                        DatePicker("Beginn", selection: $time, displayedComponents: .hourAndMinute)
                            .environment(\.locale, Locale(identifier: "de_DE"))
                    }
                    Stepper("Dauer: \(dur) Min.", value: $dur, in: 10...240, step: 5)
                }
                Section {
                    Picker("Wiederholen", selection: $rep) { ForEach(Rep.allCases) { Text($0.rawValue).tag($0) } }
                    if [.week, .w2, .w3, .w4].contains(rep) {
                        HStack(spacing: 6) {
                            ForEach(0..<7, id: \.self) { i in
                                let on = days.contains(i)
                                Button { if on { days.remove(i) } else { days.insert(i) } } label: {
                                    Text(Gym.dayShort[i]).font(.subheadline.weight(.semibold))
                                        .frame(maxWidth: .infinity).padding(.vertical, 8)
                                        .foregroundStyle(on ? th.onAccC : th.inkC)
                                        .background(on ? th.accC : th.surface2C, in: Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    if rep == .days { Stepper("Alle \(every) Tage", value: $every, in: 1...30) }
                    if rep != .once {
                        Toggle("Endet", isOn: $ends)
                        if ends {
                            DatePicker("Am", selection: $until, in: date..., displayedComponents: .date)
                                .environment(\.locale, Locale(identifier: "de_DE"))
                        }
                    }
                }
                if let id = target.pid, let item = gym.plan[id] {
                    Section {
                        Button("Aus dem Plan nehmen", role: .destructive) { gym.deletePlan(item); dismiss() }
                            .frame(maxWidth: .infinity)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(th.bgC.ignoresSafeArea())
            .navigationTitle(target.pid == nil ? "Training planen" : "Plan ändern")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(target.pid == nil ? "Hinzufügen" : "Sichern") { save() }.bold().disabled(tpl.isEmpty)
                }
            }
            .onAppear(perform: load)
            .onChange(of: date) { _, d in if !ready { return }; if days.count <= 1 { days = [Gym.weekday(Gym.iso(d))] } }
        }
    }

    private func load() {
        defer { DispatchQueue.main.async { ready = true } }
        date = Gym.date(target.day)
        days = [Gym.weekday(target.day)]
        guard let id = target.pid, let item = gym.plan[id] else {
            tpl = gym.templateList.first?.id ?? ""
            return
        }
        tpl = item.tpl
        dur = item.dur
        hasTime = item.time != nil
        if let t = item.time {
            let p = t.split(separator: ":").compactMap { Int($0) }
            if p.count == 2 { time = Calendar.current.date(bySettingHour: p[0], minute: p[1], second: 0, of: Date()) ?? time }
        }
        let r = item.rep
        switch r.type {
        case .once: rep = .once; date = Gym.date(r.date)
        case .weekly:
            rep = r.wn == 2 ? .w2 : r.wn == 3 ? .w3 : r.wn >= 4 ? .w4 : .week
            days = Set(r.days)
            if !r.start.isEmpty { date = Gym.date(r.start) }
        case .every: rep = .days; every = r.n; if !r.start.isEmpty { date = Gym.date(r.start) }
        }
        if let u = r.until, !u.isEmpty { ends = true; until = Gym.date(u) }
    }

    private func save() {
        let d = Gym.iso(date)
        var r: PlanRepeat
        switch rep {
        case .once: r = PlanRepeat(type: .once, date: d)
        case .days: r = PlanRepeat(type: .every, n: every, start: d)
        default:
            let wn = rep == .w2 ? 2 : rep == .w3 ? 3 : rep == .w4 ? 4 : 1
            r = PlanRepeat(type: .weekly, days: days.isEmpty ? [Gym.weekday(d)] : days.sorted(), wn: wn, start: d)
        }
        if ends && rep != .once { r.until = Gym.iso(until) }
        let f = DateFormatter(); f.dateFormat = "HH:mm"; f.locale = Locale(identifier: "en_US_POSIX")
        gym.savePlan(id: target.pid, tpl: tpl, time: hasTime ? f.string(from: time) : nil, dur: dur, rep: r)
        dismiss()
    }
}

/// Vorschaubild einer Übung: Gemini-Animation, sonst Foto, sonst Emoji der Muskelgruppe
struct ExerciseThumb: View {
    @Environment(\.theme) private var th
    let exercise: Exercise
    var size: CGFloat = 46

    var body: some View {
        AsyncImage(url: exercise.imageURL(animated: true)) { phase in
            if let img = phase.image {
                img.resizable().scaledToFit()
            } else if case .failure = phase {
                AsyncImage(url: exercise.imageURL(animated: false)) { p2 in
                    if let i2 = p2.image { i2.resizable().scaledToFill() } else { placeholder }
                }
            } else {
                placeholder
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private var placeholder: some View {
        ZStack { th.surface2C; Text(MuscleGroup.of(exercise.group).emoji).font(.system(size: size * 0.45)) }
    }
}
