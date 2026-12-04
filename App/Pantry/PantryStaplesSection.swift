import DinnertimeKit
import SwiftUI

/// The staples, which are counted roughly: each is there, runs low or is out. What is not there is put on the
/// shopping list by the server.
struct PantryStaplesSection: View {
    let staples: [Product]
    let onChange: (Product, StockLevel) -> Void

    var body: some View {
        if !staples.isEmpty {
            Section {
                ForEach(staples) { product in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(verbatim: product.name)
                        Picker(selection: level(of: product)) {
                            ForEach(StockLevel.allCases, id: \.self) { level in
                                Text(level.label).tag(level)
                            }
                        } label: {
                            Text("Stock of \(product.name)")
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                    }
                }
            } header: {
                Text("Staples")
            } footer: {
                Text("Not weighed: they count as there until you say otherwise. What runs low or is out is put on the shopping list.")
            }
        }
    }

    private func level(of product: Product) -> Binding<StockLevel> {
        Binding(get: { product.stockLevel }, set: { onChange(product, $0) })
    }
}

extension StockLevel {
    /// The level in the words of the interface.
    var label: LocalizedStringKey {
        switch self {
        case .there: "There"
        case .low: "Low"
        case .out: "Out"
        }
    }
}
