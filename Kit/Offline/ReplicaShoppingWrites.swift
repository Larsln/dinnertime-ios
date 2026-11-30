import Foundation

/// Writes to the shopping list, applied to the local copy.
extension Replica {
    /// Answers a write to a shopping list; `nil` for other calls, among them creating a list, which needs the server.
    mutating func writeShopping(_ request: LocalRequest, key: String, now: Date) throws -> LocalResult? {
        if request.matches(.post, "shopping-lists", "*", "items") {
            return try addShoppingItem(request, key: key, now: now)
        }
        if request.matches(.post, "shopping-lists", "*", "stock-leftovers") {
            var list = try existing(.shoppingLists, request.id(at: 1))
            guard list["leftovers_stocked_at"] is NSNull || list["leftovers_stocked_at"] == nil else {
                throw failure(409)
            }
            list["leftovers_stocked_at"] = JSONValue.timestamp(now)
            put(.shoppingLists, list)
            return LocalResult(body: resource(shownList(list)), areas: [.shopping], change: QueuedChange())
        }
        guard request.path.first == "shopping-list-items", let id = request.id(at: 1), var list = listHolding(item: id) else {
            return request.path.first == "shopping-list-items" ? try missing() : nil
        }
        var items = list["items"] as? [JSONObject] ?? []
        guard let index = items.firstIndex(where: { $0.recordID == id }) else {
            return try missing()
        }
        var answer: Any?
        if request.matches(.patch, "shopping-list-items", "*") {
            settle(&items[index], as: request.body, now: now)
            answer = resource(shownItem(items[index]))
        } else if request.matches(.delete, "shopping-list-items", "*") {
            items.remove(at: index)
        } else {
            return nil
        }
        list["items"] = items
        put(.shoppingLists, list)
        itemActionTimes[id] = now
        return LocalResult(body: answer, areas: [.shopping], change: QueuedChange(shoppingItem: id))
    }

    /// Checks an item off or on, skips it or opens it again, names its substitute, renames it or says how much to buy, the way the server does.
    ///
    /// A substitute given as text names the product of that name, if there is one. An item that is not checked off forgets its substitute
    /// and the kind that was taken.
    private func settle(_ item: inout JSONObject, as body: JSONObject, now: Date) {
        if let checked = body["checked"] as? Bool {
            item["checked_at"] = checked ? JSONValue.timestamp(now) : NSNull()
        }
        if let skipped = body["skipped"] as? Bool {
            item["skipped_at"] = skipped ? JSONValue.timestamp(now) : NSNull()
        }
        if let label = body["label"] {
            item["label"] = label
        }
        if let quantity = body["quantity"] as? String, item["is_manual"] as? Bool == true {
            item["quantity"] = quantity.isEmpty ? NSNull() : quantity
        }
        if body["substitute_product_id"] != nil || body["substitute_label"] != nil {
            let label = (body["substitute_label"] as? String).flatMap { $0.isEmpty ? nil : $0 }
            let product = (body["substitute_product_id"] as? Int).flatMap { record(.products, $0) } ?? label.flatMap(product(named:))
            let name = product?["name"] as? String ?? label
            item["substitute"] = name.map { ["product_id": product?.recordID ?? NSNull(), "name": $0] as JSONObject } ?? NSNull()
        }
        if let kind = (body["bought_product_id"] as? Int).flatMap({ record(.products, $0) }) {
            item["bought"] = ["product_id": kind.recordID ?? 0, "name": kind["name"] ?? ""] as JSONObject
        }
        if item["checked_at"] == nil || item["checked_at"] is NSNull {
            item["substitute"] = NSNull()
            item["bought"] = NSNull()
        }
    }

    /// Adds a manual item the way the server does.
    ///
    /// The item names the product of `product_id`, else the product whose name or alias equals `label`,
    /// else it stays free text. A list that has a manual item for the product answers with that item, unchecked.
    /// A quantity that is given says how much to buy.
    private mutating func addShoppingItem(_ request: LocalRequest, key: String, now: Date) throws -> LocalResult {
        var list = try existing(.shoppingLists, request.id(at: 1))
        var items = list["items"] as? [JSONObject] ?? []
        let label = request.body["label"] as? String
        let quantity = (request.body["quantity"] as? String).flatMap { $0.isEmpty ? nil : $0 }
        let product = try (request.body["product_id"] as? Int).map { try existing(.products, $0) } ?? label.flatMap(product(named:))
        let known = product.flatMap { product in
            items.firstIndex { $0["is_manual"] as? Bool == true && ($0["product"] as? JSONObject)?.recordID == product.recordID }
        }
        var created: [Int] = []
        let item: JSONObject
        if let known {
            items[known]["checked_at"] = NSNull()
            items[known]["skipped_at"] = NSNull()
            items[known]["substitute"] = NSNull()
            items[known]["bought"] = NSNull()
            if let quantity {
                items[known]["quantity"] = quantity
            }
            item = items[known]
        } else {
            item = manualItem(label: label, quantity: quantity, product: product, creationKey: key)
            items.append(item)
            created = [item.recordID ?? 0]
        }
        list["items"] = items
        put(.shoppingLists, list)
        itemActionTimes[item.recordID ?? 0] = now
        itemIDsByCreationKey[key] = item.recordID
        return LocalResult(body: resource(shownItem(item)), areas: [.shopping], change: QueuedChange(created: created, shoppingItem: item.recordID))
    }

    /// The shopping list that holds the item with `id`.
    func listHolding(item id: Int) -> JSONObject? {
        all(.shoppingLists).first { ($0["items"] as? [JSONObject] ?? []).contains { $0.recordID == id } }
    }

    /// The item with `id` of any shopping list.
    func shoppingItem(_ id: Int) -> JSONObject? {
        listHolding(item: id).flatMap { ($0["items"] as? [JSONObject] ?? []).first { $0.recordID == id } }
    }

    /// A shopping item with its product as stored now.
    func shownItem(_ item: JSONObject) -> JSONObject {
        var item = item
        if let product = current(.products, item["product"]) as? JSONObject {
            item["product"] = shownProduct(product)
        }
        return item
    }

    /// The product whose name or alias equals `name`, ignoring case; the oldest one if several do.
    func product(named name: String) -> JSONObject? {
        let isName: (String) -> Bool = { $0.caseInsensitiveCompare(name) == .orderedSame }
        let found = all(.products).filter { product in
            (product["name"] as? String).map(isName) == true || (product["aliases"] as? [String] ?? []).contains(where: isName)
        }
        return found.min { ($0.recordID ?? 0) < ($1.recordID ?? 0) }
    }

    /// A manual item as the server would create it; it remembers the key of its creation so that other devices can name it.
    ///
    /// An item added by its product carries no label.
    mutating func manualItem(label: String?, quantity: String? = nil, product: JSONObject?, creationKey: String) -> JSONObject {
        [
            "id": makeTemporaryID(), "label": label ?? (product == nil ? "" : NSNull()), "quantity": quantity ?? NSNull(), "is_manual": true,
            "needed_amount": NSNull(), "purchase_amount": NSNull(), "packages": [JSONObject](), "leftover_amount": 0,
            "wasted_amount": 0, "uses": [JSONObject](), "is_approximate": false, "extra_amounts": [JSONObject](),
            "checked_at": NSNull(), "skipped_at": NSNull(), "substitute": NSNull(), "bought": NSNull(), "choices": [JSONObject](),
            "product": product ?? NSNull(), "creation_key": creationKey,
        ]
    }

    private func missing() throws -> LocalResult? {
        throw failure(404)
    }
}
