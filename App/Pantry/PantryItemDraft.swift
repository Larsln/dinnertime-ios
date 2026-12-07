import Foundation
import DinnertimeKit

/// The input for a new pantry item.
struct PantryItemDraft {
    let product: Product
    var amount: Double?
    /// Whether the amount counts pieces of a product sold by weight or volume.
    var inPieces = false
    /// Day the package was opened; `nil` for unopened stock.
    var openedOn: Date? = .now
    /// Fixed expiry; without it the server derives one from the shelf life of the product.
    var expiresOn: Date?

    /// Whether the product can be counted in pieces next to its base unit.
    var canCountPieces: Bool {
        product.baseUnit != .piece
    }

    /// The unit the amount is entered in.
    var unit: BaseUnit {
        inPieces && canCountPieces ? .piece : product.baseUnit
    }

    /// Whether the draft can be sent.
    var isComplete: Bool {
        (amount ?? 0) > 0
    }
}
