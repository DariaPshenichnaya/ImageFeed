import UIKit
import XCTest
@testable import ImageFeed

@MainActor
final class ProfileViewControllerTests: XCTestCase {
    // MARK: - Profile Tests

    func testDisplaysNameLoginAndBio() throws {
        // Given
        let profile = Profile(username: "alice", firstName: " Alice ", lastName: "River", bio: "iOS")
        let sut = ProfileViewController(profile: profile)

        // When
        sut.loadViewIfNeeded()

        // Then
        XCTAssertEqual(try findLabel(withIdentifier: AccessibilityID.name, in: sut).text, "Alice River")
        XCTAssertEqual(try findLabel(withIdentifier: AccessibilityID.login, in: sut).text, "@alice")
        let bioLabel = try findLabel(withIdentifier: AccessibilityID.bio, in: sut)
        XCTAssertEqual(bioLabel.text, "iOS")
        XCTAssertFalse(bioLabel.isHidden)
    }

    func testFallsBackToUsernameAndHidesEmptyBio() throws {
        for bio in [nil, ""] {
            // Given
            let profile = Profile(username: "alice", firstName: nil, lastName: " ", bio: bio)
            let sut = ProfileViewController(profile: profile)

            // When
            sut.loadViewIfNeeded()

            // Then
            XCTAssertEqual(try findLabel(withIdentifier: AccessibilityID.name, in: sut).text, "alice")
            XCTAssertTrue(try findLabel(withIdentifier: AccessibilityID.bio, in: sut).isHidden)
        }
    }

    func testNoProfileShowsPlaceholderWithoutPersonalData() throws {
        // Given
        let sut = ProfileViewController(profile: nil)

        // When
        sut.loadViewIfNeeded()

        // Then
        let avatarImageView = try XCTUnwrap(sut.view.subviews.compactMap { $0 as? UIImageView }.first)
        XCTAssertNotNil(avatarImageView.image)
        XCTAssertNil(try findLabel(withIdentifier: AccessibilityID.name, in: sut).text)
        XCTAssertNil(try findLabel(withIdentifier: AccessibilityID.login, in: sut).text)
    }

    // MARK: - Accessibility Identifiers

    private enum AccessibilityID {
        static let name = "profile.name"
        static let login = "profile.login"
        static let bio = "profile.bio"
    }

    // MARK: - Helpers

    private func findLabel(withIdentifier identifier: String, in sut: ProfileViewController) throws -> UILabel {
        let labels = sut.view.subviews.flatMap(\.subviews).compactMap { $0 as? UILabel }
        return try XCTUnwrap(labels.first { $0.accessibilityIdentifier == identifier })
    }
}
