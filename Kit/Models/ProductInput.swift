/// The editable values of a product as `PATCH /products/{id}` accepts them.
///
/// A missing icon, store section, shelf life or note is sent as `null` so that it clears the stored value.
public struct ProductInput: Encodable, Equatable, Sendable {
    public var name: String
    /// Key of the line icon on the shopping list; `nil` shows the icon of the store section.
    public var icon: String?
    public var storeSectionID: Int?
    public var baseUnit: BaseUnit
    public var isPantryStaple: Bool
    /// Days an opened package stays usable; `nil` for products that keep.
    public var shelfLifeOpenedDays: Int?
    /// What the household noted about the product; `nil` for none.
    public var note: String?
    /// The product this one is bought as; `nil` to buy it as itself.
    public var buyAsID: Int?
    /// The generic product this one is a kind of; `nil` for none.
    public var genericID: Int?
    /// Days an unopened package keeps from the day it was bought; `nil` for products that keep.
    public var shelfLifeDays: Int?

    public init(name: String, icon: String?, storeSectionID: Int?, baseUnit: BaseUnit, isPantryStaple: Bool, shelfLifeOpenedDays: Int?, note: String? = nil, buyAsID: Int? = nil, genericID: Int? = nil, shelfLifeDays: Int? = nil) {
        self.name = name
        self.icon = icon
        self.storeSectionID = storeSectionID
        self.baseUnit = baseUnit
        self.isPantryStaple = isPantryStaple
        self.shelfLifeOpenedDays = shelfLifeOpenedDays
        self.note = note
        self.buyAsID = buyAsID
        self.genericID = genericID
        self.shelfLifeDays = shelfLifeDays
    }

    private enum CodingKeys: String, CodingKey {
        case name, icon, baseUnit, isPantryStaple, shelfLifeOpenedDays, shelfLifeDays, note
        case storeSectionID = "storeSectionId"
        case buyAsID = "buyAsId"
        case genericID = "genericId"
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(name, forKey: .name)
        try container.encode(icon, forKey: .icon)
        try container.encode(storeSectionID, forKey: .storeSectionID)
        try container.encode(baseUnit, forKey: .baseUnit)
        try container.encode(isPantryStaple, forKey: .isPantryStaple)
        try container.encode(shelfLifeOpenedDays, forKey: .shelfLifeOpenedDays)
        try container.encode(shelfLifeDays, forKey: .shelfLifeDays)
        try container.encode(note, forKey: .note)
        try container.encode(buyAsID, forKey: .buyAsID)
        try container.encode(genericID, forKey: .genericID)
    }
}
