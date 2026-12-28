import SwiftUI
import WidgetKit

enum Palette {
    static let ink = Color(red: 0.05, green: 0.07, blue: 0.19)
    static let dusk = Color(red: 0.19, green: 0.10, blue: 0.34)
    static let gold = Color(red: 1.00, green: 0.83, blue: 0.50)
    static let peach = Color(red: 1.00, green: 0.62, blue: 0.47)
    static let rose = Color(red: 1.00, green: 0.45, blue: 0.64)
    static let optimistic = Color(red: 0.47, green: 0.72, blue: 1.00)
    static let application = Color(red: 0.36, green: 0.93, blue: 0.72)
    static let muted = Color.white.opacity(0.62)
    static let pending = Color.white.opacity(0.13)

    static let stops = [gold, peach, rose]
    static let glow = LinearGradient(colors: stops, startPoint: .topLeading, endPoint: .bottomTrailing)

    static var background: some View {
        ZStack {
            LinearGradient(colors: [ink, dusk], startPoint: .topLeading, endPoint: .bottomTrailing)
            RadialGradient(colors: [gold.opacity(0.20), .clear], center: .topTrailing, startRadius: 0, endRadius: 240)
            RadialGradient(colors: [rose.opacity(0.14), .clear], center: .bottomLeading, startRadius: 0, endRadius: 200)
        }
    }
}

struct DayGrid: View {
    let countdown: Countdown
    var showsYearLabels = false

    var body: some View {
        ZStack {
            DayGridLayer(countdown: countdown, showsYearLabels: showsYearLabels, part: .track)
            DayGridLayer(countdown: countdown, showsYearLabels: showsYearLabels, part: .progress)
                .widgetAccentable()
        }
    }
}

private struct DayGridLayer: View {
    enum Part {
        case track
        case progress
    }

    let countdown: Countdown
    let showsYearLabels: Bool
    let part: Part

    private let rowsPerYear = 7
    private let columns = 53
    private let yearGapInCells: CGFloat = 1.2
    private let labelWidth: CGFloat = 40

    var body: some View {
        Canvas { context, size in
            let blocks = countdown.schedule.daysPerYear
            let labels = showsYearLabels ? labelWidth : 0
            let rows = CGFloat(rowsPerYear * blocks.count)
            let gaps = yearGapInCells * CGFloat(blocks.count - 1)
            let cell = min((size.width - labels) / CGFloat(columns), size.height / (rows + gaps))
            let gridWidth = labels + cell * CGFloat(columns)
            let gridHeight = cell * (rows + gaps)
            let originX = (size.width - gridWidth) / 2
            let originY = (size.height - gridHeight) / 2
            let inset = cell * 0.14
            let corner = CGSize(width: cell * 0.2, height: cell * 0.2)

            var done = Path()
            var pending = Path()
            var optimistic = Path()
            var application = Path()
            let optimisticDays = countdown.optimisticDays
            let applicationDays = countdown.applicationDays
            var today: CGRect?
            var dayIndex = 0
            for (blockIndex, daysInYear) in blocks.enumerated() {
                let top = originY + CGFloat(blockIndex) * cell * (CGFloat(rowsPerYear) + yearGapInCells)
                if showsYearLabels && part == .track {
                    drawLabel(forYear: blockIndex + 1, at: CGPoint(x: originX, y: top + cell * CGFloat(rowsPerYear) / 2), context: &context)
                }
                for day in 0..<daysInYear {
                    let square = CGRect(
                        x: originX + labels + CGFloat(day / rowsPerYear) * cell,
                        y: top + CGFloat(day % rowsPerYear) * cell,
                        width: cell,
                        height: cell
                    ).insetBy(dx: inset, dy: inset)
                    if dayIndex < countdown.daysServed {
                        done.addRoundedRect(in: square, cornerSize: corner)
                    } else if dayIndex == countdown.daysServed && !countdown.isComplete {
                        today = square
                    } else if applicationDays.contains(where: { $0.contains(dayIndex) }) {
                        application.addRoundedRect(in: square, cornerSize: corner)
                    } else if optimisticDays.contains(dayIndex) {
                        optimistic.addRoundedRect(in: square, cornerSize: corner)
                    } else {
                        pending.addRoundedRect(in: square, cornerSize: corner)
                    }
                    dayIndex += 1
                }
            }

            guard part == .progress else {
                context.fill(pending, with: .color(Palette.pending))
                context.fill(optimistic, with: .color(Palette.optimistic.opacity(0.42)))
                context.fill(application, with: .color(Palette.application))
                return
            }
            if !done.isEmpty {
                let bounds = done.boundingRect
                context.fill(done, with: .linearGradient(
                    Gradient(colors: Palette.stops),
                    startPoint: CGPoint(x: bounds.minX, y: bounds.midY),
                    endPoint: CGPoint(x: bounds.maxX, y: bounds.midY)
                ))
            }
            if let today {
                let path = Path(roundedRect: today, cornerSize: corner)
                context.drawLayer { layer in
                    layer.addFilter(.shadow(color: .white.opacity(0.9), radius: today.width * 1.2))
                    layer.fill(path, with: .color(.white))
                }
            }
        }
    }

    private func drawLabel(forYear number: Int, at point: CGPoint, context: inout GraphicsContext) {
        let current = countdown.currentYear
        let font = Font.system(size: 9, weight: .semibold, design: .rounded)
        guard number == current.number, !countdown.isComplete else {
            context.draw(Text("Year \(number)").font(font).foregroundStyle(Palette.muted), at: point, anchor: .leading)
            return
        }
        let progress = Text("\(current.daysDone)/\(current.daysInYear)")
            .font(.system(size: 8, weight: .bold, design: .rounded))
            .monospacedDigit()
            .foregroundStyle(Palette.gold)
        context.draw(Text("Year \(number)").font(font).foregroundStyle(.white), at: CGPoint(x: point.x, y: point.y - 6), anchor: .leading)
        context.draw(progress, at: CGPoint(x: point.x, y: point.y + 6), anchor: .leading)
    }
}

struct DaysFigure: View {
    let countdown: Countdown
    let size: CGFloat

    var body: some View {
        if countdown.isComplete {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: size * 0.85, weight: .bold))
                .foregroundStyle(Palette.glow)
                .widgetAccentable()
        } else {
            Text(countdown.daysLeft.formatted())
                .font(.system(size: size, weight: .heavy, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(Palette.glow)
                .contentTransition(.numericText(countsDown: true))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .widgetAccentable()
        }
    }
}

struct Eyebrow: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 10, weight: .semibold, design: .rounded))
            .tracking(1.4)
            .textCase(.uppercase)
            .foregroundStyle(Palette.muted)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
    }
}

struct LegendItem: View {
    let color: Color
    let label: String

    var body: some View {
        HStack(spacing: 4) {
            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .fill(color)
                .frame(width: 8, height: 8)
            Text(label)
        }
    }
}

struct DaysUnit: View {
    let countdown: Countdown
    let size: CGFloat

    var body: some View {
        Text(countdown.isComplete ? "eligible now" : "days")
            .font(.system(size: size, weight: .semibold, design: .rounded))
            .foregroundStyle(Palette.muted)
    }
}

struct TimeLeftToday: View {
    let countdown: Countdown
    let size: CGFloat
    var prefix = "+"

    var body: some View {
        if !countdown.isComplete {
            HStack(alignment: .firstTextBaseline, spacing: size * 0.3) {
                Text(prefix)
                    .foregroundStyle(Palette.muted)
                Text(.currentDate, format: .timer(
                    countingDownIn: countdown.now..<countdown.nextMidnight,
                    showsHours: true,
                    maxFieldCount: 2,
                    maxPrecision: .seconds(60)
                ))
                .monospacedDigit()
                .foregroundStyle(.white)
            }
            .font(.system(size: size, weight: .semibold, design: .rounded))
            .lineLimit(1)
            .minimumScaleFactor(0.7)
        }
    }
}

extension Countdown {
    var percentText: String { progress.formatted(.percent.precision(.fractionLength(1))) }

    var currentYearShort: String {
        let year = currentYear
        return "Year \(year.number) · \(year.daysDone)/\(year.daysInYear)"
    }

    var currentYearText: String { "\(currentYearShort) days" }
}

struct PathRows: View {
    let countdown: Countdown
    let size: CGFloat
    var datesOnly = false

    var body: some View {
        Grid(alignment: .leading, horizontalSpacing: size * 0.8, verticalSpacing: 2) {
            row("Standard", path: countdown.schedule.standard, color: .white)
            if let optimistic = countdown.schedule.optimistic {
                row("Optimistic", path: optimistic, color: Palette.optimistic)
            }
        }
        .font(.system(size: size, weight: .semibold, design: .rounded))
        .monospacedDigit()
        .lineLimit(1)
        .minimumScaleFactor(0.7)
    }

    private func row(_ name: String, path: ILRPath, color: Color) -> some View {
        GridRow {
            if !datesOnly {
                Text(name)
                    .foregroundStyle(color)
                Text(countdown.remainingShort(until: path.target))
            }
            Text("apply \(path.applicationOpens.longDay)")
                .foregroundStyle(Palette.application)
            Text("ILR \(path.target.longDay)")
                .foregroundStyle(color)
        }
    }
}

struct OptimisticRemaining: View {
    let countdown: Countdown
    let size: CGFloat

    var body: some View {
        if let optimistic = countdown.schedule.optimistic {
            Text("Optimistic \(countdown.remainingShort(until: optimistic.target))")
                .font(.system(size: size, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(Palette.optimistic)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }
}

struct SmallCountdownView: View {
    let countdown: Countdown

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    DaysFigure(countdown: countdown, size: 28)
                    DaysUnit(countdown: countdown, size: 11)
                }
                TimeLeftToday(countdown: countdown, size: 10)
            }
            DayGrid(countdown: countdown)
            if !countdown.isComplete {
                VStack(alignment: .leading, spacing: 2) {
                    Eyebrow(text: countdown.currentYearText)
                    OptimisticRemaining(countdown: countdown, size: 10)
                }
            }
        }
        .foregroundStyle(.white)
    }
}

struct MediumCountdownView: View {
    let countdown: Countdown

    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Eyebrow(text: "ILR countdown")
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    DaysFigure(countdown: countdown, size: 34)
                    DaysUnit(countdown: countdown, size: 12)
                }
                TimeLeftToday(countdown: countdown, size: 11)
                Spacer(minLength: 0)
                if !countdown.isComplete {
                    Text(countdown.currentYearShort)
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(Palette.gold)
                        .widgetAccentable()
                    Text(countdown.remainingShort(until: countdown.schedule.target))
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                    OptimisticRemaining(countdown: countdown, size: 11)
                }
            }
            .frame(width: 136, alignment: .leading)

            VStack(alignment: .leading, spacing: 6) {
                DayGrid(countdown: countdown)
                PathRows(countdown: countdown, size: 8.5, datesOnly: true)
            }
        }
        .foregroundStyle(.white)
    }
}

struct LargeCountdownView: View {
    let countdown: Countdown

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Eyebrow(text: "Indefinite Leave to Remain")
                    Spacer()
                    Text(countdown.percentText)
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color.white.opacity(0.1), in: Capsule())
                }
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    DaysFigure(countdown: countdown, size: 40)
                    DaysUnit(countdown: countdown, size: 14)
                    TimeLeftToday(countdown: countdown, size: 14)
                }
                PathRows(countdown: countdown, size: 10)
                    .padding(.top, 2)
            }

            DayGrid(countdown: countdown, showsYearLabels: true)

            HStack(spacing: 10) {
                LegendItem(color: Palette.peach, label: "done")
                LegendItem(color: .white, label: "today")
                LegendItem(color: Palette.pending, label: "to go")
                Spacer(minLength: 4)
                Text("\(countdown.schedule.start.longDay) → \(countdown.schedule.target.longDay)")
            }
            .font(.system(size: 10, weight: .medium, design: .rounded))
            .foregroundStyle(Palette.muted)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
        }
        .foregroundStyle(.white)
    }
}

struct ArrivalPrompt: View {
    let action: String
    var detail: String?
    var compact = false
    var showsGrid = false

    var body: some View {
        VStack(alignment: .leading, spacing: compact ? 6 : 10) {
            Image(systemName: "calendar.badge.plus")
                .font(.system(size: compact ? 24 : 34, weight: .semibold))
                .foregroundStyle(Palette.glow)
                .widgetAccentable()
            Text("When did you arrive in the UK?")
                .font(.system(size: compact ? 15 : 20, weight: .bold, design: .rounded))
                .fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 2) {
                Text(action)
                    .font(.system(size: compact ? 11 : 13, weight: .semibold, design: .rounded))
                if let detail {
                    Text(detail)
                        .font(.system(size: compact ? 10 : 12, weight: .medium, design: .rounded))
                        .foregroundStyle(Palette.muted)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            if showsGrid {
                DayGrid(countdown: Countdown(now: .now, schedule: ILRSchedule(arrival: .now)))
                    .opacity(0.5)
                    .padding(.top, 6)
            }
        }
        .foregroundStyle(.white)
        .minimumScaleFactor(0.8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}
