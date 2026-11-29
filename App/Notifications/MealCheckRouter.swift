import Observation

/// What a notification that asks about a meal wants to be shown.
struct MealCheckRequest: Hashable {
    /// What to do about the meal.
    enum Intent: Hashable {
        /// Show the question on the recipes.
        case open
        /// Rate the meal.
        case rate
        /// Tell that the meal was not cooked.
        case notCooked
    }

    let entryID: Int
    let intent: Intent
}

/// Carries the request of a tapped notification about a meal to the views that can answer it.
@MainActor
@Observable
final class MealCheckRouter {
    static let shared = MealCheckRouter()

    /// What to show next; cleared by the view that showed it.
    var request: MealCheckRequest?
}
