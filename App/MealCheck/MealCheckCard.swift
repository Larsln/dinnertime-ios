import DinnertimeKit
import SwiftUI

/// The question how a meal of today was, with the two ways to answer it.
struct MealCheckCard: View {
    let entry: MealPlanEntry
    let onRate: () -> Void
    let onNotCooked: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("How was \(entry.recipe.title)?", systemImage: "fork.knife")
                .font(.headline)
            HStack {
                Button("Rate", action: onRate)
                    .buttonStyle(.borderedProminent)
                Button("Not cooked today", action: onNotCooked)
                    .buttonStyle(.bordered)
            }
            .font(.subheadline.weight(.semibold))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .surface(.accentSoft)
    }
}
