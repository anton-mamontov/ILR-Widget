import SwiftUI
import WidgetKit

@main
struct ILRCountdownApp: App {
    var body: some Scene {
        WindowGroup("ILR Countdown") {
            ContentView()
        }
        .windowResizability(.contentSize)
    }
}

struct ContentView: View {
    private let steps: [LocalizedStringKey] = [
        "Right-click an empty spot on your desktop.",
        "Choose **Edit Widgets…**",
        "In the gallery that opens, search for **ILR Countdown**.",
        "Drag a size onto the desktop, then click **Done**.",
    ]

    @State private var settings = ArrivalStore.load()
    @State private var draft = Date.now
    @State private var optimisticDraft = Date.now
    @State private var showsOptimisticDraft = true
    @State private var isEditing = false
    @State private var hasPickedArrival = false
    @State private var hasPickedOptimisticStart = false
    @State private var saveError: String?
    @State private var updatedAt: Date?

    private var hasArrival: Bool { settings != nil || hasPickedArrival }

    var body: some View {
        Group {
            if let settings, !isEditing {
                countdown(for: settings)
            } else {
                arrivalForm
            }
        }
        .padding(28)
        .task { WidgetCenter.shared.reloadAllTimelines() }
    }

    private func countdown(for settings: ArrivalStore.Settings) -> some View {
        VStack(spacing: 20) {
            Picker("View", selection: Binding(get: { settings.view ?? .progress }, set: show)) {
                Text("Progress").tag(WidgetView.progress)
                Text("Details").tag(WidgetView.details)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(width: 344)
            .help("The medium and large widgets show the same view")

            TimelineView(MidnightSchedule()) { context in
                LargeCountdownView(countdown: Countdown(now: context.date, schedule: ILRSchedule(settings)), view: settings.view ?? .progress)
                    .padding(18)
                    .frame(width: 344, height: 360)
                    .background(Palette.background)
                    .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                    .shadow(color: .black.opacity(0.35), radius: 18, y: 8)
            }
            .id(updatedAt)

            HStack(spacing: 12) {
                Button("Change dates") { edit(settings) }
                Button("Update", action: update)
                    .help("Redraw this window and every widget now")
                if let updatedAt {
                    Text("Updated at \(updatedAt.formatted(date: .omitted, time: .standard))")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }

            if let saveError {
                Text(saveError)
                    .foregroundStyle(.red)
                    .frame(width: 344, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Put it on your desktop")
                    .font(.headline)
                ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("\(index + 1).")
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                        Text(step)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .font(.callout)
            .frame(width: 344, alignment: .leading)
        }
    }

    private var arrivalForm: some View {
        VStack(alignment: .leading, spacing: 14) {
            Image(systemName: "calendar.badge.plus")
                .font(.system(size: 34, weight: .semibold))
                .foregroundStyle(Palette.glow)
            Text("When did you arrive in the UK?")
                .font(.system(size: 22, weight: .bold, design: .rounded))
            Text("ILR takes five years from this date, and a passport one more. Every ILR Countdown widget uses it.")
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            DatePicker("Arrival date", selection: $draft, in: ...Date.now, displayedComponents: .date)
                .datePickerStyle(.graphical)
                .labelsHidden()
                .frame(maxWidth: .infinity)
                .onChange(of: draft) {
                    hasPickedArrival = true
                    let starts = ILRSchedule.optimisticStarts(forArrival: draft)
                    optimisticDraft = hasPickedOptimisticStart
                        ? min(max(optimisticDraft, starts.lowerBound), starts.upperBound)
                        : starts.lowerBound
                }
            Text(hasArrival ? "Arrived on \(draft.longDay)" : "Pick the day you arrived on the calendar.")
                .font(.callout.weight(.medium))
                .foregroundStyle(hasArrival ? .primary : .secondary)
            Divider()
            Toggle("Show optimistic path", isOn: $showsOptimisticDraft)
                .font(.headline)
            if showsOptimisticDraft {
                optimisticStartPicker
            }
            if let saveError {
                Text(saveError)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack {
                if settings != nil {
                    Button("Cancel") { isEditing = false }
                        .keyboardShortcut(.cancelAction)
                }
                Spacer()
                Button(settings == nil ? "Start countdown" : "Save", action: save)
                    .keyboardShortcut(.defaultAction)
                    .disabled(!hasArrival)
            }
        }
        .frame(width: 344)
    }

    private var optimisticStartPicker: some View {
        VStack(alignment: .leading, spacing: 6) {
            DatePicker(
                "Optimistic path starts",
                selection: Binding(
                    get: { optimisticDraft },
                    set: {
                        optimisticDraft = $0
                        hasPickedOptimisticStart = true
                    }
                ),
                in: ILRSchedule.optimisticStarts(forArrival: draft),
                displayedComponents: .date
            )
            .font(.headline)
            .foregroundStyle(Palette.optimistic)
            Text("ILR after three years instead of five, for income of £125,141 or more. Set the day you started earning that. The route is announced but not in the Immigration Rules yet.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func edit(_ settings: ArrivalStore.Settings) {
        let starts = ILRSchedule.optimisticStarts(forArrival: settings.arrival)
        draft = settings.arrival
        optimisticDraft = settings.optimisticStart ?? starts.lowerBound
        hasPickedArrival = false
        hasPickedOptimisticStart = Calendar.current.startOfDay(for: optimisticDraft) > starts.lowerBound
        showsOptimisticDraft = settings.showsOptimistic ?? true
        saveError = nil
        isEditing = true
    }

    private func update() {
        settings = ArrivalStore.load() ?? settings
        updatedAt = .now
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func show(_ view: WidgetView) {
        guard var edited = settings else { return }
        edited.view = view
        store(edited)
    }

    private func save() {
        store(ArrivalStore.Settings(
            arrival: draft,
            optimisticStart: optimisticDraft,
            showsOptimistic: showsOptimisticDraft,
            view: settings?.view
        ))
    }

    private func store(_ edited: ArrivalStore.Settings) {
        do {
            try ArrivalStore.save(edited)
            settings = edited
            isEditing = false
            saveError = nil
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            saveError = "Couldn't save: \(error.localizedDescription)"
        }
    }
}

/// Day counts only change at midnight; the hours and minutes tick by themselves.
private struct MidnightSchedule: TimelineSchedule {
    func entries(from startDate: Date, mode: Mode) -> some Sequence<Date> {
        let calendar = Calendar.current
        return sequence(first: startDate) { calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: $0)) }
    }
}
