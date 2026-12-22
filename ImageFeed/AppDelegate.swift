import UIKit

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
#if DEBUG && targetEnvironment(simulator)
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        guard AuthConfiguration.testPort != nil else { return true }
        let storage = OAuth2TokenStorage()
        if ProcessInfo.processInfo.arguments.contains("-signedIn") {
            _ = storage.save("fixture-token")
        } else if storage.token != nil {
            storage.clear()
        }
        return true
    }
#endif

    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(
            name: "Default Configuration",
            sessionRole: connectingSceneSession.role
        )
        configuration.sceneClass = UIWindowScene.self
        configuration.delegateClass = SceneDelegate.self
        var userInfo = connectingSceneSession.userInfo ?? [:]
        userInfo[SceneDelegate.rootControllerKey] = SplashViewController()
        connectingSceneSession.userInfo = userInfo
        return configuration
    }
}
