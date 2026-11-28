import Foundation
import DinnertimeKit

/// The content of a recipe while it is created or edited.
struct RecipeDraft {
    var title = ""
    var description = ""
    /// Key of the course.
    var course: String?
    /// Key of what the recipe is based on as a side dish; `nil` for a dish that is no side.
    var sideKind: String?
    /// Keys of the kinds of side the dish is served with.
    var sideOptions: Set<String> = []
    /// The product the recipe makes for other dishes, with how much of it the recipe yields as written.
    var yieldsProduct: Product?
    var yieldsQuantity: Double?
    /// What was typed as yield and cannot be read; `nil` while the quantity is fine.
    var unreadableYield: String?
    /// Unit of the yield; `nil` counts pieces.
    var yieldsUnitID: Int?
    var servings: Int?
    var yieldText = ""
    var prepMinutes: Int?
    var cookMinutes: Int?
    var sourceURL = ""
    /// The tools the recipe needs, from the catalog of the household.
    var tools: [Tool] = []
    /// Meal tags and tags of the recipe.
    var tagIDs: Set<Int> = []
    /// The ingredient lines by component; there is always at least one group.
    var ingredientGroups = [RecipeGroup(rows: [IngredientDraft()])]
    /// The steps by component; there is always at least one group.
    var stepGroups = [RecipeGroup(rows: [StepDraft()])]

    init() {}

    init(_ recipe: Recipe) {
        title = recipe.summary.title
        description = recipe.summary.description ?? ""
        course = recipe.summary.course
        sideKind = recipe.summary.sideKind
        sideOptions = Set(recipe.summary.sideOptions)
        yieldsProduct = recipe.yieldsProduct
        yieldsQuantity = recipe.yieldsQuantity
        yieldsUnitID = recipe.yieldsUnitID
        servings = recipe.summary.servings
        yieldText = recipe.summary.yieldText ?? ""
        prepMinutes = recipe.summary.prepMinutes
        cookMinutes = recipe.summary.cookMinutes
        sourceURL = recipe.sourceURL?.absoluteString ?? ""
        tools = recipe.tools
        tagIDs = Set(recipe.summary.tags.map(\.id))
        if !recipe.ingredients.isEmpty {
            ingredientGroups = RecipeGroup.grouping(recipe.ingredients, by: \.section, row: IngredientDraft.init)
        }
        if !recipe.steps.isEmpty {
            stepGroups = RecipeGroup.grouping(recipe.steps, by: \.section, row: StepDraft.init)
        }
    }

    /// Whether the draft can be saved.
    var isComplete: Bool {
        title.nilIfBlank != nil
    }

    /// Whether a line that would be saved, or the yield, carries a quantity that cannot be read.
    var hasUnreadableQuantity: Bool {
        (yieldsProduct != nil && unreadableYield != nil) || ingredientGroups.contains { group in
            group.rows.contains { $0.isFilled && $0.unreadableQuantity != nil }
        }
    }

    /// Adds a tool unless the recipe already lists it.
    mutating func addTool(_ tool: Tool) {
        if !tools.contains(where: { $0.id == tool.id }) {
            tools.append(tool)
        }
    }

    /// The draft as the API accepts it, without empty lines and steps; every row carries the title of its group as section.
    /// A side is not served with sides itself, and a yield belongs to its product.
    var input: RecipeInput {
        RecipeInput(
            title: title.nilIfBlank ?? "",
            description: description.nilIfBlank,
            course: course,
            sideKind: sideKind,
            sideOptions: sideKind == nil ? sideOptions.sorted() : [],
            yieldsProductID: yieldsProduct?.id,
            yieldsQuantity: yieldsProduct == nil ? nil : yieldsQuantity,
            yieldsUnitID: yieldsProduct == nil ? nil : yieldsUnitID,
            servings: servings,
            yieldText: yieldText.nilIfBlank,
            prepMinutes: prepMinutes,
            cookMinutes: cookMinutes,
            sourceURL: sourceURL.nilIfBlank,
            tagIDs: tagIDs.sorted(),
            toolIDs: tools.map(\.id),
            ingredients: ingredientGroups.flattened { $0.input(section: $1) },
            steps: stepGroups.flattened { $0.input(section: $1) }
        )
    }
}
