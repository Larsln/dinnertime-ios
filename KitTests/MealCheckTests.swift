import Foundation
import Testing
@testable import DinnertimeKit

/// Asking how the meals of the day were: the time, who is asked about what, the reminders and a meal that falls out.
struct MealCheckTests {
    private let today = SideSupport.day

    private func plan(_ entries: [[String: Any]]) async throws -> [MealPlanEntry] {
        try await SideSupport.plan(try await SideSupport.store(entries: entries))
    }

    @Test func theTimeOfTheUserIsDecodedAndMayBeMissing() throws {
        let user = #"{"id": 1, "username": "anna", "name": "Anna", "email": null"#
        let with = try AuthEndpoints.user.decode(Data(#"{"data": \#(user), "meal_check_time": "20:30"}}"#.utf8))
        let without = try AuthEndpoints.user.decode(Data(#"{"data": \#(user)}}"#.utf8))
        let off = try AuthEndpoints.user.decode(Data(#"{"data": \#(user), "meal_check_time": null}}"#.utf8))

        #expect(with.mealCheckTime == ClockTime(hour: 20, minute: 30))
        #expect(without.mealCheckTime == nil)
        #expect(off.mealCheckTime == nil)
        #expect(ClockTime("07:05:00")?.description == "07:05")
        #expect(ClockTime("24:00") == nil)
        #expect(ClockTime("soon") == nil)
    }

    @Test func theTimeIsSentAsTextAndSwitchedOffWithNull() throws {
        let set = try LocalRequest(AuthEndpoints.setMealCheckTime(ClockTime(hour: 19, minute: 0)))
        let off = try LocalRequest(AuthEndpoints.setMealCheckTime(nil))

        #expect(set.method == .patch)
        #expect(set.path == ["auth", "user"])
        #expect(set.body["meal_check_time"] as? String == "19:00")
        #expect(off.body["meal_check_time"] is NSNull)
    }

    @Test func mealsOfTodayAreAskedAboutFromTheTimeOnUntilTheyAreCooked() async throws {
        let entries = try await plan([
            SideSupport.entry(10, recipe: SideSupport.schnitzel),
            SideSupport.entry(11, recipe: SideSupport.fries, parent: 10),
            SideSupport.entry(20, recipe: SideSupport.curry, extra: ["meal": "lunch"]),
            SideSupport.entry(30, recipe: SideSupport.curry, extra: ["cooked_at": "2026-11-17T18:30:00.000000Z"]),
            SideSupport.entry(40, recipe: SideSupport.curry, date: today.adding(days: -1)),
            SideSupport.entry(50, recipe: SideSupport.curry, date: today.adding(days: 1)),
        ])
        let time = ClockTime(hour: 20, minute: 0)

        #expect(entries.mealsToCheck(on: today, at: ClockTime(hour: 20, minute: 0), checkTime: time).map(\.id) == [20, 10])
        #expect(entries.mealsToCheck(on: today, at: ClockTime(hour: 19, minute: 59), checkTime: time).isEmpty)
        #expect(entries.mealsToCheck(on: today, at: ClockTime(hour: 23, minute: 0), checkTime: nil).isEmpty)
    }

    @Test func everyDayWithAnOpenMealGetsOneReminder() async throws {
        let entries = try await plan([
            SideSupport.entry(10, recipe: SideSupport.schnitzel),
            SideSupport.entry(11, recipe: SideSupport.fries, parent: 10),
            SideSupport.entry(20, recipe: SideSupport.curry, extra: ["meal": "lunch"]),
            SideSupport.entry(30, recipe: SideSupport.curry, date: today.adding(days: 2), extra: ["cooked_at": "2026-11-19T18:30:00.000000Z"]),
            SideSupport.entry(40, recipe: SideSupport.curry, date: today.adding(days: 3)),
            SideSupport.entry(50, recipe: SideSupport.curry, date: today.adding(days: 14)),
        ])
        let time = ClockTime(hour: 20, minute: 0)
        let before = entries.mealCheckReminders(from: today, at: time, now: ClockTime(hour: 12, minute: 0))
        let after = entries.mealCheckReminders(from: today, at: time, now: time)

        #expect(before.map(\.day) == [today, today.adding(days: 3)])
        #expect(before.first == MealCheckReminder(day: today, time: time, entryID: 20, titles: ["Curry", "Schnitzel"]))
        #expect(after.map(\.day) == [today.adding(days: 3)])
    }

    @Test func aMealThatFallsOutLeavesThePlanWithItsSidesAndIsQueued() async throws {
        let store = try await SideSupport.store(entries: [
            SideSupport.entry(10, recipe: SideSupport.schnitzel),
            SideSupport.entry(11, recipe: SideSupport.fries, parent: 10),
            SideSupport.entry(20, recipe: SideSupport.curry, date: today.adding(days: 1)),
        ])

        _ = try #require(await store.answer(MealPlanEndpoints.skip(id: 10)))
        let queued = try #require(await store.pendingChanges.last)

        #expect(try await SideSupport.plan(store).map(\.id) == [20])
        #expect(queued.method == .post)
        #expect(queued.path == "meal-plan/10/skip")
    }

    @Test func theServerIsAskedToLetAMealFallOut() throws {
        let request = try LocalRequest(MealPlanEndpoints.skip(id: 7))

        #expect(request.method == .post)
        #expect(request.path == ["meal-plan", "7", "skip"])
        #expect(request.body.isEmpty)
    }
}
