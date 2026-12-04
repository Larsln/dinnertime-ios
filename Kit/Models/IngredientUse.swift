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
}

/// One line of what a household really used, as `PATCH /meal-plan/{id}` takes it with `cooked`.
public struct UsedLine: Encodable, Hashable, Sendable {
    public let ingredientId: Int
    public let quantity: Double?
    public let all: Bool?
}

extension Collection where Element == Ingredient {
    /// What the server is told about the lines of a meal. A line used as the recipe says is left out, since that is
    /// what the server books anyway; a line never checked off counts as left out when `skipped` names it.
    public func usedLines(uses: [Int: IngredientUse], skipped: Set<Int> = []) -> [UsedLine] {
        compactMap { line in
            switch uses[line.id] ?? (skipped.contains(line.id) ? IngredientUse.none : .recipe) {
            case .recipe: nil
            case .none: UsedLine(ingredientId: line.id, quantity: 0, all: nil)
            case .all: UsedLine(ingredientId: line.id, quantity: nil, all: true)
            case let .amount(quantity): UsedLine(ingredientId: line.id, quantity: quantity, all: nil)
            }
        }
    }
}
