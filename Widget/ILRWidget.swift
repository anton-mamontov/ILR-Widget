import SwiftUI
import WidgetKit

struct CountdownEntry: TimelineEntry {
    let date: Date
    let schedule: ILRSchedule?
    var view = WidgetView.progress
    var countdown: Countdown? { schedule.map { Countdown(now: date, schedule: $0) } }
}

struct CountdownProvider: TimelineProvider {
    func placeholder(in context: Context) -> CountdownEntry {
        CountdownEntry(date: .now, schedule: .example)
    }

    func getSnapshot(in context: Context, completion: @escaping (CountdownEntry) -> Void) {
        let settings = ArrivalStore.load()
        let schedule = settings.map { ILRSchedule($0) } ?? (context.isPreview ? .example : nil)
        completion(CountdownEntry(date: .now, schedule: schedule, view: settings?.view ?? .progress))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<CountdownEntry>) -> Void) {
        guard let settings = ArrivalStore.load() else {
            completion(Timeline(entries: [CountdownEntry(date: .now, schedule: nil)], policy: .never))
            return
        }
        let schedule = ILRSchedule(settings)
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let midnights = (1...7).compactMap { calendar.date(byAdding: .day, value: $0, to: today) }
        let entries = ([.now] + midnights).map { CountdownEntry(date: $0, schedule: schedule, view: settings.view ?? .progress) }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

struct ILRCountdownWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: CountdownEntry

    var body: some View {
        if let countdown = entry.countdown {
            switch family {
            case .systemMedium: MediumCountdownView(countdown: countdown, view: entry.view)
            case .systemLarge, .systemExtraLarge: LargeCountdownView(countdown: countdown, view: entry.view)
            default: SmallCountdownView(countdown: countdown)
            }
        } else {
            switch family {
            case .systemSmall:
                ArrivalPrompt(action: "Click to set it", compact: true)
            case .systemMedium:
                ArrivalPrompt(action: "Click here to set your arrival date", detail: "in the ILR Countdown app")
            default:
                ArrivalPrompt(action: "Click here to set your arrival date", detail: "in the ILR Countdown app", showsGrid: true)
            }
        }
    }
}

struct ILRCountdownWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ILRCountdown", provider: CountdownProvider()) { entry in
            ILRCountdownWidgetView(entry: entry)
                .containerBackground(for: .widget) { Palette.background }
        }
        .configurationDisplayName("ILR Countdown")
        .description("Days left until Indefinite Leave to Remain and a British passport.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

@main
struct ILRWidgetBundle: WidgetBundle {
    var body: some Widget {
        ILRCountdownWidget()
    }
}
