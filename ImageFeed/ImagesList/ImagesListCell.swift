import Kingfisher
import UIKit

final class PhotoGradientView: UIView {
    override class var layerClass: AnyClass { CAGradientLayer.self }

    override func awakeFromNib() {
        super.awakeFromNib()
        guard let gradient = layer as? CAGradientLayer else { return }
        let color = UIColor(resource: .feedBackground)
        gradient.colors = [color.withAlphaComponent(0).cgColor, color.withAlphaComponent(0.2).cgColor]
        gradient.endPoint = CGPoint(x: 0.5, y: 0.54)
    }
}

final class ImagesListCell: UITableViewCell {
    static let reuseIdentifier = "ImagesListCell"

    @IBOutlet private weak var card: UIView!
    @IBOutlet private weak var photoView: UIImageView!
    @IBOutlet private weak var gradient: PhotoGradientView!
    @IBOutlet private weak var dateLabel: UILabel!
    @IBOutlet private weak var likeButton: UIButton!

    var onLike: (() -> Void)?
    private var aspectRatioConstraint: NSLayoutConstraint?

    override func awakeFromNib() {
        super.awakeFromNib()
        card.layer.cornerRadius = 16
        photoView.kf.indicatorType = .activity
        likeButton.accessibilityIdentifier = "feed.like"
        likeButton.setImage(UIImage(resource: .noLike), for: .normal)
        likeButton.setImage(UIImage(resource: .like), for: .selected)
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        photoView.kf.cancelDownloadTask()
        photoView.image = nil
        dateLabel.text = nil
        onLike = nil
    }

    func configure(photo: Photo, date: String?) {
        accessibilityIdentifier = "feed.photo.\(photo.id)"
        setPhotoDetailsHidden(true)
        dateLabel.text = date
        setIsLiked(photo.isLiked)

        let size = photo.size
        let ratio = size.width > 0 && size.height > 0 ? size.height / size.width : 0.75
        aspectRatioConstraint?.isActive = false
        let constraint = photoView.heightAnchor.constraint(equalTo: photoView.widthAnchor, multiplier: ratio)
        constraint.priority = UILayoutPriority(999)
        constraint.isActive = true
        aspectRatioConstraint = constraint

        photoView.contentMode = .scaleAspectFill
        photoView.accessibilityLabel = photo.description
        photoView.kf.setImage(with: photo.thumbImageURL) { [weak self] result in
            guard let self else { return }
            switch result {
            case .success:
                setPhotoDetailsHidden(false)
            case .failure(let error):
                guard !error.isTaskCancelled, !error.isNotCurrentTask else { return }
                photoView.contentMode = .center
                photoView.image = UIImage(resource: .photoPlaceholder)
                print("[ImagesListCell.configure]: Kingfisher \(error.errorCode) - photo=\(photo.id)")
            }
        }
    }

    private func setPhotoDetailsHidden(_ hidden: Bool) {
        gradient.isHidden = hidden
        dateLabel.isHidden = hidden
        likeButton.isHidden = hidden
    }

    func setIsLiked(_ isLiked: Bool) {
        likeButton.isSelected = isLiked
        likeButton.accessibilityLabel = isLiked ? "Убрать лайк" : "Поставить лайк"
    }

    @IBAction private func didTapLike(_ sender: UIButton) {
        onLike?()
    }
}
