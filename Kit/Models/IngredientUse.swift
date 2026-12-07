import Foundation

/// What was done with an ingredient line while cooking.
public enum IngredientUse: Hashable, Sendable {
    /// Used as the recipe says.
    case recipe
    /// Left out.
    case none
    /// Used up with all there is at home.
    case all
    /// Another quantity, in the unit of the line.
    case amount(Double)
    /// What is left of the stock in the measure the line does not count in, where it was served from that.
    case left(Double, inPieces: Bool)
}

/// One line of what a household really used, as `PATCH /meal-plan/{id}` takes it with `cooked`.
public struct UsedLine: Encodable, Hashable, Sendable {
    public let ingredientId: Int
    public let quantity: Double?
    public let all: Bool?
    /// What stays of the stock in another measure than the line; the line itself takes nothing then.
    public let left: Double?
    public let leftInPieces: Bool?

    public init(ingredientId: Int, quantity: Double? = nil, all: Bool? = nil, left: Double? = nil, leftInPieces: Bool? = nil) {
        self.ingredientId = ingredientId
        self.quantity = quantity
        self.all = all
        self.left = left
        self.leftInPieces = leftInPieces
    }
}

extension Ingredient {
    /// Whether the stock in the measure the line does not count in is counted in pieces: `false` for a line in
    /// pieces of a product sold by weight or volume, `true` for a line in a weight or volume of it. `nil` where
    /// there is no other measure, as for products sold by the piece and lines in spoons or bunches.
    public var otherStockInPieces: Bool? {
        guard let product, product.baseUnit != .piece else {
            return nil
        }
        guard let unit, unit.key != "piece" else {
            return false
        }
        return unit.kind == (product.baseUnit == .gram ? "mass" : "volume") ? true : nil
    }
}

extension Collection where Element == Ingredient {
    /// What the server is told about the lines of a meal. A line used as the recipe says is left out, since that is
    /// what the server books anyway; a line never checked off counts as left out when `skipped` names it.
    public func usedLines(uses: [Int: IngredientUse], skipped: Set<Int> = []) -> [UsedLine] {
        compactMap { line in
            switch uses[line.id] ?? (skipped.contains(line.id) ? IngredientUse.none : .recipe) {
            case .recipe: nil
            case .none: UsedLine(ingredientId: line.id, quantity: 0)
            case .all: UsedLine(ingredientId: line.id, all: true)
            case let .amount(quantity): UsedLine(ingredientId: line.id, quantity: quantity)
            case let .left(amount, inPieces): UsedLine(ingredientId: line.id, left: amount, leftInPieces: inPieces)
            }
        }
    }
}
