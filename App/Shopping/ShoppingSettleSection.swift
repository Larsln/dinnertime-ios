import DinnertimeKit
import SwiftUI

/// The ways to settle a shopping item, one row each: bought, for a generic product as the kind that was taken,
/// something else bought in its place, or not bought at all. A settled item tells how it ended and is opened again.
///
/// The picker hangs on the button that opens it: on the section it would be presented once per row and close at once.
struct ShoppingSettleSection: View {
    let session: AppSession
    let item: ShoppingListItem
    let actions: ShoppingItemActions

    @State private var picksSubstitute = false

    var body: some View {
        if item.isSettled {
            settled
        } else {
            open
        }
    }

    private var open: some View {
        Section {
            ForEach(item.choices) { kind in
                Button {
                    actions.check(kind)
                } label: {
                    Label {
                        Text(verbatim: kind.name)
                    } icon: {
                        Image(systemName: "checkmark")
                    }
                }
                .fontWeight(.semibold)
            }
            if item.choices.isEmpty {
                Button("Bought", systemImage: "checkmark") {
                    actions.check(nil)
                }
                .fontWeight(.semibold)
            } else {
                Button("Any kind", systemImage: "checkmark") {
                    actions.check(nil)
                }
            }
            Button(item.choices.isEmpty ? "Bought a substitute…" : "Something else…", systemImage: "arrow.triangle.swap") {
                picksSubstitute = true
            }
            .sheet(isPresented: $picksSubstitute) {
                substitutePicker
            }
            if !item.isManual {
                Button("Don't buy", systemImage: "nosign", action: actions.skip)
            }
        } header: {
            if !item.choices.isEmpty {
                Text("What did you buy?")
            }
        } footer: {
            if !item.isManual {
                Text("A substitute and not buying it keep this product out of the pantry.")
            }
        }
    }

    private var settled: some View {
        Section {
            if let substitute = item.substitute {
                LabeledContent("Bought instead", value: substitute.name)
            } else if let bought = item.bought {
                LabeledContent("Bought", value: bought.name)
            }
            Button(item.isSkipped ? "Buy after all" : "Open again", systemImage: "arrow.uturn.backward", action: actions.reopen)
        } footer: {
            if item.isSkipped {
                Text("Not bought: it does not go to the pantry and stays off the list.")
            }
        }
    }

    /// The products to choose what was bought instead from.
    private var substitutePicker: some View {
        NavigationStack {
            ProductPickerView(session: session, allowsCreation: false, onUseText: { actions.substitute(.text($0)) }) { product in
                actions.substitute(.product(product))
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        picksSubstitute = false
                    }
                }
            }
        }
    }
}
