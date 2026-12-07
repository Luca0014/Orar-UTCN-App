import Foundation

// Datele vin din server/ (publicat pe luca0014.github.io/Orar-UTCN-App), care parseaza orarele
// oficiale ale facultatilor si le publica in JSON. Structura e descrisa aici.

struct ScheduleIndex: Codable {
    var faculties: [Faculty]
    var programs: [String: Program]
    var calendar: AcademicCalendar
    var places: [String: [String]]?
    var depts: [String: DeptSummary]
    var checkedAt: String?
}

struct Faculty: Codable, Identifiable, Hashable {
    var id: String
    var name: String
    var short: String
    var ready: Bool?
    var desc: String?
}

struct Program: Codable, Hashable {
    var name: String
    var long: String?
    var fac: String
    var dept: String?
    var lang: String?
    var level: String?
}

struct DeptSummary: Codable {
    var stamp: String?
    var builtAt: String?
    var checkedAt: String?
    var source: Source?
    var groups: [GroupInfo]
}

struct Source: Codable, Hashable {
    var name: String?
    var page: String?
    var url: String?
}

struct GroupInfo: Codable, Identifiable, Hashable {
    var id: String
    var label: String
    var prog: String
    var year: Int
    var sgs: [Int]
    var sub: String?
    var fac: String?
}

struct DeptData: Codable {
    var dept: String
    var stamp: String?
    var builtAt: String?
    var groups: [GroupInfo]
    var entries: [String: [Entry]]
    var notes: [String: [String]]?
}

struct Entry: Codable, Hashable, Identifiable {
    var d: Int            // ziua: 0 = luni ... 4 = vineri
    var s: Int            // ora de inceput
    var e: Int            // ora de sfarsit
    var p: String         // "all" | "odd" | "even"
    var k: String         // C curs, S seminar, L laborator, P proiect, SP sport ...
    var a: String?        // abreviere
    var t: String?        // titlu
    var r: String?        // sala
    var sg: [Int]?        // semigrupele
    var all: Bool?
    var prof: String?
    var pl: String?       // cheie in index.places
    var w: [Int]?         // doar in anumite saptamani
    var opt: String?      // ped | fac | cm | lang
    var lang: String?
    var note: String?
    var choice: Int?
    var raw: String?
    var src: String?

    var id: String { "\(d)-\(s)-\(e)-\(p)-\(k)-\(src ?? "")-\(t ?? a ?? "")-\(r ?? "")-\(lang ?? "")-\(sg ?? [])" }

    var title: String { t ?? a ?? raw ?? "?" }
}

struct AcademicCalendar: Codable {
    var weeks: [WeekStart]
    var holidays: [[String]]?
    var vacation: [String]?
    var session: [String]?
    var retake: [String]?
    var sem2: String?
}

/// ["2026-09-28", 1]
struct WeekStart: Codable {
    var monday: String
    var number: Int

    init(from decoder: Decoder) throws {
        var c = try decoder.unkeyedContainer()
        monday = try c.decode(String.self)
        number = try c.decode(Int.self)
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.unkeyedContainer()
        try c.encode(monday)
        try c.encode(number)
    }
}

// changes.json
struct ChangeRecord: Codable, Identifiable {
    var at: String
    var dept: String
    var stamp: String?
    var groups: [GroupChange]
    var id: String { at + dept }
}

struct GroupChange: Codable {
    var g: String
    var items: [ChangeItem]
}

struct ChangeItem: Codable, Hashable {
    var type: String   // add | del | mod
    var from: ChangeEntry?
    var to: ChangeEntry?
}

struct ChangeEntry: Codable, Hashable {
    var d: Int
    var s: Int
    var e: Int
    var p: String?
    var k: String?
    var a: String?
    var t: String?
    var r: String?
    var sg: [Int]?

    var title: String { t ?? a ?? "?" }
}

/// Grupa aleasa de utilizator.
struct Selection: Codable, Equatable {
    var dept: String
    var groupId: String
    var semigroup: Int?    // nil = toata grupa
}

enum Kind {
    static func name(_ k: String) -> String {
        switch k {
        case "C": return "Curs"
        case "S": return "Seminar"
        case "L": return "Laborator"
        case "P": return "Proiect"
        case "SP": return "Sport"
        default: return k
        }
    }
}

enum OptKind {
    static func name(_ opt: String) -> String {
        switch opt {
        case "ped": return "Modul pedagogic"
        case "fac": return "Facultativ"
        case "cm": return "Complemente de matematică"
        case "lang": return "Limbă străină"
        default: return opt
        }
    }
}

let dayNames = ["Luni", "Marți", "Miercuri", "Joi", "Vineri", "Sâmbătă", "Duminică"]
let dayShort = ["Lu", "Ma", "Mi", "Jo", "Vi", "Sâ", "Du"]

func hourText(_ h: Int) -> String { "\(h):00" }
