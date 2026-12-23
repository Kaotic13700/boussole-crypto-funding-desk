import UIKit

/// Premier lancement sans réseau : un message clair et un bouton, plutôt qu'une page blanche.
final class EcranPanne: UIViewController {
    private let reessayer: () -> Void
    init(_ reessayer: @escaping () -> Void) { self.reessayer = reessayer; super.init(nibName: nil, bundle: nil) }
    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(named: "Fond")
        let logo = UIImageView(image: UIImage(named: "LogoLancement"))
        logo.contentMode = .scaleAspectFit
        logo.isAccessibilityElement = false
        let titre = texte("Pas de réseau", .title1), detail = texte("Ouvrez l’application une première fois avec du réseau. Ensuite, elle marche aussi sans connexion.", .body)
        var style = UIButton.Configuration.filled()
        style.title = "Réessayer"
        style.baseBackgroundColor = .white
        style.baseForegroundColor = UIColor(named: "Fond")
        style.contentInsets = NSDirectionalEdgeInsets(top: 14, leading: 28, bottom: 14, trailing: 28)
        let bouton = UIButton(configuration: style, primaryAction: UIAction { [weak self] _ in self?.reessayer() })
        let pile = UIStackView(arrangedSubviews: [logo, titre, detail, bouton])
        pile.axis = .vertical
        pile.alignment = .center
        pile.spacing = 18
        pile.setCustomSpacing(34, after: logo)
        pile.setCustomSpacing(30, after: detail)
        pile.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(pile)
        NSLayoutConstraint.activate([
            pile.centerYAnchor.constraint(equalTo: view.centerYAnchor), pile.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            pile.widthAnchor.constraint(lessThanOrEqualToConstant: 440), pile.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 28),
            logo.heightAnchor.constraint(equalToConstant: 130),
        ])
    }

    private func texte(_ contenu: String, _ style: UIFont.TextStyle) -> UILabel {
        let e = UILabel()
        e.text = contenu
        e.font = .preferredFont(forTextStyle: style)
        e.adjustsFontForContentSizeCategory = true
        e.textColor = .white
        e.textAlignment = .center
        e.numberOfLines = 0
        return e
    }
}
