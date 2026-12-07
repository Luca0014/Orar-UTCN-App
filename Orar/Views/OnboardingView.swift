import SwiftUI

struct GroupRef: Hashable, Identifiable {
    var dept: String
    var group: GroupInfo
    var id: String { dept + "/" + group.id }
}

private struct ProgramYear: Hashable {
    var fac: String
    var prog: String
    var year: Int
}

private enum Step: Hashable {
    case faculties
}

/// Bun venit -> facultatea -> specializarea si anul -> grupa -> semigrupa.
struct OnboardingView: View {
    @EnvironmentObject private var store: Store
    var showWelcome = true
    let onDone: (Selection) -> Void
    @State private var path = NavigationPath()

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if showWelcome {
                    WelcomeView { path.append(Step.faculties) }
                } else {
                    FacultyListView()
                }
            }
            .navigationDestination(for: Step.self) { _ in FacultyListView() }
            .navigationDestination(for: Faculty.self) { fac in
                FacultyView(faculty: fac, groups: allGroups.filter { $0.group.fac == fac.id })
            }
            .navigationDestination(for: ProgramYear.self) { py in
                GroupListView(title: "\(store.index?.programs[py.prog]?.name ?? py.prog) · anul \(py.year)",
                              groups: allGroups.filter { $0.group.fac == py.fac && $0.group.prog == py.prog && $0.group.year == py.year })
            }
            .navigationDestination(for: GroupRef.self) { ref in
                SemigroupView(ref: ref, onDone: onDone)
            }
        }
        .task {
            if store.index == nil { await store.refresh() }
        }
    }

    private var allGroups: [GroupRef] { store.allGroups }
}

extension Store {
    var allGroups: [GroupRef] {
        guard let index else { return [] }
        return index.depts.flatMap { dept, summary in
            summary.groups.map { GroupRef(dept: dept, group: $0) }
        }
    }
}

// MARK: - Bun venit

private struct WelcomeView: View {
    let onContinue: () -> Void
    @State private var appeared = false

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 36) {
                    VStack(spacing: 16) {
                        Image("Logo")
                            .resizable()
                            .frame(width: 96, height: 96)
                            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                            .shadow(color: .black.opacity(0.15), radius: 12, y: 6)
                            .scaleEffect(appeared ? 1 : 0.6)
                            .opacity(appeared ? 1 : 0)
                        Text("Bun venit în\nOrar UTCN")
                            .font(.largeTitle.weight(.bold))
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 56)

                    VStack(alignment: .leading, spacing: 26) {
                        Feature(symbol: "calendar", color: .blue, title: "Orarul tău, zi de zi",
                                text: "Doar orele grupei și semigrupei tale, cu săptămâna pară și impară calculată automat.")
                        Feature(symbol: "bell.badge.fill", color: .red, title: "Afli când se schimbă",
                                text: "Primești o notificare când facultatea modifică orarul.")
                        Feature(symbol: "alarm.fill", color: .orange, title: "Amintiri înainte de oră",
                                text: "Opțional, cu câteva minute înainte să înceapă fiecare oră.")
                        Feature(symbol: "wifi.slash", color: .green, title: "Merge și offline",
                                text: "Ultima versiune a orarului rămâne salvată pe telefon.")
                    }
                    .padding(.horizontal, 8)
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 20)
                }
                .padding(.horizontal, 32)
            }

            Button(action: onContinue) {
                Text("Alege grupa")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .controlSize(.large)
            .padding(.horizontal, 32)
            .padding(.bottom, 16)
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            withAnimation(.spring(duration: 0.7, bounce: 0.3).delay(0.1)) { appeared = true }
        }
    }
}

private struct Feature: View {
    let symbol: String
    let color: Color
    let title: String
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: symbol)
                .font(.title)
                .foregroundStyle(color)
                .frame(width: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text(text).font(.subheadline).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

// MARK: - Facultati

private struct FacultyListView: View {
    @EnvironmentObject private var store: Store
    @State private var search = ""

    var body: some View {
        Group {
            if let index = store.index {
                List {
                    if search.isEmpty {
                        Section {
                            ForEach(index.faculties.filter { $0.ready != false }) { fac in
                                NavigationLink(value: fac) {
                                    HStack(spacing: 14) {
                                        Monogram(text: fac.short)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(fac.name).font(.body.weight(.medium))
                                            if let desc = fac.desc {
                                                Text(desc).font(.caption).foregroundStyle(.secondary)
                                            }
                                        }
                                    }
                                    .padding(.vertical, 2)
                                }
                            }
                        } footer: {
                            Text("Sau caută direct numărul grupei, de exemplu 1511.")
                        }
                    } else {
                        let matches = store.allGroups
                            .filter { $0.group.label.localizedCaseInsensitiveContains(search) }
                            .sorted { $0.group.label < $1.group.label }
                        if matches.isEmpty {
                            ContentUnavailableView.search(text: search)
                        }
                        ForEach(matches) { ref in
                            NavigationLink(value: ref) { GroupRow(ref: ref) }
                        }
                    }
                }
                .searchable(text: $search, prompt: "Caută grupa")
            } else if store.isLoading {
                ProgressView("Se încarcă facultățile…")
            } else {
                ContentUnavailableView {
                    Label("Nu am putut încărca datele", systemImage: "wifi.exclamationmark")
                } description: {
                    Text(store.errorMessage ?? "Verifică conexiunea la internet.")
                } actions: {
                    Button("Reîncearcă") { Task { await store.refresh() } }
                        .buttonStyle(.borderedProminent)
                }
            }
        }
        .navigationTitle("Facultatea")
    }
}

/// Patrat colorat cu initialele facultatii.
private struct Monogram: View {
    let text: String

    private var color: Color {
        let palette: [Color] = [.blue, .indigo, .purple, .pink, .orange, .teal, .green, .cyan, .red, .brown]
        let sum = text.unicodeScalars.reduce(0) { $0 + Int($1.value) }
        return palette[sum % palette.count]
    }

    var body: some View {
        Text(text)
            .font(.system(size: text.count > 4 ? 10 : 13, weight: .bold, design: .rounded))
            .foregroundStyle(.white)
            .minimumScaleFactor(0.6)
            .lineLimit(1)
            .padding(4)
            .frame(width: 46, height: 46)
            .background(color.gradient, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

private struct FacultyView: View {
    @EnvironmentObject private var store: Store
    let faculty: Faculty
    let groups: [GroupRef]

    var body: some View {
        let combos = Set(groups.map { ProgramYear(fac: faculty.id, prog: $0.group.prog, year: $0.group.year) })
        let years = Set(combos.map(\.year)).sorted()
        List {
            ForEach(years, id: \.self) { year in
                Section("Anul \(year)") {
                    ForEach(combos.filter { $0.year == year }.sorted { name($0) < name($1) }, id: \.self) { py in
                        NavigationLink(value: py) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(name(py))
                                if let long = store.index?.programs[py.prog]?.long, long != name(py) {
                                    Text(long).font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle(faculty.short)
    }

    private func name(_ py: ProgramYear) -> String {
        store.index?.programs[py.prog]?.name ?? py.prog
    }
}

private struct GroupListView: View {
    let title: String
    let groups: [GroupRef]

    var body: some View {
        List(groups.sorted { $0.group.label < $1.group.label }) { ref in
            NavigationLink(value: ref) { GroupRow(ref: ref) }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct GroupRow: View {
    @EnvironmentObject private var store: Store
    let ref: GroupRef

    var body: some View {
        HStack(spacing: 14) {
            Text(ref.group.label)
                .font(.system(.headline, design: .rounded).monospacedDigit())
                .frame(minWidth: 56, alignment: .leading)
            let prog = store.index?.programs[ref.group.prog]?.name ?? ref.group.prog
            let sub = [prog, "anul \(ref.group.year)", ref.group.sub].compactMap { $0 }.filter { !$0.isEmpty }
            Text(sub.joined(separator: " · ")).font(.subheadline).foregroundStyle(.secondary)
        }
    }
}

private struct SemigroupView: View {
    let ref: GroupRef
    let onDone: (Selection) -> Void

    var body: some View {
        List {
            Section {
                ForEach(ref.group.sgs, id: \.self) { sg in
                    Button {
                        onDone(Selection(dept: ref.dept, groupId: ref.group.id, semigroup: sg))
                    } label: {
                        HStack(spacing: 14) {
                            IconTile(symbol: "\(sg).circle.fill", color: .accentColor, size: 34)
                            Text("Semigrupa \(ref.group.label)/\(sg)")
                        }
                    }
                    .tint(.primary)
                }
                Button {
                    onDone(Selection(dept: ref.dept, groupId: ref.group.id, semigroup: nil))
                } label: {
                    HStack(spacing: 14) {
                        IconTile(symbol: "person.3.fill", color: .gray, size: 34)
                        Text("Toată grupa")
                    }
                }
                .tint(.primary)
            } header: {
                Text("Alege semigrupa")
            } footer: {
                Text("Laboratoarele sunt de obicei pe semigrupe. Poți schimba oricând din Setări.")
            }
        }
        .navigationTitle("Grupa \(ref.group.label)")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if ref.group.sgs.count <= 1 {
                onDone(Selection(dept: ref.dept, groupId: ref.group.id, semigroup: ref.group.sgs.first))
            }
        }
    }
}
