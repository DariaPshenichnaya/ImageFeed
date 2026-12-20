import Foundation

struct UrlsResult: Decodable {
    let thumb: URL
    let regular: URL?
    let full: URL
}

struct PhotoResult: Decodable {
    struct Links: Decodable {
        let html: URL?
        let downloadLocation: URL?

        private enum CodingKeys: String, CodingKey {
            case html
            case downloadLocation = "download_location"
        }
    }

    let id: String
    let width: Int
    let height: Int
    let createdAt: String?
    let description: String?
    let urls: UrlsResult
    let links: Links?
    let currentUserCollections: [PhotoCollection]?

    private enum CodingKeys: String, CodingKey {
        case id, width, height, description, urls, links
        case createdAt = "created_at"
        case currentUserCollections = "current_user_collections"
    }
}

struct Photo {
    let id: String
    let size: CGSize
    let createdAt: Date?
    let description: String?
    let thumbImageURL: URL
    let largeImageURL: URL
    let pageURL: URL?
    let downloadLocation: URL?
    var isLiked: Bool

    init(result: PhotoResult, dateFormatter: ISO8601DateFormatter) {
        id = result.id
        size = CGSize(width: result.width, height: result.height)
        createdAt = result.createdAt.flatMap { dateFormatter.date(from: $0) }
        description = result.description
        thumbImageURL = result.urls.regular ?? result.urls.thumb
        largeImageURL = result.urls.full
        pageURL = result.links?.html
        downloadLocation = result.links?.downloadLocation
        isLiked = result.currentUserCollections?.contains(where: \.isImageFeed) ?? false
    }
}
