import SwiftUI

struct GroupRef: Hashable, Identifiable {
    var dept: String
    var group: GroupInfo
    var id: String { dept + "/" + group.id }
}

extension Store {
    var allGroups: [GroupRef] {
        guard let index else { return [] }
        return index.depts.flatMap { dept, summary in
            summary.groups.map { GroupRef(dept: dept, group: $0) }
        }
    }
}

// MARK: - Fluxul

/// Bun venit -> facultatea -> anul si specializarea -> grupa -> semigrupa -> gata.
/// Un singur ecran cu bara de progres; pasii aluneca unul dupa altul.
struct OnboardingView: View {
    @EnvironmentObject private var store: Store
    var showWelcome = true
    let onDone: (Selection) -> Void

    private enum Step: Int, Comparable {
        case welcome, faculty, program, group, semigroup, done
        static func < (a: Step, b: Step) -> Bool { a.rawValue < b.rawValue }
    }

    @State private var step: Step = .faculty
    @State private var forward = true
    @State private var faculty: Faculty?
    @State private var year: Int?
    @State private var program: String?
    @State private var groupRef: GroupRef?
    @State private var semigroup: Int?
    @State private var didStart = false

    var body: some View {
        ZStack {
            if step == .welcome {
                WelcomeStep { go(.faculty) }
                    .transition(.asymmetric(insertion: .opacity, removal: .move(edge: .leading).combined(with: .opacity)))
            } else {
                VStack(spacing: 0) {
                    if step != .done { topBar }
                    content
                        .id(step)
                        .transition(.asymmetric(
                            insertion: .move(edge: forward ? .trailing : .leading).combined(with: .opacity),
                            removal: .move(edge: forward ? .leading : .trailing).combined(with: .opacity)))
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                }
                .background(Color(.systemGroupedBackground))
            }
        }
        .sensoryFeedback(.selection, trigger: step)
        .task {
            if !didStart {
                didStart = true
                step = showWelcome ? .welcome : .faculty
            }
            if store.index == nil { await store.refresh() }
        }
    }

    // MARK: Navigare

    private func go(_ next: Step) {
        forward = next > step
        withAnimation(.spring(duration: 0.45, bounce: 0.12)) { step = next }
    }

    private func back() {
        switch step {
        case .program: go(.faculty)
        case .group: go(.program)
        case .semigroup: go(faculty == nil ? .faculty : .group)   // fara facultate = venit din cautare
        case .done:
            if (groupRef?.group.sgs.count ?? 0) > 1 { go(.semigroup) } else { go(faculty == nil ? .faculty : .group) }
        default: if showWelcome { go(.welcome) }
        }
    }

    private var canGoBack: Bool { step != .faculty || showWelcome }

    private var progress: Double {
        switch step {
        case .welcome, .faculty: 0.25
        case .program: 0.5
        case .group: 0.75
        case .semigroup, .done: 1
        }
    }

    private var topBar: some View {
        HStack(spacing: 14) {
            Button(action: back) {
                Image(systemName: "chevron.left")
                    .font(.body.weight(.semibold))
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(Color(.secondarySystemGroupedBackground)))
                    .overlay(Circle().strokeBorder(Color.primary.opacity(0.08)))
            }
            .tint(.primary)
            .opacity(canGoBack ? 1 : 0)
            .disabled(!canGoBack)
            .accessibilityLabel("Înapoi")

            GeometryReader { g in
                Capsule().fill(Color.primary.opacity(0.08))
                    .overlay(alignment: .leading) {
                        Capsule().fill(Color.primary)
                            .frame(width: g.size.width * progress)
                    }
            }
            .frame(height: 3)
            .animation(.spring(duration: 0.5), value: progress)

            Color.clear.frame(width: 40, height: 40)
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 4)
    }

    // MARK: Pasii

    @ViewBuilder private var content: some View {
        switch step {
        case .welcome:
            EmptyView()
        case .faculty:
            FacultyStep { fac in
                faculty = fac; year = nil; program = nil
                go(.program)
            } onGroup: { ref in
                faculty = nil
                pick(ref)
            }
        case .program:
            if let faculty {
                ProgramStep(faculty: faculty, year: $year) { prog in
                    program = prog
                    go(.group)
                }
            }
        case .group:
            if let faculty, let year, let program {
                GroupStep(faculty: faculty, year: year, program: program) { pick($0) }
            }
        case .semigroup:
            if let groupRef {
                SemigroupStep(ref: groupRef) { sg in
                    semigroup = sg
                    go(.done)
                }
            }
        case .done:
            if let groupRef {
                DoneStep(ref: groupRef, semigroup: semigroup) {
                    onDone(Selection(dept: groupRef.dept, groupId: groupRef.group.id, semigroup: semigroup))
                } onChange: {
                    go(.faculty)
                }
            }
        }
    }

    private func pick(_ ref: GroupRef) {
        groupRef = ref
        if ref.group.sgs.count > 1 {
            semigroup = nil
            go(.semigroup)
        } else {
            semigroup = ref.group.sgs.first
            go(.done)
        }
    }
}

// MARK: - Stil comun

/// Suprafata unui card: fundal discret si un contur de un pixel.
private struct Surface: ViewModifier {
    var radius: CGFloat = 16
    var selected = false

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .background(shape.fill(Color(.secondarySystemGroupedBackground)))
            .overlay(shape.strokeBorder(selected ? Color.primary : Color.primary.opacity(0.08),
                                        lineWidth: selected ? 1.5 : 1))
    }
}

private extension View {
    func surface(radius: CGFloat = 16, selected: Bool = false) -> some View {
        modifier(Surface(radius: radius, selected: selected))
    }
}

/// Butonul principal: plin, alb-negru, inversat dupa tema.
private struct PrimaryButton: View {
    let title: String
    var symbol: String?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Text(title)
                if let symbol { Image(systemName: symbol).font(.subheadline.weight(.semibold)) }
            }
            .font(.body.weight(.semibold))
            .foregroundStyle(Color(.systemBackground))
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(Color.primary, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(PressableStyle())
    }
}

/// Iconita sobra: simbol monocrom pe un patrat abia vizibil.
private struct GlyphTile: View {
    let symbol: String
    var size: CGFloat = 40

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.42, weight: .medium))
            .foregroundStyle(.primary)
            .frame(width: size, height: size)
            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: size * 0.28, style: .continuous))
    }
}

private struct Chevron: View {
    var body: some View {
        Image(systemName: "chevron.right")
            .font(.footnote.weight(.semibold))
            .foregroundStyle(.tertiary)
    }
}

private struct Eyebrow: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .tracking(1.2)
            .textCase(.uppercase)
            .foregroundStyle(.secondary)
    }
}

// MARK: - Titlu comun

private struct StepHeader: View {
    var eyebrow: String?
    let title: String
    var subtitle: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let eyebrow { Eyebrow(text: eyebrow) }
            Text(title)
                .font(.system(size: 32, weight: .semibold))
                .tracking(-0.6)
                .fixedSize(horizontal: false, vertical: true)
            if let subtitle {
                Text(subtitle)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Bun venit

private struct WelcomeStep: View {
    let onContinue: () -> Void
    @State private var appeared = false

    private let features: [(String, String, String)] = [
        ("calendar", "Orarul tău, zi de zi", "Doar orele grupei tale, cu săptămâna pară și impară calculată singură."),
        ("bell", "Afli când se schimbă", "O notificare când facultatea modifică orarul."),
        ("mappin.and.ellipse", "Sala, pe hartă", "Atingi o oră și vezi unde e clădirea."),
        ("arrow.down.circle", "Merge și offline", "Ultima versiune rămâne salvată pe telefon."),
    ]

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 40) {
                    VStack(alignment: .leading, spacing: 22) {
                        Image("Logo")
                            .resizable()
                            .frame(width: 72, height: 72)
                            .clipShape(RoundedRectangle(cornerRadius: 17, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 17, style: .continuous)
                                .strokeBorder(Color.primary.opacity(0.08)))
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Orar UTCN")
                                .font(.system(size: 44, weight: .semibold))
                                .tracking(-1.2)
                            Text("Orarul facultății tale, mereu la zi.\nFără PDF-uri, fără grupuri de WhatsApp.")
                                .font(.title3)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 16)

                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(Array(features.enumerated()), id: \.offset) { i, f in
                            HStack(alignment: .top, spacing: 16) {
                                Image(systemName: f.0)
                                    .font(.system(size: 20, weight: .regular))
                                    .frame(width: 28, alignment: .center)
                                    .padding(.top, 2)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(f.1).font(.body.weight(.semibold))
                                    Text(f.2).font(.subheadline).foregroundStyle(.secondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(.vertical, 16)
                            .overlay(alignment: .bottom) {
                                if i < features.count - 1 {
                                    Rectangle().fill(Color.primary.opacity(0.08)).frame(height: 1).padding(.leading, 44)
                                }
                            }
                            .opacity(appeared ? 1 : 0)
                            .offset(y: appeared ? 0 : 12)
                            .animation(.easeOut(duration: 0.5).delay(0.2 + Double(i) * 0.07), value: appeared)
                        }
                    }
                }
                .padding(.horizontal, 28)
                .padding(.top, 56)
                .padding(.bottom, 20)
            }
            .scrollIndicators(.hidden)

            VStack(spacing: 12) {
                PrimaryButton(title: "Continuă", symbol: "arrow.right", action: onContinue)
                Text("Gratuit, fără cont, fără reclame.")
                    .font(.footnote)
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 12)
            .opacity(appeared ? 1 : 0)
            .animation(.easeOut(duration: 0.5).delay(0.5), value: appeared)
        }
        .background(Color(.systemBackground))
        .onAppear {
            withAnimation(.easeOut(duration: 0.6)) { appeared = true }
        }
    }
}

// MARK: - Facultatea

private struct FacultyStep: View {
    @EnvironmentObject private var store: Store
    let onFaculty: (Faculty) -> Void
    let onGroup: (GroupRef) -> Void
    @State private var search = ""
    @FocusState private var searching: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                StepHeader(eyebrow: "Pasul 1 din 4", title: "Facultatea ta",
                           subtitle: "Alege facultatea sau caută direct numărul grupei.")

                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                    TextField("Caută grupa, de ex. 1511", text: $search)
                        .keyboardType(.numbersAndPunctuation)
                        .autocorrectionDisabled()
                        .focused($searching)
                        .submitLabel(.search)
                    if !search.isEmpty {
                        Button { search = "" } label: {
                            Image(systemName: "xmark.circle.fill").foregroundStyle(.tertiary)
                        }
                    }
                }
                .padding(.horizontal, 14)
                .frame(height: 48)
                .surface(radius: 14, selected: searching)
                .animation(.easeOut(duration: 0.15), value: searching)

                if let index = store.index {
                    if search.trimmingCharacters(in: .whitespaces).isEmpty {
                        facultyGrid(index.faculties.filter { $0.ready != false })
                    } else {
                        searchResults
                    }
                } else if store.isLoading {
                    LoadingView(title: "Se încarcă facultățile…")
                        .frame(maxWidth: .infinity)
                        .padding(.top, 80)
                } else {
                    ContentUnavailableView {
                        Label("Nu am putut încărca datele", systemImage: "wifi.exclamationmark")
                    } description: {
                        Text(store.errorMessage ?? "Verifică conexiunea la internet.")
                    } actions: {
                        Button("Reîncearcă") { Task { await store.refresh() } }
                            .buttonStyle(.borderedProminent)
                            .tint(.primary)
                    }
                    .padding(.top, 40)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 32)
        }
        .scrollDismissesKeyboard(.interactively)
        .animation(.snappy, value: search.isEmpty)
    }

    private func facultyGrid(_ faculties: [Faculty]) -> some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
            ForEach(faculties) { fac in
                Button { onFaculty(fac) } label: { FacultyCard(faculty: fac) }
                    .buttonStyle(PressableStyle())
            }
        }
    }

    @ViewBuilder private var searchResults: some View {
        let q = search.trimmingCharacters(in: .whitespaces)
        let matches = store.allGroups
            .filter { $0.group.label.localizedCaseInsensitiveContains(q) }
            .sorted { $0.group.label < $1.group.label }
            .prefix(40)
        if matches.isEmpty {
            ContentUnavailableView.search(text: q)
        } else {
            VStack(spacing: 8) {
                ForEach(Array(matches)) { ref in
                    Button { onGroup(ref) } label: { SearchRow(ref: ref) }
                        .buttonStyle(PressableStyle())
                }
            }
        }
    }
}

private struct FacultyCard: View {
    let faculty: Faculty

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(faculty.short)
                    .font(.system(.caption, design: .monospaced).weight(.semibold))
                    .tracking(0.8)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Spacer(minLength: 4)
                Image(systemName: "arrow.up.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            Spacer(minLength: 18)
            Text(faculty.name)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.primary)
                .multilineTextAlignment(.leading)
                .lineLimit(5)
                .minimumScaleFactor(0.85)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 136, alignment: .topLeading)
        .surface()
    }
}

private struct SearchRow: View {
    @EnvironmentObject private var store: Store
    let ref: GroupRef

    var body: some View {
        let fac = store.index?.faculties.first { $0.id == ref.group.fac }
        let prog = store.index?.programs[ref.group.prog]?.name ?? ref.group.prog
        HStack(spacing: 14) {
            Text(ref.group.label)
                .font(.system(.title3, design: .monospaced).weight(.semibold))
                .frame(minWidth: 64, alignment: .leading)
            VStack(alignment: .leading, spacing: 2) {
                Text(prog).font(.subheadline.weight(.medium)).foregroundStyle(.primary)
                Text([fac?.short, "anul \(ref.group.year)", ref.group.sub].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · "))
                    .font(.caption).foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
            Chevron()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .surface()
    }
}

// MARK: - Anul si specializarea

private struct ProgramStep: View {
    @EnvironmentObject private var store: Store
    let faculty: Faculty
    @Binding var year: Int?
    let onProgram: (String) -> Void
    @Namespace private var yearNS

    private var groups: [GroupInfo] { store.allGroups.map(\.group).filter { $0.fac == faculty.id } }

    var body: some View {
        let years = Set(groups.map(\.year)).sorted()
        let selectedYear = year ?? years.first ?? 1
        let programs = Set(groups.filter { $0.year == selectedYear }.map(\.prog))
            .sorted { name($0) < name($1) }

        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                StepHeader(eyebrow: "Pasul 2 din 4 · \(faculty.short)", title: "Anul și specializarea", subtitle: faculty.name)

                // anii, ca un control segmentat
                HStack(spacing: 0) {
                    ForEach(years, id: \.self) { y in
                        Button {
                            withAnimation(.snappy(duration: 0.3)) { year = y }
                        } label: {
                            Text("Anul \(y)")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(y == selectedYear ? Color(.systemBackground) : .primary)
                                .frame(maxWidth: .infinity)
                                .frame(height: 38)
                                .background {
                                    if y == selectedYear {
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .fill(Color.primary)
                                            .matchedGeometryEffect(id: "year", in: yearNS)
                                    }
                                }
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(4)
                .surface(radius: 14)
                .sensoryFeedback(.selection, trigger: year)

                VStack(spacing: 8) {
                    ForEach(programs, id: \.self) { prog in
                        Button { onProgram(prog) } label: {
                            HStack(spacing: 14) {
                                GlyphTile(symbol: symbol(for: prog))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(name(prog)).font(.body.weight(.medium)).foregroundStyle(.primary)
                                    let long = store.index?.programs[prog]?.long
                                    let count = groups.filter { $0.year == selectedYear && $0.prog == prog }.count
                                    Text([long != name(prog) ? long : nil, "\(count) \(count == 1 ? "grupă" : "grupe")"]
                                        .compactMap { $0 }.joined(separator: " · "))
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                                .multilineTextAlignment(.leading)
                                Spacer(minLength: 0)
                                Chevron()
                            }
                            .padding(12)
                            .surface()
                        }
                        .buttonStyle(PressableStyle())
                        .transition(.opacity)
                    }
                }
                .id(selectedYear)
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 32)
        }
        .onAppear { if year == nil { year = years.first } }
    }

    private func name(_ prog: String) -> String { store.index?.programs[prog]?.name ?? prog }

    private func symbol(for prog: String) -> String {
        let n = name(prog).lowercased()
        let map: [(String, String)] = [
            ("calculat", "desktopcomputer"), ("automat", "gearshape.2"), ("robot", "cpu"),
            ("electron", "memorychip"), ("telecom", "antenna.radiowaves.left.and.right"),
            ("energ", "bolt"), ("electric", "bolt"), ("medical", "cross.case"),
            ("auto", "car"), ("mecatron", "gearshape"), ("mecanic", "wrench.and.screwdriver"),
            ("construc", "building.2"), ("civil", "building.2"), ("cadastr", "map"),
            ("instala", "drop"), ("material", "cube"), ("mediu", "leaf"),
            ("design", "paintbrush"), ("econom", "chart.line.uptrend.xyaxis"), ("manag", "chart.bar"),
            ("informa", "server.rack"), ("transport", "tram"), ("english", "globe"),
        ]
        return map.first { n.contains($0.0) }?.1 ?? "graduationcap"
    }
}

// MARK: - Grupa

private struct GroupStep: View {
    @EnvironmentObject private var store: Store
    let faculty: Faculty
    let year: Int
    let program: String
    let onPick: (GroupRef) -> Void

    var body: some View {
        let refs = store.allGroups
            .filter { $0.group.fac == faculty.id && $0.group.year == year && $0.group.prog == program }
            .sorted { $0.group.label < $1.group.label }
        let progName = store.index?.programs[program]?.name ?? program

        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                StepHeader(eyebrow: "Pasul 3 din 4", title: "Grupa ta", subtitle: "\(progName) · anul \(year)")

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: 10)], spacing: 10) {
                    ForEach(refs) { ref in
                        Button { onPick(ref) } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(ref.group.label)
                                    .font(.system(size: 24, weight: .semibold, design: .monospaced))
                                    .minimumScaleFactor(0.6)
                                    .lineLimit(1)
                                    .foregroundStyle(.primary)
                                Text(ref.group.sub.flatMap { $0.isEmpty ? nil : $0 } ?? (ref.group.sgs.count > 1 ? "\(ref.group.sgs.count) semigrupe" : "o grupă"))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                            .padding(14)
                            .frame(maxWidth: .infinity, minHeight: 84, alignment: .leading)
                            .surface()
                        }
                        .buttonStyle(PressableStyle())
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 32)
        }
    }
}

// MARK: - Semigrupa

private struct SemigroupStep: View {
    let ref: GroupRef
    let onPick: (Int?) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                StepHeader(eyebrow: "Pasul 4 din 4 · \(ref.group.label)", title: "Semigrupa",
                           subtitle: "Laboratoarele sunt de obicei pe semigrupe. Poți schimba oricând din Setări.")

                HStack(spacing: 10) {
                    ForEach(ref.group.sgs, id: \.self) { sg in
                        Button { onPick(sg) } label: {
                            VStack(alignment: .leading, spacing: 0) {
                                Text("Semigrupa")
                                    .font(.caption.weight(.semibold))
                                    .tracking(1)
                                    .textCase(.uppercase)
                                    .foregroundStyle(.secondary)
                                Spacer(minLength: 24)
                                Text("\(sg)")
                                    .font(.system(size: 64, weight: .semibold))
                                    .tracking(-2)
                                    .foregroundStyle(.primary)
                                Text("\(ref.group.label)/\(sg)")
                                    .font(.system(.subheadline, design: .monospaced))
                                    .foregroundStyle(.secondary)
                            }
                            .padding(16)
                            .frame(maxWidth: .infinity, minHeight: 176, alignment: .leading)
                            .surface(radius: 20)
                        }
                        .buttonStyle(PressableStyle())
                    }
                }

                Button { onPick(nil) } label: {
                    HStack(spacing: 14) {
                        GlyphTile(symbol: "person.3")
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Toată grupa").font(.body.weight(.medium)).foregroundStyle(.primary)
                            Text("Vezi orele ambelor semigrupe").font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Chevron()
                    }
                    .padding(12)
                    .surface()
                }
                .buttonStyle(PressableStyle())
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
        }
    }
}

// MARK: - Gata

private struct DoneStep: View {
    @EnvironmentObject private var store: Store
    let ref: GroupRef
    let semigroup: Int?
    let onFinish: () -> Void
    let onChange: () -> Void
    @State private var appeared = false

    var body: some View {
        let fac = store.index?.faculties.first { $0.id == ref.group.fac }
        let prog = store.index?.programs[ref.group.prog]?.name ?? ref.group.prog
        let label = semigroup.map { "\(ref.group.label)/\($0)" } ?? ref.group.label

        VStack(alignment: .leading, spacing: 0) {
            Spacer()
            VStack(alignment: .leading, spacing: 28) {
                Image(systemName: "checkmark")
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundStyle(Color(.systemBackground))
                    .frame(width: 60, height: 60)
                    .background(Color.primary, in: Circle())
                    .symbolEffect(.bounce, value: appeared)
                    .scaleEffect(appeared ? 1 : 0.6)
                    .opacity(appeared ? 1 : 0)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Totul e pregătit.")
                        .font(.system(size: 34, weight: .semibold))
                        .tracking(-0.8)
                    Text("Primești o notificare când se schimbă ceva în orarul tău.")
                        .font(.callout).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 10)

                VStack(spacing: 0) {
                    row(semigroup == nil ? "Grupa" : "Semigrupa", label, mono: true)
                    divider
                    row("Specializarea", "\(prog) · anul \(ref.group.year)")
                    if let fac {
                        divider
                        row("Facultatea", fac.short, mono: true)
                    }
                }
                .surface(radius: 18)
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 16)
            }
            .padding(.horizontal, 24)
            Spacer()

            VStack(spacing: 4) {
                PrimaryButton(title: "Vezi orarul", action: onFinish)
                Button("Alege altă grupă", action: onChange)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 8)
            .opacity(appeared ? 1 : 0)
        }
        .sensoryFeedback(.success, trigger: appeared) { _, new in new }
        .onAppear {
            withAnimation(.spring(duration: 0.6, bounce: 0.25).delay(0.1)) { appeared = true }
        }
    }

    private var divider: some View {
        Rectangle().fill(Color.primary.opacity(0.08)).frame(height: 1).padding(.leading, 16)
    }

    private func row(_ key: String, _ value: String, mono: Bool = false) -> some View {
        HStack {
            Text(key).foregroundStyle(.secondary)
            Spacer(minLength: 12)
            Text(value)
                .font(mono ? .system(.body, design: .monospaced).weight(.medium) : .body.weight(.medium))
                .multilineTextAlignment(.trailing)
        }
        .font(.body)
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }
}
