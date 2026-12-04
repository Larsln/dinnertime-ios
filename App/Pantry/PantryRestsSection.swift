import DinnertimeKit
import SwiftUI

/// What is left in opened packages with nothing planned for it, and the dishes that would use it up before it
/// spoils. Shows nothing while there are no such rests.
struct PantryRestsSection: View {
    let rests: PantryRests
    let onOpen: (RecipeSummary) -> Void

    var body: some View {
        if !rests.rests.isEmpty {
            Section {
                FlowLayout(spacing: 6) {
                    ForEach(rests.rests) { rest in
                        Text(verbatim: label(of: rest))
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(.accentSoft, in: .capsule)
                    }
                }
                ForEach(rests.recipes) { suggestion in
                    Button {
                        onOpen(suggestion.recipe)
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: suggestion.recipe.title)
                            Text(verbatim: note(of: suggestion))
                                .font(.caption)
                                .foregroundStyle(.inkMuted)
                        }
                    }
                    .tint(.ink)
                }
                if rests.recipes.isEmpty {
                    Text("No recipe uses these leftovers.")
                        .font(.footnote)
                        .foregroundStyle(.inkMuted)
                }
            } header: {
                Text("Use up leftovers")
            } footer: {
                Text("Opened packages with nothing planned for them, and dishes that use them up.")
            }
        }
    }

    private func label(of rest: PantryItem) -> String {
        let amount = AmountFormatter().wholeString(rest.amount, unit: rest.product.baseUnit)
        let expiry = rest.expiresOn.map { String(localized: "until \($0.shortText)") }
        return (["\(rest.product.name) \(amount)"] + [expiry].compactMap(\.self)).joined(separator: " · ")
    }

    private func note(of suggestion: PantryRests.Suggestion) -> String {
        let uses = String(localized: "Uses \(suggestion.uses.map(\.name).joined(separator: ", "))")
        let missing = suggestion.missingCount == 0
            ? String(localized: "everything else is there")
            : String(localized: "\(suggestion.missingCount) more to buy")
        return "\(uses) · \(missing)"
    }
}
