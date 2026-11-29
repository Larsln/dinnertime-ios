import DinnertimeKit
import SwiftUI

/// Shows the sheets that answer how a meal was, opened from its card or from a tapped notification, and
/// brings up the question once its time has come while the app is open.
private struct MealCheckSheets: ViewModifier {
    let model: TodayModel

    @State private var router = MealCheckRouter.shared

    func body(content: Content) -> some View {
        @Bindable var model = model
        content
            .sheet(item: $model.mealCheck) { check in
                switch check.kind {
                case .rate: MealRatingSheet(model: model, entry: check.entry)
                case .notCooked: MealNotCookedSheet(model: model, entry: check.entry)
                }
            }
            .task(id: router.request) {
                if let request = router.request {
                    router.request = nil
                    await model.follow(request)
                }
            }
            .task(id: model.session.user?.mealCheckTime) {
                await waitForCheckTime()
            }
    }

    /// Reads the plan again at the time the user is asked from, so that the question appears by itself.
    private func waitForCheckTime() async {
        guard let time = model.session.user?.mealCheckTime else {
            return
        }
        let moment = time.date(on: .now)
        if moment > .now {
            try? await Task.sleep(for: .seconds(moment.timeIntervalSinceNow + 1))
        }
        if !Task.isCancelled {
            await model.load()
        }
    }
}

extension View {
    /// Lets the user answer how the meals of today were.
    func answersMealChecks(_ model: TodayModel) -> some View {
        modifier(MealCheckSheets(model: model))
    }
}
