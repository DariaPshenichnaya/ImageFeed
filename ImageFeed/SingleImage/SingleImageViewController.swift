import UIKit

final class SingleImageViewController: UIViewController {
    private let image: UIImage
    private let imageView = UIImageView()
    private let scrollView = UIScrollView()
    private let backButton = UIButton(type: .custom)
    private let shareButton = UIButton(type: .custom)
    private var viewportSize: CGSize = .zero

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    init(image: UIImage) {
        self.image = image
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        return nil
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        setupScrollView()
        setupButtons()
        setupLayout()
    }

    private func setupScrollView() {
        scrollView.delegate = self
        scrollView.contentInsetAdjustmentBehavior = .never
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.showsVerticalScrollIndicator = false
        imageView.image = image
        imageView.frame = CGRect(origin: .zero, size: image.size)
        scrollView.addSubview(imageView)
    }

    private func setupButtons() {
        backButton.setImage(UIImage(resource: .back), for: .normal)
        backButton.accessibilityLabel = "Назад"
        backButton.addTarget(self, action: #selector(didTapBackButton), for: .touchUpInside)

        shareButton.setImage(UIImage(resource: .share), for: .normal)
        shareButton.accessibilityLabel = "Поделиться"
        shareButton.addTarget(self, action: #selector(didTapShareButton(_:)), for: .touchUpInside)
    }

    private func setupLayout() {
        for subview in [scrollView, backButton, shareButton] {
            subview.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(subview)
        }
        let safeArea = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            backButton.topAnchor.constraint(equalTo: safeArea.topAnchor),
            backButton.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor),
            backButton.widthAnchor.constraint(equalToConstant: 44),
            backButton.heightAnchor.constraint(equalToConstant: 44),

            shareButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            shareButton.bottomAnchor.constraint(equalTo: safeArea.bottomAnchor, constant: -17),
            shareButton.widthAnchor.constraint(equalToConstant: 50),
            shareButton.heightAnchor.constraint(equalToConstant: 50)
        ])
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()

        let size = scrollView.bounds.size
        let photoSize = image.size
        guard size != viewportSize, size.width > 0, size.height > 0,
              photoSize.width > 0, photoSize.height > 0 else { return }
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
        let size = scrollView.bounds.size
        imageView.center = CGPoint(
            x: max(size.width, scrollView.contentSize.width) / 2,
            y: max(size.height, scrollView.contentSize.height) / 2
        )
    }

    @objc private func didTapBackButton() {
        dismiss(animated: true)
    }

    @objc private func didTapShareButton(_ sender: UIButton) {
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
