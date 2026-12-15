import UIKit

private final class PhotoGradientView: UIView {
    override class var layerClass: AnyClass { CAGradientLayer.self }

    override init(frame: CGRect) {
        super.init(frame: frame)
        guard let gradient = layer as? CAGradientLayer else { return }
        gradient.colors = [UIColor.clear.cgColor, UIColor.black.withAlphaComponent(0.42).cgColor]
        isUserInteractionEnabled = false
    }

    required init?(coder: NSCoder) { return nil }
}

final class ImagesListCell: UITableViewCell {
    static let reuseIdentifier = "ImagesListCell"

    var onLike: (() -> Void)?

    private let card = UIView()
    private let photoView = UIImageView()
    private let dateLabel = UILabel()
    private let likeButton = UIButton(type: .custom)
    private var aspectRatioConstraint: NSLayoutConstraint?

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)

        backgroundColor = .clear
        selectionStyle = .none
        card.backgroundColor = .secondarySystemBackground
        card.layer.cornerRadius = 16
        card.clipsToBounds = true
        photoView.contentMode = .scaleAspectFit
        dateLabel.font = .systemFont(ofSize: 13)
        dateLabel.textColor = .white
        dateLabel.shadowColor = .black.withAlphaComponent(0.6)
        dateLabel.shadowOffset = CGSize(width: 0, height: 1)
        let heart = UIImage(systemName: "heart.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 21))
        likeButton.setImage(heart, for: .normal)
        likeButton.layer.shadowColor = UIColor.black.cgColor
        likeButton.layer.shadowOpacity = 0.3
        likeButton.layer.shadowRadius = 2
        likeButton.layer.shadowOffset = CGSize(width: 0, height: 1)
        likeButton.addTarget(self, action: #selector(didTapLike), for: .touchUpInside)

        let gradient = PhotoGradientView()
        card.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(card)
        for subview in [photoView, gradient, dateLabel, likeButton] {
            subview.translatesAutoresizingMaskIntoConstraints = false
            card.addSubview(subview)
        }

        NSLayoutConstraint.activate([
            card.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            card.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            card.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 4),
            card.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -4),

            photoView.leadingAnchor.constraint(equalTo: card.leadingAnchor),
            photoView.trailingAnchor.constraint(equalTo: card.trailingAnchor),
            photoView.topAnchor.constraint(equalTo: card.topAnchor),
            photoView.bottomAnchor.constraint(equalTo: card.bottomAnchor),

            gradient.leadingAnchor.constraint(equalTo: card.leadingAnchor),
            gradient.trailingAnchor.constraint(equalTo: card.trailingAnchor),
            gradient.bottomAnchor.constraint(equalTo: card.bottomAnchor),
            gradient.heightAnchor.constraint(equalToConstant: 40),

            dateLabel.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 8),
            dateLabel.trailingAnchor.constraint(lessThanOrEqualTo: card.trailingAnchor, constant: -8),
            dateLabel.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -8),

            likeButton.topAnchor.constraint(equalTo: card.topAnchor),
            likeButton.trailingAnchor.constraint(equalTo: card.trailingAnchor),
            likeButton.widthAnchor.constraint(equalToConstant: 44),
            likeButton.heightAnchor.constraint(equalToConstant: 44)
        ])
    }

    required init?(coder: NSCoder) { return nil }

    func configure(photo: UIImage?, date: String, isLiked: Bool) {
        photoView.image = photo
        dateLabel.text = date
        setLiked(isLiked)

        let size = photo?.size ?? CGSize(width: 4, height: 3)
        aspectRatioConstraint?.isActive = false
        let constraint = photoView.heightAnchor.constraint(
            equalTo: photoView.widthAnchor,
            multiplier: size.height / size.width
        )
        constraint.priority = UILayoutPriority(999)
        constraint.isActive = true
        aspectRatioConstraint = constraint
    }

    func setLiked(_ isLiked: Bool) {
        likeButton.tintColor = isLiked
            ? UIColor(red: 0.96, green: 0.42, blue: 0.42, alpha: 1)
            : .white.withAlphaComponent(0.5)
        likeButton.accessibilityLabel = isLiked ? "Убрать лайк" : "Поставить лайк"
    }

    @objc private func didTapLike() {
        onLike?()
    }
}
