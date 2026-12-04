import DinnertimeKit

/// Asking how the meals of today were and taking the answers.
extension TodayModel {
    /// The meals of today the user is asked about by now.
    var mealsToCheck: [MealPlanEntry] {
        entries?.mealsToCheck(on: today, at: clock, checkTime: session.user?.mealCheckTime) ?? []
    }

    /// Marks a meal as cooked and stores the rating of its recipe and the verdict on its portion, as far as given.
    /// Cooking takes its ingredients out of the pantry as the recipe says, unless that was said while cooking.
    func confirm(_ entry: MealPlanEntry, rating: Int?, verdict: PortionVerdict?) async -> Bool {
        await change {
            _ = try await session.send(MealPlanEndpoints.setCooked(true, id: entry.id))
            if let rating, rating != entry.recipe.rating {
                _ = try await session.send(RecipeMarkEndpoints.rate(rating, id: entry.recipe.id))
            }
            if let verdict, let userID = session.user?.id, verdict != entry.verdict(of: userID) {
                _ = try await session.send(MealPlanEndpoints.setPortionVerdict(verdict, id: entry.id, userID: userID))
            }
        }
    }

    /// Moves every meal not cooked yet from today on to the next day.
    func shiftPlan() async -> Bool {
        await change {
            _ = try await session.send(MealPlanEndpoints.shift(from: today, days: 1))
        }
    }

    /// Moves a single meal to another day; its sides and what is made at home for it follow.
    func move(_ entry: MealPlanEntry, to day: DayDate) async -> Bool {
        await change {
            _ = try await session.send(MealPlanEndpoints.update(id: entry.id, date: day, meal: entry.meal, recipeID: entry.recipe.id, servings: entry.servings))
        }
    }

    /// What the meal uses that no longer keeps on `day`. Empty where the server cannot be asked, as the hint is no condition for moving.
    func spoilage(of entry: MealPlanEntry, on day: DayDate) async -> [SpoiledProduct] {
        (try? await session.send(MealPlanEndpoints.spoilage(id: entry.id, date: day))) ?? []
    }

    /// Lets a meal fall out; what was bought for it goes to the pantry.
    func skip(_ entry: MealPlanEntry) async -> Bool {
        await change {
            try await session.send(MealPlanEndpoints.skip(id: entry.id))
        }
    }

    /// Shows what a tapped notification asks for, once the plan is read.
    func follow(_ request: MealCheckRequest) async {
        await load()
        guard request.intent != .open, let entry = entries?.first(where: { $0.id == request.entryID }), !entry.isCooked else {
            return
        }
        mealCheck = MealCheckPresentation(entry: entry, kind: request.intent == .rate ? .rate : .notCooked)
    }

    private func change(_ work: () async throws -> Void) async -> Bool {
        let succeeded = await attempt(work)
        await load()
        return succeeded
    }
}
