import Foundation
@testable import ImageFeed

@MainActor
final class ImageServiceSpy: NSObject, ImagesListServiceProtocol {
    var photos: [Photo] = []
    var hasNextPage = true
    var onPageFailure: (() -> Void)?
    private(set) var fetchNextPageCallCount = 0

    func fetchPhotosNextPage() { fetchNextPageCallCount += 1 }
    func changeLike(photoID: String, isLiked: Bool) async throws {}
    func trackDownload(of photo: Photo) {}

    func simulatePageLoaded(with photoIDs: [String]) {
        let url = Bundle.main.bundleURL.appendingPathComponent("missing.jpg")
        let urls = UrlsResult(thumb: url, regular: nil, full: url)
        for photoID in photoIDs {
            let result = PhotoResult(
                id: photoID, width: 300, height: 200, createdAt: nil, description: nil,
                urls: urls, links: nil, currentUserCollections: nil
            )
            photos.append(Photo(result: result, dateFormatter: ISO8601DateFormatter()))
        }
        NotificationCenter.default.post(name: ImagesListService.didChangeNotification, object: self)
    }
}
