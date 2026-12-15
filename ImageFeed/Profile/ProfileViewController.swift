import UIKit

final class ProfileViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()

        view.backgroundColor = UIColor(resource: .feedBackground)

        let avatar = UIImageView(image: UIImage(resource: .avatar))
        avatar.contentMode = .scaleAspectFill
        avatar.layer.cornerRadius = 35
        avatar.clipsToBounds = true

        let nameLabel = UILabel()
        nameLabel.text = "Екатерина Новикова"
        nameLabel.font = .boldSystemFont(ofSize: 23)
        nameLabel.textColor = .white

        let loginLabel = UILabel()
        loginLabel.text = "@ekaterina_nov"
        loginLabel.font = .systemFont(ofSize: 13)
        loginLabel.textColor = UIColor(red: 0.68, green: 0.69, blue: 0.71, alpha: 1)

        let bioLabel = UILabel()
        bioLabel.text = "Hello, world!"
        bioLabel.font = .systemFont(ofSize: 13)
        bioLabel.textColor = .white
        bioLabel.numberOfLines = 0

        let details = UIStackView(arrangedSubviews: [nameLabel, loginLabel, bioLabel])
        details.axis = .vertical
        details.spacing = 8

        let logoutButton = UIButton(type: .custom)
        logoutButton.setImage(UIImage(resource: .logout), for: .normal)
        logoutButton.accessibilityLabel = "Выйти из аккаунта"

        for subview in [avatar, details, logoutButton] {
            subview.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(subview)
        }

        let safeArea = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            avatar.topAnchor.constraint(equalTo: safeArea.topAnchor, constant: 32),
            avatar.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor, constant: 16),
            avatar.widthAnchor.constraint(equalToConstant: 70),
            avatar.heightAnchor.constraint(equalToConstant: 70),

            logoutButton.centerYAnchor.constraint(equalTo: avatar.centerYAnchor),
            logoutButton.trailingAnchor.constraint(equalTo: safeArea.trailingAnchor, constant: -12),
            logoutButton.widthAnchor.constraint(equalToConstant: 44),
            logoutButton.heightAnchor.constraint(equalToConstant: 44),

            details.topAnchor.constraint(equalTo: avatar.bottomAnchor, constant: 8),
            details.leadingAnchor.constraint(equalTo: avatar.leadingAnchor),
            details.trailingAnchor.constraint(equalTo: safeArea.trailingAnchor, constant: -16)
        ])
    }
}
