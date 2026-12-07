import Foundation
import Testing
@testable import DinnertimeKit

/// Stock that is counted in pieces next to the base unit, and the question a list asks about it.
struct StockMeasureTests {
    private static let potato = #"{"id": 7, "name": "Kartoffeln", "base_unit": "g", "status": "confirmed"}"#

    @Test func aPantryItemSaysWhatItsAmountCounts() throws {
        let json = #"[{"id": 1, "amount": 3, "in_pieces": true, "opened_on": null, "expires_on": null, "product": \#(Self.potato)}, {"id": 2, "amount": 700, "opened_on": null, "expires_on": null, "product": \#(Self.potato)}]"#
        let items = try JSONCoding.makeDecoder().decode([PantryItem].self, from: Data(json.utf8))
        let created = try LocalRequest(PantryEndpoints.create(productID: 7, amount: 3, inPieces: true, openedOn: nil, expiresOn: nil))

        #expect(items.map(\.unit) == [.piece, .gram])
        #expect(created.body["in_pieces"] as? Bool == true)
    }

    @Test func theListAsksAboutStockInTheOtherMeasure() throws {
        let json = #"""
        {"id": 3, "starts_on": "2026-11-16", "ends_on": "2026-11-22", "in_stock": [
            {"product_id": 9, "name": "Zwiebeln", "base_unit": "g", "needed_amount": 500, "is_staple": false, "uses": [],
             "stock_question": {"stock_amount": 5, "stock_in_pieces": true, "answer": "covered"}}
        ], "items": [
            {"id": 1, "label": null, "quantity": null, "is_manual": false, "needed_amount": null, "purchase_amount": null,
             "extra_amounts": [{"quantity": 4, "unit_code": "Stk."}], "variants": [], "checked_at": null, "skipped_at": null,
             "stock_question": {"stock_amount": 700, "stock_in_pieces": false, "answer": null}, "product": \#(Self.potato)}
        ]}
        """#
        let list = try JSONCoding.makeDecoder().decode(ShoppingList.self, from: Data(json.utf8))
        let rows = list.stockQuestions()
        let answer = try LocalRequest(ShoppingEndpoints.answerStock(.covered, listID: 3, productID: 7))
        let takenBack = try LocalRequest(ShoppingEndpoints.answerStock(nil, listID: 3, productID: 7))

        #expect(rows.map(\.name) == ["Kartoffeln", "Zwiebeln"])
        #expect(rows[0].need == "4 Stk.")
        #expect(rows[0].stock == AmountFormatter().wholeString(700, unit: .gram))
        #expect(rows[0].answer == nil)
        #expect(rows[1].need == nil)
        #expect(rows[1].answer == .covered)
        #expect(answer.path == ["shopping-lists", "3", "stock-answers", "7"])
        #expect(answer.body["answer"] as? String == "covered")
        #expect(takenBack.body["answer"] is NSNull)
    }

    @Test func cookingSaysWhatIsLeftOfTheOtherMeasure() throws {
        let json = #"""
        [{"id": 1, "position": 1, "section": null, "quantity": 4, "unit": null, "product": \#(Self.potato), "note": null, "is_estimated": false, "raw_text": null},
         {"id": 2, "position": 2, "section": null, "quantity": 500, "unit": {"id": 1, "key": "gram", "code": "g", "name": "Gramm", "plural_name": "Gramm", "kind": "mass", "factor_to_base": 1}, "product": \#(Self.potato), "note": null, "is_estimated": false, "raw_text": null},
         {"id": 3, "position": 3, "section": null, "quantity": 2, "unit": {"id": 5, "key": "tablespoon", "code": "EL", "name": "Esslöffel", "plural_name": "Esslöffel", "kind": "product_specific", "factor_to_base": null}, "product": \#(Self.potato), "note": null, "is_estimated": false, "raw_text": null}]
        """#
        let lines = try JSONCoding.makeDecoder().decode([Ingredient].self, from: Data(json.utf8))
        let used = lines.usedLines(uses: [1: .left(150, inPieces: false)])

        #expect(lines.map(\.otherStockInPieces) == [false, true, nil])
        #expect(used.map(\.ingredientId) == [1])
        #expect(used[0].left == 150)
        #expect(used[0].leftInPieces == false)
        #expect(used[0].quantity == nil)
    }
}
