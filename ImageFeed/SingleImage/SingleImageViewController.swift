import UIKit

final class SingleImageViewController: UIViewController {
    @IBOutlet private weak var scrollView: UIScrollView?
    @IBOutlet private weak var backButton: UIButton?
    private let imageView = UIImageView()
    private var viewportSize: CGSize = .zero

    var image: UIImage? {
        didSet {
            if isViewLoaded { displayImage() }
        }
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        setupBackButton()
        setupScrollView()
        displayImage()
    }

    private func setupBackButton() {
        guard let backButton else { return }
        backButton.layer.shadowColor = UIColor.black.cgColor
        backButton.layer.shadowOpacity = 0.75
        backButton.layer.shadowRadius = 2
        backButton.layer.shadowOffset = .zero
    }

    private func setupScrollView() {
        guard let scrollView else { return }
        scrollView.delegate = self
        scrollView.contentInsetAdjustmentBehavior = .never
        scrollView.addSubview(imageView)
    }

    private func displayImage() {
        imageView.image = image
        imageView.bounds = CGRect(origin: .zero, size: image?.size ?? .zero)
        viewportSize = .zero
        view.setNeedsLayout()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()

        guard let scrollView else { return }
        let size = scrollView.bounds.size
        guard size != viewportSize, size.width > 0, size.height > 0,
              let photoSize = image?.size, photoSize.width > 0, photoSize.height > 0 else { return }
        viewportSize = size

        let widthScale = size.width / photoSize.width
        let heightScale = size.height / photoSize.height
        let fillScale = max(widthScale, heightScale)
        scrollView.minimumZoomScale = min(widthScale, heightScale)
        scrollView.maximumZoomScale = fillScale * 3
        scrollView.zoomScale = fillScale
        scrollView.contentSize = imageView.frame.size
        centerImage()
        scrollView.contentOffset = CGPoint(
            x: (scrollView.contentSize.width - size.width) / 2,
            y: (scrollView.contentSize.height - size.height) / 2
        )
    }

    private func centerImage() {
        guard let scrollView else { return }
        let size = scrollView.bounds.size
        imageView.center = CGPoint(
            x: max(size.width, scrollView.contentSize.width) / 2,
            y: max(size.height, scrollView.contentSize.height) / 2
        )
    }

    @IBAction private func didTapBackButton() {
        dismiss(animated: true)
    }

    @IBAction private func didTapShareButton(_ sender: UIButton) {
        guard let image else { return }
        let activity = UIActivityViewController(activityItems: [image], applicationActivities: nil)
        activity.popoverPresentationController?.sourceView = sender
        activity.popoverPresentationController?.sourceRect = sender.bounds
        present(activity, animated: true)
    }
}

extension SingleImageViewController: UIScrollViewDelegate {
    func viewForZooming(in scrollView: UIScrollView) -> UIView? {
        imageView
    }

    func scrollViewDidZoom(_ scrollView: UIScrollView) {
        centerImage()
    }
}
