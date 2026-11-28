/// Telling the meals of a plan from the sides served with them and the parts made at home for them.
extension Collection where Element == MealPlanEntry {
    /// The entries that stand for themselves: meals, and sides or parts whose meal is not among the entries.
    public var meals: [MealPlanEntry] {
        let ids = Set(map(\.id))
        return filter { entry in entry.parentID.map { !ids.contains($0) } ?? true }
    }

    /// The sides served with a meal, in the order they were added; those created offline come last.
    public func sides(of meal: MealPlanEntry) -> [MealPlanEntry] {
        companions(of: meal).filter { !$0.isPart }
    }

    /// The ingredients of a meal that are made at home, in the order they were added; those created offline come last.
    public func parts(of meal: MealPlanEntry) -> [MealPlanEntry] {
        companions(of: meal).filter(\.isPart)
    }

    /// Everything cooked for the meal `entry` belongs to: the dish, then its sides, then the parts made at home.
    ///
    /// A side or part whose meal is not among the entries stands alone.
    public func table(of entry: MealPlanEntry) -> [MealPlanEntry] {
        let meal = entry.parentID.flatMap { id in first { $0.id == id } } ?? entry
        return [meal] + sides(of: meal) + parts(of: meal)
    }

    private func companions(of meal: MealPlanEntry) -> [MealPlanEntry] {
        filter { $0.parentID == meal.id }.sorted { ($0.id < 0 ? 1 : 0, abs($0.id)) < ($1.id < 0 ? 1 : 0, abs($1.id)) }
    }
}
