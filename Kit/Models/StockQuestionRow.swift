import Foundation

/// One question a shopping list asks about stock counted in another measure than a need, with the texts that
/// state the need and the stock.
public struct StockQuestionRow: Hashable, Identifiable, Sendable {
    public let productID: Int
    public let name: String
    /// What the meals need, such as "4 Stk." or "500 g"; `nil` once the need is covered and no longer listed.
    public let need: String?
    /// What is at home in the other measure, such as "700 g".
    public let stock: String
    public let answer: StockQuestion.Answer?

    public var id: Int {
        productID
    }
}

extension ShoppingList {
    /// The questions of the list: those of its open items and their variants, and the needs the household said
    /// the stock covers. Open questions come first.
    public func stockQuestions(formatter: AmountFormatter = AmountFormatter()) -> [StockQuestionRow] {
        var rows: [StockQuestionRow] = []
        for item in items where !item.isSettled {
            if let product = item.product, let question = item.stockQuestion {
                rows.append(Self.row(product.id, product.name, product.baseUnit, question, item, formatter))
            }
            for variant in item.variants {
                if let question = variant.stockQuestion {
                    rows.append(Self.row(variant.productID, variant.name, variant.baseUnit, question, variant, formatter))
                }
            }
        }
        for need in inStock {
            if let question = need.stockQuestion {
                rows.append(Self.row(need.productID, need.name, need.baseUnit, question, nil, formatter))
            }
        }
        return rows.filter { $0.answer == nil } + rows.filter { $0.answer != nil }
    }

    private static func row(
        _ productID: Int,
        _ name: String,
        _ unit: BaseUnit,
        _ question: StockQuestion,
        _ amounts: (any ShoppingAmounts)?,
        _ formatter: AmountFormatter
    ) -> StockQuestionRow {
        let extras = amounts?.extraAmounts.map { "\(formatter.number($0.quantity)) \($0.unitCode)" }.joined(separator: " + ")
        let weight = amounts?.neededAmount.map { formatter.wholeString($0, unit: unit) }
        let need = question.stockInPieces ? weight : extras.flatMap { $0.isEmpty ? nil : $0 }
        let stock = formatter.wholeString(question.stockAmount, unit: question.stockInPieces ? .piece : unit)
        return StockQuestionRow(productID: productID, name: name, need: need, stock: stock, answer: question.answer)
    }
}
