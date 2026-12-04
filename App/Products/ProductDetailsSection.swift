import DinnertimeKit
import SwiftUI

/// Name, icon, store section, what it is bought by, shelf life and pantry staple mark of a product.
struct ProductDetailsSection: View {
    @Binding var draft: ProductDraft
    let storeSections: [StoreSection]
    /// Whether the values are still suggestions nobody confirmed.
    var isSuggested = false

    @State private var picksIcon = false

    var body: some View {
        Section {
            LabeledContent("Name") {
                TextField("Name", text: $draft.name)
                    .multilineTextAlignment(.trailing)
            }
            Button {
                picksIcon = true
            } label: {
                LabeledContent("Icon on the shopping list") {
                    ProductIcon(key: draft.icon, sectionKey: sectionKey)
                        .frame(width: 28, height: 28)
                        .foregroundStyle(.tint)
                }
            }
            .foregroundStyle(.ink)
            .sheet(isPresented: $picksIcon) {
                IconPickerView(selection: $draft.icon, sectionKey: sectionKey)
            }
            Picker("Store section", selection: $draft.storeSectionID) {
                Text("No section")
                    .tag(Int?.none)
                ForEach(storeSections) { section in
                    Text(verbatim: section.name)
                        .tag(Int?.some(section.id))
                }
            }
            Picker("Bought by", selection: $draft.baseUnit) {
                ForEach(BaseUnit.allCases, id: \.self) { unit in
                    Text(verbatim: unit.purchaseKind)
                }
            }
            NumberField(title: "Shelf life unopened from purchase (days)", value: $draft.unopenedShelfLife)
            NumberField(title: "Shelf life once opened (days)", value: $draft.shelfLife)
            Toggle("Staple: not weighed, counts as there until it runs low", isOn: $draft.isPantryStaple)
                .tint(.herb)
        } footer: {
            if isSuggested, draft.isPantryStaple {
                Text("Suggested by the AI: it only stays off the shopping list once you confirm the product.")
            }
        }
    }

    /// Key of the chosen store section, whose icon stands in for a product without one.
    private var sectionKey: String? {
        storeSections.first { $0.id == draft.storeSectionID }?.key
    }
}
