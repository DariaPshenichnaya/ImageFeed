import UIKit

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    static let rootControllerKey = "ImageFeed.initialRootController"
    var window: UIWindow?

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: windowScene)
        // При восстановлении сцены UIKit может пропустить создание новой конфигурации.
        let root = session.userInfo?[Self.rootControllerKey] as? SplashViewController
        session.userInfo?.removeValue(forKey: Self.rootControllerKey)
        window.rootViewController = root ?? SplashViewController()
        self.window = window
        window.makeKeyAndVisible()
    }
}
