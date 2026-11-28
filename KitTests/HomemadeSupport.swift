import Foundation
@testable import DinnertimeKit

/// A small household for the tests of homemade parts: tacos and wraps that need tortillas, a dough that yields
/// them, a soup that needs none and the tacos planned once.
enum HomemadeSupport {
    static let day = DayDate(year: 2026, month: 11, day: 17)
    static let tortillas = 100
    static let chicken = 101
    static let flour = 102
    /// A product that is bought as tortillas.
    static let wheatTortillas = 103
    static let tacos = 1
    static let dough = 2
    static let soup = 3
    static let wraps = 4
    static let cornDough = 5
    /// The planned tacos.
    static let meal = 10

    static func product(_ id: Int, _ name: String, buyAs: Int? = nil) -> [String: Any] {
        ["id": id, "name": name, "base_unit": "g", "status": "confirmed", "buy_as_id": buyAs ?? NSNull()]
    }

    static var products: [[String: Any]] {
        [product(tortillas, "Tortillas"), product(chicken, "Hähnchen"), product(flour, "Mehl"), product(wheatTortillas, "Weizentortillas", buyAs: tortillas)]
    }

    static func recipe(_ id: Int, _ title: String, uses productIDs: [Int], yields: Int? = nil) -> [String: Any] {
        let lines: [[String: Any]] = productIDs.enumerated().map { index, productID in
            ["id": id * 100 + index, "position": index + 1, "quantity": 200, "is_estimated": false, "product": products.first { $0["id"] as? Int == productID } ?? [:]]
        }
        return OfflineSupport.recipe(id: id, title: title).merging(["servings": 4, "ingredients": lines, "yields_product_id": yields ?? NSNull()]) { _, new in new }
    }

    static var recipes: [[String: Any]] {
        [
            recipe(tacos, "Tacos", uses: [tortillas, chicken]),
            recipe(dough, "Weizenteig", uses: [flour], yields: tortillas),
            recipe(soup, "Suppe", uses: [chicken]),
            recipe(wraps, "Wraps", uses: [wheatTortillas]),
            recipe(cornDough, "Maisteig", uses: [flour], yields: tortillas),
        ]
    }

    /// A plan entry as the server sends it; `parent` with `makes` makes it a part.
    static func entry(_ id: Int, recipe recipeID: Int, date: DayDate = day, parent: Int? = nil, makes: Int? = nil) -> [String: Any] {
        [
            "id": id, "parent_id": parent ?? NSNull(), "makes_product_id": makes ?? NSNull(), "date": date.description, "meal": "dinner",
            "servings": 2, "cooked_at": NSNull(), "recipe": recipes.first { $0["id"] as? Int == recipeID } ?? [:],
        ]
    }

    /// A store that holds the products, the recipes and the given entries, the planned tacos by default.
    static func store(entries: [[String: Any]]? = nil) async throws -> OfflineStore {
        let store = OfflineStore(directory: OfflineSupport.directory())
        let planned = entries ?? [entry(meal, recipe: tacos)]
        _ = try await store.applySync(OfflineSupport.page(version: 1, changed: ["products": products, "recipes": recipes, "meal_plan_entries": planned]))
        return store
    }

    /// The entries around the day of the tests.
    static func plan(_ store: OfflineStore) async throws -> [MealPlanEntry] {
        guard let answer = try await store.answer(MealPlanEndpoints.entries(from: day.adding(days: -14), to: day.adding(days: 14))) else {
            throw APIError.invalidResponse
        }
        return answer.response
    }

    /// What can be made at home for a dish, as the copy answers.
    static func options(_ store: OfflineStore, for recipeID: Int) async throws -> [HomemadeOption] {
        guard let answer = try await store.answer(RecipeEndpoints.homemade(of: recipeID)) else {
            throw APIError.invalidResponse
        }
        return answer.response
    }

    /// Changes the planned tacos so that they make exactly the given recipes at home.
    static func make(_ recipeIDs: [Int], recipe recipeID: Int = tacos, date: DayDate = day, in store: OfflineStore) async throws {
        _ = try await store.answer(MealPlanEndpoints.update(id: meal, date: date, meal: .dinner, recipeID: recipeID, eaterIDs: [], guests: 2, homemadeRecipeIDs: recipeIDs))
    }
}
