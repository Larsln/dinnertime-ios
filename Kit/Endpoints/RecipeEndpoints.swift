import Foundation

/// Reading and changing recipes.
public enum RecipeEndpoints {
    /// `GET /recipes`: one page of recipes, optionally filtered by title, courses, tags and favorites.
    ///
    /// A recipe has to be of one of the courses, suit one of the meal tags and carry all other tags.
    public static func list(
        search: String = "",
        tagIDs: [Int] = [],
        courses: [String] = [],
        favoritesOnly: Bool = false,
        page: Int = 1
    ) -> Endpoint<Page<RecipeSummary>> {
        var query = [URLQueryItem(name: "page", value: String(page))]
        if !search.isEmpty {
            query.append(URLQueryItem(name: "search", value: search))
        }
        query += courses.map { URLQueryItem(name: "courses[]", value: $0) }
        query += tagIDs.map { URLQueryItem(name: "tags[]", value: String($0)) }
        if favoritesOnly {
            query.append(URLQueryItem(name: "favorite", value: "1"))
        }
        return .plain(.get, "recipes", query: query)
    }

    /// `GET /recipes/{id}`: a complete recipe.
    public static func detail(id: Int) -> Endpoint<Recipe> {
        .resource(.get, "recipes/\(id)")
    }

    /// `GET /recipes/{id}/sides`: the recipes that may be served with a dish, those served with it most recently first.
    public static func sides(of id: Int) -> Endpoint<[RecipeSummary]> {
        .resource(.get, "recipes/\(id)/sides")
    }

    /// `GET /recipes/{id}/homemade`: the ingredients of a dish that can be made at home, each with the recipes that yield it.
    public static func homemade(of id: Int) -> Endpoint<[HomemadeOption]> {
        .resource(.get, "recipes/\(id)/homemade")
    }

    /// `POST /recipes`: creates a recipe.
    public static func create(_ input: RecipeInput) -> Endpoint<Recipe> {
        .resource(.post, "recipes", body: input)
    }

    /// `PATCH /recipes/{id}`: replaces the content of a recipe.
    public static func update(id: Int, _ input: RecipeInput) -> Endpoint<Recipe> {
        .resource(.patch, "recipes/\(id)", body: input)
    }

    /// `DELETE /recipes/{id}`: deletes a recipe together with its cover image.
    public static func delete(id: Int) -> Endpoint<Void> {
        .empty(.delete, "recipes/\(id)")
    }

    /// `POST /recipes/{id}/cover`: replaces the cover image with a JPEG.
    public static func uploadCover(id: Int, jpeg: Data) -> Endpoint<Recipe> {
        .upload("recipes/\(id)/cover", form: MultipartForm(field: "image", fileName: "cover.jpg", mimeType: "image/jpeg", data: jpeg))
    }
}
