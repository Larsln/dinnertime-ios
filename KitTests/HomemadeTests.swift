import Foundation
import Testing
@testable import DinnertimeKit

/// Ingredients made at home: how they are decoded, offered and kept with their meal on the local copy.
struct HomemadeTests {
    private let day = HomemadeSupport.day
    private let builder = RequestBuilder(
        baseURL: ServerAddress.apiBaseURL(for: URL(string: "https://meals.example.org")!),
        token: "secret",
        languages: ["en-US"]
    )

    private func body<Response>(_ endpoint: Endpoint<Response>) throws -> [String: Any] {
        let data = try #require(try builder.request(for: endpoint).httpBody)
        return try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    @Test func partsAreToldFromSidesAndMeals() throws {
        let records = [
            HomemadeSupport.entry(10, recipe: HomemadeSupport.tacos),
            HomemadeSupport.entry(11, recipe: HomemadeSupport.dough, parent: 10, makes: HomemadeSupport.tortillas),
            HomemadeSupport.entry(12, recipe: HomemadeSupport.soup, parent: 10),
        ]
        let data = try JSONSerialization.data(withJSONObject: ["data": records])
        let plan = try MealPlanEndpoints.entries(from: day, to: day).decode(data)
        let meal = try #require(plan.meals.first)

        #expect(plan.meals.map(\.id) == [10])
        #expect(plan.parts(of: meal).map(\.id) == [11])
        #expect(plan.sides(of: meal).map(\.id) == [12])
        #expect(plan[1].makesProductID == HomemadeSupport.tortillas)
        #expect(plan[1].isPart)
        #expect(plan[1].recipe.yieldsProductID == HomemadeSupport.tortillas)
        #expect(!plan[2].isPart)
    }

    @Test func theOptionsAndTheYieldOfARecipeAreDecoded() throws {
        let options = #"{"data": [{"product": {"id": 100, "name": "Tortillas"}, "chosen_recipe_id": 2, "recipes": [{"id": 2, "title": "Weizenteig", "slug": "weizenteig", "tags": [], "yields_product_id": 100}]}]}"#
        let decoded = try RecipeEndpoints.homemade(of: 1).decode(Data(options.utf8))
        var record = HomemadeSupport.recipe(2, "Weizenteig", uses: [], yields: 100)
        record.merge(["yields_product": HomemadeSupport.product(100, "Tortillas"), "yields_quantity": 8, "yields_unit_id": NSNull()]) { _, new in new }
        let recipe = try RecipeEndpoints.detail(id: 2).decode(JSONSerialization.data(withJSONObject: ["data": record]))
        let older = try RecipeEndpoints.detail(id: 3).decode(JSONSerialization.data(withJSONObject: ["data": OfflineSupport.recipe(id: 3, title: "Suppe")]))

        #expect(decoded.map(\.product.name) == ["Tortillas"])
        #expect(decoded.chosenRecipeIDs == [2])
        #expect(decoded.first?.recipes.map(\.title) == ["Weizenteig"])
        #expect(recipe.yieldsProduct?.name == "Tortillas")
        #expect(recipe.yieldsQuantity == 8)
        #expect(recipe.yieldsUnitID == nil)
        #expect(older.yieldsProduct == nil)
        #expect(older.summary.yieldsProductID == nil)
    }

    @Test func requestsNameWhatIsMadeAtHomeOnlyWhenItIsKnown() throws {
        let known = try body(MealPlanEndpoints.create(date: day, meal: .dinner, recipeID: 1, eaterIDs: [1], guests: 0, homemadeRecipeIDs: []))
        let unknown = try body(MealPlanEndpoints.create(date: day, meal: .dinner, recipeID: 1, eaterIDs: [1], guests: 0))
        let input = try body(RecipeEndpoints.create(RecipeInput(title: "Teig", yieldsProductID: 100, yieldsQuantity: 8)))

        #expect(known["homemade_recipe_ids"] as? [Int] == [])
        #expect(unknown["homemade_recipe_ids"] == nil)
        #expect(input["yields_product_id"] as? Int == 100)
        #expect(input["yields_quantity"] as? Double == 8)
        #expect(input["yields_unit_id"] is NSNull)
    }

    @Test func aDishIsOfferedTheRecipesThatYieldWhatItUses() async throws {
        let store = try await HomemadeSupport.store()
        let tacos = try await HomemadeSupport.options(store, for: HomemadeSupport.tacos)

        #expect(tacos.map(\.product.name) == ["Tortillas"])
        #expect(tacos.first?.recipes.map(\.title) == ["Maisteig", "Weizenteig"])
        #expect(tacos.chosenRecipeIDs.isEmpty)
        #expect(try await HomemadeSupport.options(store, for: HomemadeSupport.wraps).first?.recipes.count == 2)
        #expect(try await HomemadeSupport.options(store, for: HomemadeSupport.soup).isEmpty)
        #expect(try await HomemadeSupport.options(store, for: HomemadeSupport.dough).isEmpty)
    }

    @Test func whatTheLatestMealWithTheDishMadeCountsAsChosen() async throws {
        let store = try await HomemadeSupport.store(entries: [
            HomemadeSupport.entry(10, recipe: HomemadeSupport.tacos, date: day.adding(days: -7)),
            HomemadeSupport.entry(11, recipe: HomemadeSupport.cornDough, date: day.adding(days: -7), parent: 10, makes: HomemadeSupport.tortillas),
            HomemadeSupport.entry(20, recipe: HomemadeSupport.tacos, date: day.adding(days: -2)),
            HomemadeSupport.entry(21, recipe: HomemadeSupport.dough, date: day.adding(days: -2), parent: 20, makes: HomemadeSupport.tortillas),
        ])
        #expect(try await HomemadeSupport.options(store, for: HomemadeSupport.tacos).chosenRecipeIDs == [HomemadeSupport.dough])

        _ = try await store.applySync(OfflineSupport.page(version: 2, changed: ["meal_plan_entries": [HomemadeSupport.entry(30, recipe: HomemadeSupport.tacos, date: day)]]))
        #expect(try await HomemadeSupport.options(store, for: HomemadeSupport.tacos).chosenRecipeIDs.isEmpty)
    }
}
