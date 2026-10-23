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

    @State private var arrival = ArrivalStore.load()
    @State private var draft = ArrivalStore.load() ?? .now
    @State private var isEditing = false
    @State private var hasPickedDate = false
    @State private var saveError: String?

    var body: some View {
        Group {
            if let arrival, !isEditing {
                countdown(from: arrival)
            } else {
                arrivalForm
            }
        }
        .padding(28)
        .task { WidgetCenter.shared.reloadAllTimelines() }
    }

    private func countdown(from arrival: Date) -> some View {
        VStack(spacing: 20) {
            TimelineView(.everyMinute) { context in
                LargeCountdownView(countdown: Countdown(now: context.date, schedule: ILRSchedule(arrival: arrival)))
                    .padding(18)
                    .frame(width: 344, height: 360)
                    .background(Palette.background)
                    .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                    .shadow(color: .black.opacity(0.35), radius: 18, y: 8)
            }

            Button("Change arrival date") {
                draft = arrival
                hasPickedDate = false
                isEditing = true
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
            Text("The countdown runs five years from this date. Every ILR Countdown widget uses it.")
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            DatePicker("Arrival date", selection: $draft, in: ...Date.now, displayedComponents: .date)
                .datePickerStyle(.graphical)
                .labelsHidden()
                .frame(maxWidth: .infinity)
                .onChange(of: draft) { hasPickedDate = true }
            Text(hasPickedDate ? "Arrived on \(draft.longDay)" : "Pick the day you arrived on the calendar.")
                .font(.callout.weight(.medium))
                .foregroundStyle(hasPickedDate ? .primary : .secondary)
            if let saveError {
                Text(saveError)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack {
                if arrival != nil {
                    Button("Cancel") { isEditing = false }
                        .keyboardShortcut(.cancelAction)
                }
                Spacer()
                Button("Start countdown", action: save)
                    .keyboardShortcut(.defaultAction)
                    .disabled(!hasPickedDate)
            }
        }
        .frame(width: 344)
    }

    private func save() {
        do {
            try ArrivalStore.save(draft)
            arrival = draft
            isEditing = false
            saveError = nil
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            saveError = "Couldn't save the date: \(error.localizedDescription)"
        }
    }
}
