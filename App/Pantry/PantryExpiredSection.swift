import DinnertimeKit
import SwiftUI

/// Asks about stock whose day has passed instead of dropping it: either it is gone, or it is still good and is
/// asked about again in a few days.
struct PantryExpiredSection: View {
    let items: [PantryItem]
    let onSettle: (PantryItem, _ isGone: Bool) -> Void

    var body: some View {
        if !items.isEmpty {
            Section {
                ForEach(items) { item in
                    VStack(alignment: .leading, spacing: 8) {
                        PantryRow(item: item)
                        HStack {
                            Button("Still good") {
                                onSettle(item, false)
                            }
                            .buttonStyle(.bordered)
                            Button("Gone", role: .destructive) {
                                onSettle(item, true)
                            }
                            .buttonStyle(.bordered)
                        }
                        .controlSize(.small)
                        .buttonBorderShape(.capsule)
                    }
                }
            } header: {
                Text("Expired (\(items.count))")
            } footer: {
                Text("Gone, or still good? \"Still good\" asks again in two days.")
            }
        }
    }
}
