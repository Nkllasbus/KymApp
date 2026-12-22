import SwiftUI

/// Startbildschirm wie auf der Webseite: Sternenhimmel mit leuchtendem Horizont, Hantel + Name, Anmelden per E-Mail
struct LoginView: View {
    @Environment(\.theme) private var th
    @State private var showMail = false

    var body: some View {
        ZStack {
            Sky(theme: th).ignoresSafeArea()
            VStack(spacing: 14) {
                Spacer()
                Image(systemName: "dumbbell.fill")
                    .font(.system(size: 46, weight: .semibold))
                    .foregroundStyle(.white)
                    .shadow(color: th.accC.opacity(0.7), radius: 18)
                Text("Gym").font(.system(size: 44, weight: .bold, design: .rounded)).foregroundStyle(.white)
                Text("Plan. Training. Fortschritt.").font(.headline).foregroundStyle(.white.opacity(0.7))
                Spacer()
                Button { showMail = true } label: {
                    Label("Mit E-Mail fortfahren", systemImage: "envelope.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity).padding(.vertical, 16)
                        .foregroundStyle(.black)
                        .background(.white, in: Capsule())
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 30)
            }
        }
        .sheet(isPresented: $showMail) { MailLogin().presentationDetents([.large]).presentationDragIndicator(.visible) }
    }
}

/// Sternenhimmel mit Planeten-Horizont in den Farben des Designs
struct Sky: View {
    let theme: Theme
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack {
                Color.black
                Canvas { ctx, size in
                    for i in 0..<120 {
                        // feste Sterne (gleiches Bild bei jedem Start)
                        let x = Double((i * 7919) % 1000) / 1000 * size.width
                        let y = Double((i * 104729) % 1000) / 1000 * size.height * 0.72
                        let r = 0.4 + Double((i * 31) % 10) / 10 * 1.2
                        ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r, height: r)), with: .color(.white.opacity(0.35 + Double(i % 5) * 0.12)))
                    }
                }
                // Leuchten über dem Horizont
                RadialGradient(colors: [theme.accC.opacity(0.75), theme.accC.opacity(0.18), .clear], center: .init(x: 0.5, y: 0.78), startRadius: 0, endRadius: w * 0.9)
                // Planet
                Circle()
                    .fill(LinearGradient(colors: [theme.accC.opacity(0.55), Color.black], startPoint: .top, endPoint: .center))
                    .frame(width: w * 2.4, height: w * 2.4)
                    .position(x: w / 2, y: h * 0.78 + w * 1.2)
                    .overlay(
                        Circle().stroke(Color.white.opacity(0.5), lineWidth: 1.2)
                            .frame(width: w * 2.4, height: w * 2.4)
                            .position(x: w / 2, y: h * 0.78 + w * 1.2)
                            .blur(radius: 0.6)
                    )
            }
        }
    }
}

/// Anmelden und Registrieren per E-Mail
struct MailLogin: View {
    @Environment(Session.self) private var session
    @Environment(\.dismiss) private var dismiss
    enum Mode: String, CaseIterable { case login = "Anmelden", register = "Registrieren" }
    @State private var mode: Mode = .login
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var busy = false
    @State private var message: String?
    @State private var isError = false
    @FocusState private var focus: Field?
    enum Field { case name, email, password }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Modus", selection: $mode) {
                        ForEach(Mode.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                }
                Section {
                    if mode == .register {
                        TextField("Dein Name", text: $name).textContentType(.name).focused($focus, equals: .name)
                            .submitLabel(.next).onSubmit { focus = .email }
                    }
                    TextField("E-Mail", text: $email)
                        .textContentType(.emailAddress).keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                        .focused($focus, equals: .email).submitLabel(.next).onSubmit { focus = .password }
                    SecureField(mode == .register ? "Passwort (mind. 6 Zeichen)" : "Passwort", text: $password)
                        .textContentType(mode == .register ? .newPassword : .password)
                        .focused($focus, equals: .password).submitLabel(.go).onSubmit { Task { await go() } }
                } footer: {
                    if let message { Text(message).foregroundStyle(isError ? Color.red : Color.secondary) }
                }
                Section {
                    Button { Task { await go() } } label: {
                        HStack { Spacer(); if busy { ProgressView() } else { Text(mode.rawValue).bold() }; Spacer() }.padding(.vertical, 6)
                    }
                    .buttonStyle(.borderedProminent).buttonBorderShape(.capsule).disabled(busy)
                    .listRowBackground(Color.clear).listRowInsets(EdgeInsets())
                    if mode == .login {
                        Button("Passwort vergessen?") { Task { await forgot() } }
                            .frame(maxWidth: .infinity).listRowBackground(Color.clear)
                    }
                }
            }
            .navigationTitle("Mit E-Mail")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Zurück") { dismiss() } } }
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: mode) { message = nil }
            .onAppear { focus = .email }
        }
    }

    private func say(_ text: String, error: Bool) { message = text; isError = error }

    private func go() async {
        let mail = email.trimmingCharacters(in: .whitespaces)
        guard !mail.isEmpty, !password.isEmpty else { return say("Gib E-Mail und Passwort ein.", error: true) }
        if mode == .register && name.trimmingCharacters(in: .whitespaces).isEmpty { return say("Gib deinen Namen ein.", error: true) }
        busy = true; message = nil
        defer { busy = false }
        do {
            if mode == .register {
                try await session.register(name: name.trimmingCharacters(in: .whitespaces), email: mail, password: password)
            } else {
                try await session.signIn(email: mail, password: password)
            }
        } catch {
            say(Session.message(for: error), error: true)
        }
    }

    private func forgot() async {
        let mail = email.trimmingCharacters(in: .whitespaces)
        guard !mail.isEmpty else { return say("Gib oben deine E-Mail ein.", error: true) }
        do {
            try await session.resetPassword(email: mail)
            say("Mail zum Zurücksetzen ist unterwegs.", error: false)
        } catch {
            say(Session.message(for: error), error: true)
        }
    }
}
