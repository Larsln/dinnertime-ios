import Foundation

/// Stock of a product that is counted in another measure than the meals need of it, such as 700 g at home
/// where a recipe asks for four pieces. Nobody can tell from the numbers whether it is enough, so the
/// household is asked.
public struct StockQuestion: Decodable, Hashable, Sendable {
    /// What a household says about such stock.
    public enum Answer: String, Codable, Sendable {
        /// The stock covers the need: nothing is bought for it and the stock is set aside.
        case covered
        /// The need is bought, and the stock stays for other meals.
        case buy
    }

    /// What is at home in the other measure.
    public let stockAmount: Double
    /// Whether that stock is counted in pieces instead of the base unit of the product.
    public let stockInPieces: Bool
    /// What the household said; `nil` while the question is open.
    public let answer: Answer?
}
