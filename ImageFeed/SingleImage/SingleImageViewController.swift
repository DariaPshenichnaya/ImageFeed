import Kingfisher
import UIKit

final class SingleImageViewController: UIViewController {
    var onDownload: (() -> Void)?

    private let photo: Photo
    private let imageView = UIImageView()
    private let zoomView = UIView()
    private let scrollView = UIScrollView()
    private let backButton = UIButton(type: .custom)
    private let shareButton = UIButton(type: .custom)
    private var viewportSize: CGSize = .zero
    private var isLoading = false

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    init(photo: Photo) {
        self.photo = photo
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

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if imageView.image == nil && !isLoading {
            loadImage()
        }
    }

    private func loadImage() {
        isLoading = true
        imageView.image = nil
        UIBlockingProgressHUD.show(in: scrollView, blockWindow: false)
        imageView.kf.setImage(with: photo.largeImageURL) { [weak self] result in
            guard let self, self.isLoading else { return }
            self.isLoading = false
            UIBlockingProgressHUD.dismiss(in: self.scrollView)
            switch result {
            case .success(let value):
                self.shareButton.isEnabled = true
                self.imageView.frame = CGRect(origin: .zero, size: value.image.size)
                self.zoomView.frame = self.imageView.frame
                self.updateZoom()
            case .failure(let error):
                print("[SingleImageViewController.loadImage]: Kingfisher \(error.errorCode)")
                self.showImageError()
            }
        }
    }

    private func showImageError() {
        imageView.image = UIImage(resource: .photoPlaceholder)
        imageView.sizeToFit()
        zoomView.frame = imageView.frame
        centerImage()
        let alert = UIAlertController(
            title: "Не удалось загрузить фото",
            message: "Попробовать ещё раз?",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Отмена", style: .cancel))
        alert.addAction(UIAlertAction(title: "Повторить", style: .default) { [weak self] _ in
            self?.loadImage()
        })
        present(alert, animated: true)
    }

    private func setupScrollView() {
        scrollView.accessibilityIdentifier = "photo.scroll"
        scrollView.delegate = self
        scrollView.contentInsetAdjustmentBehavior = .never
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.showsVerticalScrollIndicator = false
        scrollView.addSubview(zoomView)
        zoomView.addSubview(imageView)
        let rotation = UIRotationGestureRecognizer(target: self, action: #selector(rotateImage(_:)))
        rotation.delegate = self
        scrollView.addGestureRecognizer(rotation)
    }

    private func setupButtons() {
        backButton.setImage(UIImage(resource: .back), for: .normal)
        backButton.accessibilityLabel = "Назад"
        backButton.accessibilityIdentifier = "photo.back"
        backButton.addTarget(self, action: #selector(didTapBackButton), for: .touchUpInside)

        shareButton.setImage(UIImage(resource: .share), for: .normal)
        shareButton.isEnabled = false
        shareButton.accessibilityLabel = "Поделиться"
        shareButton.accessibilityIdentifier = "photo.share"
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
        updateZoom()
    }

    private func updateZoom() {
        let size = scrollView.bounds.size
        let photoSize = zoomView.bounds.size
        guard shareButton.isEnabled, size != viewportSize, size.width > 0, size.height > 0,
              photoSize.width > 0, photoSize.height > 0 else { return }
        viewportSize = size

        let widthScale = size.width / photoSize.width
        let heightScale = size.height / photoSize.height
        let fillScale = max(widthScale, heightScale)
        scrollView.minimumZoomScale = min(widthScale, heightScale)
        scrollView.maximumZoomScale = fillScale * 3
        scrollView.zoomScale = fillScale
        scrollView.contentSize = zoomView.frame.size
        centerImage()
        scrollView.contentOffset = CGPoint(
            x: (scrollView.contentSize.width - size.width) / 2,
            y: (scrollView.contentSize.height - size.height) / 2
        )
    }

    private func centerImage() {
        let size = scrollView.bounds.size
        zoomView.center = CGPoint(
            x: max(size.width, scrollView.contentSize.width) / 2,
            y: max(size.height, scrollView.contentSize.height) / 2
        )
    }

    @objc private func rotateImage(_ gesture: UIRotationGestureRecognizer) {
        guard shareButton.isEnabled, gesture.state == .changed else { return }
        // UIScrollView масштабирует контейнер, поворот применяется только к снимку.
        let oldSize = scrollView.contentSize
        imageView.transform = imageView.transform.rotated(by: gesture.rotation)
        gesture.rotation = 0
        zoomView.bounds.size = imageView.frame.size
        imageView.center = CGPoint(x: zoomView.bounds.midX, y: zoomView.bounds.midY)
        let size = zoomView.frame.size
        let offset = scrollView.contentOffset
        scrollView.contentSize = size
        centerImage()
        scrollView.contentOffset = CGPoint(
            x: max(0, min(size.width - viewportSize.width, offset.x + (size.width - oldSize.width) / 2)),
            y: max(0, min(size.height - viewportSize.height, offset.y + (size.height - oldSize.height) / 2))
        )
    }

    @objc private func didTapBackButton() {
        if isLoading {
            isLoading = false
            imageView.kf.cancelDownloadTask()
            UIBlockingProgressHUD.dismiss(in: scrollView)
        }
        dismiss(animated: true)
    }

    @objc private func didTapShareButton(_ sender: UIButton) {
        guard let image = imageView.image else { return }
        var items: [Any] = [image]
        if let pageURL = photo.pageURL {
            items.append(pageURL)
        }
        let activity = UIActivityViewController(activityItems: items, applicationActivities: nil)
        activity.completionWithItemsHandler = { [weak self] type, completed, _, _ in
            if completed, type == .saveToCameraRoll {
                self?.onDownload?()
            }
        }
        activity.popoverPresentationController?.sourceView = sender
        activity.popoverPresentationController?.sourceRect = sender.bounds
        present(activity, animated: true)
    }
}

extension SingleImageViewController: UIGestureRecognizerDelegate {
    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        otherGestureRecognizer === scrollView.pinchGestureRecognizer
    }
}

extension SingleImageViewController: UIScrollViewDelegate {
    func viewForZooming(in scrollView: UIScrollView) -> UIView? {
        shareButton.isEnabled ? zoomView : nil
    }

    func scrollViewDidZoom(_ scrollView: UIScrollView) {
        scrollView.accessibilityValue = "\(Int((scrollView.zoomScale * 100).rounded()))%"
        centerImage()
    }
}
