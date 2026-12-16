import UIKit

final class SplashViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()

        view.backgroundColor = UIColor(resource: .feedBackground)
        let launchScreen = UIStoryboard(name: "LaunchScreen", bundle: nil)
        guard let launch = launchScreen.instantiateInitialViewController() else {
            print("[Splash] Missing launch screen")
            return
        }
        addChild(launch)
        launch.view.frame = view.bounds
        launch.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(launch.view)
        launch.didMove(toParent: self)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)

        guard let window = view.window else { return }
        if OAuth2TokenStorage().token != nil {
            Self.showGallery(in: window)
        } else {
            let auth = AuthViewController()
            auth.onSuccess = { [weak window] in
                guard let window else { return }
                SplashViewController.showGallery(in: window)
            }
            window.rootViewController = auth
        }
    }

    private static func showGallery(in window: UIWindow) {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        guard let gallery = storyboard.instantiateInitialViewController() else {
            print("[Splash] Missing gallery controller")
            return
        }
        window.rootViewController = gallery
    }
}
