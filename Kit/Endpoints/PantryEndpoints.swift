import Foundation

/// The pantry.
public enum PantryEndpoints {
    private struct CreateBody: Encodable {
        let productId: Int
        let amount: Double
        let inPieces: Bool
        let openedOn: DayDate?
        let expiresOn: DayDate?
    }

    private struct ExpiryBody: Encodable {
        let expiresOn: DayDate
    }

    private struct AmountBody: Encodable {
        let amount: Double
    }

    /// `GET /pantry`: all items, soonest expiry first.
    public static var list: Endpoint<[PantryItem]> {
        .resource(.get, "pantry")
    }

    /// `GET /pantry/staples`: the staples with how much there is of each, those to buy first.
    public static var staples: Endpoint<[Product]> {
        .resource(.get, "pantry/staples")
    }

    /// `PATCH /pantry/{id}`: changes the day an item expires on.
    public static func setExpiry(_ day: DayDate, id: Int) -> Endpoint<PantryItem> {
        .resource(.patch, "pantry/\(id)", body: ExpiryBody(expiresOn: day))
    }

    /// `GET /pantry/rests`: opened stock that spoils with nothing planned for it, and dishes that use it up.
    public static var rests: Endpoint<PantryRests> {
        .resource(.get, "pantry/rests")
    }

    /// `POST /pantry`: adds an amount of a product.
    ///
    /// Without `expiresOn` the server derives the expiry from the shelf life of the product.
    /// With `inPieces` the amount counts pieces of a product sold by weight or volume.
    public static func create(productID: Int, amount: Double, inPieces: Bool = false, openedOn: DayDate?, expiresOn: DayDate?) -> Endpoint<PantryItem> {
        let body = CreateBody(productId: productID, amount: amount, inPieces: inPieces, openedOn: openedOn, expiresOn: expiresOn)
        return .resource(.post, "pantry", body: body)
    }

    /// `PATCH /pantry/{id}`: changes the amount of an item.
    public static func setAmount(_ amount: Double, id: Int) -> Endpoint<PantryItem> {
        .resource(.patch, "pantry/\(id)", body: AmountBody(amount: amount))
    }

    /// `DELETE /pantry/{id}`: removes an item.
    public static func delete(id: Int) -> Endpoint<Void> {
        .empty(.delete, "pantry/\(id)")
    }
}
