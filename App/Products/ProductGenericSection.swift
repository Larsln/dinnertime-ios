import DinnertimeKit
import SwiftUI

/// Chooses the generic product another one is a kind of, such as onion for red onion: a recipe that asks for
/// the generic is content with any kind. Only products measured the same way that are no kind themselves are
/// offered, since this works one level deep.
struct ProductGenericSection: View {
    let session: AppSession
    let product: Product
    @Binding var generic: ProductReference?

    var body: some View {
        Section {
            NavigationLink {
                ProductPickerView(session: session, allowsCreation: false, isSelectable: isOffered) { chosen in
                    generic = ProductReference(id: chosen.id, name: chosen.name)
                }
            } label: {
                LabeledContent("Kind of", value: generic?.name ?? String(localized: "Not a kind"))
            }
            if generic != nil {
                Button("No longer a kind", systemImage: "xmark.circle") {
                    generic = nil
                }
            }
        } footer: {
            Text("Such as red onion as a kind of onion. A recipe that only asks for onion is content with any kind. When the plan needs both, the kind is bought for both.")
        }
    }

    private func isOffered(_ candidate: Product) -> Bool {
        candidate.id != product.id && candidate.generic == nil && candidate.baseUnit == product.baseUnit
    }
}
