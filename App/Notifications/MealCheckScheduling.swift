import DinnertimeKit
import SwiftUI

/// Keeps the notifications that ask about meals in step with the plan and the time the user chose:
/// planned anew when the app returns, after every sync and whenever the plan or the time changes.
private struct MealCheckScheduling: ViewModifier {
    private static let days = 14

    /// What the planned notifications depend on besides the plan itself.
    private struct Key: Hashable {
        let time: ClockTime?
        let syncCount: Int
        let isActive: Bool
    }

    let session: AppSession

    @Environment(OfflineCoordinator.self) private var offline
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        content
            .task(id: Key(time: session.user?.mealCheckTime, syncCount: offline.syncCount, isActive: scenePhase == .active)) {
                await schedule()
            }
            .reloadsOnChange(of: .plan) {
                await schedule()
            }
    }

    private func schedule() async {
        guard let time = session.user?.mealCheckTime else {
            await MealCheckCenter.schedule([])
            return
        }
        let today = DayDate(.now)
        if let entries = try? await session.send(MealPlanEndpoints.entries(from: today, to: today.adding(days: Self.days - 1))) {
            await MealCheckCenter.schedule(entries.mealCheckReminders(from: today, days: Self.days, at: time, now: ClockTime(.now)))
        }
    }
}

extension View {
    /// Keeps the notifications that ask how the meals were planned while the view shows.
    func keepsMealChecksScheduled(session: AppSession) -> some View {
        modifier(MealCheckScheduling(session: session))
    }
}
