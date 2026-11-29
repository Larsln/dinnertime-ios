import DinnertimeKit
import SwiftUI

/// The personal setting of when the app asks how the meal was: off, or a time of day.
struct MealCheckSection: View {
    private static let usualTime = ClockTime(hour: 20, minute: 0)

    let session: AppSession

    @State private var model: MealCheckSettingsModel

    init(session: AppSession) {
        self.session = session
        _model = State(initialValue: MealCheckSettingsModel(session: session))
    }

    var body: some View {
        Section {
            Toggle("Ask how the meal was", isOn: isOn)
            if let time = session.user?.mealCheckTime {
                DatePicker("Time", selection: moment(of: time), displayedComponents: .hourAndMinute)
            }
        } header: {
            Text("Check after the meal")
        } footer: {
            Text("At this time Dinnertime asks how the meal was.")
        }
        .errorAlert($model.errorMessage)
    }

    private var isOn: Binding<Bool> {
        Binding(
            get: { session.user?.mealCheckTime != nil },
            set: { isOn in
                Task {
                    await model.set(isOn ? Self.usualTime : nil)
                }
            }
        )
    }

    private func moment(of time: ClockTime) -> Binding<Date> {
        Binding(
            get: { time.date(on: .now) },
            set: { date in
                Task {
                    await model.set(ClockTime(date))
                }
            }
        )
    }
}

/// Stores the time of the question about the meal and asks for notifications when it is switched on.
@MainActor
@Observable
final class MealCheckSettingsModel: ErrorReporting {
    var errorMessage: String?

    private let session: AppSession

    init(session: AppSession) {
        self.session = session
    }

    /// Sets the time, or stops asking with `nil`. Switching it on lets the system ask for notifications.
    func set(_ time: ClockTime?) async {
        let wasOff = session.user?.mealCheckTime == nil
        let stored = await attempt {
            try await session.setMealCheckTime(time)
        }
        if stored, wasOff, time != nil {
            await NotificationPermission().request()
        }
    }
}
