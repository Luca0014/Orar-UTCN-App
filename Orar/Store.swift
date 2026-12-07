import Foundation
import CryptoKit
import SwiftUI

@MainActor
final class Store: ObservableObject {
    static let shared = Store()

    static let defaultBaseURL = "https://luca0014.github.io/Orar-UTCN-App"
    /// Folosit doar daca serverul implicit nu raspunde.
    static let fallbackBaseURL = "https://utcna.pages.dev"

    @Published private(set) var index: ScheduleIndex?
    @Published private(set) var dept: DeptData?
    @Published private(set) var changes: [ChangeRecord] = []
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?
    @Published private(set) var lastRefresh: Date?

    @Published var selection: Selection? {
        didSet {
            save(selection, key: "selection")
            if oldValue?.dept != selection?.dept { dept = loadCache(DeptData.self, file: deptFile) }
            if oldValue != selection {
                Task { await refresh() }
            }
        }
    }

    @AppStorage("baseURL") var baseURL = Store.defaultBaseURL
    @AppStorage("hidePed") var hidePed = false { willSet { objectWillChange.send() } }
    @AppStorage("hideFac") var hideFac = false { willSet { objectWillChange.send() } }
    @AppStorage("hideCm") var hideCm = false { willSet { objectWillChange.send() } }
    /// Limba straina aleasa ("" = toate).
    @AppStorage("language") var language = "" { willSet { objectWillChange.send() } }
    @AppStorage("notifyChanges") var notifyChanges = true
    @AppStorage("remindMinutes") var remindMinutes = 0   // 0 = fara amintiri

    private let fm = FileManager.default
    private let defaults = UserDefaults.standard

    private init() {
        selection = load(Selection.self, key: "selection")
        index = loadCache(ScheduleIndex.self, file: "index.json")
        dept = loadCache(DeptData.self, file: deptFile)
        changes = loadCache([ChangeRecord].self, file: "changes.json") ?? []
        lastRefresh = defaults.object(forKey: "lastRefresh") as? Date
    }

    // MARK: - Derived data

    var group: GroupInfo? {
        guard let selection, let dept else { return nil }
        return dept.groups.first { $0.id == selection.groupId }
    }

    var groupTitle: String {
        guard let selection else { return "Orar" }
        let label = group?.label ?? index?.depts[selection.dept]?.groups.first { $0.id == selection.groupId }?.label ?? selection.groupId
        if let sg = selection.semigroup { return "\(label)/\(sg)" }
        return label
    }

    var programName: String? {
        guard let prog = group?.prog else { return nil }
        return index?.programs[prog]?.name
    }

    var deptSummary: DeptSummary? {
        guard let selection else { return nil }
        return index?.depts[selection.dept]
    }

    /// Toate orele grupei (si semigrupei), fara filtrul de saptamana.
    var groupEntries: [Entry] {
        guard let selection, let dept else { return [] }
        return (dept.entries[selection.groupId] ?? []).filter { $0.applies(to: selection.semigroup) }
    }

    var availableLanguages: [String] {
        Array(Set(groupEntries.compactMap(\.lang))).sorted()
    }

    private func passesPrefs(_ e: Entry) -> Bool {
        switch e.opt {
        case "ped": if hidePed { return false }
        case "fac": if hideFac { return false }
        case "cm": if hideCm { return false }
        default: break
        }
        if let lang = e.lang, !language.isEmpty, lang != language { return false }
        return true
    }

    func status(of date: Date) -> DayStatus {
        guard let cal = index?.calendar else {
            return Cal.weekdayIndex(date) >= 5 ? .weekend : .teaching(week: 0)
        }
        return Cal.status(of: date, in: cal)
    }

    /// Orele dintr-o zi anume (tine cont de saptamana para/impara si de zilele libere).
    func entries(on date: Date) -> [Entry] {
        guard let week = status(of: date).week else { return [] }
        let day = Cal.weekdayIndex(date)
        return groupEntries
            .filter { $0.d == day && (week == 0 || $0.occurs(inWeek: week)) && passesPrefs($0) }
            .sorted { ($0.s, $0.e, $0.title) < ($1.s, $1.e, $1.title) }
    }

    /// Orele dintr-o zi a saptamanii, indiferent de paritate (pentru vederea "toata saptamana").
    func entries(weekday: Int) -> [Entry] {
        groupEntries
            .filter { $0.d == weekday && passesPrefs($0) }
            .sorted { ($0.s, $0.e, $0.title) < ($1.s, $1.e, $1.title) }
    }

    var groupChanges: [(record: ChangeRecord, items: [ChangeItem])] {
        guard let selection else { return [] }
        return changes.compactMap { rec in
            guard rec.dept == selection.dept,
                  let g = rec.groups.first(where: { $0.g == selection.groupId }) else { return nil }
            let items = g.items.filter { item in
                guard let sg = selection.semigroup else { return true }
                let sgs = (item.to?.sg ?? []) + (item.from?.sg ?? [])
                return sgs.isEmpty || sgs.contains(sg)
            }
            return items.isEmpty ? nil : (rec, items)
        }
    }

    @AppStorage("changesSeenAt") private var changesSeenAt = ""

    /// Cate modificari ale grupei au aparut de la ultima vizita in tabul "Modificari".
    var unseenChanges: Int {
        groupChanges.filter { $0.record.at > changesSeenAt }.count
    }

    func markChangesSeen() {
        if let latest = groupChanges.first?.record.at, latest > changesSeenAt {
            objectWillChange.send()
            changesSeenAt = latest
        }
    }

    func place(for entry: Entry) -> (desc: String, address: String?)? {
        guard let key = entry.pl, let p = index?.places?[key], let first = p.first else { return nil }
        return (first, p.count > 1 ? p[1] : nil)
    }

    // MARK: - Network

    private var root: String {
        let base = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        return base.isEmpty ? Store.defaultBaseURL : base
    }

    private func url(_ path: String, root: String) -> URL {
        URL(string: root.hasSuffix("/") ? root + path : root + "/" + path)!
    }

    private func fetch<T: Decodable>(_ type: T.Type, _ path: String) async throws -> (T, Data) {
        do {
            return try await fetch(type, path, root: root)
        } catch {
            // serverul implicit nu merge: incercam rezerva (doar daca nu ai pus tu alt server)
            guard root == Store.defaultBaseURL, !Store.isCancellation(error),
                  (error as? URLError)?.code != .notConnectedToInternet else { throw error }
            return try await fetch(type, path, root: Store.fallbackBaseURL)
        }
    }

    private func fetch<T: Decodable>(_ type: T.Type, _ path: String, root: String) async throws -> (T, Data) {
        var req = URLRequest(url: url(path, root: root), cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        req.setValue("Orar-iOS", forHTTPHeaderField: "User-Agent")
        let (data, resp) = try await URLSession.shared.data(for: req)
        if let http = resp as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw URLError(.badServerResponse, userInfo: [NSLocalizedDescriptionKey: "Serverul a răspuns cu \(http.statusCode)"])
        }
        return (try JSONDecoder().decode(T.self, from: data), data)
    }

    /// Descarca datele noi. Intoarce true daca orarul grupei s-a schimbat.
    @discardableResult
    func refresh() async -> Bool {
        // Ruleaza intr-un Task separat: daca ecranul care a cerut actualizarea se redeseneaza
        // (de ex. la tragerea in jos), descarcarea nu se anuleaza odata cu el.
        if let running = refreshTask { return await running.value }
        let task = Task { await performRefresh() }
        refreshTask = task
        defer { refreshTask = nil }
        return await task.value
    }

    private var refreshTask: Task<Bool, Never>?

    static func isCancellation(_ error: Error) -> Bool {
        error is CancellationError || (error as? URLError)?.code == .cancelled
    }

    private func performRefresh() async -> Bool {
        isLoading = true
        defer { isLoading = false }
        do {
            let (idx, idxData) = try await fetch(ScheduleIndex.self, "data/index.json")
            index = idx
            writeCache(idxData, file: "index.json")

            if let ch = try? await fetch([ChangeRecord].self, "data/changes.json") {
                changes = ch.0
                writeCache(ch.1, file: "changes.json")
            }

            var changed = false
            if let sel = selection {
                let (d, dData) = try await fetch(DeptData.self, "data/\(sel.dept).json")
                let old = dept?.dept == sel.dept ? dept : nil
                dept = d
                writeCache(dData, file: deptFile)
                changed = checkForChange(old: old, selection: sel)
                if changesSeenAt.isEmpty { markChangesSeen() }
            }
            errorMessage = nil
            lastRefresh = Date()
            defaults.set(lastRefresh, forKey: "lastRefresh")
            await Notifications.scheduleReminders(store: self)
            return changed
        } catch {
            if Store.isCancellation(error) { return false }   // nu e o eroare reala
            errorMessage = (error as? URLError)?.code == .notConnectedToInternet
                ? "Nu ești conectat la internet. Se afișează ultima versiune salvată."
                : "Nu am putut actualiza orarul: \(error.localizedDescription)"
            return false
        }
    }

    /// Compara amprenta orarului grupei cu cea salvata si trimite notificare la schimbare.
    private func checkForChange(old: DeptData?, selection sel: Selection) -> Bool {
        let key = "fp-\(sel.dept)-\(sel.groupId)-\(sel.semigroup.map(String.init) ?? "all")"
        let current = groupEntries
        let fp = fingerprint(current)
        let previous = defaults.string(forKey: key)
        defaults.set(fp, forKey: key)
        guard let previous, previous != fp else { return false }

        let before = Set((old?.entries[sel.groupId] ?? []).filter { $0.applies(to: sel.semigroup) }.map(Snapshot.init))
        let after = Set(current.map(Snapshot.init))
        let added = after.subtracting(before)
        let removed = before.subtracting(after)
        var lines: [String] = []
        for a in added.sorted().prefix(3) { lines.append("+ \(a.text)") }
        for r in removed.sorted().prefix(3) { lines.append("− \(r.text)") }
        let body = lines.isEmpty ? "Deschide aplicația ca să vezi orarul nou." : lines.joined(separator: "\n")
        if notifyChanges {
            Notifications.post(title: "Orarul grupei \(groupTitle) s-a schimbat", body: body)
        }
        return true
    }

    private func fingerprint(_ entries: [Entry]) -> String {
        let snaps = entries.map(Snapshot.init).sorted()
        let enc = JSONEncoder()
        enc.outputFormatting = .sortedKeys
        let data = (try? enc.encode(snaps)) ?? Data()
        return SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    // MARK: - Cache

    private var deptFile: String { "dept-\(selection?.dept ?? "none").json" }

    private var cacheDir: URL {
        let dir = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("cache")
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private func writeCache(_ data: Data, file: String) {
        try? data.write(to: cacheDir.appendingPathComponent(file), options: .atomic)
    }

    private func loadCache<T: Decodable>(_ type: T.Type, file: String) -> T? {
        guard let data = try? Data(contentsOf: cacheDir.appendingPathComponent(file)) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    private func save<T: Encodable>(_ value: T?, key: String) {
        if let value, let data = try? JSONEncoder().encode(value) {
            defaults.set(data, forKey: key)
        } else {
            defaults.removeObject(forKey: key)
        }
    }

    private func load<T: Decodable>(_ type: T.Type, key: String) -> T? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }
}

/// Partea dintr-o ora care conteaza pentru "s-a schimbat ceva?".
private struct Snapshot: Codable, Hashable, Comparable {
    var d: Int, s: Int, e: Int
    var p: String, k: String
    var title: String
    var r: String
    var w: [Int]

    init(_ e: Entry) {
        d = e.d; s = e.s; self.e = e.e; p = e.p; k = e.k
        title = e.title; r = e.r ?? ""; w = e.w ?? []
    }

    static func < (a: Snapshot, b: Snapshot) -> Bool {
        (a.d, a.s, a.e, a.title, a.p, a.r) < (b.d, b.s, b.e, b.title, b.p, b.r)
    }

    var text: String {
        var t = "\(dayNames[d]) \(s)–\(e) \(title) (\(Kind.name(k)))"
        if !r.isEmpty { t += ", \(r)" }
        if p == "odd" { t += ", impar" } else if p == "even" { t += ", par" }
        return t
    }
}
