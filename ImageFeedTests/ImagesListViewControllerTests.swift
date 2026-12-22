import UIKit
import XCTest
@testable import ImageFeed

@MainActor
final class ImagesListViewControllerTests: XCTestCase {
    func testRequestsFirstPageAndRetriesAfterFailure() throws {
        let service = ImageServiceSpy()
        let controller = ImagesListViewController(service: service)
        let table = try tableView(in: controller)
        XCTAssertEqual(service.requests, 1)
        XCTAssertTrue(table.tableFooterView is UIActivityIndicatorView)

        service.onPageFailure?()
        let retry = try XCTUnwrap(table.tableFooterView as? UIButton)
        retry.sendActions(for: .touchUpInside)

        XCTAssertEqual(service.requests, 2)
        XCTAssertTrue(table.tableFooterView is UIActivityIndicatorView)
    }

    func testOnlyLastRowTriggersNextPageAndStopsAtEnd() throws {
        let service = ImageServiceSpy()
        let controller = ImagesListViewController(service: service)
        let table = try tableView(in: controller)
        let cell = UITableViewCell()
        // Вызываем willDisplay вручную, независимо от высоты экрана симулятора.
        table.delegate = nil

        try service.append(["1", "2"])
        XCTAssertEqual(table.numberOfRows(inSection: 0), 2)
        controller.tableView(table, willDisplay: cell, forRowAt: IndexPath(row: 0, section: 0))
        XCTAssertEqual(service.requests, 1)
        controller.tableView(table, willDisplay: cell, forRowAt: IndexPath(row: 1, section: 0))
        XCTAssertEqual(service.requests, 2)

        service.hasNextPage = false
        try service.append(["3"])
        XCTAssertEqual(table.numberOfRows(inSection: 0), 3)
        controller.tableView(table, willDisplay: cell, forRowAt: IndexPath(row: 2, section: 0))
        XCTAssertEqual(service.requests, 2)
        XCTAssertNil(table.tableFooterView)
    }

    func testEmptyLastPageShowsPlaceholder() throws {
        let service = ImageServiceSpy()
        let controller = ImagesListViewController(service: service)
        let table = try tableView(in: controller)

        service.hasNextPage = false
        try service.append([])

        XCTAssertEqual(table.numberOfRows(inSection: 0), 0)
        XCTAssertNotNil((table.backgroundView as? UIImageView)?.image)
        XCTAssertNil(table.tableFooterView)
    }

    private func tableView(in controller: ImagesListViewController) throws -> UITableView {
        controller.loadViewIfNeeded()
        return try XCTUnwrap(controller.view.subviews.compactMap { $0 as? UITableView }.first)
    }
}

@MainActor
private final class ImageServiceSpy: NSObject, ImagesListServiceProtocol {
    var photos: [Photo] = []
    var hasNextPage = true
    var onPageFailure: (() -> Void)?
    var requests = 0

    func fetchPhotosNextPage() { requests += 1 }
    func changeLike(photoID: String, isLiked: Bool) async throws {}
    func trackDownload(of photo: Photo) {}

    func append(_ ids: [String]) throws {
        let url = Bundle.main.bundleURL.appendingPathComponent("missing.jpg")
        let urls = UrlsResult(thumb: url, regular: nil, full: url)
        for id in ids {
            let result = PhotoResult(
                id: id, width: 300, height: 200, createdAt: nil, description: nil,
                urls: urls, links: nil, currentUserCollections: nil
            )
            photos.append(Photo(result: result, dateFormatter: ISO8601DateFormatter()))
        }
        NotificationCenter.default.post(name: ImagesListService.didChangeNotification, object: self)
    }
}
