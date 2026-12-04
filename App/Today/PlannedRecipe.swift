import DinnertimeKit

/// A recipe to open with the portions it is planned for, together with what else is cooked for its meal.
struct PlannedRecipe: Hashable {
    let recipe: RecipeSummary
    let servings: Double
    /// Everything cooked for the meal, the dish first; empty when the recipe is all there is.
    let courses: [MealCourse]
    /// The one of the courses the recipe is; `nil` without courses.
    let courseID: Int?
    /// The plan entry of the dish the recipe is cooked for, which is what is marked as cooked.
    let meal: MealPlanEntry

    /// - Parameter entries: The plan the entry belongs to, where its meal, sides and homemade parts are looked up.
    init(_ entry: MealPlanEntry, among entries: [MealPlanEntry] = []) {
        let table = entries.table(of: entry)
        recipe = entry.recipe
        servings = entry.portions
        courses = table.count > 1 ? table.map(MealCourse.init) : []
        courseID = courses.isEmpty ? nil : entry.id
        meal = table.first ?? entry
    }
}

/// One of the recipes cooked for a planned meal.
struct MealCourse: Hashable, Identifiable {
    /// What a recipe is to its meal.
    enum Role: Hashable {
        case dish, side, homemade
    }

    /// The id of its plan entry.
    let id: Int
    let recipe: RecipeSummary
    /// The portions the recipe is planned for.
    let servings: Double
    let role: Role

    init(_ entry: MealPlanEntry) {
        id = entry.id
        recipe = entry.recipe
        servings = entry.portions
        role = entry.parentID == nil ? .dish : entry.isPart ? .homemade : .side
    }
}
