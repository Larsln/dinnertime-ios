import DinnertimeKit

/// The values of a product while they are edited.
struct ProductDraft {
    /// How much of the base unit one `unit` of the product is, or that the unit cannot be converted.
    struct Conversion: Identifiable {
        let unit: MeasureUnit
        var amount: Double?
        /// Whether the unit can be converted for the product; without it no amount is saved.
        var isConvertible = true
        /// Whether a rule settles the unit as not convertible, so there is nothing to choose or save.
        var isLocked = false

        /// The amount to save: `nil` for a unit that cannot be converted.
        var savedAmount: Double? {
            isConvertible ? amount : nil
        }

        /// Whether the row states something to save.
        var isComplete: Bool {
            !isLocked && (!isConvertible || (amount ?? 0) > 0)
        }

        var id: Int {
            unit.id
        }
    }

    var name: String
    /// Key of the icon on the shopping list; `nil` shows the icon of the store section.
    var icon: String?
    var storeSectionID: Int?
    var baseUnit: BaseUnit
    var isPantryStaple: Bool
    /// Days an opened package stays usable; `nil` for products that keep.
    var shelfLife: Int?
    /// Days an unopened package keeps from the day it was bought; `nil` for products that keep.
    var unopenedShelfLife: Int?
    /// What the household noted about the product; empty for none.
    var note: String
    /// The product this one is bought as; `nil` to buy it as itself.
    var buyAs: ProductReference?
    /// The generic product this one is a kind of; `nil` for none.
    var generic: ProductReference?
    var conversions: [Conversion]

    init(_ product: Product) {
        name = product.name
        icon = product.icon
        storeSectionID = product.storeSection?.id
        baseUnit = product.baseUnit
        isPantryStaple = product.isPantryStaple ?? false
        shelfLife = product.shelfLifeOpenedDays
        unopenedShelfLife = product.shelfLifeDays
        note = product.note ?? ""
        buyAs = product.buyAs
        generic = product.generic
        conversions = (product.conversions ?? []).map { Conversion(unit: $0.unit, amount: $0.amountInBase, isConvertible: $0.amountInBase != nil, isLocked: $0.isLocked) }
    }

    /// Whether the draft can be saved.
    var isComplete: Bool {
        name.nilIfBlank != nil
    }

    /// The values of the product itself as the API accepts them.
    var input: ProductInput {
        ProductInput(
            name: name.nilIfBlank ?? "",
            icon: icon,
            storeSectionID: storeSectionID,
            baseUnit: baseUnit,
            isPantryStaple: isPantryStaple,
            shelfLifeOpenedDays: shelfLife,
            note: Product.storedNote(note),
            buyAsID: buyAs?.id,
            genericID: generic?.id,
            shelfLifeDays: unopenedShelfLife
        )
    }
}
