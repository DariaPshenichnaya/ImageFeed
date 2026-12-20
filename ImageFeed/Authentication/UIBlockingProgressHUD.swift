import ProgressHUD
import UIKit

@MainActor
final class UIBlockingProgressHUD {
    static func show(in view: UIView, blockWindow: Bool = true) {
        view.isUserInteractionEnabled = false
        ProgressHUD.colorBackground = .clear
        ProgressHUD.colorHUD = .white
        ProgressHUD.colorAnimation = UIColor(resource: .feedBackground)
        ProgressHUD.mediaSize = 25
        ProgressHUD.marginSize = 13
        ProgressHUD.animate(interaction: !blockWindow)
    }

    static func dismiss(in view: UIView) {
        ProgressHUD.dismiss()
        view.isUserInteractionEnabled = true
    }
}
