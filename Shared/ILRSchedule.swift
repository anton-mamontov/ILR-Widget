import Foundation

struct ILRSchedule {
    static let qualifyingYears = 5

    static var example: ILRSchedule {
        ILRSchedule(arrival: Calendar.current.date(byAdding: .month, value: -18, to: .now)!)
    }

    let start: Date

    init(arrival: Date) {
        start = Calendar.current.startOfDay(for: arrival)
    }

    var target: Date { Calendar.current.date(byAdding: .year, value: Self.qualifyingYears, to: start)! }

    var daysPerYear: [Int] {
        (0..<Self.qualifyingYears).map { offset in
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

    var isComplete: Bool { today >= schedule.target }

    var nextMidnight: Date { Calendar.current.date(byAdding: .day, value: 1, to: today)! }

    var daysLeft: Int {
        max(0, Calendar.current.dateComponents([.day], from: nextMidnight, to: schedule.target).day ?? 0)
    }

    var daysServed: Int {
        max(0, Calendar.current.dateComponents([.day], from: schedule.start, to: today).day ?? 0)
    }

    var progress: Double {
        let total = schedule.target.timeIntervalSince(schedule.start)
        let elapsed = now.timeIntervalSince(schedule.start)
        return min(1, max(0, elapsed / total))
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
        return (ILRSchedule.qualifyingYears, last, last)
    }

    var remaining: (years: Int, months: Int, days: Int) {
        guard !isComplete else { return (0, 0, 0) }
        let parts = Calendar.current.dateComponents([.year, .month, .day], from: nextMidnight, to: schedule.target)
        return (parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    var remainingShort: String {
        let r = remaining
        let parts = [(r.years, "y"), (r.months, "m"), (r.days, "d")]
            .filter { $0.0 > 0 }
            .map { "\($0.0)\($0.1)" }
        return parts.isEmpty ? "last day" : parts.joined(separator: " ")
    }
}

extension Date {
    var longDay: String { formatted(.dateTime.day().month(.abbreviated).year()) }
}
