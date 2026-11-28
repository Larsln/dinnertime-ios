/// An ingredient of a dish that can be made at home, with the recipes that yield it.
public struct HomemadeOption: Decodable, Hashable, Identifiable, Sendable {
    public let product: ProductReference
    /// The recipe the household makes the product with; `nil` while it buys it.
    public let chosenRecipeID: Int?
    public let recipes: [RecipeSummary]

    public var id: Int {
        product.id
    }

    private enum CodingKeys: String, CodingKey {
        case product, recipes
        case chosenRecipeID = "chosenRecipeId"
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        product = try container.decode(ProductReference.self, forKey: .product)
        chosenRecipeID = try container.decodeIfPresent(Int.self, forKey: .chosenRecipeID)
        recipes = try container.decodeIfPresent([RecipeSummary].self, forKey: .recipes) ?? []
    }
}

extension Collection where Element == HomemadeOption {
    /// The recipes the household makes the products with.
    public var chosenRecipeIDs: [Int] {
        compactMap(\.chosenRecipeID)
    }
}
