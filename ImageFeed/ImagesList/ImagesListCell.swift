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
    @IBOutlet private weak var dateLabel: UILabel!
    @IBOutlet private weak var likeButton: UIButton!

    var onLike: (() -> Void)?
    private var aspectRatioConstraint: NSLayoutConstraint?

    override func awakeFromNib() {
        super.awakeFromNib()
        card.layer.cornerRadius = 16
        photoView.kf.indicatorType = .activity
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
            guard case .failure(let error) = result,
                  !error.isTaskCancelled, !error.isNotCurrentTask else { return }
            self?.photoView.contentMode = .center
            self?.photoView.image = UIImage(resource: .photoPlaceholder)
            print("[ImagesListCell.configure]: Kingfisher \(error.errorCode) - photo=\(photo.id)")
        }
    }

    func setIsLiked(_ isLiked: Bool) {
        likeButton.isSelected = isLiked
        likeButton.accessibilityLabel = isLiked ? "Убрать лайк" : "Поставить лайк"
    }

    @IBAction private func didTapLike(_ sender: UIButton) {
        onLike?()
    }
}
