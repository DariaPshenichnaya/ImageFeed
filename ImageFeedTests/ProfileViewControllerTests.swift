import UIKit
import XCTest
@testable import ImageFeed

@MainActor
final class ProfileViewControllerTests: XCTestCase {
    func testDisplaysNameLoginAndBio() throws {
        let profile = Profile(username: "alice", firstName: " Alice ", lastName: "River", bio: "iOS")
        let controller = ProfileViewController(profile: profile)
        controller.loadViewIfNeeded()

        XCTAssertEqual(try label("profile.name", in: controller).text, "Alice River")
        XCTAssertEqual(try label("profile.login", in: controller).text, "@alice")
        let bio = try label("profile.bio", in: controller)
        XCTAssertEqual(bio.text, "iOS")
        XCTAssertFalse(bio.isHidden)
    }

    func testFallsBackToUsernameAndHidesEmptyBio() throws {
        for bio in [nil, ""] {
            let profile = Profile(username: "alice", firstName: nil, lastName: " ", bio: bio)
            let controller = ProfileViewController(profile: profile)
            controller.loadViewIfNeeded()

            XCTAssertEqual(try label("profile.name", in: controller).text, "alice")
            XCTAssertTrue(try label("profile.bio", in: controller).isHidden)
        }
    }

    func testNoProfileShowsPlaceholderWithoutPersonalData() throws {
        let controller = ProfileViewController(profile: nil)
        controller.loadViewIfNeeded()

        let avatar = try XCTUnwrap(controller.view.subviews.compactMap { $0 as? UIImageView }.first)
        XCTAssertNotNil(avatar.image)
        XCTAssertNil(try label("profile.name", in: controller).text)
        XCTAssertNil(try label("profile.login", in: controller).text)
    }

    private func label(_ id: String, in controller: ProfileViewController) throws -> UILabel {
        let labels = controller.view.subviews.flatMap(\.subviews).compactMap { $0 as? UILabel }
        return try XCTUnwrap(labels.first { $0.accessibilityIdentifier == id })
    }
}
