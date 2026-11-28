import Foundation
import Testing
@testable import DinnertimeKit

/// The sides the planner proposes with its recipes: reading them, keeping the choice of the user and saving them.
struct ProposalSideTests {
    private let builder = RequestBuilder(
        baseURL: ServerAddress.apiBaseURL(for: URL(string: "https://meals.example.org")!),
        token: "secret",
        languages: ["en-US"]
    )
    private let monday = MealSlot(date: DayDate(year: 2026, month: 12, day: 7), meal: .dinner)
    private let tuesday = MealSlot(date: DayDate(year: 2026, month: 12, day: 8), meal: .dinner)

    private func recipe(_ id: Int) -> String {
        #"{"id": \#(id), "title": "R\#(id)", "slug": "r\#(id)", "tags": []}"#
    }

    /// Suggestions of dishes by slot, each with the id of the side offered with it, if any.
    private func suggestions(_ rows: [(MealSlot, Int, Int?)]) throws -> MealSuggestions {
        let data = rows.map { slot, dish, side in
            let offered = side.map { #", "side": \#(recipe($0))"# } ?? ""
            return #"{"date": "\#(slot.date)", "meal": "dinner", "kept": false, "recipe": \#(recipe(dish))\#(offered)}"#
        }
        let text = #"{"data": [\#(data.joined(separator: ","))], "meta": {"candidate_count": 8}}"#
        let criteria = MealPlanCriteria(from: monday.date, to: tuesday.date, servings: 2, slots: [monday, tuesday])
        return try MealPlanEndpoints.suggest(MealPlanSuggestionRequest(criteria)).decode(Data(text.utf8))
    }

    private func sideIDs(_ board: ProposalBoard) -> [[Int]?] {
        board.entries(servings: 2).map(\.sideRecipeIDs)
    }

    @Test func readsTheSideOfAProposalAndDoesWithoutOne() throws {
        let answer = try suggestions([(monday, 1, 30), (tuesday, 2, nil)])
        let explicit = try JSONCoding.makeDecoder().decode(MealProposal.self, from: Data(#"{"date": "2026-12-07", "meal": "dinner", "kept": false, "side": null, "recipe": \#(recipe(1))}"#.utf8))

        #expect(answer.proposals.map(\.side?.id) == [30, nil])
        #expect(explicit.side == nil)
    }

    @Test func aProposedSideIsServedUntilItIsDeclined() throws {
        var board = ProposalBoard()
        board.show(try suggestions([(monday, 1, 30), (tuesday, 2, nil)]))

        #expect(board.side(for: monday)?.id == 30)
        #expect(board.servesSide(for: monday))
        #expect(board.side(for: tuesday) == nil)
        #expect(!board.servesSide(for: tuesday))
        #expect(sideIDs(board) == [[30], nil])

        board.toggleSide(for: monday)
        board.toggleSide(for: tuesday)
        #expect(board.side(for: monday)?.id == 30)
        #expect(!board.servesSide(for: monday))
        #expect(sideIDs(board) == [nil, nil])
    }

    @Test func aSlotThatKeepsItsRecipeKeepsItsSideAndAnotherRecipeTakesTheNewOne() throws {
        var board = ProposalBoard()
        board.show(try suggestions([(monday, 1, 30), (tuesday, 2, 31)]))
        board.toggleSide(for: monday)
        board.show(try suggestions([(monday, 1, 32), (tuesday, 3, 33)]))

        #expect(board.side(for: monday)?.id == 30)
        #expect(!board.servesSide(for: monday))
        #expect(board.side(for: tuesday)?.id == 33)
        #expect(board.servesSide(for: tuesday))

        board.show(try suggestions([(tuesday, 3, 34)]))
        #expect(board.side(for: monday) == nil)
        #expect(board.side(for: tuesday)?.id == 33)
    }

    @Test func rerollingOneSlotLeavesTheSidesOfTheOthers() throws {
        var board = ProposalBoard()
        board.show(try suggestions([(monday, 1, 30), (tuesday, 2, 31)]))
        board.toggleSide(for: tuesday)
        board.show(try suggestions([(monday, 4, nil), (tuesday, 2, 35)]), rerolling: monday)

        #expect(board.side(for: monday) == nil)
        #expect(board.side(for: tuesday)?.id == 31)
        #expect(!board.servesSide(for: tuesday))
    }

    @Test func savesServedSidesWithTheBatch() throws {
        var board = ProposalBoard()
        board.show(try suggestions([(monday, 1, 30), (tuesday, 2, nil)]))
        let request = try builder.request(for: MealPlanEndpoints.save(board.entries(servings: 3)))
        let data = try #require(request.httpBody)
        let body = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])

        #expect(body["entries"] as? [[String: AnyHashable]] == [
            ["date": "2026-12-07", "meal": "dinner", "recipe_id": 1, "servings": 3, "side_recipe_ids": [30]],
            ["date": "2026-12-08", "meal": "dinner", "recipe_id": 2, "servings": 3],
        ])
    }

    @Test func aBatchPlannedOfflineServesItsSidesUntilTheServerSendsThem() async throws {
        let store = try await SideSupport.store(entries: [])
        let entries = [
            MealPlanBatchEntry(date: SideSupport.day, meal: .dinner, recipeID: SideSupport.schnitzel, servings: 3, sideRecipeIDs: [SideSupport.fries]),
            MealPlanBatchEntry(date: SideSupport.day.adding(days: 1), meal: .dinner, recipeID: SideSupport.curry, servings: 3),
        ]
        let answer = try #require(await store.answer(MealPlanEndpoints.save(entries)))
        let plan = try await SideSupport.plan(store)
        let meal = try #require(plan.first { $0.recipe.id == SideSupport.schnitzel })
        let side = try #require(plan.sides(of: meal).first)
        let queued = try #require(await store.pendingChanges.last)

        #expect(answer.response.map(\.recipe.id) == [SideSupport.schnitzel, SideSupport.curry])
        #expect(side.recipe.id == SideSupport.fries)
        #expect(side.date == SideSupport.day)
        #expect(side.servings == 3)
        #expect(queued.created.count == 3)
        #expect(queued.created.prefix(2).elementsEqual(answer.response.map(\.id)))

        let sent = [
            SideSupport.entry(40, recipe: SideSupport.schnitzel, extra: ["servings": 3]),
            SideSupport.entry(41, recipe: SideSupport.fries, parent: meal.id, extra: ["servings": 3]),
        ]
        _ = try await store.applySync(OfflineSupport.page(version: 2, changed: ["meal_plan_entries": [sent[1]]]))
        let after = try await SideSupport.plan(store)

        #expect(after.sides(of: meal).map(\.id) == [41])
    }

    @Test func theTableOfAMealListsTheDishItsSidesAndWhatIsMadeAtHome() async throws {
        let store = try await SideSupport.store(entries: [
            SideSupport.entry(10, recipe: SideSupport.schnitzel),
            SideSupport.entry(12, recipe: SideSupport.noodles, parent: 10, extra: ["makes_product_id": 7]),
            SideSupport.entry(11, recipe: SideSupport.fries, parent: 10),
            SideSupport.entry(20, recipe: SideSupport.curry),
            SideSupport.entry(31, recipe: SideSupport.rice, parent: 99),
        ])
        let plan = try await SideSupport.plan(store)
        let entry: (Int) throws -> MealPlanEntry = { id in try #require(plan.first { $0.id == id }) }

        #expect(plan.table(of: try entry(10)).map(\.id) == [10, 11, 12])
        #expect(plan.table(of: try entry(11)).map(\.id) == [10, 11, 12])
        #expect(plan.table(of: try entry(20)).map(\.id) == [20])
        #expect(plan.table(of: try entry(31)).map(\.id) == [31])
    }
}
