import Foundation

/// The ingredients planned meals make at home, kept with their meal on the local copy the way the server keeps them.
extension Replica {
    /// The ingredients of the dish with `id` that can be made at home, by name, each with the recipes that yield it.
    ///
    /// The copy does not know what the household usually makes. It takes the recipe the latest meal with this dish
    /// made the product with, and none when that meal bought it.
    func homemadeOptions(forRecipe id: Int?) throws -> [JSONObject] {
        let dish = try existing(.recipes, id)
        let recipes = sorted(all(.recipes), by: "title").filter { recipe in
            recipe.recordID != dish.recordID && (recipe["yields_product_id"] as? Int).map { uses(dish, $0) } == true
        }
        let latest = all(.mealPlanEntries)
            .filter { $0["parent_id"] as? Int == nil && ($0["recipe"] as? JSONObject)?.recordID == dish.recordID }
            .max { ($0["date"] as? String ?? "", $0.recordID ?? 0) < ($1["date"] as? String ?? "", $1.recordID ?? 0) }
        let made = parts(ofEntry: latest?.recordID)
        let options: [JSONObject] = Dictionary(grouping: recipes) { $0["yields_product_id"] as? Int ?? 0 }.map { productID, yielding in
            let chosen = made.first { $0["makes_product_id"] as? Int == productID }.flatMap { ($0["recipe"] as? JSONObject)?.recordID }
            return [
                "product": ["id": productID, "name": record(.products, productID)?["name"] ?? ""],
                "chosen_recipe_id": chosen ?? NSNull(),
                "recipes": yielding.map(shownRecipe),
            ]
        }
        return options.sorted { first, second in
            let names = ((first["product"] as? JSONObject)?["name"] as? String ?? "", (second["product"] as? JSONObject)?["name"] as? String ?? "")
            return names.0.localizedStandardCompare(names.1) == .orderedAscending
        }
    }

    /// The parts made at home for the meal with `id`.
    func parts(ofEntry id: Int?) -> [JSONObject] {
        companions(ofEntry: id).filter { $0["makes_product_id"] as? Int != nil }
    }

    /// Makes exactly the recipes with `recipeIDs` at home for a meal: other parts are removed, missing ones added.
    ///
    /// A part is made once as its recipe is written, with one portion when the recipe names no servings, until the
    /// server sizes it with the next sync. Answers with the
    /// parts that were added. Throws the validation failure of the server when a recipe yields nothing the dish uses.
    @discardableResult
    mutating func chooseParts(of meal: JSONObject, recipeIDs: [Int]) throws -> [JSONObject] {
        let dish = current(.recipes, meal["recipe"]) as? JSONObject ?? [:]
        var kept: Set<Int> = []
        for part in parts(ofEntry: meal.recordID) {
            let recipeID = (part["recipe"] as? JSONObject)?.recordID ?? 0
            if recipeIDs.contains(recipeID) {
                kept.insert(recipeID)
            } else {
                remove(.mealPlanEntries, part.recordID ?? 0)
            }
        }
        var added: [JSONObject] = []
        for recipeID in recipeIDs where !kept.contains(recipeID) {
            let recipe = try existing(.recipes, recipeID)
            guard meal["parent_id"] as? Int == nil, recipeID != dish.recordID, let productID = recipe["yields_product_id"] as? Int, uses(dish, productID) else {
                let message = String(localized: "This recipe yields nothing the dish needs.", bundle: .kit)
                throw APIError.validation(message: message, fields: ["recipe_id": [message]])
            }
            for other in parts(ofEntry: meal.recordID) where other["makes_product_id"] as? Int == productID {
                remove(.mealPlanEntries, other.recordID ?? 0)
            }
            var part: JSONObject = [
                "id": makeTemporaryID(),
                "parent_id": meal.recordID ?? 0,
                "makes_product_id": productID,
                "portions": recipe["servings"] as? NSNumber ?? 1,
                "portion_feedback": [JSONObject](),
                "recipe": recipe,
            ]
            place(&part, with: meal)
            put(.mealPlanEntries, part)
            added.append(part)
        }
        return added
    }

    /// Lets the parts of a meal follow its day, meal, servings and cooked state; those a new dish does not use are dropped.
    mutating func keepParts(with entry: JSONObject) {
        guard entry["parent_id"] as? Int == nil else {
            return
        }
        let dish = current(.recipes, entry["recipe"]) as? JSONObject ?? [:]
        for var part in parts(ofEntry: entry.recordID) {
            guard let productID = part["makes_product_id"] as? Int, uses(dish, productID) else {
                remove(.mealPlanEntries, part.recordID ?? 0)
                continue
            }
            place(&part, with: entry)
            put(.mealPlanEntries, part)
        }
    }

    /// Removes the parts that stood in for what the server now sent: the real part of the same meal and product,
    /// or every part made offline for a meal the server sent again.
    mutating func dropStandIns(for entry: JSONObject) {
        guard let id = entry.recordID, id > 0 else {
            return
        }
        let productID = entry["makes_product_id"] as? Int
        let parentID = entry["parent_id"] as? Int
        for part in all(.mealPlanEntries) where (part.recordID ?? 0) < 0 && part["makes_product_id"] as? Int != nil {
            let standsForIt = productID != nil && part["makes_product_id"] as? Int == productID && part["parent_id"] as? Int == parentID
            if standsForIt || (parentID == nil && part["parent_id"] as? Int == id) {
                remove(.mealPlanEntries, part.recordID ?? 0)
            }
        }
    }

    /// Whether a dish uses a product, directly or as what it is bought as.
    private func uses(_ dish: JSONObject, _ productID: Int) -> Bool {
        (dish["ingredients"] as? [JSONObject] ?? []).contains { line in
            let product = current(.products, line["product"]) as? JSONObject
            return product?.recordID == productID || product?["buy_as_id"] as? Int == productID || (product?["buy_as"] as? JSONObject)?.recordID == productID
        }
    }

    /// Gives a part the day, the meal, the servings and the cooked state of its meal; nobody is named to eat it.
    private func place(_ part: inout JSONObject, with meal: JSONObject) {
        part["date"] = meal["date"] ?? ""
        part["meal"] = meal["meal"] ?? ""
        part["servings"] = meal["servings"] ?? 1
        part["eaters"] = NSNull()
        part["guests"] = 0
        part["cooked_at"] = meal["cooked_at"] ?? NSNull()
    }
}
