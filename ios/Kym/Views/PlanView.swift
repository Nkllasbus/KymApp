import SwiftUI

/// Plan: Kalendername, Wochenleiste mit Farbpunkten, gewählter Tag, als Nächstes
struct PlanView: View {
    @Environment(GymStore.self) private var gym
    @Environment(Session.self) private var session
    @Environment(\.theme) private var th
    @State private var sel = Gym.today
    @State private var editing: EditTarget?
    @State private var detail: DetailTarget?
    @State private var showProfile = false
    @State private var showTraining = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    if gym.loaded && gym.sid == nil {
                        Card {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("Noch kein Plan").font(.headline).foregroundStyle(th.inkC)
                                Button("Plan anlegen") { gym.createSpace() }.buttonStyle(PillButtonStyle())
                            }
                        }
                    } else {
                        if let a = gym.activeSession { ActiveBanner(session: a) { showTraining = true } }
                        WeekStrip(sel: $sel)
                        DayCard(day: sel, onOpen: { detail = DetailTarget(day: sel, id: $0.id) }, onAdd: { editing = EditTarget(pid: nil, day: sel) })
                        NextList(sel: $sel)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 30)
            }
            .background(th.bgC.ignoresSafeArea())
            .scrollIndicators(.hidden)
            .refreshable { await gym.reload() }
            .toolbar(.hidden, for: .navigationBar)
        }
        .sheet(item: $editing) { t in PlanEditView(target: t).presentationDragIndicator(.visible) }
        .sheet(item: $detail) { d in
            ItemDetail(target: d, onEdit: { id in detail = nil; DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { editing = EditTarget(pid: id, day: d.day) } },
                       onStart: { detail = nil; DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { showTraining = true } })
                .presentationDetents([.medium, .large]).presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showProfile) { ProfileView().presentationDragIndicator(.visible) }
        .fullScreenCover(isPresented: $showTraining) { TrainingView() }
        .sensoryFeedback(.selection, trigger: sel)
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 10) {
            Menu {
                ForEach(gym.cals) { c in
                    Button { gym.setActiveCal(c.id) } label: {
                        if c.id == gym.activeCal { Label(c.name, systemImage: "checkmark") } else { Text(c.name) }
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Text(gym.calName).font(.system(size: 32, weight: .bold)).foregroundStyle(th.inkC).lineLimit(1).minimumScaleFactor(0.7)
                    if gym.cals.count > 1 { Image(systemName: "chevron.down").font(.system(size: 15, weight: .bold)).foregroundStyle(th.mutedC) }
                }
            }
            Spacer()
            Button { editing = EditTarget(pid: nil, day: sel) } label: {
                Image(systemName: "plus").font(.system(size: 17, weight: .semibold)).foregroundStyle(th.inkC)
                    .frame(width: 38, height: 38).background(th.surfaceC, in: Circle())
            }
            .accessibilityLabel("Training planen")
            Button { showProfile = true } label: {
                Text(String(session.name.prefix(1)).uppercased())
                    .font(.system(size: 16, weight: .bold)).foregroundStyle(th.onAccC)
                    .frame(width: 38, height: 38).background(th.accC, in: Circle())
            }
            .accessibilityLabel("Profil")
        }
        .padding(.top, 8)
    }
}

struct EditTarget: Identifiable, Hashable { let pid: String?; let day: String; var id: String { (pid ?? "neu") + day } }
struct DetailTarget: Identifiable, Hashable { let day: String; let id: String }

/// Laufendes Training oben
struct ActiveBanner: View {
    @Environment(GymStore.self) private var gym
    @Environment(\.theme) private var th
    let session: TrainingSession
    let open: () -> Void
    var body: some View {
        Button(action: open) {
            HStack(spacing: 12) {
                Image(systemName: "figure.strengthtraining.traditional").font(.title3).foregroundStyle(th.onAccC)
                VStack(alignment: .leading, spacing: 2) {
                    Text(gym.title(of: session)).font(.headline).foregroundStyle(th.onAccC)
                    TimelineView(.periodic(from: .now, by: 1)) { _ in
                        Text("Läuft · \(Gym.fmtDur((DB.nowMs - session.start) / 1000))").font(.subheadline.monospacedDigit()).foregroundStyle(th.onAccC.opacity(0.85))
                    }
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(th.onAccC)
            }
            .padding(16)
            .background(th.accC, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

/// Wochenleiste Mo–So mit Farbpunkten je Art, wischen = Woche wechseln
struct WeekStrip: View {
    @Environment(GymStore.self) private var gym
    @Environment(\.theme) private var th
    @Binding var sel: String

    var body: some View {
        let mon = Gym.monday(of: sel)
        let days = (0..<7).map { Gym.addDays(mon, $0) }
        VStack(spacing: 10) {
            HStack {
                Button { sel = Gym.addDays(sel, -7) } label: { Image(systemName: "chevron.left") }
                Spacer()
                Text(rangeText(mon)).font(.subheadline.weight(.semibold)).foregroundStyle(th.mutedC)
                if mon != Gym.monday(of: Gym.today) {
                    Button("Heute") { sel = Gym.today }.font(.caption.weight(.bold)).foregroundStyle(th.accC)
                }
                Spacer()
                Button { sel = Gym.addDays(sel, 7) } label: { Image(systemName: "chevron.right") }
            }
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(th.inkC)
            HStack(spacing: 0) {
                ForEach(days, id: \.self) { d in dayCell(d) }
            }
        }
        .padding(12)
        .background(th.surfaceC, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .gesture(DragGesture(minimumDistance: 30).onEnded { v in
            if v.translation.width < -40 { sel = Gym.addDays(sel, 7) } else if v.translation.width > 40 { sel = Gym.addDays(sel, -7) }
        })
    }

    private func dayCell(_ d: String) -> some View {
        let items = gym.items(on: d)
        let isSel = d == sel, isToday = d == Gym.today
        return Button { sel = d } label: {
            VStack(spacing: 5) {
                Text(Gym.dayShort[Gym.weekday(d)]).font(.caption2.weight(.semibold)).foregroundStyle(th.mutedC)
                Text(String(Int(d.suffix(2)) ?? 0))
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(isSel ? th.onAccC : (isToday ? th.accC : th.inkC))
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(isSel ? th.accC : Color.clear))
                HStack(spacing: 3) {
                    ForEach(Array(items.prefix(3).enumerated()), id: \.offset) { _, it in
                        Circle().fill(th.kind(gym.kind(of: it))).frame(width: 6, height: 6)
                            .opacity(gym.done(it, on: d) != nil ? 0.4 : 1)
                    }
                }
                .frame(height: 6)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func rangeText(_ mon: String) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "de_DE"); f.dateFormat = "d. MMM"
        return "\(f.string(from: Gym.date(mon))) – \(f.string(from: Gym.date(Gym.addDays(mon, 6))))"
    }
}

/// Der gewählte Tag mit seinen Trainings
struct DayCard: View {
    @Environment(GymStore.self) private var gym
    @Environment(\.theme) private var th
    let day: String
    let onOpen: (PlanItem) -> Void
    let onAdd: () -> Void

    var body: some View {
        let items = gym.items(on: day)
        VStack(alignment: .leading, spacing: 10) {
            Text(Gym.dayTitle(day)).font(.title2.bold()).foregroundStyle(th.inkC).padding(.leading, 4)
            if items.isEmpty {
                Card {
                    HStack {
                        Label("Ruhetag", systemImage: "moon.zzz.fill").font(.headline).foregroundStyle(th.mutedC)
                        Spacer()
                        Button("Planen", action: onAdd).buttonStyle(PillButtonStyle(filled: false))
                    }
                }
            } else {
                ForEach(items) { it in ItemRow(item: it, day: day, big: true) { onOpen(it) } }
            }
        }
    }
}

/// Eine Zeile für ein Training im Plan
struct ItemRow: View {
    @Environment(GymStore.self) private var gym
    @Environment(\.theme) private var th
    let item: PlanItem
    let day: String
    var big = false
    var showDay = false
    let tap: () -> Void

    var body: some View {
        let done = gym.done(item, on: day) != nil
        let n = gym.exercises(of: item).count
        Button(action: tap) {
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 3, style: .continuous).fill(th.kind(gym.kind(of: item))).frame(width: 5)
                VStack(alignment: .leading, spacing: 3) {
                    Text(gym.title(of: item)).font(big ? .title3.weight(.semibold) : .headline).foregroundStyle(th.inkC).lineLimit(1)
                    Text(sub(n)).font(.subheadline).foregroundStyle(th.mutedC).lineLimit(1)
                }
                Spacer(minLength: 4)
                if done {
                    Image(systemName: "checkmark.circle.fill").font(.title3).foregroundStyle(th.accC)
                } else {
                    Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(th.mutedC)
                }
            }
            .padding(.vertical, big ? 14 : 11).padding(.horizontal, 14)
            .frame(maxWidth: .infinity, minHeight: big ? 72 : 58, alignment: .leading)
            .background(th.surfaceC, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .opacity(done ? 0.7 : 1)
        }
        .buttonStyle(.plain)
    }

    private func sub(_ n: Int) -> String {
        var p: [String] = []
        if showDay { p.append(Gym.dayTitle(day)) }
        if let t = item.time { p.append(t) }
        p.append("\(item.dur) Min.")
        if n > 0 && !showDay { p.append(n == 1 ? "1 Übung" : "\(n) Übungen") }
        return p.joined(separator: " · ")
    }
}

/// Als Nächstes (ohne den gewählten Tag)
struct NextList: View {
    @Environment(GymStore.self) private var gym
    @Environment(\.theme) private var th
    @Binding var sel: String

    var body: some View {
        let next = gym.upcoming(limit: 6).filter { $0.day != sel }.prefix(3)
        if !next.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                SectionLabel(text: "Als Nächstes")
                ForEach(Array(next.enumerated()), id: \.offset) { _, x in
                    ItemRow(item: x.item, day: x.day, showDay: true) { sel = x.day }
                }
            }
        }
    }
}
