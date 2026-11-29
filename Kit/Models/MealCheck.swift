import Foundation

/// A reminder to ask how the meals of a day were.
public struct MealCheckReminder: Equatable, Sendable {
    public let day: DayDate
    public let time: ClockTime
    /// The first meal of the day that is asked about.
    public let entryID: Int
    /// The dishes of the day that are asked about, in the order they are eaten.
    public let titles: [String]
}

extension Collection where Element == MealPlanEntry {
    /// The meals to ask about now: those of `today` not cooked yet, once `now` has reached `checkTime`.
    /// Without a time nobody is asked. Sides and parts are asked about with their meal.
    public func mealsToCheck(on today: DayDate, at now: ClockTime, checkTime: ClockTime?) -> [MealPlanEntry] {
        guard let checkTime, now >= checkTime else {
            return []
        }
        return uncookedMeals(on: today)
    }

    /// One reminder at `time` for each of the `days` from `today` on that has a meal not cooked yet.
    /// Today is left out once `now` has reached the time, since the app asks by itself from then on.
    public func mealCheckReminders(from today: DayDate, days: Int = 14, at time: ClockTime, now: ClockTime) -> [MealCheckReminder] {
        (0..<days).compactMap { offset in
            let day = today.adding(days: offset)
            let meals = uncookedMeals(on: day)
            guard let first = meals.first, offset > 0 || now < time else {
                return nil
            }
            return MealCheckReminder(day: day, time: time, entryID: first.id, titles: meals.map(\.recipe.title))
        }
    }

    private func uncookedMeals(on day: DayDate) -> [MealPlanEntry] {
        let order = MealType.allCases
        return meals.filter { $0.date == day && !$0.isCooked }
            .sorted { (order.firstIndex(of: $0.meal) ?? 0, $0.id) < (order.firstIndex(of: $1.meal) ?? 0, $1.id) }
    }
}
