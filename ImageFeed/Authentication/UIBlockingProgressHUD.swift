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

        // ProgressHUD 14 creates its panel asynchronously and has no public corner radius setting.
        DispatchQueue.main.async {
            let side = ProgressHUD.mediaSize + 2 * ProgressHUD.marginSize
            guard let panel = ProgressHUD.window.subviews.last?.subviews.first as? UIVisualEffectView,
                  panel.bounds.size == CGSize(width: side, height: side),
                  panel.contentView.backgroundColor == .white else { return }
            panel.layer.cornerRadius = 8
        }
    }

    static func dismiss(in view: UIView) {
        ProgressHUD.dismiss()
        view.isUserInteractionEnabled = true
    }
}
