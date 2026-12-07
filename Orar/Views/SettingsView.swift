import SwiftUI
import UserNotifications

struct SettingsView: View {
    @EnvironmentObject private var store: Store
    @State private var changingGroup = false
    @State private var notificationsAllowed = true
    @AppStorage("appearance") private var appearance = Appearance.system

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    groupCard
                    if let group = store.group, group.sgs.count > 1, let sel = store.selection {
                        Picker(selection: Binding(
                            get: { sel.semigroup ?? 0 },
                            set: { store.selection?.semigroup = $0 == 0 ? nil : $0 }
                        )) {
                            Text("Toată grupa").tag(0)
                            ForEach(group.sgs, id: \.self) { Text("\(group.label)/\($0)").tag($0) }
                        } label: {
                            SettingLabel("Semigrupa", symbol: "person.2.fill", color: .mint)
                        }
                    }
                    Button { changingGroup = true } label: {
                        SettingLabel("Schimbă grupa", symbol: "arrow.left.arrow.right", color: .blue)
                    }
                    .tint(.primary)
                }

                Section {
                    AppearancePicker(selection: $appearance)
                        .listRowInsets(EdgeInsets(top: 16, leading: 12, bottom: 14, trailing: 12))
                } header: {
                    Text("Aspect")
                }

                Section {
                    Toggle(isOn: !$store.hidePed) {
                        SettingLabel("Modul pedagogic", symbol: "graduationcap.fill", color: .purple)
                    }
                    Toggle(isOn: !$store.hideFac) {
                        SettingLabel("Materii facultative", symbol: "star.fill", color: .yellow)
                    }
                    Toggle(isOn: !$store.hideCm) {
                        SettingLabel("Complemente de matematică", symbol: "function", color: .indigo)
                    }
                    if !store.availableLanguages.isEmpty {
                        Picker(selection: $store.language) {
                            Text("Toate").tag("")
                            ForEach(store.availableLanguages, id: \.self) { Text(languageName($0)).tag($0) }
                        } label: {
                            SettingLabel("Limbă străină", symbol: "globe", color: .teal)
                        }
                    }
                } header: {
                    Text("Ce să afișez")
                } footer: {
                    Text("Ascunde orele opționale pe care nu le urmezi.")
                }

                Section {
                    if !notificationsAllowed {
                        Button {
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                UIApplication.shared.open(url)
                            }
                        } label: {
                            SettingLabel("Permite notificările", symbol: "exclamationmark.triangle.fill", color: .red)
                        }
                    }
                    Toggle(isOn: $store.notifyChanges) {
                        SettingLabel("Când se schimbă orarul", symbol: "bell.badge.fill", color: .red)
                    }
                    Picker(selection: $store.remindMinutes) {
                        Text("Niciodată").tag(0)
                        Text("Cu 5 min înainte").tag(5)
                        Text("Cu 10 min înainte").tag(10)
                        Text("Cu 15 min înainte").tag(15)
                        Text("Cu 30 min înainte").tag(30)
                    } label: {
                        SettingLabel("Amintire înainte de oră", symbol: "alarm.fill", color: .orange)
                    }
                } header: {
                    Text("Notificări")
                } footer: {
                    Text("Orarul se verifică la fiecare deschidere și, în fundal, când permite iOS. Lasă pornită „Reîmprospătare în fundal” pentru Orar.")
                }

                Section {
                    Button {
                        Task { await store.refresh() }
                    } label: {
                        HStack {
                            SettingLabel("Actualizează acum", symbol: "arrow.clockwise", color: .green)
                            Spacer()
                            if store.isLoading { Spinner(size: 18, lineWidth: 2.2) }
                        }
                    }
                    .tint(.primary)
                    if let page = store.deptSummary?.source?.page, let url = URL(string: page) {
                        Link(destination: url) {
                            SettingLabel("Orarul oficial", symbol: "safari.fill", color: .blue)
                        }
                        .tint(.primary)
                    }
                    NavigationLink {
                        AdvancedView()
                    } label: {
                        SettingLabel("Avansat", symbol: "gearshape.2.fill", color: .gray)
                    }
                } header: {
                    Text("Date")
                } footer: {
                    if let last = store.lastRefresh {
                        Text("Ultima actualizare: \(Cal.dateTime.string(from: last))")
                    }
                }

                Section {
                    VStack(spacing: 6) {
                        Image("Logo")
                            .resizable()
                            .frame(width: 56, height: 56)
                            .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                        Text("Orar \(appVersion)").font(.footnote.weight(.semibold))
                        Text("Datele sunt extrase automat din orarele oficiale ale facultăților, cu parserul open source Orar-UTCN. Nu este o aplicație oficială UTCN; în caz de diferențe, orarul oficial are prioritate.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
                }
            }
            .navigationTitle("Setări")
            .sheet(isPresented: $changingGroup) {
                OnboardingView(showWelcome: false) { sel in
                    store.selection = sel
                    changingGroup = false
                }
            }
            .onChange(of: store.remindMinutes) {
                Task {
                    if store.remindMinutes > 0 { await Notifications.requestPermission() }
                    await Notifications.scheduleReminders(store: store)
                    await checkPermission()
                }
            }
            .onChange(of: store.selection) {
                Task { await Notifications.scheduleReminders(store: store) }
            }
            .task { await checkPermission() }
        }
    }

    private var groupCard: some View {
        HStack(spacing: 14) {
            Text(store.group?.label ?? "?")
                .font(.system(size: 17, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(.white)
                .padding(.horizontal, 10)
                .frame(minWidth: 60, minHeight: 60)
                .background(Color.accentColor.gradient, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text("Grupa \(store.groupTitle)").font(.title3.weight(.semibold))
                if let prog = store.programName, let year = store.group?.year {
                    Text("\(prog) · anul \(year)").font(.subheadline).foregroundStyle(.secondary)
                }
                if let fac = facultyName {
                    Text(fac).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                }
            }
        }
        .padding(.vertical, 6)
    }

    private var facultyName: String? {
        guard let fac = store.group?.fac else { return nil }
        return store.index?.faculties.first { $0.id == fac }?.name
    }

    private var appVersion: String {
        (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? ""
    }

    private func checkPermission() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        notificationsAllowed = settings.authorizationStatus != .denied
    }

    private func languageName(_ code: String) -> String {
        Locale(identifier: "ro_RO").localizedString(forLanguageCode: code)?.capitalized ?? code
    }
}

private struct AdvancedView: View {
    @EnvironmentObject private var store: Store

    var body: some View {
        Form {
            Section {
                TextField("Server", text: $store.baseURL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
                if store.baseURL != Store.defaultBaseURL {
                    Button("Revino la serverul implicit") { store.baseURL = Store.defaultBaseURL }
                }
            } header: {
                Text("Serverul cu date")
            } footer: {
                Text("Implicit, datele vin de pe serverul aplicației (GitHub Pages), actualizat din oră în oră. Dacă nu răspunde, aplicația folosește automat utcna.pages.dev.")
            }
            Section {
                Link("Aplicația pe GitHub", destination: URL(string: "https://github.com/Luca0014/Orar-UTCN-App")!)
                Link("Parserul Orar-UTCN (Fane-dinte, MIT)", destination: URL(string: "https://github.com/Fane-dinte/Orar-UTCN")!)
            }
        }
        .navigationTitle("Avansat")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Eticheta cu iconita colorata, ca in aplicatia Setari.
struct SettingLabel: View {
    let title: String
    let symbol: String
    let color: Color

    init(_ title: String, symbol: String, color: Color) {
        self.title = title
        self.symbol = symbol
        self.color = color
    }

    var body: some View {
        Label {
            Text(title)
        } icon: {
            IconTile(symbol: symbol, color: color)
        }
    }
}

prefix func ! (value: Binding<Bool>) -> Binding<Bool> {
    Binding(get: { !value.wrappedValue }, set: { value.wrappedValue = !$0 })
}

// MARK: - Aspect

/// Trei miniaturi ca in Setari > Afisaj si luminozitate.
struct AppearancePicker: View {
    @Binding var selection: Appearance

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Appearance.allCases) { option in
                Button {
                    selection = option
                } label: {
                    VStack(spacing: 10) {
                        AppearanceThumbnail(option: option)
                            .overlay {
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(selection == option ? Color.accentColor : Color.primary.opacity(0.12),
                                                  lineWidth: selection == option ? 2.5 : 1)
                            }
                        Text(option.title)
                            .font(.subheadline)
                            .foregroundStyle(.primary)
                        Image(systemName: selection == option ? "checkmark.circle.fill" : "circle")
                            .font(.title3)
                            .foregroundStyle(selection == option ? Color.accentColor : Color.secondary.opacity(0.5))
                            .contentTransition(.symbolEffect(.replace))
                    }
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(option.title)
                .accessibilityAddTraits(selection == option ? .isSelected : [])
            }
        }
        .sensoryFeedback(.selection, trigger: selection)
        .animation(.snappy, value: selection)
    }
}

/// Un mini-ecran desenat cu culorile aspectului (sau jumatate-jumatate pentru Automat).
private struct AppearanceThumbnail: View {
    let option: Appearance

    var body: some View {
        ZStack {
            switch option {
            case .light: MiniScreen(dark: false)
            case .dark: MiniScreen(dark: true)
            case .system:
                MiniScreen(dark: false)
                MiniScreen(dark: true)
                    .mask(alignment: .trailing) {
                        GeometryReader { g in
                            Rectangle().frame(width: g.size.width / 2).offset(x: g.size.width / 2)
                        }
                    }
            }
        }
        .frame(width: 64, height: 104)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

private struct MiniScreen: View {
    let dark: Bool

    var body: some View {
        let bg = dark ? Color(white: 0.08) : Color(white: 0.95)
        let card = dark ? Color(white: 0.18) : .white
        VStack(alignment: .leading, spacing: 5) {
            Capsule().fill(dark ? Color.white.opacity(0.85) : Color.black.opacity(0.8))
                .frame(width: 26, height: 5)
            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .fill(LinearGradient(colors: [.indigo, .purple], startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(height: 22)
            ForEach([Color.indigo, .teal, .orange], id: \.self) { c in
                HStack(spacing: 3) {
                    RoundedRectangle(cornerRadius: 1).fill(c).frame(width: 2.5)
                    VStack(alignment: .leading, spacing: 2) {
                        Capsule().fill(c.opacity(0.8)).frame(width: 14, height: 2.5)
                        Capsule().fill(dark ? Color.white.opacity(0.6) : Color.black.opacity(0.5)).frame(width: 30, height: 3)
                    }
                    Spacer(minLength: 0)
                }
                .padding(3)
                .frame(height: 15)
                .background(card, in: RoundedRectangle(cornerRadius: 4, style: .continuous))
            }
            Spacer(minLength: 0)
        }
        .padding(7)
        .padding(.top, 4)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(bg)
    }
}
