# Applications CGT Daher pour Android et iPhone

Les deux applications ouvrent cgt-daher.fr en plein écran. Ce qui est publié sur le site y arrive aussitôt, sans repasser par les magasins.

- **android/** : enveloppe officielle de Google pour un site (Trusted Web Activity). Vise Android 16. Aucune autorisation demandée à l'installation.
- **iphone/** : application écrite en Swift. Elle ajoute le numériseur de documents d'Apple pour la fiche de paie, l'impression, le partage, les raccourcis de l'icône et un écran « Pas de réseau ».
- **.github/workflows/fabriquer.yml** : construit les deux en ligne, sans Mac et sans rien installer. L'application iPhone y est aussi ouverte et photographiée.
- **site/.well-known/** : deux fichiers à poser sur le site quand les comptes existent. Ils prouvent que l'application et le site sont à la même organisation.

Identifiant définitif des deux applications : `fr.cgtdaher.app`. Il ne pourra plus changer après la première mise en ligne.

État au 26 décembre 2026 : version 1.0 publiée sur l’App Store le 25 décembre. Version 1.1 : plein écran, le bandeau rouge monte sous l’heure et la batterie.

À ne jamais mettre dans ce dossier : la clé de signature Android, un mot de passe, un certificat Apple.
