import SwiftUI

extension Entry {
    var color: Color {
        switch k {
        case "C": return .blue
        case "S": return .green
        case "L": return .orange
        case "P": return .purple
        case "SP": return .teal
        default: return .gray
        }
    }
}

struct KindBadge: View {
    let kind: String
    let color: Color

    var body: some View {
        Text(Kind.name(kind))
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(color.opacity(0.15), in: Capsule())
            .foregroundStyle(color)
    }
}

struct EntryCard: View {
    let entry: Entry
    var isNow = false
    var showParity = false

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .trailing, spacing: 2) {
                Text(hourText(entry.s)).font(.subheadline.monospacedDigit().weight(.semibold))
                Text(hourText(entry.e)).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
            }
            .frame(width: 46, alignment: .trailing)

            RoundedRectangle(cornerRadius: 2)
                .fill(entry.color)
                .frame(width: 4)

            VStack(alignment: .leading, spacing: 4) {
                Text(entry.title)
                    .font(.body.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 6) {
                    KindBadge(kind: entry.k, color: entry.color)
                    if let r = entry.r, !r.isEmpty {
                        Label(r, systemImage: "mappin.and.ellipse")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                if let prof = entry.prof {
                    Text(prof).font(.caption).foregroundStyle(.secondary)
                }
                let extras = [
                    showParity ? entry.parityText : nil,
                    entry.weeksText,
                    entry.opt.map(OptKind.name),
                    entry.note,
                    semigroupText,
                ].compactMap { $0 }
                if !extras.isEmpty {
                    Text(extras.joined(separator: " · "))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 6)
        .overlay(alignment: .topTrailing) {
            if isNow {
                Text("ACUM")
                    .font(.caption2.weight(.bold))
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(Color.accentColor, in: Capsule())
                    .foregroundStyle(.white)
            }
        }
    }

    private var semigroupText: String? {
        guard entry.all == false, let sg = entry.sg, !sg.isEmpty else { return nil }
        return "semigr. " + sg.map(String.init).joined(separator: ", ")
    }
}

struct EntryDetailView: View {
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss
    let entry: Entry

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        KindBadge(kind: entry.k, color: entry.color)
                        Text(entry.title).font(.title2.weight(.bold))
                        if let a = entry.a, a != entry.title {
                            Text(a).foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }
                Section {
                    row("Ziua", dayNames[entry.d])
                    row("Ora", "\(hourText(entry.s)) – \(hourText(entry.e))")
                    if let p = entry.parityText { row("Săptămâna", p) }
                    if let w = entry.weeksText { row("Doar în", w) }
                    if let prof = entry.prof { row("Cadru didactic", prof) }
                    if let sg = entry.sg, entry.all == false {
                        row("Semigrupa", sg.map(String.init).joined(separator: ", "))
                    }
                    if let opt = entry.opt { row("Tip", OptKind.name(opt)) }
                    if let note = entry.note { row("Notă", note) }
                }
                if entry.r != nil || store.place(for: entry) != nil {
                    Section("Locație") {
                        if let r = entry.r { row("Sala", r) }
                        if let place = store.place(for: entry) {
                            Text(place.desc)
                            if let addr = place.address,
                               let url = URL(string: "https://maps.apple.com/?q=" + (addr.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")) {
                                Link(destination: url) {
                                    Label("Deschide în Hărți", systemImage: "map")
                                }
                            }
                        }
                    }
                }
                if let raw = entry.raw {
                    Section("Text original din orar") {
                        Text(raw).font(.footnote.monospaced()).textSelection(.enabled)
                    }
                }
            }
            .navigationTitle("Detalii")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Gata") { dismiss() }
                }
            }
        }
    }

    private func row(_ label: String, _ value: String) -> some View {
        LabeledContent(label, value: value)
    }
}
