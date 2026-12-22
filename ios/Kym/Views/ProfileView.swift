import SwiftUI

/// Profil: Name, Farbdesign (wie auf der Webseite), Abmelden
struct ProfileView: View {
    @Environment(Session.self) private var session
    @Environment(Looks.self) private var looks
    @Environment(GymStore.self) private var gym
    @Environment(\.theme) private var th
    @Environment(\.dismiss) private var dismiss
    @State private var askOut = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack(spacing: 14) {
                        Text(String(session.name.prefix(1)).uppercased())
                            .font(.system(size: 26, weight: .bold)).foregroundStyle(th.onAccC)
                            .frame(width: 64, height: 64).background(th.accC, in: Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text(session.name).font(.title2.bold()).foregroundStyle(th.inkC)
                            Text(session.email).font(.subheadline).foregroundStyle(th.mutedC)
                        }
                    }
                    SectionLabel(text: "Farbdesign")
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        ForEach(Theme.all) { t in ThemeTile(t: t, on: t.id == looks.theme.id) { looks.set(t) } }
                    }
                    SectionLabel(text: "Widget")
                    VStack(alignment: .leading, spacing: 6) {
                        Label(Shared.groupWorks ? "Direkt verbunden" : "Direkt: nicht verfügbar", systemImage: Shared.groupWorks ? "checkmark.circle.fill" : "xmark.circle")
                        Label(gym.widgetWeb == true ? "Über Internet: verbunden" : gym.widgetWeb == false ? "Über Internet: keine Berechtigung" : "Über Internet: wartet …",
                              systemImage: gym.widgetWeb == true ? "checkmark.circle.fill" : "xmark.circle")
                    }
                    .font(.subheadline).foregroundStyle(th.inkC)
                    .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                    .background(th.surfaceC, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    Button(role: .destructive) { askOut = true } label: {
                        Text("Abmelden").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 14)
                            .foregroundStyle(.red).background(th.surfaceC, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .padding(.top, 8)
                }
                .padding(20)
            }
            .background(th.bgC.ignoresSafeArea())
            .navigationTitle("Profil")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Fertig") { dismiss() }.bold() } }
            .confirmationDialog("Abmelden?", isPresented: $askOut, titleVisibility: .visible) {
                Button("Abmelden", role: .destructive) { dismiss(); session.signOut() }
            }
        }
        .sensoryFeedback(.selection, trigger: looks.theme.id)
    }
}

/// Mini-Handy-Vorschau eines Farbdesigns
struct ThemeTile: View {
    @Environment(\.theme) private var cur
    let t: Theme
    let on: Bool
    let tap: () -> Void

    var body: some View {
        Button(action: tap) {
            VStack(alignment: .leading, spacing: 8) {
                VStack(alignment: .leading, spacing: 5) {
                    RoundedRectangle(cornerRadius: 3).fill(t.inkC).frame(width: 46, height: 7)
                    HStack(spacing: 4) {
                        ForEach(0..<7, id: \.self) { i in
                            Circle().fill(i == 2 ? t.accC : t.surface2C).frame(width: 11, height: 11)
                        }
                    }
                    ForEach(0..<3, id: \.self) { i in
                        HStack(spacing: 5) {
                            RoundedRectangle(cornerRadius: 2).fill(Color(hex: t.kinds[i])).frame(width: 3, height: 16)
                            RoundedRectangle(cornerRadius: 3).fill(t.mutedC.opacity(0.6)).frame(width: CGFloat(50 - i * 10), height: 6)
                            Spacer()
                        }
                        .padding(5)
                        .background(t.surfaceC, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                    }
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(t.bgC, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                HStack {
                    Text(t.name).font(.subheadline.weight(.semibold)).foregroundStyle(cur.inkC).lineLimit(1)
                    Spacer()
                    if on { Image(systemName: "checkmark.circle.fill").foregroundStyle(cur.accC) }
                }
                .padding(.horizontal, 4)
            }
            .padding(8)
            .background(cur.surfaceC, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(on ? cur.accC : .clear, lineWidth: 2))
        }
        .buttonStyle(.plain)
    }
}
