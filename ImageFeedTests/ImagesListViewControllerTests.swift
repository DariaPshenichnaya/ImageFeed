import UIKit
import XCTest
@testable import ImageFeed

@MainActor
final class ImagesListViewControllerTests: XCTestCase {
    // MARK: - Initial Loading Tests

    func testRequestsFirstPageAndRetriesAfterFailure() throws {
        // Given
        let sut = try makeSUT()
        XCTAssertEqual(sut.service.fetchNextPageCallCount, 1)
        XCTAssertTrue(sut.tableView.tableFooterView is UIActivityIndicatorView)
        sut.service.onPageFailure?()
        let retryButton = try XCTUnwrap(sut.tableView.tableFooterView as? UIButton)

        // When
        retryButton.sendActions(for: .touchUpInside)

        // Then
        XCTAssertEqual(sut.service.fetchNextPageCallCount, 2)
        XCTAssertTrue(sut.tableView.tableFooterView is UIActivityIndicatorView)
    }

    // MARK: - Pagination Tests

    func testDisplayingNonLastRowDoesNotRequestNextPage() throws {
        // Given
        let sut = try makeSUT()
        sut.service.simulatePageLoaded(with: ["1", "2"])

        // When
        displayRow(0, in: sut)

        // Then
        XCTAssertEqual(sut.tableView.numberOfRows(inSection: 0), 2)
        XCTAssertEqual(sut.service.fetchNextPageCallCount, 1)
    }

    func testDisplayingLastRowRequestsNextPage() throws {
        // Given
        let sut = try makeSUT()
        sut.service.simulatePageLoaded(with: ["1", "2"])

        // When
        displayRow(1, in: sut)

        // Then
        XCTAssertEqual(sut.service.fetchNextPageCallCount, 2)
    }

    func testDisplayingLastRowWithoutNextPageDoesNotRequestData() throws {
        // Given
        let sut = try makeSUT()
        sut.service.simulatePageLoaded(with: ["1", "2"])
        displayRow(1, in: sut)
        sut.service.hasNextPage = false
        sut.service.simulatePageLoaded(with: ["3"])

        // When
        displayRow(2, in: sut)

        // Then
        XCTAssertEqual(sut.tableView.numberOfRows(inSection: 0), 3)
        XCTAssertEqual(sut.service.fetchNextPageCallCount, 2)
        XCTAssertNil(sut.tableView.tableFooterView)
    }

    // MARK: - Empty State Tests

    func testEmptyLastPageShowsPlaceholder() throws {
        // Given
        let sut = try makeSUT()
        sut.service.hasNextPage = false

        // When
        sut.service.simulatePageLoaded(with: [])

        // Then
        XCTAssertEqual(sut.tableView.numberOfRows(inSection: 0), 0)
        XCTAssertNotNil((sut.tableView.backgroundView as? UIImageView)?.image)
        XCTAssertNil(sut.tableView.tableFooterView)
    }

    // MARK: - Helpers

    private typealias SUT = (
        controller: ImagesListViewController,
        service: ImageServiceSpy,
        tableView: UITableView
    )

    private func makeSUT() throws -> SUT {
        let service = ImageServiceSpy()
        let controller = ImagesListViewController(service: service)
        controller.loadViewIfNeeded()
        let tableView = try XCTUnwrap(controller.view.subviews.compactMap { $0 as? UITableView }.first)
        // Вызываем willDisplay вручную, независимо от высоты экрана симулятора.
        tableView.delegate = nil
        return (controller, service, tableView)
    }

    private func displayRow(_ row: Int, in sut: SUT) {
        sut.controller.tableView(sut.tableView, willDisplay: UITableViewCell(), forRowAt: IndexPath(row: row, section: 0))
    }
}
