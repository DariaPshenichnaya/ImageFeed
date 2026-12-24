import Foundation

@MainActor
protocol ImagesListServiceProtocol: AnyObject {
    var photos: [Photo] { get }
    var hasNextPage: Bool { get }
    var onPageFailure: (() -> Void)? { get set }
    func fetchPhotosNextPage()
    func changeLike(photoID: String, isLiked: Bool) async throws
    func trackDownload(of photo: Photo)
}

@MainActor
final class ImagesListService: NSObject, ImagesListServiceProtocol {
    static let didChangeNotification = Notification.Name(rawValue: "ImagesListServiceDidChange")

    private(set) var photos: [Photo] = []
    private(set) var hasNextPage = true
    var onPageFailure: (() -> Void)?

    private let tokenStorage = OAuth2TokenStorage()
    private let dateFormatter = ISO8601DateFormatter()
    private let pageSize = 10
    private var nextPage = 1
    private var pageTask: URLSessionDataTask?
    private var photoIDs = Set<String>()
    private var collectionID: String?
    private var isChangingLike = false

    deinit {
        pageTask?.cancel()
    }

    func fetchPhotosNextPage() {
        guard pageTask == nil, hasNextPage else { return }
        let query = [
            URLQueryItem(name: "page", value: String(nextPage)),
            URLQueryItem(name: "per_page", value: String(pageSize))
        ]
        guard let token = tokenStorage.token,
              let request = URLRequest.unsplash(path: "photos", token: token, queryItems: query) else {
            handlePageFailure(.invalidRequest)
            return
        }

        pageTask = URLSession.shared.objectTask(for: request) { [weak self] (result: Result<[PhotoResult], NetworkError>) in
            guard let self else { return }
            self.pageTask = nil
            switch result {
            case .success(let results):
                self.appendPage(results)
            case .failure(let error):
                self.handlePageFailure(error)
            }
        }
        pageTask?.resume()
    }

    private func appendPage(_ results: [PhotoResult]) {
        nextPage += 1
        hasNextPage = results.count == pageSize
        // Пока пользователь листает ленту, новые публикации могут сдвинуть границу страниц.
        let newPhotos = results.compactMap { result -> Photo? in
            guard photoIDs.insert(result.id).inserted else { return nil }
            return Photo(result: result, dateFormatter: dateFormatter)
        }
        photos.append(contentsOf: newPhotos)
        NotificationCenter.default.post(name: Self.didChangeNotification, object: self)
    }

    private func handlePageFailure(_ error: NetworkError) {
        print("[ImagesListService.fetchPhotosNextPage]: \(error) - GET /photos page=\(nextPage) per_page=\(pageSize)")
        onPageFailure?()
    }

    func trackDownload(of photo: Photo) {
        struct DownloadResult: Decodable {
            let url: URL
        }
        let query = photo.downloadLocation.flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false)?.queryItems }
        guard let token = tokenStorage.token,
              let request = URLRequest.unsplash(
                path: "photos/\(photo.id)/download", token: token, queryItems: query ?? []
              ) else {
            print("[ImagesListService.trackDownload]: invalidRequest - photo=\(photo.id)")
            return
        }
        URLSession.shared.objectTask(for: request) { (result: Result<DownloadResult, NetworkError>) in
            if case .failure(let error) = result {
                print("[ImagesListService.trackDownload]: \(error) - photo=\(photo.id)")
            }
        }.resume()
    }
}

extension ImagesListService {
    private struct CollectionChange: Decodable {
        struct PhotoID: Decodable {
            let id: String
        }

        let photo: PhotoID
    }

    func changeLike(photoID: String, isLiked: Bool) async throws {
        guard !isChangingLike, let index = photos.firstIndex(where: { $0.id == photoID }) else {
            print("[ImagesListService.changeLike]: invalidRequest - photo=\(photoID)")
            throw NetworkError.invalidRequest
        }
        isChangingLike = true
        defer { isChangingLike = false }
        do {
            let id = try await likesCollectionID(createIfMissing: isLiked)
            let action = isLiked ? "add" : "remove"
            let change: CollectionChange = try await collectionRequest(
                path: "collections/\(id)/\(action)",
                method: isLiked ? "POST" : "DELETE",
                queryItems: [URLQueryItem(name: "photo_id", value: photoID)]
            )
            guard change.photo.id == photoID else { throw NetworkError.invalidResponse }
            photos[index].isLiked = isLiked
        } catch {
            collectionID = nil
            print("[ImagesListService.changeLike]: \(error) - photo=\(photoID) isLiked=\(isLiked)")
            throw error
        }
    }

    private func likesCollectionID(createIfMissing: Bool) async throws -> String {
        if let collectionID { return collectionID }
        guard let username = ProfileService.shared.profile?.username else { throw NetworkError.invalidProfile }
        var page = 1
        let limit = 30
        while true {
            let collections: [PhotoCollection] = try await collectionRequest(
                path: "users/\(username)/collections",
                method: "GET",
                queryItems: [
                    URLQueryItem(name: "page", value: String(page)),
                    URLQueryItem(name: "per_page", value: String(limit))
                ]
            )
            if let collection = collections.first(where: { $0.isImageFeed && $0.isPrivate == true }) {
                collectionID = collection.id
                return collection.id
            }
            if collections.count < limit { break }
            page += 1
        }

        guard createIfMissing else { throw NetworkError.invalidResponse }
        let collection: PhotoCollection = try await collectionRequest(
            path: "collections",
            method: "POST",
            queryItems: [
                URLQueryItem(name: "title", value: PhotoCollection.title),
                URLQueryItem(name: "description", value: PhotoCollection.description),
                URLQueryItem(name: "private", value: "true")
            ]
        )
        guard collection.isImageFeed, collection.isPrivate == true else { throw NetworkError.invalidResponse }
        collectionID = collection.id
        return collection.id
    }

    private func collectionRequest<T: Decodable>(
        path: String, method: String, queryItems: [URLQueryItem]
    ) async throws -> T {
        guard let token = tokenStorage.token,
              let request = URLRequest.unsplash(path: path, token: token, method: method, queryItems: queryItems) else {
            throw NetworkError.invalidRequest
        }
        return try await withCheckedThrowingContinuation { continuation in
            URLSession.shared.objectTask(for: request) { (result: Result<T, NetworkError>) in
                continuation.resume(with: result)
            }.resume()
        }
    }
}
