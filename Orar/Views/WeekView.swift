import SwiftUI

/// Toata saptamana dintr-o privire, cu filtru pentru saptamana para / impara.
struct WeekView: View {
    @EnvironmentObject private var store: Store
    @State private var parity: String = "current"
    @State private var detail: Entry?

    private var currentWeek: Int? {
        let today = Date()
        for i in 0..<7 {
            if let w = store.status(of: Cal.add(days: i, to: Cal.monday(of: today))).week, w > 0 { return w }
        }
        return nil
    }

    private func visible(_ e: Entry) -> Bool {
        switch parity {
        case "odd": return e.p != "even"
        case "even": return e.p != "odd"
        case "current":
            guard let w = currentWeek else { return true }
            return e.occurs(inWeek: w)
        default: return true
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("Săptămâna", selection: $parity) {
                        Text("Curentă").tag("current")
                        Text("Impară").tag("odd")
                        Text("Pară").tag("even")
                        Text("Toate").tag("all")
                    }
                    .pickerStyle(.segmented)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                } footer: {
                    if parity == "current", let w = currentWeek {
                        Text("Săptămâna \(w) (\(w % 2 == 1 ? "impară" : "pară"))")
                    }
                }
                ForEach(0..<5, id: \.self) { day in
                    let entries = store.entries(weekday: day).filter(visible)
                    Section(dayNames[day]) {
                        if entries.isEmpty {
                            Text("Liber").foregroundStyle(.secondary)
                        }
                        ForEach(entries) { e in
                            Button { detail = e } label: {
                                EntryCard(entry: e, showParity: parity != "current")
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .navigationTitle("Săptămâna · \(store.groupTitle)")
            .navigationBarTitleDisplayMode(.inline)
            .refreshable { await store.refresh() }
            .sheet(item: $detail) { EntryDetailView(entry: $0) }
        }
    }
}
