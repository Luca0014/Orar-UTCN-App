import SwiftUI

/// Vederea principala: o zi pe ecran, glisezi stanga/dreapta intre zile.
struct ScheduleView: View {
    @EnvironmentObject private var store: Store
    @State private var selectedDay = Cal.nextWeekday(from: Date())
    @State private var detail: Entry?

    private var days: [Date] {
        let today = Cal.monday(of: Date())
        var start = Cal.add(days: -28, to: today)
        var end = Cal.add(days: 7 * 6, to: today)
        if let weeks = store.index?.calendar.weeks,
           let first = weeks.first.flatMap({ Cal.parse($0.monday) }),
           let last = weeks.last.flatMap({ Cal.parse($0.monday) }) {
            start = min(start, first)
            end = max(end, Cal.add(days: 7, to: last))
        }
        var out: [Date] = []
        var d = start
        while d < end {
            if Cal.weekdayIndex(d) < 5 { out.append(d) }
            d = Cal.add(days: 1, to: d)
        }
        return out
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                WeekStrip(selectedDay: $selectedDay, statusOf: store.status(of:))
                    .padding(.horizontal)
                    .padding(.bottom, 8)
                Divider()
                if let msg = store.errorMessage {
                    Text(msg)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(8)
                        .frame(maxWidth: .infinity)
                        .background(.yellow.opacity(0.15))
                }
                TabView(selection: $selectedDay) {
                    ForEach(days, id: \.self) { day in
                        DayPage(day: day, onSelect: { detail = $0 })
                            .tag(day)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
            }
            .navigationTitle(store.groupTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if store.isLoading { ProgressView() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Azi") {
                        withAnimation { selectedDay = Cal.nextWeekday(from: Date()) }
                    }
                    .disabled(Cal.startOfDay(selectedDay) == Cal.nextWeekday(from: Date()))
                }
            }
            .sheet(item: $detail) { EntryDetailView(entry: $0) }
        }
    }
}

struct WeekStrip: View {
    @Binding var selectedDay: Date
    let statusOf: (Date) -> DayStatus

    private var monday: Date { Cal.monday(of: selectedDay) }

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Button {
                    withAnimation { selectedDay = Cal.add(days: -7, to: selectedDay) }
                } label: { Image(systemName: "chevron.left") }
                Spacer()
                VStack(spacing: 0) {
                    Text(Cal.dayTitle.string(from: selectedDay).capitalized(with: Locale(identifier: "ro_RO")))
                        .font(.subheadline.weight(.semibold))
                    Text(weekLabel)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    withAnimation { selectedDay = Cal.add(days: 7, to: selectedDay) }
                } label: { Image(systemName: "chevron.right") }
            }
            HStack(spacing: 6) {
                ForEach(0..<5, id: \.self) { i in
                    let day = Cal.add(days: i, to: monday)
                    let selected = Cal.startOfDay(day) == Cal.startOfDay(selectedDay)
                    let isToday = Cal.startOfDay(day) == Cal.startOfDay(Date())
                    Button {
                        withAnimation { selectedDay = day }
                    } label: {
                        VStack(spacing: 2) {
                            Text(dayShort[i]).font(.caption2)
                            Text("\(Cal.calendar.component(.day, from: day))")
                                .font(.callout.weight(isToday ? .bold : .regular))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(selected ? Color.accentColor : Color.clear, in: RoundedRectangle(cornerRadius: 10))
                        .foregroundStyle(selected ? Color.white : (isToday ? Color.accentColor : Color.primary))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.top, 4)
    }

    private var weekLabel: String {
        switch statusOf(selectedDay) {
        case .teaching(let w) where w > 0:
            return "Săptămâna \(w) · \(w % 2 == 1 ? "impară" : "pară")"
        case .teaching:
            return ""
        case let other:
            // zilele libere nu au saptamana, dar restul saptamanii poate avea
            for i in 0..<5 {
                if let w = statusOf(Cal.add(days: i, to: monday)).week, w > 0 {
                    return "Săptămâna \(w) · \(w % 2 == 1 ? "impară" : "pară")"
                }
            }
            return other.message
        }
    }
}

struct DayPage: View {
    @EnvironmentObject private var store: Store
    let day: Date
    let onSelect: (Entry) -> Void

    var body: some View {
        let status = store.status(of: day)
        let entries = store.entries(on: day)
        Group {
            if store.dept == nil {
                if store.isLoading {
                    ProgressView("Se încarcă orarul…")
                } else {
                    ContentUnavailableView("Orarul nu e încă descărcat",
                                           systemImage: "icloud.slash",
                                           description: Text("Trage în jos pentru a reîncerca."))
                }
            } else if status.week == nil {
                ContentUnavailableView(status.message, systemImage: icon(for: status))
            } else if entries.isEmpty {
                ContentUnavailableView("Nicio oră", systemImage: "sun.max",
                                       description: Text("Zi liberă pentru grupa ta."))
            } else {
                List {
                    ForEach(Array(entries.enumerated()), id: \.element.id) { i, e in
                        if i > 0, e.s > entries[..<i].map(\.e).max()! {
                            let gap = e.s - entries[..<i].map(\.e).max()!
                            Text("Pauză \(gap) h")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity)
                                .listRowBackground(Color.clear)
                        }
                        Button { onSelect(e) } label: {
                            EntryCard(entry: e, isNow: isNow(e))
                        }
                        .buttonStyle(.plain)
                    }
                    footer
                }
                .listStyle(.insetGrouped)
            }
        }
        .refreshable { await store.refresh() }
    }

    private var footer: some View {
        Section {
            EmptyView()
        } footer: {
            if let stamp = store.deptSummary?.stamp ?? store.dept?.stamp {
                Text("Orar publicat: \(stamp)")
            }
        }
    }

    private func isNow(_ e: Entry) -> Bool {
        let now = Date()
        guard Cal.startOfDay(now) == Cal.startOfDay(day) else { return false }
        let h = Cal.calendar.component(.hour, from: now)
        return h >= e.s && h < e.e
    }

    private func icon(for status: DayStatus) -> String {
        switch status {
        case .holiday: return "party.popper"
        case .vacation: return "snowflake"
        case .session, .retake: return "pencil.and.list.clipboard"
        case .weekend: return "bed.double"
        default: return "calendar.badge.exclamationmark"
        }
    }
}
