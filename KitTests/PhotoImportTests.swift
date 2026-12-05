import Foundation
import Testing
@testable import DinnertimeKit

/// Imports of photographed pages: the upload of several photos and the import it yields.
struct PhotoImportTests {
    private let builder = RequestBuilder(
        baseURL: ServerAddress.apiBaseURL(for: URL(string: "https://meals.example.org")!),
        token: "secret",
        languages: ["en-US"]
    )

    @Test func uploadsThePhotosInOrderWithTheNumberOfRecipes() throws {
        let first = Data([0xFF, 0xD8, 0x01, 0xFF, 0xD9])
        let second = Data([0xFF, 0xD8, 0x02, 0xFF, 0xD9])
        let request = try builder.request(for: ImportEndpoints.create(photos: [first, second], dishCount: 3))
        let contentType = try #require(request.value(forHTTPHeaderField: "Content-Type"))
        let boundary = try #require(contentType.split(separator: "boundary=").last.map(String.init))
        let body = try #require(request.httpBody)
        let count = "--\(boundary)\r\nContent-Disposition: form-data; name=\"dish_count\"\r\n\r\n3\r\n"
        let heads = (1...2).map { "--\(boundary)\r\nContent-Disposition: form-data; name=\"photos[]\"; filename=\"page-\($0).jpg\"\r\nContent-Type: image/jpeg\r\n\r\n" }
        let expected = Data(count.utf8) + Data(heads[0].utf8) + first + Data("\r\n".utf8) + Data(heads[1].utf8) + second + Data("\r\n--\(boundary)--\r\n".utf8)

        #expect(request.httpMethod == "POST")
        #expect(request.url?.path() == "/api/v1/imports/photos")
        #expect(body == expected)
    }

    @Test func leavesTheNumberOfRecipesOutWhenTheServerDecides() throws {
        let request = try builder.request(for: ImportEndpoints.create(photos: [Data([1])]))
        let body = String(decoding: try #require(request.httpBody), as: UTF8.self)

        #expect(!body.contains("dish_count"))
    }

    @Test func decodesAnImportOfPhotosWithoutALink() throws {
        let answer = Data(#"""
        {"data": {"id": 14, "url": null, "photo_count": 3, "dish_count": null, "status": "pending", "stage": null,
        "error": null, "error_message": null, "created_at": "2026-12-05T02:00:00.000000Z", "recipe": null, "recipes": []}}
        """#.utf8)

        let item = try ImportEndpoints.detail(id: 14).decode(answer)

        #expect(item.url == nil)
        #expect(item.photoCount == 3)
        #expect(item.isActive)
    }

    @Test func anImportOfALinkHasNoPhotos() throws {
        let answer = Data(#"""
        {"data": {"id": 13, "url": "https://example.org", "status": "pending", "created_at": "2026-11-18T02:00:00.000000Z"}}
        """#.utf8)

        #expect(try ImportEndpoints.detail(id: 13).decode(answer).photoCount == 0)
    }
}
