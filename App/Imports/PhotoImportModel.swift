import DinnertimeKit
import Observation
import PhotosUI
import SwiftUI

/// Collects photographed pages in reading order and hands them to the server as one import.
@MainActor
@Observable
final class PhotoImportModel: ErrorReporting {
    /// One photographed page.
    struct Page: Identifiable {
        let id = UUID()
        let image: UIImage
    }

    /// Number of photos the server takes in one import.
    static let maximumPages = 12

    /// Number of recipes the user says the photos show; `nil` lets the server find out.
    var dishCount: Int?
    var errorMessage: String?
    private(set) var pages: [Page] = []
    private(set) var isSubmitting = false

    private let session: AppSession

    init(session: AppSession) {
        self.session = session
    }

    /// Number of photos that can still be added.
    var freePages: Int {
        Self.maximumPages - pages.count
    }

    /// Whether the photos can be sent: there is at least one and the server is in reach.
    var canSubmit: Bool {
        !pages.isEmpty && !isSubmitting && session.offline.isOnline
    }

    /// Whether the server is out of reach, so photos cannot be read now.
    var isOffline: Bool {
        !session.offline.isOnline
    }

    /// Appends pages, as many as still fit.
    func add(_ images: [UIImage]) {
        pages += images.prefix(freePages).map { Page(image: $0) }
    }

    /// Appends the photos picked from the library in the order they were picked.
    func add(_ items: [PhotosPickerItem]) async {
        var images: [UIImage] = []
        for item in items {
            if let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                images.append(image)
            }
        }
        if images.count < items.count {
            errorMessage = String(localized: "The image could not be read.")
        }
        add(images)
    }

    func remove(_ page: Page) {
        pages.removeAll { $0.id == page.id }
    }

    /// Moves a page one place towards the start or the end, if there is one.
    func move(_ page: Page, by offset: Int) {
        guard let index = pages.firstIndex(where: { $0.id == page.id }), pages.indices.contains(index + offset) else {
            return
        }
        pages.swapAt(index, index + offset)
    }

    /// Uploads the pages; returns the queued import, or `nil` when the server refused them.
    func submit() async -> RecipeImport? {
        isSubmitting = true
        defer { isSubmitting = false }
        var created: RecipeImport?
        await attempt {
            let photos = pages.compactMap { CoverEncoder.jpeg(from: $0.image) }
            created = try await session.send(ImportEndpoints.create(photos: photos, dishCount: dishCount))
        }
        return created
    }
}
