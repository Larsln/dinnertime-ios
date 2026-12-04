import Foundation

/// How much there is of a staple, which is counted roughly instead of by amount.
public enum StockLevel: String, Codable, CaseIterable, Sendable {
    case there, low, out
}
