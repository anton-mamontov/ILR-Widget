import SwiftUI
import WidgetKit

enum Palette {
    static let ink = Color(red: 0.05, green: 0.07, blue: 0.19)
    static let dusk = Color(red: 0.19, green: 0.10, blue: 0.34)
    static let gold = Color(red: 1.00, green: 0.83, blue: 0.50)
    static let peach = Color(red: 1.00, green: 0.62, blue: 0.47)
    static let rose = Color(red: 1.00, green: 0.45, blue: 0.64)
    static let optimistic = Color(red: 0.47, green: 0.72, blue: 1.00)
    static let optimisticDay = optimistic.opacity(0.42)
    static let application = Color(red: 0.36, green: 0.93, blue: 0.72)
    static let passport = Color(red: 0.86, green: 0.58, blue: 1.00)
    static let passportWaitDay = passport.opacity(0.42)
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
    var showsFlags = true

    var body: some View {
        ZStack {
            DayGridLayer(countdown: countdown, showsYearLabels: showsYearLabels, showsFlags: showsFlags, part: .track)
            DayGridLayer(countdown: countdown, showsYearLabels: showsYearLabels, showsFlags: showsFlags, part: .progress)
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
    let showsFlags: Bool
    let part: Part

    /// The first day to apply for a passport. Its flag flies in the gap above its year.
    private struct Finish {
        let name: String
        let date: String
        let year: Int
        let day: CGRect
        let gapTop: CGFloat
    }

    private let rowsPerYear = 5
    /// 73 or 74 are used; the rest leave room for the last finish flag.
    private let columns = 79
    /// Years spread out within these limits to fill the height.
    private let yearGapInCells: ClosedRange<CGFloat> = 1.2...3.2
    private let labelWidth: CGFloat = 40

    var body: some View {
        Canvas { context, size in
            let blocks = countdown.schedule.daysPerYear
            let labels = showsYearLabels ? labelWidth : 0
            let rows = CGFloat(rowsPerYear * blocks.count)
            let gapCount = CGFloat(blocks.count - 1)
            let cell = min(
                (size.width - labels) / CGFloat(columns),
                size.height / (rows + yearGapInCells.lowerBound * gapCount)
            )
            let yearGap = min(yearGapInCells.upperBound, max(yearGapInCells.lowerBound, (size.height / cell - rows) / gapCount))
            let gridWidth = labels + cell * CGFloat(columns)
            let gridHeight = cell * (rows + yearGap * gapCount)
            let originX = (size.width - gridWidth) / 2
            let originY = (size.height - gridHeight) / 2
            let inset = cell * 0.14
            let corner = CGSize(width: cell * 0.2, height: cell * 0.2)

            var done = Path()
            var pending = Path()
            var optimistic = Path()
            var application = Path()
            var passportWait = Path()
            var passport = Path()
            let optimisticDays = countdown.optimisticDays
            let applicationDays = countdown.applicationDays
            let passportWaitDays = countdown.passportWaitDays
            let citizenshipDays = countdown.citizenshipDays
            var finishes: [Finish] = []
            var today: CGRect?
            var dayIndex = 0
            for (blockIndex, daysInYear) in blocks.enumerated() {
                let top = originY + CGFloat(blockIndex) * cell * (CGFloat(rowsPerYear) + yearGap)
                if showsYearLabels && part == .track {
                    drawLabel(forYear: blockIndex + 1, at: CGPoint(x: originX, y: top + cell * CGFloat(rowsPerYear) / 2), context: &context)
                }
                // The standard path's citizenship date is the day after the last full year.
                let isLastBlock = blockIndex == blocks.count - 1
                for day in 0..<(isLastBlock ? daysInYear + 1 : daysInYear) {
                    let square = CGRect(
                        x: originX + labels + CGFloat(day / rowsPerYear) * cell,
                        y: top + CGFloat(day % rowsPerYear) * cell,
                        width: cell,
                        height: cell
                    ).insetBy(dx: inset, dy: inset)
                    if showsFlags, let path = citizenshipDays.firstIndex(of: dayIndex) {
                        finishes.append(Finish(
                            name: citizenshipDays.count == 1 ? "Passport" : path == 0 ? "Passport normal" : "Passport optimistic",
                            date: countdown.schedule.paths[path].citizenshipOpens.longDay,
                            year: blockIndex,
                            day: square,
                            gapTop: top - cell * yearGap
                        ))
                    }
                    if dayIndex < countdown.daysServed {
                        done.addRoundedRect(in: square, cornerSize: corner)
                    } else if dayIndex == countdown.daysServed {
                        today = square
                    } else if citizenshipDays.contains(dayIndex) {
                        passport.addRoundedRect(in: square.insetBy(dx: -cell * 0.35, dy: -cell * 0.35), cornerSize: corner)
                    } else if applicationDays.contains(where: { $0.contains(dayIndex) }) {
                        application.addRoundedRect(in: square, cornerSize: corner)
                    } else if passportWaitDays.contains(where: { $0.contains(dayIndex) }) {
                        passportWait.addRoundedRect(in: square, cornerSize: corner)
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
                context.fill(optimistic, with: .color(Palette.optimisticDay))
                context.fill(passportWait, with: .color(Palette.passportWaitDay))
                context.fill(application, with: .color(Palette.application))
                context.drawLayer { layer in
                    layer.addFilter(.shadow(color: Palette.passport, radius: cell))
                    layer.fill(passport, with: .color(Palette.passport))
                }
                let gap = cell * yearGap
                let flagHeight = max(gap * 0.9, 5)
                for finish in finishes {
                    context.drawLayer { layer in
                        layer.addFilter(.shadow(color: Palette.passport.opacity(0.7), radius: cell))
                        FinishFlag.draw(
                            poleTop: CGPoint(x: finish.day.midX, y: finish.gapTop),
                            poleBottom: finish.day.midY,
                            height: flagHeight,
                            in: &layer
                        )
                    }
                }
                if gap >= 5.5 {
                    drawCaptions(
                        for: finishes,
                        between: originX + labels, and: originX + gridWidth,
                        gap: gap,
                        flagWidth: flagHeight * FinishFlag.aspectRatio,
                        context: &context
                    )
                }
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

    /// Writes each date beside its flag. Two flags in one year share the name, and share one caption when they are close.
    private func drawCaptions(
        for finishes: [Finish], between minX: CGFloat, and maxX: CGFloat,
        gap: CGFloat, flagWidth: CGFloat, context: inout GraphicsContext
    ) {
        let spacing: CGFloat = 3
        let font = Font.system(size: min(8.5, max(7, gap * 0.9)), weight: .bold, design: .rounded)
        var rightLimit = maxX
        var carried = ""
        for (index, finish) in finishes.enumerated().reversed() {
            let earlier = index > 0 && finishes[index - 1].year == finish.year ? finishes[index - 1] : nil
            let isLastOfYear = index == finishes.count - 1 || finishes[index + 1].year != finish.year
            if isLastOfYear { rightLimit = maxX }

            let pole = finish.day.midX
            let leftLimit = earlier.map { $0.day.midX + flagWidth + spacing } ?? minX
            let date = finish.date + carried
            let name = carried.isEmpty ? finish.name : "Passport"
            carried = " · " + date
            for words in earlier == nil ? ["\(name) \(date)", "Passport \(date)", date] : [date] {
                let caption = context.resolve(Text(words).font(font).foregroundStyle(Palette.passport))
                let width = caption.measure(in: CGSize(width: 1000, height: 100)).width
                let x: CGFloat
                if pole - spacing - width >= leftLimit {
                    x = pole - spacing - width
                } else if pole + flagWidth + spacing + width <= rightLimit {
                    x = pole + flagWidth + spacing
                } else {
                    continue
                }
                context.draw(caption, at: CGPoint(x: x, y: finish.gapTop + gap / 2), anchor: .leading)
                carried = ""
                rightLimit = min(x, pole) - spacing
                break
            }
            if !carried.isEmpty { rightLimit = pole - spacing }
        }
    }

    private func drawLabel(forYear number: Int, at point: CGPoint, context: inout GraphicsContext) {
        let current = countdown.currentYear
        let font = Font.system(size: 9, weight: .semibold, design: .rounded)
        guard number == current.number else {
            context.draw(Text("Year \(number)").font(font).foregroundStyle(Palette.muted), at: point, anchor: .leading)
            return
        }
        let progress = Text("\(current.daysDone)/\(current.daysInYear)")
            .font(.system(size: 8, weight: .bold, design: .rounded))
            .monospacedDigit()
            .foregroundStyle(Palette.gold)
        context.draw(Text("Year \(number)").font(font).foregroundStyle(.white), at: CGPoint(x: point.x, y: point.y - 5), anchor: .leading)
        context.draw(progress, at: CGPoint(x: point.x, y: point.y + 5), anchor: .leading)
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

/// A chequered flag on a pole.
enum FinishFlag {
    static let aspectRatio: CGFloat = 1.4

    static func draw(poleTop: CGPoint, poleBottom: CGFloat, height: CGFloat, in context: inout GraphicsContext) {
        let rows = 3, columns = 4
        let check = CGSize(width: height * aspectRatio / CGFloat(columns), height: height / CGFloat(rows))
        var solid = Path(CGRect(x: poleTop.x - 0.5, y: poleTop.y, width: 1, height: poleBottom - poleTop.y))
        var faint = Path()
        for row in 0..<rows {
            for column in 0..<columns {
                let rect = CGRect(
                    x: poleTop.x + 0.5 + CGFloat(column) * check.width,
                    y: poleTop.y + CGFloat(row) * check.height,
                    width: check.width,
                    height: check.height
                )
                if (row + column).isMultiple(of: 2) { solid.addRect(rect) } else { faint.addRect(rect) }
            }
        }
        context.fill(faint, with: .color(Palette.passport.opacity(0.3)))
        context.fill(solid, with: .color(Palette.passport))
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

/// Every colour in the grid.
struct ColorLegend: View {
    let countdown: Countdown
    let size: CGFloat

    var body: some View {
        HStack(alignment: .top, spacing: size * 1.6) {
            VStack(alignment: .leading, spacing: size * 0.4) {
                LegendItem(color: Palette.peach, label: "done")
                LegendItem(color: .white, label: "today")
                if countdown.hasPlainDays {
                    LegendItem(color: Palette.pending, label: "to go")
                }
            }
            VStack(alignment: .leading, spacing: size * 0.4) {
                if countdown.schedule.optimistic != nil {
                    LegendItem(color: Palette.optimisticDay, label: "optimistic ILR")
                }
                LegendItem(color: Palette.application, label: "apply for ILR")
                LegendItem(color: Palette.passportWaitDay, label: "from ILR to passport")
                HStack(spacing: 3) {
                    Canvas { context, size in
                        FinishFlag.draw(poleTop: CGPoint(x: 0.5, y: 0), poleBottom: size.height, height: size.height * 0.7, in: &context)
                    }
                    .frame(width: 9, height: 8)
                    Text("apply for passport")
                }
            }
        }
        .font(.system(size: size, weight: .medium, design: .rounded))
        .foregroundStyle(Palette.muted)
        .lineLimit(1)
        .minimumScaleFactor(0.8)
    }
}

struct Rules: View {
    let countdown: Countdown

    var body: some View {
        let schedule = countdown.schedule
        Grid(alignment: .leading, horizontalSpacing: 10, verticalSpacing: 4) {
            row(schedule.optimistic == nil ? "ILR" : "ILR normal", "5 years from arrival, \(schedule.start.longDay)", color: .white)
            if let optimistic = schedule.optimistic {
                row("ILR optimistic", "3 years from eligibility, \(optimistic.start.longDay)", color: Palette.optimistic)
            }
            row("Passport", "5 years from arrival and 1 year from ILR", color: Palette.passport)
        }
        .font(.system(size: 10.5, weight: .medium, design: .rounded))
        .lineLimit(1)
        .minimumScaleFactor(0.8)
    }

    private func row(_ name: String, _ rule: String, color: Color) -> some View {
        GridRow {
            Text(name).foregroundStyle(color)
            Text(rule).foregroundStyle(Palette.muted)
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
    func percentText(from start: Date, to end: Date) -> String {
        progress(from: start, to: end).formatted(.percent.precision(.fractionLength(1)))
    }

    var currentYearShort: String {
        let year = currentYear
        return "Year \(year.number) · \(year.daysDone)/\(year.daysInYear)"
    }

    var currentYearText: String { "\(currentYearShort) days" }
}

/// How far along ILR and the passport are, on each path.
struct GoalRows: View {
    let countdown: Countdown

    var body: some View {
        let schedule = countdown.schedule
        let normal = schedule.optimistic == nil ? "" : " normal"
        Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 3) {
            row("ILR" + normal, from: schedule.start, to: schedule.target, color: .white)
            if let optimistic = schedule.optimistic {
                row("ILR optimistic", from: optimistic.start, to: optimistic.target, color: Palette.optimistic)
            }
            row("Passport" + normal, from: schedule.start, to: schedule.standard.citizenshipOpens, color: Palette.passport)
            if let optimistic = schedule.optimistic {
                row("Passport optimistic", from: schedule.start, to: optimistic.citizenshipOpens, color: Palette.passport)
            }
        }
        .font(.system(size: 10.5, weight: .semibold, design: .rounded))
        .monospacedDigit()
        .lineLimit(1)
    }

    private func row(_ name: String, from start: Date, to end: Date, color: Color) -> some View {
        GridRow {
            Text(name).foregroundStyle(color).fixedSize()
            ProgressBar(value: countdown.progress(from: start, to: end), color: color)
            Text(countdown.percentText(from: start, to: end)).gridColumnAlignment(.trailing)
            Text(countdown.remainingShort(until: end)).foregroundStyle(Palette.muted)
        }
    }
}

struct ProgressBar: View {
    let value: Double
    let color: Color

    var body: some View {
        GeometryReader { geometry in
            Capsule().fill(Palette.pending)
            Capsule().fill(color).frame(width: max(geometry.size.height, geometry.size.width * value))
        }
        .frame(height: 5)
    }
}

struct PathDates: View {
    let countdown: Countdown
    let size: CGFloat
    var showsNames = false

    var body: some View {
        Grid(alignment: .leading, horizontalSpacing: size * 0.8, verticalSpacing: size * 0.35) {
            GridRow {
                if showsNames { Text("") }
                Text("apply ILR")
                Text("get ILR")
                Text("apply passport")
            }
            .font(.system(size: size * 0.85, weight: .medium, design: .rounded))
            .foregroundStyle(Palette.muted)
            row("Normal", path: countdown.schedule.standard, color: .white)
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
            if showsNames { Text(name).foregroundStyle(color) }
            Text(path.applicationOpens.longDay)
                .foregroundStyle(Palette.application)
            Text(path.target.longDay)
                .foregroundStyle(color)
            Text(path.citizenshipOpens.longDay)
                .foregroundStyle(Palette.passport)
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
    var view = WidgetView.progress

    var body: some View {
        HStack(spacing: 12) {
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
            .frame(width: 128, alignment: .leading)

            switch view {
            case .progress:
                DayGrid(countdown: countdown)
            case .details:
                VStack(alignment: .leading, spacing: 0) {
                    PathDates(countdown: countdown, size: 8.5)
                    Spacer(minLength: 0)
                    ColorLegend(countdown: countdown, size: 9)
                }
            }
        }
        .foregroundStyle(.white)
    }
}

struct LargeCountdownView: View {
    let countdown: Countdown
    var view = WidgetView.progress

    var body: some View {
        VStack(alignment: .leading, spacing: 13) {
            VStack(alignment: .leading, spacing: 2) {
                Eyebrow(text: "Indefinite Leave to Remain")
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    DaysFigure(countdown: countdown, size: 40)
                    DaysUnit(countdown: countdown, size: 14)
                    TimeLeftToday(countdown: countdown, size: 14)
                }
            }
            .fixedSize(horizontal: false, vertical: true)

            switch view {
            case .progress:
                GoalRows(countdown: countdown)
                    .fixedSize(horizontal: false, vertical: true)
                DayGrid(countdown: countdown, showsYearLabels: true)
            case .details:
                section("Dates") { PathDates(countdown: countdown, size: 10.5, showsNames: countdown.schedule.optimistic != nil) }
                section("Rules") { Rules(countdown: countdown) }
                section("Colours") { ColorLegend(countdown: countdown, size: 10) }
            }
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Eyebrow(text: title)
            content()
        }
        .fixedSize(horizontal: false, vertical: true)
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
                DayGrid(countdown: Countdown(now: .now, schedule: ILRSchedule(arrival: .now)), showsFlags: false)
                    .opacity(0.5)
                    .padding(.top, 6)
            }
        }
        .foregroundStyle(.white)
        .minimumScaleFactor(0.8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}
