import SwiftUI

struct ChangesView: View {
    @EnvironmentObject private var store: Store

    var body: some View {
        NavigationStack {
            List {
                Section {
                    if let summary = store.deptSummary {
                        if let stamp = summary.stamp {
                            LabeledContent("Versiunea orarului", value: stamp)
                        }
                        if let checked = Cal.parseISODateTime(summary.checkedAt ?? store.index?.checkedAt) {
                            LabeledContent("Verificat la sursă", value: Cal.dateTime.string(from: checked))
                        }
                    }
                    if let last = store.lastRefresh {
                        LabeledContent("Actualizat în aplicație", value: Cal.dateTime.string(from: last))
                    }
                    if let page = store.deptSummary?.source?.page, let url = URL(string: page) {
                        Link(destination: url) {
                            Label("Orarul oficial al facultății", systemImage: "safari")
                        }
                    }
                }

                if store.groupChanges.isEmpty {
                    Section {
                        Text("Nicio modificare recentă pentru grupa \(store.groupTitle).")
                            .foregroundStyle(.secondary)
                    }
                }

                ForEach(store.groupChanges, id: \.record.id) { change in
                    Section {
                        ForEach(change.items, id: \.self) { item in
                            ChangeRow(item: item)
                        }
                    } header: {
                        if let date = Cal.parseISODateTime(change.record.at) {
                            Text(Cal.dateTime.string(from: date))
                        }
                    }
                }
            }
            .navigationTitle("Modificări")
            .refreshable { await store.refresh() }
            .onAppear { store.markChangesSeen() }
            .onChange(of: store.groupChanges.first?.record.id) { store.markChangesSeen() }
        }
    }
}

struct ChangeRow: View {
    let item: ChangeItem

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(color)
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 3) {
                switch item.type {
                case "add":
                    if let to = item.to { line(to) }
                case "del":
                    if let from = item.from { line(from).strikethrough().foregroundStyle(.secondary) }
                default:
                    if let from = item.from { line(from).strikethrough().foregroundStyle(.secondary) }
                    if let to = item.to { line(to) }
                }
            }
        }
        .font(.subheadline)
    }

    private func line(_ e: ChangeEntry) -> Text {
        var s = "\(dayNames[min(max(e.d, 0), 6)]) \(e.s)–\(e.e) · \(e.title)"
        if let k = e.k { s += " (\(Kind.name(k)))" }
        if let r = e.r { s += " · \(r)" }
        if e.p == "odd" { s += " · impar" } else if e.p == "even" { s += " · par" }
        return Text(s)
    }

    private var icon: String {
        switch item.type {
        case "add": return "plus.circle.fill"
        case "del": return "minus.circle.fill"
        default: return "arrow.triangle.2.circlepath.circle.fill"
        }
    }

    private var color: Color {
        switch item.type {
        case "add": return .green
        case "del": return .red
        default: return .orange
        }
    }
}
