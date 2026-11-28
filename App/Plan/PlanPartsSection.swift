import DinnertimeKit
import SwiftUI

/// The ingredients of a meal that is planned or changed which are made at home with a recipe of their own
/// instead of bought, for dishes that have such ingredients.
struct PlanPartsSection: View {
    let session: AppSession
    @Binding var draft: PlanEntryDraft

    var body: some View {
        Group {
            if let options = draft.homemadeOptions, !options.isEmpty {
                Section {
                    ForEach(options) { option in
                        ForEach(option.recipes) { recipe in
                            Toggle(isOn: isMade(with: recipe, among: option)) {
                                Text(verbatim: "\(option.product.name): \(recipe.title)")
                            }
                            .tint(.herb)
                        }
                    }
                } header: {
                    Text("Make at home, do not buy")
                } footer: {
                    Text("The ingredients of the recipe go on the shopping list in place of the product. The choice also applies to the next meals.")
                }
            }
        }
        .task(id: draft.recipe?.id) {
            guard let dish = draft.recipe, draft.homemadeOptions == nil else {
                return
            }
            if let options = try? await session.send(RecipeEndpoints.homemade(of: dish.id)), draft.recipe?.id == dish.id {
                draft.offer(options)
            }
        }
    }

    /// Whether a product is made with a recipe; switching it on takes the other recipes of the product out.
    private func isMade(with recipe: RecipeSummary, among option: HomemadeOption) -> Binding<Bool> {
        Binding {
            draft.homemadeRecipeIDs.contains(recipe.id)
        } set: { made in
            draft.homemadeRecipeIDs.subtract(option.recipes.map(\.id))
            if made {
                draft.homemadeRecipeIDs.insert(recipe.id)
            }
        }
    }
}
