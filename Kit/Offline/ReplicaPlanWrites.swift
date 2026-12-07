import Foundation

/// Writes to the meal plan and the pantry, applied to the local copy.
extension Replica {
    /// Answers a write to the meal plan; `nil` for other calls.
    mutating func writePlan(_ request: LocalRequest, now: Date) throws -> LocalResult? {
        if request.matches(.post, "meal-plan") {
            let entry = try planEntry(from: request.body)
            put(.mealPlanEntries, entry)
            let parts = try (request.body["homemade_recipe_ids"] as? [Int]).map { try chooseParts(of: entry, recipeIDs: $0) } ?? []
            let created = [entry.recordID ?? 0] + parts.compactMap(\.recordID)
            return LocalResult(body: resource(shownEntry(entry)), areas: [.plan], change: QueuedChange(created: created, createdKind: .mealPlanEntries))
        }
        if request.matches(.post, "meal-plan", "batch") {
            let bodies = request.body["entries"] as? [JSONObject] ?? []
            let entries = try bodies.map { try planEntry(from: $0) }
            entries.forEach { put(.mealPlanEntries, $0) }
            let sides = try zip(entries, bodies).flatMap { entry, body in
                try (body["side_recipe_ids"] as? [Int] ?? []).map { try addSide(toEntry: entry.recordID, from: ["recipe_id": $0]) }
            }
            let created = (entries + sides).compactMap(\.recordID)
            return LocalResult(body: resource(entries.map(shownEntry)), areas: [.plan], change: QueuedChange(created: created, createdKind: .mealPlanEntries))
        }
        if request.matches(.post, "meal-plan", "*", "sides") {
            let side = try addSide(toEntry: request.id(at: 1), from: request.body)
            return LocalResult(body: resource(shownEntry(side)), areas: [.plan], change: QueuedChange(created: [side.recordID ?? 0], createdKind: .mealPlanEntries))
        }
        if request.matches(.put, "meal-plan", "*", "portion-feedback") {
            var entry = try existing(.mealPlanEntries, request.id(at: 1))
            notePortionVerdict(in: &entry, from: request.body)
            put(.mealPlanEntries, entry)
            return LocalResult(body: resource(shownEntry(entry)), areas: [.plan], change: QueuedChange())
        }
        if request.matches(.patch, "meal-plan", "*") {
            let before = try existing(.mealPlanEntries, request.id(at: 1))
            var entry = before
            for field in ["date", "meal"] {
                if let value = request.body[field] {
                    entry[field] = value
                }
            }
            seat(&entry, as: request.body)
            if let cooked = request.body["cooked"] as? Bool {
                entry["cooked_at"] = cooked ? JSONValue.timestamp(now) : NSNull()
            }
            if let recipeID = request.body["recipe_id"] as? Int {
                entry["recipe"] = try existing(.recipes, recipeID)
            }
            keepSides(with: &entry, before: before)
            put(.mealPlanEntries, entry)
            if let recipeIDs = request.body["homemade_recipe_ids"] as? [Int] {
                try chooseParts(of: entry, recipeIDs: recipeIDs)
            }
            return LocalResult(body: resource(shownEntry(entry)), areas: [.plan], change: QueuedChange())
        }
        if request.matches(.post, "meal-plan", "shift") {
            let moved = shiftedEntries(from: request.body["from"] as? String ?? "", days: request.body["days"] as? Int ?? 0)
            moved.forEach { put(.mealPlanEntries, $0) }
            return LocalResult(body: resource(moved.map(shownEntry)), areas: [.plan], change: QueuedChange())
        }
        if request.matches(.delete, "meal-plan", "*") || request.matches(.post, "meal-plan", "*", "skip") {
            removeEntry(try existing(.mealPlanEntries, request.id(at: 1)).recordID ?? 0)
            return LocalResult(areas: [.plan], change: QueuedChange())
        }
        return nil
    }

    /// The entries not cooked yet from `from` on, each moved by `days`, in the order of their days as the server answers.
    private func shiftedEntries(from: String, days: Int) -> [JSONObject] {
        all(.mealPlanEntries)
            .filter { ($0["date"] as? String ?? "") >= from && ($0["cooked_at"] ?? NSNull()) is NSNull }
            .sorted { ($0["date"] as? String ?? "", $0.recordID ?? 0) < ($1["date"] as? String ?? "", $1.recordID ?? 0) }
            .map { entry in
                var moved = entry
                moved["date"] = (entry["date"] as? String).flatMap { DayDate($0) }.map { $0.adding(days: days).description } ?? entry["date"]
                return moved
            }
    }

    private mutating func planEntry(from body: JSONObject) throws -> JSONObject {
        var entry: JSONObject = [
            "id": makeTemporaryID(),
            "date": body["date"] ?? "",
            "meal": body["meal"] ?? "",
            "servings": 1,
            "cooked_at": NSNull(),
            "portion_feedback": [JSONObject](),
            "recipe": try existing(.recipes, body["recipe_id"] as? Int),
        ]
        seat(&entry, as: body)
        return entry
    }

    /// Answers a write to the pantry; `nil` for other calls.
    mutating func writePantry(_ request: LocalRequest, now: Date) throws -> LocalResult? {
        if request.matches(.post, "pantry") {
            let product = try existing(.products, request.body["product_id"] as? Int)
            let item: JSONObject = [
                "id": makeTemporaryID(),
                "amount": request.body["amount"] ?? 0,
                "in_pieces": request.body["in_pieces"] ?? false,
                "opened_on": request.body["opened_on"] ?? NSNull(),
                "expires_on": request.body["expires_on"] ?? expiry(of: product, openedOn: request.body["opened_on"] as? String, now: now),
                "product": product,
            ]
            put(.pantryItems, item)
            return LocalResult(body: resource(shownPantryItem(item)), areas: [.pantry], change: QueuedChange(created: [item.recordID ?? 0], createdKind: .pantryItems))
        }
        if request.matches(.patch, "pantry", "*") {
            var item = try existing(.pantryItems, request.id(at: 1))
            for field in ["amount", "opened_on", "expires_on"] {
                if let value = request.body[field] {
                    item[field] = value
                }
            }
            put(.pantryItems, item)
            return LocalResult(body: resource(shownPantryItem(item)), areas: [.pantry], change: QueuedChange())
        }
        if request.matches(.delete, "pantry", "*") {
            let id = try existing(.pantryItems, request.id(at: 1)).recordID ?? 0
            remove(.pantryItems, id)
            return LocalResult(areas: [.pantry], change: QueuedChange())
        }
        return nil
    }

    /// The day an opened package expires by the shelf life of its product; `null` for products that keep.
    private func expiry(of product: JSONObject, openedOn: String?, now: Date) -> Any {
        guard let days = product["shelf_life_opened_days"] as? Int else {
            return NSNull()
        }
        let opened = openedOn.flatMap { DayDate($0) } ?? DayDate(now)
        return opened.adding(days: days).description
    }
}
