import SwiftUI

/// The favorite toggle, the way to plan the recipe and the menu that edits or deletes it, in the navigation bar.
struct RecipeDetailToolbar: ToolbarContent {
    let model: RecipeDetailModel
    @Binding var showsEditor: Bool
    @Binding var confirmsDeletion: Bool
    let onPlan: () -> Void

    var body: some ToolbarContent {
        ToolbarItemGroup(placement: .topBarTrailing) {
            RecipeActionButtons(model: model, showsEditor: $showsEditor, confirmsDeletion: $confirmsDeletion, onPlan: onPlan)
        }
    }
}
