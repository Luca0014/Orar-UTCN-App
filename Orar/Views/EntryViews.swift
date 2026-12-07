import SwiftUI
import MapKit

/// Detaliile unei ore, deschise ca sheet.
struct EntryDetailView: View {
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss
    let entry: Entry
    var day: Date?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    header
                    InfoCard {
                        InfoRow(symbol: "clock.fill", color: .blue, label: "Când", value: whenText)
                        InfoRow(symbol: "repeat", color: .cyan, label: "Săptămâna", value: repeatText)
                        if let prof = entry.prof {
                            InfoRow(symbol: "person.fill", color: .green, label: "Cadru didactic", value: prof)
                        }
                        if let sg = entry.sg, entry.all == false {
                            InfoRow(symbol: "person.2.fill", color: .mint, label: "Semigrupa",
                                    value: sg.map(String.init).joined(separator: ", "))
                        }
                        if let opt = entry.opt {
                            InfoRow(symbol: "star.fill", color: .yellow, label: "Tip", value: OptKind.name(opt))
                        }
                        if let note = entry.note {
                            InfoRow(symbol: "info.circle.fill", color: .gray, label: "Notă", value: note)
                        }
                    }
                    if entry.r != nil || store.place(for: entry) != nil {
                        LocationCard(entry: entry, place: store.place(for: entry))
                    }
                    if let raw = entry.raw {
                        InfoCard {
                            DisclosureGroup {
                                Text(raw)
                                    .font(.footnote.monospaced())
                                    .foregroundStyle(.secondary)
                                    .textSelection(.enabled)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.top, 6)
                            } label: {
                                Label("Textul original din orar", systemImage: "doc.text")
                                    .font(.subheadline)
                                    .foregroundStyle(.primary)
                            }
                            .tint(.secondary)
                            .padding(14)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { dismiss() } label: { Image(systemName: "xmark") }
                        .accessibilityLabel("Închide")
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private var header: some View {
        VStack(spacing: 10) {
            IconTile(symbol: entry.style.symbol, color: entry.color, size: 64)
                .shadow(color: entry.color.opacity(0.35), radius: 10, y: 5)
            Text(entry.title)
                .font(.title2.weight(.bold))
                .multilineTextAlignment(.center)
            Text(entry.style.name + (entry.a.map { $0 != entry.title ? " · \($0)" : "" } ?? ""))
                .font(.subheadline.weight(.medium))
                .foregroundStyle(entry.color)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 20)
    }

    private var whenText: String {
        let dayText: String
        if let day {
            dayText = "\(relativeDayName(day)), \(Cal.dayMonth.string(from: day))"
        } else {
            dayText = dayNames[entry.d]
        }
        return "\(dayText) · \(hourText(entry.s)) – \(hourText(entry.e))"
    }

    private var repeatText: String {
        var parts: [String] = []
        switch entry.p {
        case "odd": parts.append("Doar în săptămânile impare")
        case "even": parts.append("Doar în săptămânile pare")
        default: parts.append("În fiecare săptămână")
        }
        if let w = entry.weeksText { parts.append(w) }
        return parts.joined(separator: " · ")
    }
}

struct InfoCard<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Group(subviews: content) { subviews in
                ForEach(Array(subviews.enumerated()), id: \.offset) { i, sub in
                    if i > 0 { Divider().padding(.leading, 56) }
                    sub
                }
            }
        }
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

struct InfoRow: View {
    let symbol: String
    let color: Color
    let label: String
    let value: String

    var body: some View {
        HStack(spacing: 12) {
            IconTile(symbol: symbol, color: color, size: 30)
            VStack(alignment: .leading, spacing: 1) {
                Text(label).font(.caption).foregroundStyle(.secondary)
                Text(value).font(.body).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .accessibilityElement(children: .combine)
    }
}

private struct LocationCard: View {
    let entry: Entry
    let place: (desc: String, address: String?)?
    @State private var coordinate: CLLocationCoordinate2D?

    var body: some View {
        InfoCard {
            if let r = entry.r {
                InfoRow(symbol: "door.left.hand.open", color: .orange, label: "Sala", value: r)
            }
            if let place {
                InfoRow(symbol: "building.2.fill", color: .brown, label: "Clădirea", value: place.desc)
            }
            if let coordinate {
                Map(initialPosition: .region(MKCoordinateRegion(center: coordinate,
                                                                latitudinalMeters: 500, longitudinalMeters: 500))) {
                    Marker(entry.r ?? "Sala", systemImage: "graduationcap.fill", coordinate: coordinate)
                        .tint(entry.color)
                }
                .frame(height: 150)
                .allowsHitTesting(false)
            }
            if let url = mapsURL {
                Link(destination: url) {
                    HStack {
                        Label("Deschide în Hărți", systemImage: "map.fill")
                        Spacer()
                        Image(systemName: "arrow.up.forward").font(.caption.weight(.semibold))
                    }
                    .padding(14)
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .task(id: place?.address) {
            if let address = place?.address { coordinate = await Geo.lookup(address) }
        }
    }

    private var mapsURL: URL? {
        guard let address = place?.address,
              let q = address.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else { return nil }
        return URL(string: "https://maps.apple.com/?q=\(q)")
    }
}

@MainActor
enum Geo {
    private static var cache: [String: CLLocationCoordinate2D] = [:]

    static func lookup(_ address: String) async -> CLLocationCoordinate2D? {
        if let c = cache[address] { return c }
        let req = MKLocalSearch.Request()
        req.naturalLanguageQuery = address
        req.region = MKCoordinateRegion(center: CLLocationCoordinate2D(latitude: 46.77, longitude: 23.59),
                                        latitudinalMeters: 20_000, longitudinalMeters: 20_000)
        guard let item = try? await MKLocalSearch(request: req).start().mapItems.first else { return nil }
        let c = item.placemark.coordinate
        cache[address] = c
        return c
    }
}
