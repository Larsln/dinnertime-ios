import DinnertimeKit
import SwiftUI

/// The recipe of a planned meal, scaled to its portions. A meal with sides or parts made at home gets a switcher
/// above the recipe that moves between everything cooked for it. Until the meal is cooked its ingredients are
/// checked off as they are used, and a bar below the recipe ends cooking.
struct PlannedRecipeView: View {
    let session: AppSession
    let planned: PlannedRecipe
    let isEmbedded: Bool
    let onUpdate: (RecipeSummary) -> Void
    /// Called with the id of the recipe that was deleted.
    let onDelete: (Int) -> Void

    @State private var courseID: Int?
    @State private var cooking: CookingSession

    init(
        session: AppSession,
        planned: PlannedRecipe,
        isEmbedded: Bool = false,
        onUpdate: @escaping (RecipeSummary) -> Void = { _ in },
        onDelete: @escaping (Int) -> Void = { _ in }
    ) {
        self.session = session
        self.planned = planned
        self.isEmbedded = isEmbedded
        self.onUpdate = onUpdate
        self.onDelete = onDelete
        _cooking = State(initialValue: CookingSession.of(planned, session: session))
    }

    var body: some View {
        let course = planned.courses.first { $0.id == (courseID ?? planned.courseID) }
        let recipe = course?.recipe ?? planned.recipe
        RecipeDetailView(session: session, summary: recipe, plannedServings: course?.servings ?? planned.servings, isEmbedded: isEmbedded, onUpdate: onUpdate) {
            onDelete(recipe.id)
        }
        .id(course?.id)
        .environment(cooking)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !cooking.isCooked {
                CookingFinishBar(cooking: cooking)
            }
        }
        .followsCooking(cooking, session: session)
        .safeAreaInset(edge: .top, spacing: 0) {
            if let course {
                MealCourseSwitcher(courses: planned.courses, selectedID: course.id) { chosen in
                    courseID = chosen.id
                }
            }
        }
    }
}
