import SwiftUI

struct ChangesView: View {
    @EnvironmentObject private var store: Store

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    statusCard

                    if store.groupChanges.isEmpty {
                        ContentUnavailableView("Nicio modificare recentă", systemImage: "checkmark.seal",
                                               description: Text("Când se schimbă ceva în orarul grupei \(store.groupTitle), apare aici."))
                            .padding(.top, 40)
                    }

                    ForEach(store.groupChanges, id: \.record.id) { change in
                        VStack(alignment: .leading, spacing: 8) {
                            if let date = Cal.parseISODateTime(change.record.at) {
                                Text("\(Cal.dayMonth.string(from: date)) · \(Cal.relative.localizedString(for: date, relativeTo: Date()))")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                    .textCase(.uppercase)
                                    .padding(.leading, 4)
                            }
                            InfoCard {
                                ForEach(change.items, id: \.self) { ChangeRow(item: $0) }
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 32)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Modificări")
            .refreshable { await store.refresh() }
            .onAppear { store.markChangesSeen() }
            .onChange(of: store.groupChanges.first?.record.id) { store.markChangesSeen() }
        }
    }

    private var statusCard: some View {
        InfoCard {
            HStack(spacing: 14) {
                IconTile(symbol: store.errorMessage == nil ? "checkmark.seal.fill" : "wifi.slash",
                         color: store.errorMessage == nil ? .green : .orange, size: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.errorMessage == nil ? "Orarul e la zi" : "Offline")
                        .font(.headline)
                    if let stamp = store.deptSummary?.stamp {
                        Text("Versiunea din \(stamp)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    if let checked = Cal.parseISODateTime(store.deptSummary?.checkedAt ?? store.index?.checkedAt) {
                        Text("Verificat la facultate \(Cal.relative.localizedString(for: checked, relativeTo: Date()))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(14)

            if let page = store.deptSummary?.source?.page, let url = URL(string: page) {
                Link(destination: url) {
                    HStack {
                        Label("Orarul oficial al facultății", systemImage: "safari")
                        Spacer()
                        Image(systemName: "arrow.up.forward").font(.caption.weight(.semibold))
                    }
                    .padding(14)
                }
            }
        }
    }
}

struct ChangeRow: View {
    let item: ChangeItem

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            IconTile(symbol: symbol, color: color, size: 30)
            VStack(alignment: .leading, spacing: 3) {
                let main = item.to ?? item.from
                Text(main?.title ?? "?")
                    .font(.subheadline.weight(.semibold))
                    .strikethrough(item.type == "del")
                Text(details)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    private func when(_ e: ChangeEntry) -> String {
        var s = "\(dayNames[min(max(e.d, 0), 6)]) \(e.s)–\(e.e)"
        if e.p == "odd" { s += " (impar)" } else if e.p == "even" { s += " (par)" }
        return s
    }

    private var details: String {
        switch item.type {
        case "add":
            guard let to = item.to else { return "" }
            return (["Adăugat", when(to), to.k.map(Kind.name), to.r].compactMap { $0 }).joined(separator: " · ")
        case "del":
            guard let from = item.from else { return "" }
            return (["Eliminat", when(from), from.r].compactMap { $0 }).joined(separator: " · ")
        default:
            guard let from = item.from, let to = item.to else { return "Modificat" }
            var diffs: [String] = []
            if when(from) != when(to) { diffs.append("\(when(from)) → \(when(to))") }
            if from.r != to.r { diffs.append("sala \(from.r ?? "–") → \(to.r ?? "–")") }
            if from.k != to.k { diffs.append("\(from.k.map(Kind.name) ?? "–") → \(to.k.map(Kind.name) ?? "–")") }
            if from.title != to.title { diffs.append("titlu: \(from.title) → \(to.title)") }
            if diffs.isEmpty { diffs.append(when(to)) }
            return diffs.joined(separator: "\n")
        }
    }

    private var symbol: String {
        switch item.type {
        case "add": return "plus"
        case "del": return "minus"
        default: return "arrow.triangle.2.circlepath"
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
