import DinnertimeKit
import SwiftUI

/// What the meals of the list need that it counts on being at home. Whoever shops looks it over; a product
/// that is not there after all is put on the list after one confirmation.
struct ShoppingStockNote: View {
    let needs: [StockedNeed]
    let onMissing: (StockedNeed) -> Void

    @State private var asked: StockedNeed?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("In stock", systemImage: "refrigerator")
                .font(.footnote.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            Text("The list counts on these. Tap what is not there after all.")
                .font(.footnote)
            FlowLayout(spacing: 8) {
                ForEach(needs) { need in
                    Button {
                        asked = need
                    } label: {
                        Text(verbatim: need.text())
                    }
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.capsule)
                    .controlSize(.small)
                    .tint(.ink)
                }
            }
        }
        .foregroundStyle(.inkMuted)
        .frame(maxWidth: .infinity, alignment: .leading)
        .confirmationDialog(
            Text("\(asked?.name ?? "") missing?"),
            isPresented: Binding(get: { asked != nil }, set: { if !$0 { asked = nil } }),
            titleVisibility: .visible,
            presenting: asked
        ) { need in
            Button("Missing, buy it") {
                onMissing(need)
            }
        } message: { _ in
            Text("Its stock is emptied and the product is put on the shopping list.")
        }
    }
}
