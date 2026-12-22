import SwiftUI
import FirebaseCore
import FirebaseDatabase

@main
struct KymApp: App {
    @State private var session: Session
    @State private var looks = Looks()
    @State private var gym = GymStore()
    @Environment(\.scenePhase) private var phase

    init() {
        FirebaseConfig.configure()
        // Daten bleiben auf dem Gerät: die App startet sofort und funktioniert offline
        Database.database().persistenceCacheSizeBytes = 40 * 1024 * 1024
        Database.database().isPersistenceEnabled = true
        _session = State(initialValue: Session())
    }

    var body: some Scene {
        WindowGroup {
            let th = looks.theme
            Group {
                if !session.checked {
                    ZStack { th.bgC.ignoresSafeArea(); ProgressView().tint(th.mutedC) }
                } else if session.user == nil {
                    LoginView()
                } else {
                    PlanView()
                }
            }
            .environment(session)
            .environment(looks)
            .environment(gym)
            .environment(\.theme, th)
            .tint(th.accC)
            .preferredColorScheme(session.user == nil ? .dark : (th.dark ? .dark : .light))
            .onAppear { session.start() }
            .onChange(of: session.uid) { _, uid in
                guard let uid else { return }
                looks.start(uid: uid)
                Task { await gym.start(uid: uid) }
            }
            .onChange(of: looks.theme) { _, t in gym.widgetTheme = t }
            .onChange(of: phase) { _, p in if p != .active { gym.syncWidget() } }
            .task { gym.widgetTheme = looks.theme }
        }
    }
}
