import SwiftUI

/// Ecranul principal: o zi pe ecran, glisezi stanga/dreapta intre zile.
struct ScheduleView: View {
    @EnvironmentObject private var store: Store
    @State private var selectedDay = Cal.nextWeekday(from: Date())
    @State private var detail: DetailItem?

    private var days: [Date] {
        let thisWeek = Cal.monday(of: Date())
        var start = Cal.add(days: -28, to: thisWeek)
        var end = Cal.add(days: 7 * 6, to: thisWeek)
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
        let days = days
        NavigationStack {
            VStack(spacing: 0) {
                DayHeader(selectedDay: $selectedDay, range: (days.first ?? selectedDay)...(days.last ?? selectedDay))
                TabView(selection: $selectedDay) {
                    ForEach(days, id: \.self) { day in
                        DayPage(day: day) { detail = DetailItem(entry: $0, day: day) }
                            .tag(day)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
            }
            .background(Color(.systemGroupedBackground))
            .toolbar(.hidden, for: .navigationBar)
            .sheet(item: $detail) { item in
                EntryDetailView(entry: item.entry, day: item.day)
            }
            .sensoryFeedback(.selection, trigger: selectedDay)
        }
    }
}

struct DetailItem: Identifiable {
    let entry: Entry
    var day: Date?
    var id: String { entry.id + (day.map(Cal.iso) ?? "") }
}

// MARK: - Antet

private struct DayHeader: View {
    @EnvironmentObject private var store: Store
    @Binding var selectedDay: Date
    let range: ClosedRange<Date>

    private var today: Date { Cal.nextWeekday(from: Date()) }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(subtitle)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)
                        .contentTransition(.numericText())
                    Text(relativeDayName(selectedDay))
                        .font(.largeTitle.weight(.bold))
                        .contentTransition(.opacity)
                }
                Spacer()
                if store.isLoading {
                    ProgressView().padding(.bottom, 8)
                }
                if Cal.startOfDay(selectedDay) != today {
                    Button {
                        withAnimation(.snappy) { selectedDay = today }
                    } label: {
                        Text(Cal.startOfDay(Date()) == today ? "Azi" : "Luni")
                            .font(.subheadline.weight(.semibold))
                    }
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.capsule)
                    .padding(.bottom, 4)
                    .transition(.scale.combined(with: .opacity))
                }
            }
            .animation(.snappy, value: selectedDay)

            WeekStrip(selectedDay: $selectedDay, range: range)

            if let msg = store.errorMessage {
                Label(msg, systemImage: "wifi.slash")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 10)
    }

    private var subtitle: String {
        var parts = [Cal.dayMonth.string(from: selectedDay)]
        if let w = weekNumber { parts.append("Săpt. \(w) · \(w % 2 == 1 ? "impară" : "pară")") }
        parts.append(store.groupTitle)
        return parts.joined(separator: " · ")
    }

    /// Saptamana din semestru (si pentru zilele libere din mijlocul ei).
    private var weekNumber: Int? {
        let monday = Cal.monday(of: selectedDay)
        for i in 0..<5 {
            if let w = store.status(of: Cal.add(days: i, to: monday)).week, w > 0 { return w }
        }
        return nil
    }
}

private struct WeekStrip: View {
    @EnvironmentObject private var store: Store
    @Binding var selectedDay: Date
    let range: ClosedRange<Date>

    private var monday: Date { Cal.monday(of: selectedDay) }

    var body: some View {
        HStack(spacing: 4) {
            arrow("chevron.left", weeks: -1)
            ForEach(0..<5, id: \.self) { i in
                dayCell(Cal.add(days: i, to: monday), index: i)
            }
            arrow("chevron.right", weeks: 1)
        }
        .gesture(
            DragGesture(minimumDistance: 30).onEnded { g in
                if g.translation.width < -50 { move(weeks: 1) }
                if g.translation.width > 50 { move(weeks: -1) }
            }
        )
    }

    private func arrow(_ symbol: String, weeks: Int) -> some View {
        Button { move(weeks: weeks) } label: {
            Image(systemName: symbol)
                .font(.footnote.weight(.semibold))
                .frame(width: 24, height: 44)
                .contentShape(Rectangle())
        }
        .foregroundStyle(.secondary)
        .disabled(!range.contains(Cal.add(days: 7 * weeks, to: selectedDay)))
    }

    private func move(weeks: Int) {
        let target = Cal.add(days: 7 * weeks, to: selectedDay)
        guard range.contains(target) else { return }
        withAnimation(.snappy) { selectedDay = target }
    }

    private func dayCell(_ day: Date, index: Int) -> some View {
        let selected = Cal.startOfDay(day) == Cal.startOfDay(selectedDay)
        let isToday = Cal.startOfDay(day) == Cal.startOfDay(Date())
        let entries = store.entries(on: day)
        let off = store.status(of: day).week == nil
        return Button {
            withAnimation(.snappy) { selectedDay = day }
        } label: {
            VStack(spacing: 5) {
                Text(dayShort[index].uppercased())
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(selected ? Color.accentColor : .secondary)
                Text("\(Cal.calendar.component(.day, from: day))")
                    .font(.title3.weight(selected || isToday ? .bold : .medium).monospacedDigit())
                    .foregroundStyle(selected ? Color.white : (isToday ? Color.accentColor : (off ? Color.secondary : Color.primary)))
                    .frame(width: 40, height: 40)
                    .background {
                        if selected {
                            Circle().fill(Color.accentColor.gradient)
                        } else if isToday {
                            Circle().strokeBorder(Color.accentColor.opacity(0.5), lineWidth: 1.5)
                        }
                    }
                HStack(spacing: 3) {
                    ForEach(Array(entries.prefix(5).enumerated()), id: \.offset) { _, e in
                        Circle().fill(e.color).frame(width: 5, height: 5)
                    }
                }
                .frame(height: 5)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(dayNames[index]) \(Cal.calendar.component(.day, from: day)), \(entries.count) ore")
    }
}

// MARK: - Pagina unei zile

private enum TimelineItem: Identifiable {
    case lesson(Entry)
    case gap(from: Int, to: Int)

    var id: String {
        switch self {
        case .lesson(let e): return e.id
        case .gap(let a, let b): return "gap-\(a)-\(b)"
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
        ScrollView {
            VStack(spacing: 12) {
                if store.dept == nil {
                    placeholder
                } else if status.week == nil {
                    ContentUnavailableView(status.message, systemImage: icon(for: status),
                                           description: Text(offDescription(status)))
                        .containerRelativeFrame(.vertical) { h, _ in h * 0.75 }
                } else if entries.isEmpty {
                    ContentUnavailableView("Nicio oră", systemImage: "sun.max.fill",
                                           description: Text("Zi liberă pentru grupa ta."))
                        .symbolRenderingMode(.multicolor)
                        .containerRelativeFrame(.vertical) { h, _ in h * 0.75 }
                } else {
                    TimelineView(.periodic(from: .now, by: 30)) { ctx in
                        VStack(spacing: 12) {
                            if Cal.startOfDay(ctx.date) == Cal.startOfDay(day) {
                                NowCard(entries: entries, day: day, now: ctx.date, onSelect: onSelect)
                            }
                            ForEach(timeline(entries)) { item in
                                switch item {
                                case .lesson(let e):
                                    Button { onSelect(e) } label: {
                                        LessonRow(entry: e, day: day, now: ctx.date)
                                    }
                                    .buttonStyle(PressableStyle())
                                case .gap(let a, let b):
                                    BreakRow(hours: b - a)
                                }
                            }
                        }
                    }
                    footer
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 32)
        }
        .scrollIndicators(.hidden)
        .refreshable { await store.refresh() }
    }

    private func timeline(_ entries: [Entry]) -> [TimelineItem] {
        var items: [TimelineItem] = []
        var lastEnd: Int?
        for e in entries {
            if let lastEnd, e.s > lastEnd { items.append(.gap(from: lastEnd, to: e.s)) }
            items.append(.lesson(e))
            lastEnd = max(lastEnd ?? 0, e.e)
        }
        return items
    }

    @ViewBuilder private var placeholder: some View {
        if store.isLoading {
            ProgressView("Se încarcă orarul…")
                .containerRelativeFrame(.vertical) { h, _ in h * 0.75 }
        } else {
            ContentUnavailableView {
                Label("Orarul nu e descărcat", systemImage: "icloud.slash")
            } description: {
                Text("Verifică conexiunea la internet.")
            } actions: {
                Button("Reîncearcă") { Task { await store.refresh() } }
                    .buttonStyle(.borderedProminent)
            }
            .containerRelativeFrame(.vertical) { h, _ in h * 0.75 }
        }
    }

    private var footer: some View {
        VStack(spacing: 2) {
            if let stamp = store.deptSummary?.stamp ?? store.dept?.stamp {
                Text("Orar publicat \(stamp)")
            }
            if let last = store.lastRefresh {
                Text("Actualizat \(Cal.relative.localizedString(for: last, relativeTo: Date()))")
            }
        }
        .font(.caption2)
        .foregroundStyle(.tertiary)
        .padding(.top, 8)
    }

    private func icon(for status: DayStatus) -> String {
        switch status {
        case .holiday: return "party.popper.fill"
        case .vacation: return "snowflake"
        case .session, .retake: return "pencil.and.list.clipboard"
        case .weekend: return "cup.and.saucer.fill"
        default: return "calendar.badge.exclamationmark"
        }
    }

    private func offDescription(_ status: DayStatus) -> String {
        switch status {
        case .holiday: return "Nu se țin ore."
        case .vacation: return "Odihnește-te, ne vedem în ianuarie."
        case .session: return "Succes la examene!"
        case .retake: return "Succes!"
        default: return "Nu sunt ore programate."
        }
    }
}

// MARK: - Card "Acum / Urmeaza"

private struct NowCard: View {
    let entries: [Entry]
    let day: Date
    let now: Date
    let onSelect: (Entry) -> Void

    var body: some View {
        if let cur = entries.first(where: { $0.start(on: day) <= now && now < $0.end(on: day) }) {
            let next = entries.first { $0.start(on: day) >= cur.end(on: day) }
            card(entry: cur, eyebrow: "Acum", symbol: "dot.radiowaves.left.and.right") {
                let total = cur.end(on: day).timeIntervalSince(cur.start(on: day))
                let done = now.timeIntervalSince(cur.start(on: day))
                ProgressView(value: done, total: total)
                    .tint(.white)
                    .background(Color.white.opacity(0.25), in: Capsule())
                HStack {
                    Text("Se termină în \(durationText(cur.end(on: day).timeIntervalSince(now)))")
                    Spacer()
                    if let next { Text("Apoi: \(next.shortTitle)").lineLimit(1) }
                }
                .font(.caption.weight(.medium))
                .opacity(0.9)
            }
        } else if let next = entries.first(where: { $0.start(on: day) > now }) {
            card(entry: next, eyebrow: "Urmează în \(durationText(next.start(on: day).timeIntervalSince(now)))",
                 symbol: "clock.fill") { EmptyView() }
        } else {
            HStack(spacing: 14) {
                IconTile(symbol: "checkmark", color: .green, size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Gata pe azi").font(.headline)
                    Text("Ai terminat toate orele.").font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(16)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
    }

    private func card<Extra: View>(entry: Entry, eyebrow: String, symbol: String,
                                   @ViewBuilder extra: () -> Extra) -> some View {
        Button { onSelect(entry) } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label(eyebrow, systemImage: symbol)
                        .font(.caption.weight(.bold))
                        .textCase(.uppercase)
                        .symbolEffect(.pulse, options: .repeating, isActive: eyebrow == "Acum")
                    Spacer()
                    Image(systemName: entry.style.symbol)
                        .font(.title3)
                        .opacity(0.8)
                }
                .opacity(0.9)
                VStack(alignment: .leading, spacing: 4) {
                    Text(entry.title)
                        .font(.title2.weight(.bold))
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    Text([entry.style.name, "\(hourText(entry.s))–\(hourText(entry.e))", entry.r].compactMap { $0 }.joined(separator: " · "))
                        .font(.subheadline.weight(.medium))
                        .opacity(0.9)
                }
                extra()
            }
            .foregroundStyle(.white)
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(entry.color.gradient, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .shadow(color: entry.color.opacity(0.35), radius: 12, y: 6)
        }
        .buttonStyle(PressableStyle())
    }
}

// MARK: - Randuri

struct LessonRow: View {
    let entry: Entry
    var day: Date?
    var now: Date = Date()

    private var isPast: Bool { day.map { entry.end(on: $0) <= now } ?? false }
    private var isNow: Bool { day.map { entry.start(on: $0) <= now && now < entry.end(on: $0) } ?? false }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .trailing, spacing: 2) {
                Text(hourText(entry.s)).font(.subheadline.weight(.semibold))
                Text(hourText(entry.e)).font(.caption).foregroundStyle(.secondary)
            }
            .monospacedDigit()
            .lineLimit(1)
            .fixedSize()
            .frame(width: 46, alignment: .trailing)
            .padding(.top, 14)

            HStack(spacing: 0) {
                Rectangle().fill(entry.color.gradient).frame(width: 4)
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Label(entry.style.name, systemImage: entry.style.symbol)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(entry.color)
                        Spacer(minLength: 4)
                        if let tag = tagText {
                            Text(tag)
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                    Text(entry.title)
                        .font(.headline)
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    if entry.r != nil || entry.prof != nil {
                        HStack(spacing: 8) {
                            if let r = entry.r, !r.isEmpty {
                                Chip(text: r, symbol: "mappin", color: entry.color)
                            }
                            if let prof = entry.prof {
                                Text(prof)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                        }
                    }
                    if let opt = entry.opt {
                        Text(OptKind.name(opt))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 11)
                Spacer(minLength: 0)
            }
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                if isNow {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(entry.color, lineWidth: 2)
                }
            }
        }
        .opacity(isPast ? 0.45 : 1)
        .accessibilityElement(children: .combine)
    }

    private var tagText: String? {
        let parts = [
            entry.parityText,
            entry.weeksText,
            entry.all == false ? entry.sg.map { "semigr. " + $0.map(String.init).joined(separator: ",") } : nil,
        ].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}

private struct BreakRow: View {
    let hours: Int

    var body: some View {
        HStack(spacing: 10) {
            line
            Label("Pauză \(hours) h", systemImage: "cup.and.saucer")
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
                .fixedSize()
            line
        }
        .padding(.leading, 58)
        .padding(.vertical, 2)
    }

    private var line: some View {
        Rectangle()
            .fill(.quaternary)
            .frame(height: 1)
    }
}

/// Se micsoreaza usor la apasare, ca butoanele din iOS.
struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.snappy(duration: 0.2), value: configuration.isPressed)
    }
}
