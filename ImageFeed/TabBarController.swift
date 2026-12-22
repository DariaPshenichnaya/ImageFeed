import UIKit

final class TabBarController: UITabBarController {
    override func awakeFromNib() {
        super.awakeFromNib()

        let feed = ImagesListViewController(service: ImagesListService())
        feed.tabBarItem = UITabBarItem(title: nil, image: UIImage(resource: .feedTab), tag: 0)
        feed.tabBarItem.accessibilityLabel = "Лента"

        let profile = ProfileViewController(profile: ProfileService.shared.profile)
        profile.tabBarItem = UITabBarItem(title: nil, image: UIImage(resource: .profileTab), tag: 1)
        profile.tabBarItem.accessibilityLabel = "Профиль"

        viewControllers = [feed, profile]
        for item in tabBar.items ?? [] {
            item.imageInsets = UIEdgeInsets(top: 6, left: 0, bottom: -6, right: 0)
        }
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor(resource: .feedBackground)
        tabBar.standardAppearance = appearance
        tabBar.scrollEdgeAppearance = appearance
        tabBar.tintColor = .white
        tabBar.unselectedItemTintColor = .white.withAlphaComponent(0.5)
    }
}
