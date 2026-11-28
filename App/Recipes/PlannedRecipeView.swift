import DinnertimeKit
import SwiftUI

/// The recipe of a planned meal, scaled to its portions. A meal with sides or parts made at home gets a switcher
/// above the recipe that moves between everything cooked for it.
struct PlannedRecipeView: View {
    let session: AppSession
    let planned: PlannedRecipe
    var isEmbedded = false
    var onUpdate: (RecipeSummary) -> Void = { _ in }
    /// Called with the id of the recipe that was deleted.
    var onDelete: (Int) -> Void = { _ in }

    @State private var courseID: Int?

    var body: some View {
        let course = planned.courses.first { $0.id == (courseID ?? planned.courseID) }
        let recipe = course?.recipe ?? planned.recipe
        RecipeDetailView(session: session, summary: recipe, plannedServings: course?.servings ?? planned.servings, isEmbedded: isEmbedded, onUpdate: onUpdate) {
            onDelete(recipe.id)
        }
        .id(course?.id)
        .safeAreaInset(edge: .top, spacing: 0) {
            if let course {
                MealCourseSwitcher(courses: planned.courses, selectedID: course.id) { chosen in
                    courseID = chosen.id
                }
            }
        }
    }
}
