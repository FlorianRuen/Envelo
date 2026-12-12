<div align="center">

<!-- The logo is rendered from the app's code (spec 0005, docs/screenshots/README.md). -->
<h1>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/brand/wordmark-dark.png">
    <img src="docs/brand/wordmark-light.png" height="64" alt="Envelo">
  </picture>
</h1>

**Budget par enveloppes, open source. Hors ligne, sans compte, sans pistage.**

<sub><a href="README.md">English</a> · <b>Français</b></sub>

</div>

> [!NOTE]
> Envelo est en début de développement. La phase 1 (application Android hors
> ligne) est terminée, mais il n'y a pas encore de version stable. Voir la
> [feuille de route](docs/ROADMAP.md).

<!-- Screenshots rendered by CI from the app (docs/screenshots/README.md). -->
<table>
  <tr>
    <td align="center" valign="top" width="20%">
      <img src="docs/screenshots/fr/light/home.png" width="160" alt="Écran d'accueil"><br>
      <sub>Accueil : ce qui reste, au total et par enveloppe</sub>
    </td>
    <td align="center" valign="top" width="20%">
      <img src="docs/screenshots/fr/light/envelopes.png" width="160" alt="Liste des enveloppes"><br>
      <sub>Des enveloppes qui se renouvellent à chaque période</sub>
    </td>
    <td align="center" valign="top" width="20%">
      <img src="docs/screenshots/fr/light/add-expense.png" width="160" alt="Ajout d'une dépense"><br>
      <sub>Une dépense en quelques secondes</sub>
    </td>
    <td align="center" valign="top" width="20%">
      <img src="docs/screenshots/fr/light/recurring.png" width="160" alt="Paiements récurrents"><br>
      <sub>Les abonnements prélevés automatiquement</sub>
    </td>
    <td align="center" valign="top" width="20%">
      <img src="docs/screenshots/fr/dark/home.png" width="160" alt="Écran d'accueil en thème sombre">
    </td>
  </tr>
</table>

## Ce que fait Envelo

Envelo vous aide à donner un rôle à chaque euro, sans corvée.

- **Votre budget, défini une seule fois.** Saisissez les revenus du foyer et
  répartissez-les en enveloppes : 800 € de loyer, 200 € de courses, 150 € de
  sorties, 100 € d'abonnements TV… Les enveloppes se renouvellent seules à
  chaque période : les montants alloués restent, les dépenses repartent de
  zéro.
- **Votre période, votre jour de paie.** Une période commence le 1er du mois
  ou le jour où vous êtes payé.
- **Abonnements automatiques.** Netflix le 5, la salle de sport le 10 : les
  prélèvements récurrents sont déduits de leur enveloppe à leur date, et
  apparaissent « à venir » d'ici là.
- **Une dépense saisie en quelques secondes.** Montant, enveloppe, c'est fait.
- **Ce qu'il vous reste, en un coup d'œil.** Au total, par enveloppe, et par
  jour jusqu'à la prochaine période sur l'écran de chaque enveloppe.
- **Thèmes clair et sombre**, français et anglais, euros et dollars.
- **Vos données restent les vôtres.** Tout fonctionne hors ligne.
  Synchronisation facultative entre téléphone et ordinateur via votre propre
  Google Drive, chiffrée de bout en bout (prévue en phase 2).

## Plateformes

Android d'abord. Linux, Windows, macOS et le web partagent le même code et
suivront. iOS est envisageable plus tard.

## Installation

Une fois publié, Envelo pour Android sera disponible sur
[GitHub Releases](https://github.com/FlorianRuen/Envelo/releases) :
téléchargez `envelo-<version>-arm64-v8a.apk`, ou l'APK `universal` en cas de
doute. L'application propose ensuite elle-même ses mises à jour. Vous pouvez
aussi suivre les versions avec
[Obtainium](https://github.com/ImranR98/Obtainium), en lui donnant l'adresse
de ce dépôt.

## Documentation

- [Guide d'utilisation](docs/USER_GUIDE.fr.md)
- [Feuille de route](docs/ROADMAP.md)
- [Décisions d'architecture](docs/adr/README.md) (en anglais)
- [Contribuer](CONTRIBUTING.md) (en anglais)

## Licence

Envelo est un logiciel libre, distribué sous
[licence publique générale GNU v3.0](LICENSE) (`GPL-3.0-only`).
