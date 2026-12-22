import SwiftUI

/// Laufendes Training im Vollbild: Sätze abhaken, Werte anpassen, Pausentimer
struct TrainingView: View {
    @Environment(GymStore.self) private var store
    @Environment(\.theme) private var th
    @Environment(\.dismiss) private var dismiss
    @State private var confirmEnd = false
    @State private var confirmCancel = false
    @State private var summary: TrainingSession?
    @State private var tick = 0

    var body: some View {
        NavigationStack {
            Group {
                if let s = store.activeSession {
                    ScrollView {
                        VStack(spacing: 14) {
                            TimelineView(.periodic(from: .now, by: 1)) { _ in
                                Text(Gym.fmtDur((DB.nowMs - s.start) / 1000))
                                    .font(.system(size: 44, weight: .bold, design: .rounded).monospacedDigit()).foregroundStyle(th.inkC)
                                    .frame(maxWidth: .infinity)
                            }
                            if s.sport == nil { RestBar() }
                            ForEach(store.exercises(in: s)) { x in
                                ExerciseSetsCard(session: s, exercise: x, tick: $tick)
                            }
                            Button {
                                let any = store.exercises(in: s).contains { !s.doneSets($0.id).isEmpty }
                                if any || s.sport != nil { finish(s) } else { confirmEnd = true }
                            } label: {
                                Text("Training beenden").bold().frame(maxWidth: .infinity).padding(.vertical, 8)
                            }
                            .buttonStyle(PillButtonStyle())
                            .padding(.top, 6)
                            Button("Training abbrechen (nicht speichern)", role: .destructive) { confirmCancel = true }
                                .font(.subheadline)
                        }
                        .padding(16)
                    }
                    .background(th.bgC.ignoresSafeArea())
                    .navigationTitle(store.title(of: s))
                    .confirmationDialog("Noch kein Satz abgehakt – trotzdem beenden?", isPresented: $confirmEnd, titleVisibility: .visible) {
                        Button("Beenden") { finish(s) }
                    }
                    .confirmationDialog("Training abbrechen? Es wird nicht gespeichert.", isPresented: $confirmCancel, titleVisibility: .visible) {
                        Button("Abbrechen und verwerfen", role: .destructive) { store.cancelTraining(s); dismiss() }
                    }
                } else if summary != nil {
                    VStack(spacing: 14) {
                        Image(systemName: "checkmark.circle.fill").font(.system(size: 64)).foregroundStyle(th.accC)
                        Text("Training gespeichert").font(.title2.bold()).foregroundStyle(th.inkC)
                        Button("Fertig") { dismiss() }.buttonStyle(PillButtonStyle())
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(th.bgC.ignoresSafeArea())
                } else {
                    ContentUnavailableView("Kein Training aktiv", systemImage: "dumbbell").onAppear { dismiss() }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { Image(systemName: "chevron.down") }
                        .accessibilityLabel("Minimieren")
                }
            }
            .sensoryFeedback(.impact(weight: .light), trigger: tick)
        }
        .tint(th.accC)
    }

    private func finish(_ s: TrainingSession) {
        store.endTraining(s)
        summary = store.sessions[s.id] ?? s
    }
}

/// Pause nach dem Satz: Countdown und Auswahl der Pausenlänge
struct RestBar: View {
    @Environment(GymStore.self) private var store
    @Environment(\.theme) private var th

    var body: some View {
        VStack(spacing: 10) {
            if let end = store.restEnd {
                TimelineView(.periodic(from: .now, by: 1)) { ctx in
                    let left = end.timeIntervalSince(ctx.date)
                    HStack {
                        Image(systemName: "timer")
                        Text(left > 0 ? "Pause: \(Gym.fmtDur(left))" : "Pause vorbei – weiter geht's!")
                            .font(.headline.monospacedDigit())
                        Spacer()
                        Button("Überspringen") { store.stopRest() }.font(.subheadline)
                    }
                    .padding(12)
                    .foregroundStyle(left > 0 ? th.inkC : Color.green)
                    .background(th.surfaceC, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
            }
            HStack(spacing: 6) {
                Text("Pause").font(.subheadline).foregroundStyle(th.mutedC)
                ForEach([60, 90, 120, 180, 0], id: \.self) { v in
                    Button(v == 0 ? "aus" : Gym.fmtDur(Double(v))) { store.restSeconds = v }
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .foregroundStyle(store.restSeconds == v ? th.onAccC : th.inkC)
                        .background(store.restSeconds == v ? th.accC : th.surface2C, in: Capsule())
                        .buttonStyle(.plain)
                }
            }
        }
    }
}

struct ExerciseSetsCard: View {
    @Environment(GymStore.self) private var store
    @Environment(\.theme) private var th
    let session: TrainingSession
    let exercise: Exercise
    @Binding var tick: Int

    var body: some View {
        let s = store.sessions[session.id] ?? session
        let n = store.setCount(s, exercise)
        let cur = s.setsFor(exercise.id)
        let doneN = cur.filter(\.done).count
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                ExerciseThumb(exercise: exercise)
                VStack(alignment: .leading, spacing: 2) {
                    Text(exercise.name).font(.headline).foregroundStyle(th.inkC)
                    Text(store.lastText(s, exercise).map { "Letztes Mal: \($0)" } ?? "Zum ersten Mal – pass die Werte an und hak jeden Satz ab.")
                        .font(.caption).foregroundStyle(th.mutedC)
                }
                Spacer()
                Text("\(doneN)/\(n)").font(.subheadline.monospacedDigit().weight(.semibold))
                    .foregroundStyle(doneN >= n ? th.accC : th.mutedC)
            }
            HStack {
                Text("Satz").frame(width: 40, alignment: .leading)
                Text(exercise.isCardio ? "Minuten" : "Wdh.").frame(maxWidth: .infinity)
                if !exercise.isCardio { Text("kg").frame(maxWidth: .infinity) }
            }
            .font(.caption.weight(.semibold)).foregroundStyle(th.mutedC)
            ForEach(0..<n, id: \.self) { k in
                let done = k < cur.count && cur[k].done
                HStack(spacing: 8) {
                    Button {
                        store.toggleDone(s, exercise, k); tick += 1
                    } label: {
                        ZStack {
                            Circle().fill(done ? th.accC : th.surface2C).frame(width: 36, height: 36)
                            if done { Image(systemName: "checkmark").font(.subheadline.bold()).foregroundStyle(th.onAccC) }
                            else { Text("\(k + 1)").font(.subheadline.weight(.semibold)).foregroundStyle(th.inkC) }
                        }
                    }
                    .buttonStyle(.plain)
                    .frame(width: 40, alignment: .leading)
                    ValueStepper(session: s, exercise: exercise, k: k, reps: true)
                    if !exercise.isCardio {
                        ValueStepper(session: s, exercise: exercise, k: k, reps: false)
                    }
                }
                .opacity(done ? 0.75 : 1)
            }
            Button { store.addSet(s, exercise) } label: { Label("Satz", systemImage: "plus") }
                .font(.subheadline.weight(.semibold))
        }
        .padding(14)
        .background(th.surfaceC, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

/// − Wert + (Wiederholungen oder Gewicht)
struct ValueStepper: View {
    @Environment(GymStore.self) private var store
    @Environment(\.theme) private var th
    let session: TrainingSession
    let exercise: Exercise
    let k: Int
    let reps: Bool
    @State private var text = ""
    @FocusState private var focused: Bool

    private var value: Double { store.value(session, exercise, k, reps: reps) }

    var body: some View {
        HStack(spacing: 4) {
            Button { change(-1) } label: { Image(systemName: "minus").frame(width: 28, height: 32) }
            TextField("", text: $text)
                .multilineTextAlignment(.center)
                .keyboardType(reps ? .numberPad : .decimalPad)
                .font(.body.monospacedDigit().weight(.semibold))
                .focused($focused)
                .frame(minWidth: 36)
                .onSubmit(commit)
                .onChange(of: focused) { if !focused { commit() } }
            Button { change(1) } label: { Image(systemName: "plus").frame(width: 28, height: 32) }
        }
        .buttonStyle(.plain)
        .foregroundStyle(th.inkC)
        .padding(.horizontal, 4)
        .background(th.surface2C, in: Capsule())
        .frame(maxWidth: .infinity)
        .onAppear { text = format(value) }
        .onChange(of: value) { if !focused { text = format(value) } }
    }

    private func format(_ v: Double) -> String { reps ? String(Int(v)) : Gym.fmtKg(v) }

    private func change(_ d: Double) {
        let v = value, nv = max(0, ((v + d * store.step(exercise, reps: reps, at: v)) * 100).rounded() / 100)
        save(nv); text = format(nv)
    }

    private func commit() {
        guard let v = Double(text.replacingOccurrences(of: ",", with: ".")), v >= 0 else { text = format(value); return }
        save(v)
    }

    private func save(_ v: Double) {
        if reps { store.saveSet(session, exercise, k, r: v) } else { store.saveSet(session, exercise, k, kg: v) }
    }
}
