import Foundation
import ShinyDockCore

/// What DeepSeek's Dock icon shows. DeepSeek is pay as you go: there's money left, not a
/// usage limit, so the fill is measured against an amount the person picks.
/// - Budget left: the share of their budget still in the account (drains like the other AI
///   tools, red at 20% left). A balance above the budget shows a full 100.
/// - Today's spend: what was spent since midnight, filling up toward a daily limit; the
///   number on the icon is the money itself ("1.8", "23k").
public enum DeepSeekDisplay {
    public enum Mode: String, Sendable, CaseIterable { case budget, today }

    public struct Settings: Sendable, Equatable {
        public var mode: Mode
        /// ¥. The fill is the share of this that's left.
        public var budget: Double
        /// ¥ a day. The fill is the share of this spent today.
        public var dailyLimit: Double

        public static let defaultBudget = 100.0
        public static let defaultDailyLimit = 20.0

        public init(mode: Mode = .budget, budget: Double = defaultBudget, dailyLimit: Double = defaultDailyLimit) {
            self.mode = mode
            self.budget = budget
            self.dailyLimit = dailyLimit
        }

        /// From the app's config options: "show" (budget | today), "budget", "dailyLimit".
        public init(options: [String: String]?) {
            func amount(_ key: String) -> Double? {
                options?[key].flatMap(Double.init).flatMap { $0 > 0 ? $0 : nil }
            }
            self.init(mode: options?["show"].flatMap(Mode.init(rawValue:)) ?? .budget,
                      budget: amount("budget") ?? Self.defaultBudget,
                      dailyLimit: amount("dailyLimit") ?? Self.defaultDailyLimit)
        }
    }

    /// Gauge labels: the one the icon fills with.
    public static let budgetLabel = "Budget"
    public static let dailyLabel = "Daily"
    /// Info labels (also the keys of the app's info switches).
    public static let balanceLabel = "Balance"
    public static let todayLabel = "Today"
    /// Below this the account is flagged "Low balance" whatever the icon shows.
    public static let lowBalance = 5.0

    public static func metrics(balance: Double, spent: Double, settings: Settings) -> [Metric] {
        func clamp(_ x: Double) -> Double { max(0, min(1, x)) }
        let gauge: Metric
        switch settings.mode {
        case .budget:
            gauge = .gauge(label: budgetLabel, fraction: 1 - clamp(balance / settings.budget), resetsAt: nil)
        case .today:
            gauge = .gauge(label: dailyLabel, fraction: clamp(spent / settings.dailyLimit), resetsAt: nil)
        }
        var metrics: [Metric] = [
            gauge,
            .text(label: balanceLabel, value: money(balance)),
            .quantity(label: todayLabel, value: spent, unit: "CNY"),
        ]
        if balance < lowBalance { metrics.append(.status(.warning, message: "Low balance")) }
        return metrics
    }

    /// "¥92.40"
    public static func money(_ amount: Double) -> String { String(format: "¥%.2f", amount) }

    /// Short enough for the icon's dot digits: 0, 0.6, 9.4, 92, 1.3k, 23k, 1.2m (no ".0").
    public static func short(_ amount: Double) -> String {
        let v = max(0, amount)
        func oneDecimal(_ x: Double) -> String {
            let s = String(format: "%.1f", (x * 10).rounded() / 10)  // halves round up: 1.25 -> 1.3
            return s.hasSuffix(".0") ? String(s.dropLast(2)) : s
        }
        if v < 9.95 { return oneDecimal(v) }  // "0", "1", "0.6", "9.4"
        if v < 999.5 { return String(Int(v.rounded())) }
        if v < 9_950 { return oneDecimal(v / 1_000) + "k" }
        if v < 999_500 { return String(Int((v / 1_000).rounded())) + "k" }
        return oneDecimal(v / 1_000_000) + "m"
    }

    /// The local calendar day, "2026-12-09".
    public static func day(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}

/// Today's spend worked out from the balance alone (DeepSeek's API has no "spent today"):
/// every drop since midnight counts, a rise is a top-up and doesn't. It starts at 0 the first
/// time it sees the balance on a day, so spend before then isn't known.
public struct SpendMeter: Codable, Equatable, Sendable {
    public var day: String
    public var spent: Double
    public var last: Double

    public init(day: String, spent: Double, last: Double) {
        self.day = day
        self.spent = spent
        self.last = last
    }

    public static func next(_ previous: SpendMeter?, balance: Double, day: String) -> SpendMeter {
        guard let previous, previous.day == day else { return SpendMeter(day: day, spent: 0, last: balance) }
        return SpendMeter(day: day, spent: previous.spent + max(0, previous.last - balance), last: balance)
    }

    static let defaultsKey = "deepseek.spendMeter"

    static func load() -> SpendMeter? {
        UserDefaults.standard.data(forKey: defaultsKey).flatMap { try? JSONDecoder().decode(SpendMeter.self, from: $0) }
    }

    func save() {
        if let data = try? JSONEncoder().encode(self) { UserDefaults.standard.set(data, forKey: Self.defaultsKey) }
    }
}
