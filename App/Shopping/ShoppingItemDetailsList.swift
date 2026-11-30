import DinnertimeKit
import SwiftUI

/// Everything about a position of the shopping list, the ways to settle it first: bought, with the kind that
/// was taken of a generic product, replaced or not bought. Below stands what is behind it: need, leftovers,
/// spoilage, the recipes that use it, the same for every product bought as it, and the shops and the note of
/// its product.
///
/// A manual item says how much to buy of it in a field. That and the note are stored when they are submitted
/// and when the list goes away.
struct ShoppingItemDetailsList: View {
    let session: AppSession
    let item: ShoppingListItem
    let actions: ShoppingItemActions

    @State private var note: String
    @State private var savedNote: String?
    @State private var quantity: String
    @State private var savedQuantity: String?
    @State private var offers: ProductOffersModel?

    private let formatter = AmountFormatter()

    init(session: AppSession, item: ShoppingListItem, actions: ShoppingItemActions) {
        self.session = session
        self.item = item
        self.actions = actions
        _note = State(initialValue: item.product?.note ?? "")
        _savedNote = State(initialValue: item.product?.note)
        _quantity = State(initialValue: item.quantity ?? "")
        _savedQuantity = State(initialValue: item.quantity)
        _offers = State(initialValue: item.product.map { ProductOffersModel(session: session, product: $0) })
    }

    var body: some View {
        PaperList {
            ShoppingSettleSection(session: session, item: item, actions: actions)
            if item.isManual {
                Section("Amount") {
                    TextField("e.g. 3 or 500 g", text: $quantity)
                        .submitLabel(.done)
                        .onSubmit(saveQuantity)
                }
            }
            if let purchase = item.purchaseText(formatter: formatter) {
                Section {
                    LabeledContent("To buy", value: purchase)
                    if let product = item.product {
                        amounts(of: item, unit: product.baseUnit)
                    }
                } footer: {
                    if item.isApproximate {
                        Text("The amount rests on an unconfirmed conversion.")
                    }
                }
            }
            ForEach(item.variants) { variant in
                Section(variant.name) {
                    if let purchase = variant.purchaseText(unit: variant.baseUnit, isApproximate: item.isApproximate, formatter: formatter) {
                        LabeledContent("To buy", value: purchase)
                    }
                    amounts(of: variant, unit: variant.baseUnit)
                    uses(of: variant, unit: variant.baseUnit)
                }
            }
            if let product = item.product, let offers {
                ProductOffersSection(model: offers, unit: product.baseUnit)
            }
            if item.product != nil {
                Section("Note") {
                    ProductNoteField(text: $note)
                        .onSubmit(saveNote)
                }
            }
            if let product = item.product, !item.uses.isEmpty {
                Section("Used for") {
                    uses(of: item, unit: product.baseUnit)
                }
            }
            if let delete = actions.delete {
                Section {
                    Button("Delete", systemImage: "trash", role: .destructive, action: delete)
                }
            }
        }
        .onDisappear {
            saveNote()
            saveQuantity()
        }
    }

    /// Stores how much to buy if it differs from what was stored last.
    private func saveQuantity() {
        let edited = ShoppingQuantity.stored(quantity)
        guard item.isManual, edited != savedQuantity else {
            return
        }
        savedQuantity = edited
        actions.saveQuantity(edited)
    }

    /// Stores the note if it differs from what was stored last.
    private func saveNote() {
        let edited = Product.storedNote(note)
        guard item.product != nil, edited != savedNote else {
            return
        }
        savedNote = edited
        actions.saveNote(edited)
    }

    @ViewBuilder
    private func amounts(of amounts: some ShoppingAmounts, unit: BaseUnit) -> some View {
        if let needed = amounts.neededAmount {
            LabeledContent("Needed", value: formatter.wholeString(needed, unit: unit))
        }
        if let leftover = amounts.leftoverAmount, leftover > 0 {
            LabeledContent("Leftover", value: formatter.wholeString(leftover, unit: unit))
        }
        if let wasted = amounts.wastedAmount, wasted > 0 {
            LabeledContent("Expires unused", value: formatter.wholeString(wasted, unit: unit))
                .foregroundStyle(.accentDeep)
        }
    }

    /// The recipes that use the product, each with its day and amount.
    private func uses(of amounts: some ShoppingAmounts, unit: BaseUnit) -> some View {
        ForEach(amounts.uses, id: \.self) { use in
            LabeledContent {
                Text(verbatim: formatter.wholeString(use.amount, unit: unit))
            } label: {
                Text(verbatim: use.title)
                Text(verbatim: use.date.longText)
            }
        }
    }
}
