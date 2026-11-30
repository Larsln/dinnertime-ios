import Foundation
import Testing
@testable import DinnertimeKit

/// How much to buy of shopping items added by hand: read from what was typed, sent to the server and kept offline.
struct ShoppingQuantityTests {
    private let builder = RequestBuilder(
        baseURL: ServerAddress.apiBaseURL(for: URL(string: "https://meals.example.org")!),
        token: "secret",
        languages: ["en-US"]
    )

    private func body<Response>(of endpoint: Endpoint<Response>) throws -> NSDictionary {
        let data = try #require(try builder.request(for: endpoint).httpBody)
        return try #require(JSONSerialization.jsonObject(with: data) as? NSDictionary)
    }

    @Test(arguments: [
        ("3 Äpfel", "3", "Äpfel"),
        ("500 g Mehl", "500 g", "Mehl"),
        ("500g Mehl", "500g", "Mehl"),
        ("1,5 l Milch", "1,5 l", "Milch"),
        ("2x Spülmittel", "2x", "Spülmittel"),
        ("2 Flaschen Wasser", "2 Flaschen", "Wasser"),
        (" 12 Eier ", "12", "Eier"),
    ])
    func aLeadingNumberSaysHowMuchToBuy(typed: String, quantity: String, label: String) {
        let split = ShoppingQuantity.split(typed)

        #expect(split.quantity == quantity)
        #expect(split.label == label)
    }

    @Test(arguments: ["Äpfel", "5-Minuten-Pasta", "Cola 2", "42", "g Mehl"])
    func otherTextIsTheItemAsItIs(typed: String) {
        let split = ShoppingQuantity.split(typed)

        #expect(split.quantity == nil)
        #expect(split.label == typed)
    }

    @Test func requestsCarryTheQuantity() throws {
        #expect(try body(of: ShoppingEndpoints.addItem(label: "Äpfel", quantity: "3", listID: 1)) == ["label": "Äpfel", "quantity": "3"])
        #expect(try body(of: ShoppingEndpoints.addItem(label: "Äpfel", listID: 1)) == ["label": "Äpfel"])
        #expect(try body(of: ShoppingEndpoints.addItem(productID: 4, quantity: "500 g", listID: 1)) == ["product_id": 4, "quantity": "500 g"])
        #expect(try body(of: ShoppingEndpoints.setQuantity("2", itemID: 7)) == ["quantity": "2"])
        #expect(try body(of: ShoppingEndpoints.setQuantity(nil, itemID: 7)) == ["quantity": ""])
    }

    @Test func aManualItemKeepsItsQuantityOffline() async throws {
        let store = try await OfflineSupport.syncedStore()
        let list = try #require(await store.answer(ShoppingEndpoints.current)).response

        let added = try #require(await store.answer(ShoppingEndpoints.addItem(label: "Kerzen", quantity: "3", listID: list.id))).response
        #expect(added.quantity == "3")
        #expect(added.shortPurchaseText() == "3")

        let changed = try #require(await store.answer(ShoppingEndpoints.setQuantity("1 Packung", itemID: added.id))).response
        #expect(changed.quantity == "1 Packung")

        let cleared = try #require(await store.answer(ShoppingEndpoints.setQuantity(nil, itemID: added.id))).response
        #expect(cleared.quantity == nil)
    }
}
