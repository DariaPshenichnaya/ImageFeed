import Foundation

struct PhotoCollection: Decodable {
    static let title = "ImageFeed"
    static let description = "Избранные фотографии из приложения ImageFeed"

    let id: String
    let isPrivate: Bool?
    let isImageFeed: Bool

    private enum CodingKeys: String, CodingKey {
        case id, title, description
        case isPrivate = "private"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        // У старых коллекций Unsplash идентификатор может быть числом.
        if let string = try? container.decode(String.self, forKey: .id) {
            id = string
        } else {
            id = String(try container.decode(Int.self, forKey: .id))
        }
        let title = try container.decodeIfPresent(String.self, forKey: .title)
        let description = try container.decodeIfPresent(String.self, forKey: .description)
        // В сокращённом объекте из current_user_collections поле private может отсутствовать.
        isPrivate = try container.decodeIfPresent(Bool.self, forKey: .isPrivate)
        isImageFeed = title == Self.title && description == Self.description && isPrivate != false
    }
}
