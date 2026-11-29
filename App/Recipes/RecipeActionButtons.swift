import SwiftUI

/// The favorite toggle, the way to plan the recipe for a day and the menu that edits or deletes it.
struct RecipeActionButtons: View {
    let model: RecipeDetailModel
    @Binding var showsEditor: Bool
    @Binding var confirmsDeletion: Bool
    let onPlan: () -> Void

    var body: some View {
        Button(
            model.summary.isFavorite ? "Remove from favorites" : "Add to favorites",
            systemImage: model.summary.isFavorite ? "heart.fill" : "heart"
        ) {
            Task {
                await model.toggleFavorite()
            }
        }
        Button("Plan a meal", systemImage: "calendar.badge.plus", action: onPlan)
        Menu("Actions", systemImage: "ellipsis.circle") {
            Button("Edit", systemImage: "pencil") {
                showsEditor = true
            }
            Button("Delete", systemImage: "trash", role: .destructive) {
                confirmsDeletion = true
            }
        }
        .disabled(model.recipe == nil)
    }
}
