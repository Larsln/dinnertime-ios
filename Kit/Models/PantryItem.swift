/// An opened or leftover amount of a product at home.
public struct PantryItem: Decodable, Hashable, Identifiable, Sendable {
    public let id: Int
    /// Amount in the base unit of the product, or in pieces when `inPieces` says so.
    public let amount: Double
    /// Whether the amount counts pieces of a product sold by weight or volume.
    public let inPieces: Bool
    public let openedOn: DayDate?
    public let expiresOn: DayDate?
    public let product: Product

    /// The unit the amount is counted in.
    public var unit: BaseUnit {
        inPieces ? .piece : product.baseUnit
    }

    private enum CodingKeys: String, CodingKey {
        case id, amount, inPieces, openedOn, expiresOn, product
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(Int.self, forKey: .id)
        amount = try container.decode(Double.self, forKey: .amount)
        inPieces = try container.decodeIfPresent(Bool.self, forKey: .inPieces) ?? false
        openedOn = try container.decodeIfPresent(DayDate.self, forKey: .openedOn)
        expiresOn = try container.decodeIfPresent(DayDate.self, forKey: .expiresOn)
        product = try container.decode(Product.self, forKey: .product)
    }
}
