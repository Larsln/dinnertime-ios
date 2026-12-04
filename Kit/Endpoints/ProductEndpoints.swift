import Foundation

/// Products and the review of suggested values.
public enum ProductEndpoints {
    private struct StockLevelBody: Encodable {
        let stockLevel: StockLevel
    }

    private struct NameBody: Encodable {
        let name: String
    }

    private struct BaseUnitBody: Encodable {
        let baseUnit: BaseUnit
    }

    private struct MergeBody: Encodable {
        let into: Int
    }

    private struct NoteBody: Encodable {
        let note: String?

        func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(note, forKey: .note)
        }

        private enum CodingKeys: String, CodingKey {
            case note
        }
    }

    /// `GET /products`: one page of products whose name or alias contains `search`.
    public static func search(_ search: String, page: Int = 1) -> Endpoint<Page<Product>> {
        let query = [
            URLQueryItem(name: "search", value: search),
            URLQueryItem(name: "page", value: String(page)),
        ]
        return .plain(.get, "products", query: query)
    }

    /// `GET /products/{id}`: a product with its conversions and offers.
    public static func detail(id: Int) -> Endpoint<Product> {
        .resource(.get, "products/\(id)")
    }

    /// `POST /products`: creates a product from its name; the server suggests the other values.
    public static func create(name: String) -> Endpoint<Product> {
        .resource(.post, "products", body: NameBody(name: name))
    }

    /// `PATCH /products/{id}`: changes the values of a product.
    public static func update(id: Int, _ input: ProductInput) -> Endpoint<Product> {
        .resource(.patch, "products/\(id)", body: input)
    }

    /// `PATCH /products/{id}`: changes only the note of a product; `nil` clears it.
    public static func setNote(_ note: String?, id: Int) -> Endpoint<Product> {
        .resource(.patch, "products/\(id)", body: NoteBody(note: note))
    }

    /// `PATCH /products/{id}`: says how much there is of a staple; shopping lists follow on the server.
    public static func setStockLevel(_ level: StockLevel, id: Int) -> Endpoint<Product> {
        .resource(.patch, "products/\(id)", body: StockLevelBody(stockLevel: level))
    }

    /// `PATCH /products/{id}`: changes only what a product is bought by, so that sizes in the new unit can be stored.
    public static func setBaseUnit(_ unit: BaseUnit, id: Int) -> Endpoint<Product> {
        .resource(.patch, "products/\(id)", body: BaseUnitBody(baseUnit: unit))
    }

    /// `DELETE /products/{id}`: deletes a product; answers `409` while a recipe uses it.
    public static func delete(id: Int) -> Endpoint<Void> {
        .empty(.delete, "products/\(id)")
    }

    /// `GET /review`: one page of products awaiting confirmation.
    public static func review(page: Int = 1) -> Endpoint<Page<Product>> {
        .plain(.get, "review", query: [URLQueryItem(name: "page", value: String(page))])
    }

    /// `POST /products/{id}/confirm`: confirms a product with all conversions.
    public static func confirm(id: Int) -> Endpoint<Product> {
        .resource(.post, "products/\(id)/confirm")
    }

    /// `POST /products/{id}/merge`: moves the recipe lines of a product to `targetID` and deletes it.
    public static func merge(id: Int, into targetID: Int) -> Endpoint<Product> {
        .resource(.post, "products/\(id)/merge", body: MergeBody(into: targetID))
    }
}
