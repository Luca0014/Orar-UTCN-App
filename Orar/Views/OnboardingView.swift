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

/// Alegerea facultatii -> specializarii si anului -> grupei -> semigrupei.
struct OnboardingView: View {
    @EnvironmentObject private var store: Store
    let onDone: (Selection) -> Void
    @State private var path = NavigationPath()
    @State private var search = ""

    private var allGroups: [GroupRef] {
        guard let index = store.index else { return [] }
        return index.depts.flatMap { dept, summary in
            summary.groups.map { GroupRef(dept: dept, group: $0) }
        }
    }

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if let index = store.index {
                    List {
                        if search.isEmpty {
                            Section {
                                ForEach(index.faculties.filter { $0.ready != false }) { fac in
                                    NavigationLink(value: fac) {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(fac.short).font(.headline)
                                            Text(fac.name).font(.subheadline)
                                            if let desc = fac.desc {
                                                Text(desc).font(.caption).foregroundStyle(.secondary)
                                            }
                                        }
                                    }
                                }
                            } header: {
                                Text("Alege facultatea")
                            } footer: {
                                Text("Sau caută direct numărul grupei (ex. 1511).")
                            }
                        } else {
                            let matches = allGroups
                                .filter { $0.group.label.localizedCaseInsensitiveContains(search) }
                                .sorted { $0.group.label < $1.group.label }
                            ForEach(matches) { ref in
                                NavigationLink(value: ref) { GroupRow(ref: ref) }
                            }
                        }
                    }
                    .searchable(text: $search, prompt: "Caută grupa")
                    .keyboardType(.numbersAndPunctuation)
                } else if store.isLoading {
                    ProgressView("Se încarcă lista de facultăți…")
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
            .navigationTitle("Grupa ta")
            .navigationDestination(for: Faculty.self) { fac in
                FacultyView(faculty: fac, groups: allGroups.filter { $0.group.fac == fac.id })
            }
            .navigationDestination(for: ProgramYear.self) { py in
                GroupListView(title: programTitle(py),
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

    private func programTitle(_ py: ProgramYear) -> String {
        "\(store.index?.programs[py.prog]?.name ?? py.prog) · anul \(py.year)"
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
    }
}

private struct GroupRow: View {
    @EnvironmentObject private var store: Store
    let ref: GroupRef

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(ref.group.label).font(.headline.monospacedDigit())
            let prog = store.index?.programs[ref.group.prog]?.name ?? ref.group.prog
            let sub = [prog, "anul \(ref.group.year)", ref.group.sub].compactMap { $0 }.filter { !$0.isEmpty }
            Text(sub.joined(separator: " · ")).font(.caption).foregroundStyle(.secondary)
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
                    Button("Semigrupa \(ref.group.label)/\(sg)") {
                        onDone(Selection(dept: ref.dept, groupId: ref.group.id, semigroup: sg))
                    }
                }
                Button("Toată grupa (fără filtru)") {
                    onDone(Selection(dept: ref.dept, groupId: ref.group.id, semigroup: nil))
                }
            } footer: {
                Text("Laboratoarele sunt adesea pe semigrupe. Poți schimba oricând din Setări.")
            }
        }
        .navigationTitle("Grupa \(ref.group.label)")
        .onAppear {
            if ref.group.sgs.count <= 1 {
                onDone(Selection(dept: ref.dept, groupId: ref.group.id, semigroup: ref.group.sgs.first))
            }
        }
    }
}
