import Foundation

struct ILRPath {
    static let applicationWindowDays = 28

    let start: Date
    let target: Date
    /// The first day to apply for citizenship: a year with ILR and five years since arrival, whichever is later.
    let citizenshipOpens: Date

    init(start: Date, years: Int, arrival: Date) {
        let calendar = Calendar.current
        self.start = calendar.startOfDay(for: start)
        target = calendar.date(byAdding: .year, value: years, to: self.start)!
        // The first day counts, so both periods are complete the day before the anniversary.
        let yearWithILR = calendar.date(byAdding: DateComponents(year: 1, day: -1), to: target)!
        let fiveYearsInUK = calendar.date(byAdding: DateComponents(year: 5, day: -1), to: calendar.startOfDay(for: arrival))!
        citizenshipOpens = max(yearWithILR, fiveYearsInUK)
    }

    var applicationOpens: Date {
        Calendar.current.date(byAdding: .day, value: -Self.applicationWindowDays, to: target)!
    }
}

struct ILRSchedule {
    static let qualifyingYears = 5
    static let optimisticYears = 3
    /// The grid runs past ILR to the standard path's citizenship date.
    static let gridYears = qualifyingYears + 1

    static var example: ILRSchedule {
        ILRSchedule(arrival: Calendar.current.date(byAdding: .month, value: -18, to: .now)!)
    }

    let standard: ILRPath
    /// `nil` when hidden, or when it would not finish before the standard path.
    let optimistic: ILRPath?

    init(arrival: Date, optimisticStart: Date? = nil, showsOptimistic: Bool = true) {
        standard = ILRPath(start: arrival, years: Self.qualifyingYears, arrival: arrival)
        let path = ILRPath(start: max(optimisticStart ?? arrival, arrival), years: Self.optimisticYears, arrival: arrival)
        optimistic = showsOptimistic && path.target < standard.target ? path : nil
    }

    init(_ settings: ArrivalStore.Settings) {
        self.init(
            arrival: settings.arrival,
            optimisticStart: settings.optimisticStart,
            showsOptimistic: settings.showsOptimistic ?? true
        )
    }

    /// Starting any later, the optimistic path would not finish before the standard one.
    static func optimisticStarts(forArrival arrival: Date) -> ClosedRange<Date> {
        let calendar = Calendar.current
        let first = calendar.startOfDay(for: arrival)
        let tie = calendar.date(byAdding: .year, value: qualifyingYears - optimisticYears, to: first)!
        return first...calendar.date(byAdding: .day, value: -1, to: tie)!
    }

    var paths: [ILRPath] { [standard, optimistic].compactMap { $0 } }

    var start: Date { standard.start }
    var target: Date { standard.target }

    var daysPerYear: [Int] {
        (0..<Self.gridYears).map { offset in
            let calendar = Calendar.current
            let from = calendar.date(byAdding: .year, value: offset, to: start)!
            let to = calendar.date(byAdding: .year, value: offset + 1, to: start)!
            return calendar.dateComponents([.day], from: from, to: to).day ?? 365
        }
    }

    var totalDays: Int { daysPerYear.reduce(0, +) }
}

struct Countdown {
    let now: Date
    let schedule: ILRSchedule

    private var today: Date { Calendar.current.startOfDay(for: now) }

    var isComplete: Bool { hasReached(schedule.target) }

    var nextMidnight: Date { Calendar.current.date(byAdding: .day, value: 1, to: today)! }

    var daysLeft: Int { daysLeft(until: schedule.target) }

    func daysLeft(until date: Date) -> Int {
        max(0, Calendar.current.dateComponents([.day], from: nextMidnight, to: date).day ?? 0)
    }

    func hasReached(_ date: Date) -> Bool { today >= date }

    func dayIndex(of date: Date) -> Int {
        Calendar.current.dateComponents([.day], from: schedule.start, to: date).day ?? 0
    }

    var optimisticDays: Range<Int> {
        schedule.optimistic.map { dayIndex(of: $0.start)..<dayIndex(of: $0.target) } ?? 0..<0
    }

    var applicationDays: [Range<Int>] {
        schedule.paths.map { dayIndex(of: $0.applicationOpens)..<dayIndex(of: $0.target) }
    }

    /// From ILR to the first day to apply for citizenship.
    var passportWaitDays: [Range<Int>] {
        schedule.paths.map { dayIndex(of: $0.target)..<dayIndex(of: $0.citizenshipOpens) }
    }

    /// Whether any day ahead belongs only to the standard path, before ILR.
    var hasPlainDays: Bool {
        !isComplete && schedule.optimistic.map { !hasReached($0.start) } ?? true
    }

    var citizenshipDays: [Int] { schedule.paths.map { dayIndex(of: $0.citizenshipOpens) } }

    var daysServed: Int {
        max(0, dayIndex(of: today))
    }

    func progress(from start: Date, to end: Date) -> Double {
        min(1, max(0, now.timeIntervalSince(start) / end.timeIntervalSince(start)))
    }

    var currentYear: (number: Int, daysDone: Int, daysInYear: Int) {
        let daysPerYear = schedule.daysPerYear
        var daysLeftToPlace = daysServed
        for (index, daysInYear) in daysPerYear.enumerated() {
            if daysLeftToPlace < daysInYear {
                return (index + 1, daysLeftToPlace, daysInYear)
            }
            daysLeftToPlace -= daysInYear
        }
        let last = daysPerYear.last ?? 365
        return (daysPerYear.count, last, last)
    }

    func remainingShort(until date: Date) -> String {
        guard !hasReached(date) else { return "reached" }
        let left = Calendar.current.dateComponents([.year, .month, .day], from: nextMidnight, to: date)
        let parts = [(left.year ?? 0, "y"), (left.month ?? 0, "m"), (left.day ?? 0, "d")]
            .filter { $0.0 > 0 }
            .map { "\($0.0)\($0.1)" }
        return parts.isEmpty ? "last day" : parts.joined(separator: " ")
    }
}

extension Date {
    var longDay: String { formatted(.dateTime.day().month(.abbreviated).year()) }
}
