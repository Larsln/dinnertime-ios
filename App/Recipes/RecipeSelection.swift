import DinnertimeKit

/// The recipe shown next to the list on wide screens, with the servings it was opened for.
struct RecipeSelection: Equatable {
    let recipe: RecipeSummary
    /// Servings of the plan entry the recipe was opened from; `nil` when it was chosen from the list.
    let servings: Double?
    /// The planned meal the recipe was opened from; `nil` when it was chosen from the list.
    let planned: PlannedRecipe?

    init(recipe: RecipeSummary) {
        self.recipe = recipe
        servings = nil
        planned = nil
    }

    init(_ planned: PlannedRecipe) {
        recipe = planned.recipe
        servings = planned.servings
        self.planned = planned
    }

    /// Tells one opening of a recipe from another, so that the recipe is loaded anew.
    var id: [Double?] {
        [Double(recipe.id), servings]
    }
}
