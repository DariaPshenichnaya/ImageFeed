import UIKit

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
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
