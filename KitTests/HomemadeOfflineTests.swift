import Foundation
import Testing
@testable import DinnertimeKit

/// Parts made at home on the local copy: how they are chosen, stay with their meal and give way to what the server sends.
struct HomemadeOfflineTests {
    private let day = HomemadeSupport.day

    @Test func aMealMakesExactlyTheChosenRecipes() async throws {
        let store = try await HomemadeSupport.store()
        try await HomemadeSupport.make([HomemadeSupport.dough], in: store)
        var plan = try await HomemadeSupport.plan(store)
        let meal = try #require(plan.meals.first)
        let part = try #require(plan.parts(of: meal).first)

        #expect(plan.meals.map(\.id) == [10])
        #expect(part.id < 0)
        #expect(part.makesProductID == HomemadeSupport.tortillas)
        #expect(part.recipe.title == "Weizenteig")
        #expect(part.date == day)
        #expect(part.servings == 2)
        #expect(part.eaters == nil)
        #expect(part.portions == 4)
        #expect(part.batchesText(locale: Locale(identifier: "en")) == "1")
        #expect(plan.sides(of: meal).isEmpty)
        #expect(await store.pendingChanges.last?.created == [])

        try await HomemadeSupport.make([HomemadeSupport.cornDough], in: store)
        plan = try await HomemadeSupport.plan(store)
        #expect(plan.parts(of: meal).map(\.recipe.title) == ["Maisteig"])

        try await HomemadeSupport.make([], in: store)
        #expect(try await HomemadeSupport.plan(store).map(\.id) == [10])
    }

    @Test func aRecipeThatYieldsNothingTheDishUsesIsRefused() async throws {
        let store = try await HomemadeSupport.store()

        await #expect(throws: APIError.self) {
            try await HomemadeSupport.make([HomemadeSupport.soup], in: store)
        }
        await #expect(throws: APIError.self) {
            try await HomemadeSupport.make([HomemadeSupport.dough], recipe: HomemadeSupport.soup, in: store)
        }
    }

    @Test func partsFollowTheirMeal() async throws {
        let store = try await HomemadeSupport.store()
        try await HomemadeSupport.make([HomemadeSupport.dough], in: store)
        _ = try await store.answer(MealPlanEndpoints.update(id: 10, date: day.adding(days: 2), meal: .lunch, recipeID: HomemadeSupport.tacos, eaterIDs: [], guests: 5))
        _ = try await store.answer(MealPlanEndpoints.setCooked(true, id: 10))
        var plan = try await HomemadeSupport.plan(store)
        let part = try #require(plan.first { $0.isPart })

        #expect(part.parentID == 10)
        #expect(part.date == day.adding(days: 2))
        #expect(part.meal == .lunch)
        #expect(part.servings == 5)
        #expect(part.isCooked)

        _ = try await store.answer(MealPlanEndpoints.update(id: 10, date: day.adding(days: 2), meal: .lunch, recipeID: HomemadeSupport.wraps, servings: 5))
        #expect(try await HomemadeSupport.plan(store).contains { $0.isPart })
        _ = try await store.answer(MealPlanEndpoints.update(id: 10, date: day.adding(days: 2), meal: .lunch, recipeID: HomemadeSupport.soup, servings: 5))
        plan = try await HomemadeSupport.plan(store)
        #expect(plan.map(\.recipe.title) == ["Suppe"])

        _ = try await store.answer(MealPlanEndpoints.delete(id: 10))
        #expect(try await HomemadeSupport.plan(store).isEmpty)
    }

    @Test func aPartThatIsMovedBecomesAMealOfItsOwnAndARemovedOneIsGone() async throws {
        let store = try await HomemadeSupport.store()
        try await HomemadeSupport.make([HomemadeSupport.dough, HomemadeSupport.cornDough], in: store)
        var plan = try await HomemadeSupport.plan(store)
        let part = try #require(plan.first { $0.isPart })
        #expect(plan.filter(\.isPart).count == 1)

        let moved = try #require(await store.answer(MealPlanEndpoints.update(id: part.id, date: day.adding(days: 1), meal: .dinner, recipeID: part.recipe.id, servings: 2))).response
        #expect(moved.parentID == nil)
        #expect(!moved.isPart)

        try await HomemadeSupport.make([HomemadeSupport.dough], in: store)
        plan = try await HomemadeSupport.plan(store)
        let made = try #require(plan.first { $0.isPart })
        _ = try await store.answer(MealPlanEndpoints.delete(id: made.id))
        #expect(try await HomemadeSupport.plan(store).contains { $0.isPart } == false)
    }

    @Test func aMealPlannedOfflineBringsItsPartsAndTheRealOnesReplaceThem() async throws {
        let store = try await HomemadeSupport.store()
        let meal = try #require(await store.answer(MealPlanEndpoints.create(date: day.adding(days: 1), meal: .dinner, recipeID: HomemadeSupport.wraps, eaterIDs: [], guests: 2, homemadeRecipeIDs: [HomemadeSupport.dough]))).response
        let queued = try #require(await store.pendingChanges.last)
        let standIn = try #require(try await HomemadeSupport.plan(store).first { $0.isPart })

        #expect(standIn.parentID == meal.id)
        #expect(queued.created == [meal.id, standIn.id])

        _ = await store.drain { _, _ in OfflineSupport.created(id: 40) }
        #expect(try await HomemadeSupport.plan(store).first { $0.isPart }?.parentID == 40)

        _ = try await store.applySync(OfflineSupport.page(version: 2, changed: ["meal_plan_entries": [
            HomemadeSupport.entry(40, recipe: HomemadeSupport.wraps, date: day.adding(days: 1)),
            HomemadeSupport.entry(41, recipe: HomemadeSupport.dough, date: day.adding(days: 1), parent: 40, makes: HomemadeSupport.tortillas),
        ]]))
        let plan = try await HomemadeSupport.plan(store)

        #expect(plan.filter(\.isPart).map(\.id) == [41])
        #expect(plan.meals.map(\.id) == [10, 40])
    }

    @Test func aChangeTheServerTurnsAwayTakesItsPartsAlong() async throws {
        let store = try await HomemadeSupport.store()
        _ = try await store.answer(MealPlanEndpoints.create(date: day.adding(days: 1), meal: .dinner, recipeID: HomemadeSupport.tacos, eaterIDs: [], guests: 2, homemadeRecipeIDs: [HomemadeSupport.dough]))
        _ = await store.drain { _, _ in .response(status: 422, body: Data(#"{"message": "No."}"#.utf8)) }

        #expect(try await HomemadeSupport.plan(store).map(\.id) == [10])
    }

    @Test func aRecipeYieldsAProductOffline() async throws {
        let store = try await HomemadeSupport.store()
        let input = RecipeInput(title: "Suppe", yieldsProductID: HomemadeSupport.chicken, yieldsQuantity: 500)
        let changed = try #require(await store.answer(RecipeEndpoints.update(id: HomemadeSupport.soup, input))).response

        #expect(changed.yieldsProduct?.name == "Hähnchen")
        #expect(changed.yieldsQuantity == 500)
        #expect(changed.summary.yieldsProductID == HomemadeSupport.chicken)
        #expect(try await HomemadeSupport.options(store, for: HomemadeSupport.tacos).map(\.product.name) == ["Hähnchen", "Tortillas"])
    }
}
