import Foundation

/// How much to buy of a shopping item added by hand, in the words of the household: "3", "500 g" or "2 Flaschen".
public enum ShoppingQuantity {
    /// The most characters the server keeps.
    public static let limit = 50

    /// Units a quantity typed in front of an item may end with.
    private static let units = "x|g|kg|ml|cl|l|el|tl|stk\\.?|stück|pck\\.?|pkg\\.?|pack|packung|packungen|dose|dosen|flasche|flaschen|glas|gläser|becher|bund|beutel|tüte|tüten|kiste|kisten|bottle|bottles|can|cans|bag|bags|pcs?"

    /// Splits what was typed for the shopping list into how much to buy and what.
    ///
    /// "3 Äpfel" asks for 3 of "Äpfel", "500 g Mehl" for 500 g of "Mehl". Text that does not start with a number
    /// is the item as it is.
    public static func split(_ text: String) -> (quantity: String?, label: String) {
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        let pattern = "^(\\d+(?:[.,]\\d+)?\\s?(?:\(units))?)\\s+(\\S.*)$"
        guard
            let expression = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
            let match = expression.firstMatch(in: trimmed, range: NSRange(trimmed.startIndex..., in: trimmed)),
            let quantity = Range(match.range(at: 1), in: trimmed),
            let label = Range(match.range(at: 2), in: trimmed)
        else {
            return (nil, trimmed)
        }
        return (trimmed[quantity].trimmingCharacters(in: .whitespaces), trimmed[label].trimmingCharacters(in: .whitespaces))
    }

    /// The quantity as the API stores it: trimmed and cut to the limit, or `nil` when nothing is left.
    public static func stored(_ text: String) -> String? {
        let trimmed = String(text.trimmingCharacters(in: .whitespaces).prefix(limit))
        return trimmed.isEmpty ? nil : trimmed
    }
}
