import SwiftUI

/// Culoarea, iconita si numele fiecarui tip de ora.
struct KindStyle {
    let name: String
    let color: Color
    let symbol: String

    static func of(_ k: String) -> KindStyle {
        switch k {
        case "C": return KindStyle(name: "Curs", color: .indigo, symbol: "book.closed.fill")
        case "S": return KindStyle(name: "Seminar", color: .teal, symbol: "text.bubble.fill")
        case "L": return KindStyle(name: "Laborator", color: .orange, symbol: "flask.fill")
        case "P": return KindStyle(name: "Proiect", color: .purple, symbol: "hammer.fill")
        case "SP": return KindStyle(name: "Sport", color: .pink, symbol: "figure.run")
        default: return KindStyle(name: Kind.name(k), color: .gray, symbol: "questionmark.circle.fill")
        }
    }
}

extension Entry {
    var style: KindStyle { KindStyle.of(k) }
    var color: Color { style.color }

    /// Titlu scurt pentru spatii inguste (grila saptamanii).
    var shortTitle: String {
        if let a, !a.isEmpty, a.count <= 12 { return a }
        return title
    }

    func start(on day: Date) -> Date {
        Cal.calendar.date(bySettingHour: s, minute: 0, second: 0, of: day) ?? day
    }

    func end(on day: Date) -> Date {
        Cal.calendar.date(bySettingHour: e, minute: 0, second: 0, of: day) ?? day
    }
}

/// Patrat rotunjit cu simbol alb, ca in aplicatia Setari.
struct IconTile: View {
    let symbol: String
    let color: Color
    var size: CGFloat = 29

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.5, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(color.gradient, in: RoundedRectangle(cornerRadius: size * 0.27, style: .continuous))
    }
}

/// Eticheta mica, colorata.
struct Chip: View {
    let text: String
    var symbol: String?
    var color: Color = .secondary

    var body: some View {
        HStack(spacing: 4) {
            if let symbol { Image(systemName: symbol).imageScale(.small) }
            Text(text).lineLimit(1)
        }
        .font(.caption.weight(.medium))
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .foregroundStyle(color)
        .background(color.opacity(0.12), in: Capsule())
    }
}

/// "in 25 min", "in 1 h 20 min"
func durationText(_ interval: TimeInterval) -> String {
    let minutes = max(0, Int((interval / 60).rounded(.up)))
    if minutes < 60 { return "\(minutes) min" }
    let h = minutes / 60, m = minutes % 60
    return m == 0 ? "\(h) h" : "\(h) h \(m) min"
}

func relativeDayName(_ day: Date, now: Date = Date()) -> String {
    let today = Cal.startOfDay(now)
    let d = Cal.startOfDay(day)
    if d == today { return "Azi" }
    if d == Cal.add(days: 1, to: today) { return "Mâine" }
    if d == Cal.add(days: -1, to: today) { return "Ieri" }
    return dayNames[Cal.weekdayIndex(d)]
}

// MARK: - Aspect (luminos / intunecat)

enum Appearance: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: "Automat"
        case .light: "Luminos"
        case .dark: "Întunecat"
        }
    }

    var style: UIUserInterfaceStyle {
        switch self {
        case .system: .unspecified
        case .light: .light
        case .dark: .dark
        }
    }

    /// Aplica aspectul pe toate ferestrele (inclusiv foile deschise peste ele).
    @MainActor func apply() {
        for scene in UIApplication.shared.connectedScenes {
            guard let ws = scene as? UIWindowScene else { continue }
            for window in ws.windows {
                UIView.transition(with: window, duration: 0.25, options: .transitionCrossDissolve) {
                    window.overrideUserInterfaceStyle = style
                }
            }
        }
    }
}

// MARK: - Rotita de incarcare (semicerc)

/// Un semicerc care se roteste, in locul rotitei cu bare din iOS.
struct Spinner: View {
    var size: CGFloat = 22
    var lineWidth: CGFloat = 2.6
    var color: Color = .accentColor

    var body: some View {
        TimelineView(.animation) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            Circle()
                .trim(from: 0, to: 0.5)
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .frame(width: size, height: size)
                .rotationEffect(.degrees((t * 420).truncatingRemainder(dividingBy: 360)))
        }
        .accessibilityLabel("Se încarcă")
    }
}

/// Rotita cu un text dedesubt, pentru ecranele care se incarca.
struct LoadingView: View {
    let title: String

    var body: some View {
        VStack(spacing: 14) {
            Spinner(size: 30, lineWidth: 3)
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
}
