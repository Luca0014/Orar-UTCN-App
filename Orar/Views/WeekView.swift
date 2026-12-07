import SwiftUI

/// Toata saptamana intr-o grila, ca in aplicatia Calendar.
struct WeekView: View {
    @EnvironmentObject private var store: Store
    @State private var mode: Mode = .current
    @State private var detail: DetailItem?

    enum Mode: String, CaseIterable, Identifiable {
        case current = "Curentă", odd = "Impară", even = "Pară"
        var id: String { rawValue }
    }

    private var monday: Date {
        // In weekend aratam saptamana care urmeaza.
        Cal.monday(of: Cal.nextWeekday(from: Date()))
    }

    private var currentWeek: Int? {
        for i in 0..<5 {
            if let w = store.status(of: Cal.add(days: i, to: monday)).week, w > 0 { return w }
        }
        return nil
    }

    private func entries(day: Int) -> [Entry] {
        switch mode {
        case .current: return store.entries(on: Cal.add(days: day, to: monday))
        case .odd: return store.entries(weekday: day).filter { $0.p != "even" }
        case .even: return store.entries(weekday: day).filter { $0.p != "odd" }
        }
    }

    var body: some View {
        let all = store.groupEntries
        let startHour = min(all.map(\.s).min() ?? 8, 8)
        let endHour = max(all.map(\.e).max() ?? 20, startHour + 8)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Picker("Săptămâna", selection: $mode) {
                        ForEach(Mode.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)

                    if mode == .current {
                        Text(currentWeek.map { "Săptămâna \($0) · \($0 % 2 == 1 ? "impară" : "pară")" }
                             ?? "Fără ore săptămâna aceasta")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .textCase(.uppercase)
                    }

                    WeekGrid(
                        columns: (0..<5).map { entries(day: $0) },
                        dates: mode == .current ? (0..<5).map { Cal.add(days: $0, to: monday) } : nil,
                        startHour: startHour,
                        endHour: endHour,
                        onSelect: { e, day in detail = DetailItem(entry: e, day: day) }
                    )
                    .padding(12)
                    .background(Color(.secondarySystemGroupedBackground),
                                in: RoundedRectangle(cornerRadius: 20, style: .continuous))

                    Legend(kinds: Array(Set(all.map(\.k))).sorted { order($0) < order($1) })
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 32)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Săptămâna")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Text(store.groupTitle)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            }
            .refreshable { await store.refresh() }
            .sheet(item: $detail) { EntryDetailView(entry: $0.entry, day: $0.day) }
            .sensoryFeedback(.selection, trigger: mode)
        }
    }

    private func order(_ k: String) -> Int {
        ["C", "S", "L", "P", "SP"].firstIndex(of: k) ?? 9
    }
}

private struct Legend: View {
    let kinds: [String]

    var body: some View {
        HStack(spacing: 14) {
            ForEach(kinds, id: \.self) { k in
                let st = KindStyle.of(k)
                HStack(spacing: 5) {
                    Circle().fill(st.color).frame(width: 8, height: 8)
                    Text(st.name)
                }
            }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity)
    }
}

struct WeekGrid: View {
    let columns: [[Entry]]
    let dates: [Date]?
    let startHour: Int
    let endHour: Int
    let onSelect: (Entry, Date?) -> Void

    private let hourHeight: CGFloat = 54
    private let timeWidth: CGFloat = 30
    private var height: CGFloat { CGFloat(endHour - startHour) * hourHeight }

    var body: some View {
        VStack(spacing: 8) {
            // antetul zilelor
            HStack(spacing: 0) {
                Color.clear.frame(width: timeWidth)
                ForEach(0..<5, id: \.self) { i in
                    let isToday = dates.map { Cal.startOfDay($0[i]) == Cal.startOfDay(Date()) } ?? false
                    VStack(spacing: 2) {
                        Text(dayShort[i].uppercased())
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(isToday ? Color.accentColor : .secondary)
                        if let dates {
                            Text("\(Cal.calendar.component(.day, from: dates[i]))")
                                .font(.subheadline.weight(.bold).monospacedDigit())
                                .foregroundStyle(isToday ? Color.white : .primary)
                                .frame(width: 28, height: 28)
                                .background {
                                    if isToday { Circle().fill(Color.accentColor) }
                                }
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }

            ZStack(alignment: .topLeading) {
                // liniile orelor
                ForEach(startHour...endHour, id: \.self) { h in
                    HStack(spacing: 4) {
                        Text("\(h)")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .frame(width: timeWidth - 6, alignment: .trailing)
                        Rectangle().fill(.quaternary).frame(height: 0.5)
                    }
                    .offset(y: CGFloat(h - startHour) * hourHeight - 6)
                }

                HStack(spacing: 0) {
                    Color.clear.frame(width: timeWidth)
                    ForEach(0..<5, id: \.self) { i in
                        DayColumn(entries: columns[i], date: dates?[i], startHour: startHour,
                                  hourHeight: hourHeight, onSelect: onSelect)
                            .frame(maxWidth: .infinity)
                            .frame(height: height)
                    }
                }

                nowLine
            }
            .frame(height: height + 6, alignment: .top)
        }
    }

    @ViewBuilder private var nowLine: some View {
        if let dates, let i = dates.firstIndex(where: { Cal.startOfDay($0) == Cal.startOfDay(Date()) }) {
            TimelineView(.periodic(from: .now, by: 60)) { ctx in
                let comps = Cal.calendar.dateComponents([.hour, .minute], from: ctx.date)
                let hours = Double(comps.hour ?? 0) + Double(comps.minute ?? 0) / 60
                if hours >= Double(startHour) && hours <= Double(endHour) {
                    GeometryReader { geo in
                        let colWidth = (geo.size.width - timeWidth) / 5
                        let y = CGFloat(hours - Double(startHour)) * hourHeight
                        ZStack(alignment: .leading) {
                            Rectangle().fill(.red).frame(width: colWidth, height: 2)
                            Circle().fill(.red).frame(width: 8, height: 8).offset(x: -4)
                        }
                        .offset(x: timeWidth + colWidth * CGFloat(i), y: y - 1)
                    }
                    .allowsHitTesting(false)
                }
            }
        }
    }
}

private struct DayColumn: View {
    let entries: [Entry]
    let date: Date?
    let startHour: Int
    let hourHeight: CGFloat
    let onSelect: (Entry, Date?) -> Void

    var body: some View {
        GeometryReader { geo in
            ForEach(layout(entries), id: \.entry.id) { item in
                let w = geo.size.width / CGFloat(item.lanes)
                Button { onSelect(item.entry, date) } label: {
                    Block(entry: item.entry, compact: item.lanes > 1)
                }
                .buttonStyle(PressableStyle())
                .frame(width: w - 2, height: CGFloat(item.entry.e - item.entry.s) * hourHeight - 2)
                .offset(x: w * CGFloat(item.lane) + 1, y: CGFloat(item.entry.s - startHour) * hourHeight + 1)
            }
        }
    }

    struct Placed {
        let entry: Entry
        var lane: Int
        var lanes: Int
    }

    /// Orele care se suprapun se pun una langa alta.
    private func layout(_ entries: [Entry]) -> [Placed] {
        let sorted = entries.sorted { ($0.s, $0.e) < ($1.s, $1.e) }
        var result: [Placed] = []
        var cluster: [Int] = []          // indici in result
        var laneEnds: [Int] = []
        var clusterEnd = Int.min

        func closeCluster() {
            for i in cluster { result[i].lanes = laneEnds.count }
            cluster = []
            laneEnds = []
        }

        for e in sorted {
            if e.s >= clusterEnd { closeCluster() }
            let lane = laneEnds.firstIndex { $0 <= e.s } ?? laneEnds.count
            if lane == laneEnds.count { laneEnds.append(e.e) } else { laneEnds[lane] = e.e }
            result.append(Placed(entry: e, lane: lane, lanes: 1))
            cluster.append(result.count - 1)
            clusterEnd = max(clusterEnd, e.e)
        }
        closeCluster()
        return result
    }
}

private struct Block: View {
    let entry: Entry
    let compact: Bool

    var body: some View {
        HStack(spacing: 0) {
            Rectangle().fill(entry.color).frame(width: 3)
            VStack(alignment: .leading, spacing: 1) {
                Text(entry.shortTitle)
                    .font(.system(size: compact ? 9 : 10.5, weight: .semibold))
                    .foregroundStyle(entry.color)
                    .lineLimit(3)
                    .minimumScaleFactor(0.8)
                if let r = entry.r {
                    Text(r)
                        .font(.system(size: compact ? 8 : 9))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 3)
            .padding(.vertical, 3)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(entry.color.opacity(0.16))
        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
    }
}
