import Foundation

/// Opened stock that spoils with nothing planned for it, and the dishes that would use it up, as
/// `GET /pantry/rests` answers.
public struct PantryRests: Decodable, Hashable, Sendable {
    /// A dish that uses rests.
    public struct Suggestion: Decodable, Hashable, Identifiable, Sendable {
        /// A rest the dish uses.
        public struct Use: Decodable, Hashable, Sendable {
            public let productID: Int
            public let name: String

            private enum CodingKeys: String, CodingKey {
                case name
                case productID = "productId"
            }
        }

        public let recipe: RecipeSummary
        public let uses: [Use]
        /// Number of products still to buy for the household's usual servings.
        public let missingCount: Int

        public var id: Int {
            recipe.id
        }
    }

    public let rests: [PantryItem]
    public let recipes: [Suggestion]

    public init(rests: [PantryItem] = [], recipes: [Suggestion] = []) {
        self.rests = rests
        self.recipes = recipes
    }
}
