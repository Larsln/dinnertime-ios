import Foundation
import DinnertimeKit

/// Keeping the covers of the recipes on the device, apart from the refresh of the data.
extension OfflineCoordinator {
    /// Downloads missing covers without making the refresh wait, so that slow images never hold back the data.
    ///
    /// A call that arrives while covers are downloaded is folded into one more run after it.
    func fetchImagesSoon() {
        guard imageFetch == nil else {
            wantsAnotherImageFetch = true
            return
        }
        imageFetch = Task {
            repeat {
                wantsAnotherImageFetch = false
                await fetchImages()
            } while wantsAnotherImageFetch && !Task.isCancelled
            imageFetch = nil
        }
    }

    /// Downloads the covers that are not stored yet and removes those no recipe refers to any more.
    func fetchImages() async {
        let addresses = await store.imageAddresses
        images.prune(keeping: addresses)
        for address in addresses where !images.contains(address) {
            guard let url = URL(string: address), url.scheme != nil, let (data, response) = try? await URLSession.shared.data(from: url) else {
                continue
            }
            if (response as? HTTPURLResponse)?.statusCode == 200 {
                images.store(data, for: address)
            }
        }
    }
}
