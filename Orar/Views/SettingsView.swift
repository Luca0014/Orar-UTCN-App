import SwiftUI
import UserNotifications

struct SettingsView: View {
    @EnvironmentObject private var store: Store
    @State private var changingGroup = false
    @State private var notificationsAllowed = true

    var body: some View {
        NavigationStack {
            Form {
                Section("Grupa") {
                    LabeledContent("Grupa", value: store.groupTitle)
                    if let prog = store.programName {
                        LabeledContent("Specializarea", value: prog)
                    }
                    if let group = store.group, group.sgs.count > 1, let sel = store.selection {
                        Picker("Semigrupa", selection: Binding(
                            get: { sel.semigroup ?? 0 },
                            set: { store.selection?.semigroup = $0 == 0 ? nil : $0 }
                        )) {
                            Text("Toată grupa").tag(0)
                            ForEach(group.sgs, id: \.self) { Text("\($0)").tag($0) }
                        }
                    }
                    Button("Schimbă grupa") { changingGroup = true }
                }

                Section {
                    Toggle("Modul pedagogic", isOn: !$store.hidePed)
                    Toggle("Materii facultative", isOn: !$store.hideFac)
                    Toggle("Complemente de matematică", isOn: !$store.hideCm)
                    if !store.availableLanguages.isEmpty {
                        Picker("Limbă străină", selection: $store.language) {
                            Text("Toate").tag("")
                            ForEach(store.availableLanguages, id: \.self) { Text(languageName($0)).tag($0) }
                        }
                    }
                } header: {
                    Text("Ce să afișez")
                } footer: {
                    Text("Ascunde orele opționale pe care nu le urmezi.")
                }

                Section {
                    if !notificationsAllowed {
                        Button("Permite notificările în Setări iOS") {
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                UIApplication.shared.open(url)
                            }
                        }
                    }
                    Toggle("Când se schimbă orarul", isOn: $store.notifyChanges)
                    Picker("Amintire înainte de oră", selection: $store.remindMinutes) {
                        Text("Dezactivat").tag(0)
                        Text("5 minute").tag(5)
                        Text("10 minute").tag(10)
                        Text("15 minute").tag(15)
                        Text("30 minute").tag(30)
                    }
                } header: {
                    Text("Notificări")
                } footer: {
                    Text("Aplicația verifică orarul de fiecare dată când o deschizi și, în fundal, când permite iOS (de obicei de câteva ori pe zi). Activează „Reîmprospătare în fundal” pentru Orar în Setări iOS.")
                }

                Section("Sursa datelor") {
                    if let page = store.deptSummary?.source?.page, let url = URL(string: page) {
                        Link("Pagina oficială cu orare", destination: url)
                    }
                    TextField("Server", text: $store.baseURL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
                    if store.baseURL != Store.defaultBaseURL {
                        Button("Revino la serverul implicit") { store.baseURL = Store.defaultBaseURL }
                    }
                    Button {
                        Task { await store.refresh() }
                    } label: {
                        HStack {
                            Text("Actualizează acum")
                            Spacer()
                            if store.isLoading { ProgressView() }
                        }
                    }
                }

                Section {
                    Link("Orar-UTCN pe GitHub", destination: URL(string: "https://github.com/Fane-dinte/Orar-UTCN")!)
                } footer: {
                    Text("Datele sunt extrase automat din orarele oficiale de proiectul Orar-UTCN. Nu este o aplicație oficială UTCN; în caz de diferențe, orarul oficial are prioritate.")
                }
            }
            .navigationTitle("Setări")
            .sheet(isPresented: $changingGroup) {
                OnboardingView { sel in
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

    private func checkPermission() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        notificationsAllowed = settings.authorizationStatus != .denied
    }

    private func languageName(_ code: String) -> String {
        Locale(identifier: "ro_RO").localizedString(forLanguageCode: code)?.capitalized ?? code
    }
}

prefix func ! (value: Binding<Bool>) -> Binding<Bool> {
    Binding(get: { !value.wrappedValue }, set: { value.wrappedValue = !$0 })
}
