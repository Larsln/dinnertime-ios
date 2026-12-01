import Foundation

/// An ingredient of a meal that no longer keeps when the meal is moved to a later day, as
/// `GET /meal-plan/{id}/spoilage` lists it.
public struct SpoiledProduct: Decodable, Identifiable, Hashable, Sendable {
    public let productID: Int
    public let name: String
    /// The last day the product keeps.
    public let expiresOn: DayDate

    public var id: Int {
        productID
    }

    private enum CodingKeys: String, CodingKey {
        case name, expiresOn
        case productID = "productId"
    }
}
