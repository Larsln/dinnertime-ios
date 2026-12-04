import Foundation

/// Writes to products, their values, tools and the household settings, applied to the local copy.
///
/// The offers of a product are written in `ReplicaOffers.swift` and the shops in `ReplicaStores.swift`.
extension Replica {
    /// Answers a write to a product or one of its values; `nil` for other calls, among them merging, which needs the server.
    mutating func writeProduct(_ request: LocalRequest) throws -> LocalResult? {
        if request.matches(.post, "products") {
            let name = request.body["name"] as? String ?? ""
            guard !all(.products).contains(where: { ($0["name"] as? String)?.caseInsensitiveCompare(name) == .orderedSame }) else {
                throw APIError.validation(message: String(localized: "A product with this name exists already.", bundle: .kit), fields: [:])
            }
            let product: JSONObject = [
                "id": makeTemporaryID(), "name": name, "plural_name": NSNull(), "icon": NSNull(), "base_unit": "g",
                "is_pantry_staple": false, "shelf_life_opened_days": NSNull(), "note": NSNull(), "status": "confirmed", "enriched_at": NSNull(),
                "store_section": NSNull(), "aliases": [String](), "conversions": [JSONObject](), "offers": [JSONObject](),
            ]
            put(.products, product)
            return LocalResult(body: resource(shownProduct(product)), areas: [.products], change: QueuedChange(created: [product.recordID ?? 0], createdKind: .products))
        }
        guard request.path.first == "products", let id = request.id(at: 1) else {
            return nil
        }
        var product = try existing(.products, id)
        if request.matches(.delete, "products", "*") {
            guard shownProduct(product)["recipe_count"] as? Int == 0 else {
                throw failure(409, String(localized: "The product is used by a recipe and cannot be deleted.", bundle: .kit))
            }
            remove(.products, id)
            return LocalResult(areas: [.products], change: QueuedChange())
        } else if request.matches(.patch, "products", "*") {
            for field in ["name", "plural_name", "icon", "base_unit", "is_pantry_staple", "shelf_life_opened_days", "shelf_life_days", "stock_level", "note"] {
                if let value = request.body[field] {
                    product[field] = value
                }
            }
            if let section = request.body["store_section_id"] {
                product["store_section"] = (section as? Int).flatMap { record(.storeSections, $0) } ?? NSNull()
            }
            if let buyAs = request.body["buy_as_id"] {
                let target = (buyAs as? Int).flatMap { record(.products, $0) }
                product["buy_as_id"] = target?.recordID ?? NSNull()
                product["buy_as"] = target.map { ["id": $0.recordID ?? 0, "name": $0["name"] ?? ""] } ?? NSNull()
            }
            if let generic = request.body["generic_id"] {
                let target = (generic as? Int).flatMap { record(.products, $0) }
                product["generic_id"] = target?.recordID ?? NSNull()
                product["generic"] = target.map { ["id": $0.recordID ?? 0, "name": $0["name"] ?? ""] } ?? NSNull()
            }
        } else if request.matches(.post, "products", "*", "confirm") {
            product["status"] = "confirmed"
            product["conversions"] = (product["conversions"] as? [JSONObject] ?? []).map { $0.merging(["status": "confirmed"]) { _, new in new } }
        } else if request.matches(.put, "products", "*", "conversions", "*") || request.matches(.delete, "products", "*", "conversions", "*") {
            let unit = try existing(.units, request.id(at: 3))
            var conversions = (product["conversions"] as? [JSONObject] ?? []).filter { ($0["unit"] as? JSONObject)?.recordID != unit.recordID }
            if request.method == .put {
                conversions.append(["id": makeTemporaryID(), "unit": unit, "amount_in_base": request.body["amount_in_base"] ?? NSNull(), "status": "confirmed", "source": "user"])
            }
            product["conversions"] = conversions
        } else {
            return nil
        }
        put(.products, product)
        return LocalResult(body: resource(shownProduct(product)), areas: [.products, .shopping, .pantry, .recipes], change: QueuedChange())
    }

    /// Answers a write to a tool; `nil` for other calls, among them merging, which needs the server.
    mutating func writeTool(_ request: LocalRequest) throws -> LocalResult? {
        if request.matches(.post, "tools") {
            let tool: JSONObject = ["id": makeTemporaryID(), "name": request.body["name"] ?? "", "is_owned": request.body["is_owned"] as? Bool ?? true]
            put(.tools, tool)
            return LocalResult(body: resource(shownTool(tool)), areas: [.tools], change: QueuedChange(created: [tool.recordID ?? 0], createdKind: .tools))
        }
        if request.matches(.patch, "tools", "*") {
            var tool = try existing(.tools, request.id(at: 1))
            tool.merge(request.body.filter { ["name", "is_owned"].contains($0.key) }) { _, new in new }
            put(.tools, tool)
            return LocalResult(body: resource(shownTool(tool)), areas: [.tools, .recipes], change: QueuedChange())
        }
        if request.matches(.delete, "tools", "*") {
            let tool = try existing(.tools, request.id(at: 1))
            guard shownTool(tool)["recipe_count"] as? Int == 0 else {
                throw failure(409, String(localized: "The tool is needed by a recipe and cannot be deleted.", bundle: .kit))
            }
            remove(.tools, tool.recordID ?? 0)
            return LocalResult(areas: [.tools], change: QueuedChange())
        }
        return nil
    }

    /// Answers a change of the household settings; `nil` for other calls.
    mutating func writeSettings(_ request: LocalRequest) -> LocalResult? {
        guard request.matches(.patch, "settings", "household") else {
            return nil
        }
        household.merge(request.body) { _, new in new }
        return LocalResult(body: resource(household), areas: [], change: QueuedChange())
    }

    /// Applies a write to the copy and answers the way the server would; `nil` for calls that need the server.
    ///
    /// `key` is the idempotency key under which the change is sent later and `now` the time the user acted.
    mutating func write(_ request: LocalRequest, key: String, now: Date) throws -> LocalResult? {
        guard request.method != .get else {
            return nil
        }
        let repairs = repairs(for: request)
        var result = try writeRecipe(request, key: key)
        result = try result ?? writePlan(request, now: now)
        result = try result ?? writePantry(request, now: now)
        result = try result ?? writeShopping(request, key: key, now: now)
        result = try result ?? writeOffer(request)
        result = try result ?? writeStore(request)
        result = try result ?? writeProduct(request)
        result = try result ?? writeTool(request)
        result = result ?? writeSettings(request)
        result?.change?.repairs = repairs
        return result
    }
}
