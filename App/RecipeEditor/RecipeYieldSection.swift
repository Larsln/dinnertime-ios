import DinnertimeKit
import SwiftUI

/// The product a recipe makes and how much of it, for recipes whose result other dishes use as an ingredient,
/// such as tortillas. Meals that need the product can then make it at home.
struct RecipeYieldSection: View {
    @Binding var draft: RecipeDraft
    let units: [MeasureUnit]
    let session: AppSession

    var body: some View {
        Section {
            NavigationLink {
                ProductPickerView(session: session, allowsCreation: true) { product in
                    draft.yieldsProduct = product
                }
            } label: {
                LabeledContent("Yields the product", value: draft.yieldsProduct?.name ?? String(localized: "Choose"))
            }
            if draft.yieldsProduct != nil {
                QuantityField(quantity: $draft.yieldsQuantity, unreadable: $draft.unreadableYield, style: unit.quantityStyle)
                Picker("Unit", selection: $draft.yieldsUnitID) {
                    Text("pieces")
                        .tag(Int?.none)
                    ForEach(units) { unit in
                        Text(verbatim: unit.code ?? unit.name)
                            .tag(Int?.some(unit.id))
                    }
                }
                Button("Remove product", role: .destructive) {
                    draft.yieldsProduct = nil
                }
            }
        } header: {
            Text("As an ingredient of other dishes")
        } footer: {
            Text("For recipes such as tortillas or stock. Dishes that need the product can then make it at home in place of buying it. The quantity is what the recipe makes as written.")
        }
    }

    /// The chosen unit; `nil` while the yield counts pieces.
    private var unit: MeasureUnit? {
        units.first { $0.id == draft.yieldsUnitID }
    }
}
