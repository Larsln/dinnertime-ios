import Foundation

/// Imports of recipes from links and from photographed pages.
public enum ImportEndpoints {
    private struct CreateBody: Encodable {
        let url: String
        let dishCount: Int?
    }

    /// `POST /imports`: queues the import of a link; without `dishCount` the server finds out how many dishes it shows.
    public static func create(url: URL, dishCount: Int? = nil) -> Endpoint<RecipeImport> {
        .resource(.post, "imports", body: CreateBody(url: url.absoluteString, dishCount: dishCount))
    }

    /// `POST /imports/photos`: queues the import of photographed cookbook pages or handwritten recipes.
    ///
    /// The photos are upright JPEGs in reading order; without `dishCount` the server finds out how many recipes they show.
    public static func create(photos: [Data], dishCount: Int? = nil) -> Endpoint<RecipeImport> {
        let files = photos.enumerated().map { index, jpeg in
            MultipartForm.File(field: "photos[]", fileName: "page-\(index + 1).jpg", mimeType: "image/jpeg", data: jpeg)
        }
        return .upload("imports/photos", form: MultipartForm(files: files, values: dishCount.map { ["dish_count": String($0)] } ?? [:]))
    }

    /// `GET /imports`: the most recent imports.
    public static var list: Endpoint<[RecipeImport]> {
        .resource(.get, "imports")
    }

    /// `GET /imports/{id}`: the current state of one import.
    public static func detail(id: Int) -> Endpoint<RecipeImport> {
        .resource(.get, "imports/\(id)")
    }

    /// `GET /imports/{id}/wait`: answers as soon as the import is completed or failed, at the latest after four minutes with its current state.
    public static func wait(id: Int) -> Endpoint<RecipeImport> {
        .resource(.get, "imports/\(id)/wait")
    }

    /// `POST /imports/{id}/retry`: queues a failed import again.
    public static func retry(id: Int) -> Endpoint<RecipeImport> {
        .resource(.post, "imports/\(id)/retry")
    }
}
