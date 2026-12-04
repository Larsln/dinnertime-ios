import DinnertimeKit
import SwiftUI

/// An ingredient line of a meal that is being cooked. Its mark says it was used as the recipe says; the menu
/// behind it says otherwise.
struct CookingIngredientRow: View {
    let ingredient: Ingredient
    let scale: Double
    let cooking: CookingSession

    @State private var asksAmount = false
    @State private var amountText = ""

    var body: some View {
        HStack(spacing: 12) {
            Button {
                cooking.toggle(ingredient)
            } label: {
                Image(systemName: use == nil ? "circle" : "checkmark.circle.fill")
                    .font(.title3)
                    .foregroundStyle(use == nil ? Color.inkMuted : Color.accent)
            }
            .accessibilityLabel(Text("\(name) used"))
            .accessibilityAddTraits(use == nil ? [] : .isSelected)
            VStack(alignment: .leading, spacing: 2) {
                IngredientRow(ingredient: ingredient, scale: scale)
                    .opacity(use == IngredientUse.none ? 0.5 : 1)
                if let stated {
                    Text(verbatim: stated)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.accentDeep)
                }
            }
            if ingredient.product != nil {
                choices
            }
        }
        .buttonStyle(.borderless)
        .alert("Another amount", isPresented: $asksAmount) {
            TextField(text: $amountText, prompt: Text(verbatim: unitName ?? "")) {
                Text("Another amount")
            }
                .numericKeyboard()
            Button("Apply", action: applyAmount)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(verbatim: [name, unitName].compactMap(\.self).joined(separator: " · "))
        }
    }

    private var use: IngredientUse? {
        cooking.uses[ingredient.id]
    }

    private var name: String {
        ingredient.product?.name ?? ingredient.rawText ?? ""
    }

    private var unitName: String? {
        ingredient.unit.map { $0.code ?? $0.name }
    }

    private var choices: some View {
        Menu {
            if ingredient.product?.isStaple == true {
                stapleChoices
            } else {
                amountChoices
            }
        } label: {
            Image(systemName: "slider.horizontal.3")
                .frame(width: 32, height: 32)
        }
        .accessibilityLabel(Text("State the amount of \(name)"))
    }

    /// A staple is not counted by amount; of it one says that it runs short.
    @ViewBuilder private var stapleChoices: some View {
        Button("Running low", systemImage: "shippingbox") {
            report(.low)
        }
        Button("Out", systemImage: "xmark.bin") {
            report(.out)
        }
    }

    @ViewBuilder private var amountChoices: some View {
        Group {
            Button("As the recipe says", systemImage: "checkmark") {
                cooking.uses[ingredient.id] = .recipe
            }
            Button("All there is", systemImage: "shippingbox") {
                cooking.uses[ingredient.id] = .all
            }
            Button("Not used", systemImage: "nosign") {
                cooking.uses[ingredient.id] = IngredientUse.none
            }
            if ingredient.quantity != nil {
                Button("Another amount…", systemImage: "number") {
                    amountText = ""
                    asksAmount = true
                }
            }
        }
    }

    private func report(_ level: StockLevel) {
        Task {
            await cooking.report(level, of: ingredient)
        }
    }

    /// What was said about the line other than that it was used as written.
    private var stated: String? {
        switch use {
        case .all: String(localized: "All there is")
        case .some(.none): String(localized: "Not used")
        case let .amount(quantity): [quantity.formatted(.number.precision(.fractionLength(0...2))), unitName].compactMap(\.self).joined(separator: " ")
        case .recipe, nil: nil
        }
    }

    private func applyAmount() {
        if let quantity = Double(amountText.replacingOccurrences(of: ",", with: ".")), quantity >= 0 {
            cooking.uses[ingredient.id] = .amount(quantity)
        }
    }
}
