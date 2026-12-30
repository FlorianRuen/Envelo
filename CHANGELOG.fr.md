# Nouveautés

Ce qui change dans chaque version d'Envelo, écrit pour les personnes qui
l'utilisent. L'app affiche la partie d'une version avant la mise à jour,
dans « Nouveautés ». En anglais : [CHANGELOG.md](CHANGELOG.md).

Comment le remplir (voir [CONTRIBUTING.md](CONTRIBUTING.md#changelog)) : une
pull request qui change ce que les gens voient ou font ajoute une puce sous
« Pas encore publié », dans ce fichier et dans `CHANGELOG.md`. Du texte
simple et du `**gras**` seulement. Les corrections commencent par
« Correction : ». Le titre de chaque version est écrit quand la version est
préparée, en minuscule : il suit « Envelo X.Y.Z : » dans les notes.

## Pas encore publié

- **La recherche de mises à jour seulement si vous le voulez** : Envelo n’interroge plus GitHub sans vous l’avoir demandé. Sur une nouvelle installation, la dernière diapositive d’introduction pose la question : **Pas maintenant** ou **Activer**. **Réglages → Mises à jour → Vérifier automatiquement** le change à tout moment, et **Rechercher** vérifie toujours une fois. Vous utilisez déjà Envelo ? Rien ne change pour vous : la vérification automatique reste activée, et l’interrupteur la désactive.

## 0.7.0 (2026-12-12)

un accueil et des cartes plus clairs, toutes les enveloppes dans l’import, et les paiements en plusieurs fois

- **Un accueil et des cartes d’enveloppe plus clairs** : la carte de l’accueil dit ce qui est dépensé, ce qui est à venir et le total des enveloppes (« 1 333,29 € dépensés · 26,98 € à venir », « sur 1 445,00 € dans les enveloppes »), puis vos revenus et ce qui reste à allouer (« Revenus 2 400,00 € · 955,00 € à allouer ») ; les tuiles Par jour et À allouer disparaissent, et l’écran de chaque enveloppe montre à la place ce qui reste pour chaque jour (« Reste 41,60 € pour 20 jours, soit environ 2,08 € par jour »). Les cartes et la liste des enveloppes disent « Reste 41,60 € » ou « 22,50 € de trop », et chaque barre montre maintenant ce qui reste, avec les prélèvements à venir en plus clair. Les prélèvements récurrents ne rendent plus une enveloppe « Bientôt à sec » : seul ce que vous dépensez vous-même compte, face à ce qui reste une fois ces prélèvements mis de côté ; une enveloppe calibrée pour ses abonnements reste dans les clous, et les notifications de prélèvement ne finissent plus par « à 88 % ».
- **Toutes les enveloppes dans l’import, et seulement celles que vous utilisez sur l’accueil** : quand vous placez une ligne ou un bénéficiaire d’un relevé bancaire, toutes les enveloppes sont proposées, Automobile, Maison ou Emprunts et crédits comprises même avant qu’une ligne y aille (celles qui sont utilisées d’abord, les autres sous « Sans plafond »). Le démarrage rapide n’a plus d’interrupteurs : toutes les enveloppes proposées sont créées, à 0 € comprises, et les nouvelles enveloppes de l’import n’ont plus de case à cocher. L’accueil ne montre que les enveloppes qui ont un montant, une dépense ou un prélèvement à venir sur la période, et Divers ; les enveloppes listent les autres sous « Sans plafond », et l’ajout d’une dépense les propose après les autres. Un bénéficiaire qui est un prélèvement récurrent n’est plus dans À vérifier : sa ligne dans Prélèvements récurrents dit son enveloppe (« Dans Assurances », ou « Enveloppe à choisir · dans Divers en attendant ») et un appui la choisit, et la revue rappelle qu’un prélèvement fait déjà partie du montant de son enveloppe.
- **Prélèvement, abonnement ou en plusieurs fois** : chaque prélèvement récurrent a maintenant un type, choisi en haut de son éditeur. Récurrents les montre en trois groupes, chacun avec son résumé : prélèvements (« 850,00 € par mois »), abonnements (« 80,47 € par mois · 965,64 € par an », avec une étiquette Renouvelé bientôt ou Fin d’engagement proche) et en plusieurs fois (« 200,00 € restant à payer ») ; le choix Tous · Abonnements disparaît, et un rappel d’abonnement ouvre Récurrents à Abonnements. **En plusieurs fois** paie un achat en plusieurs échéances : saisissez le total et le nombre d’échéances (2, 3, 4, 10, 12 ou jusqu’à 60), Envelo le divise, les centimes en trop sur la première, prélève une échéance par mois et s’arrête après la dernière ; chaque échéance indique laquelle elle est (« Divers · 2/4 », « Dernière échéance »), et l’achat ce qui reste à payer. Vos abonnements restent des abonnements et vos autres prélèvements récurrents deviennent des prélèvements.

Vous utilisez déjà Envelo ? Votre budget est conservé. Au premier lancement, la mise à jour donne un type à chaque prélèvement récurrent, sur votre téléphone : vos abonnements restent des abonnements et vos autres prélèvements récurrents deviennent des prélèvements. Les enveloppes sans montant ni dépense dans la période quittent l’accueil et attendent sous « Sans plafond » dans Enveloppes ; Divers reste toujours. Une enveloppe n’est plus « Bientôt à sec » à cause de ses seuls prélèvements prévus.

## 0.6.0 (2026-12-12)

des réglages rangés avec réinitialisation et assistance, un rythme pour les notifications, et un import qui reconnaît assurances, impôts et voiture

- **Notifications, une invitation et un rythme** : tant que les notifications sont désactivées, l’accueil affiche une carte pour les activer (dès que votre budget a un prélèvement récurrent ; « Pas maintenant » la masque pour de bon) et la ligne Notifications des réglages a un bouton Activer ; quand Android les bloque, les deux ouvrent les réglages du téléphone. Choisissez un rythme : Chaque jour (au plus une notification par jour, prélèvements et rappels d’abonnement ensemble), un Résumé de la semaine le lundi (les prélèvements de la semaine, les rappels et les enveloppes à surveiller), ou L’essentiel seulement (les prélèvements qui vont dépasser une enveloppe, les rappels, et les enveloppes dépassées). Les alertes d’enveloppe d’un même moment arrivent maintenant en une seule notification.
- Correction : les notifications peuvent de nouveau être activées après un refus. Android ne demande plus après deux refus ; la page Notifications a maintenant un bouton qui ouvre les réglages du téléphone, et l’interrupteur s’active quand vous revenez après les avoir autorisées.
- **Réglages, rangés** : l’import et les sauvegardes passent dans **Données et sauvegarde**, qui accueille aussi **Tout réinitialiser** pour effacer le budget, les réglages et les notifications de ce téléphone et repartir du premier lancement, après deux confirmations et la proposition d’exporter d’abord une sauvegarde. **Support** ouvre le guide d’utilisation de votre version, le formulaire de bug avec votre version déjà remplie et le formulaire d’idée, sur GitHub dans votre navigateur ou l’app GitHub. **À propos** réunit la version, ce que fait Envelo, le code source et la licence.
- **Import bancaire, moins de lignes à placer et des montants plus justes** : « Ignorer le reste » ne compte dans aucune enveloppe les bénéficiaires restant à vérifier, avec Annuler, aussi au moment d’appliquer ; les noms sont cherchés dans tout le libellé de la banque (« PRLV SEPA DIRECTION GENERALE DE SOLDE IMPOT » va dans Impôts) ; plus d’assureurs et de mutuelles sont connus ; de nouvelles enveloppes Automobile (carburant par carte, péages, stationnement), Maison, Vêtements, Enfants, Animaux, Vacances et Cadeaux sont proposées quand vous avez de telles lignes, Cadeaux à 0 € avec ses lignes hors du calcul ; les remboursements de santé diminuent Santé au lieu de passer pour un salaire ; un paiement annuel vu une seule fois (« 482,30 € chaque année le 2 oct. ») est proposé chaque année et ne compte pas dans le montant du mois ; les assurances, emprunts, impôts et frais bancaires ne sont jamais créés comme abonnements. Le démarrage rapide propose Assurances, Impôts et Cadeaux, et l’icône de Transports est maintenant un train, à côté d’une nouvelle icône de voiture.

Vous utilisez déjà Envelo ? Votre budget est conservé et la mise à jour n’y change rien. Si vous avez refusé les notifications, l’accueil propose maintenant de les activer et ouvre les réglages du téléphone quand Android ne demande plus. Les nouvelles règles de l’import s’appliquent à ce que vous importez désormais : les enveloppes et abonnements déjà créés restent tels quels.

## 0.5.0 (2026-12-12)

abonnements, notifications, rapports, et un import bancaire avec moins de lignes à placer

- **Import bancaire, moins de lignes à placer** : les enveloppes sont calculées sur la dernière période complète de vos fichiers, les mois plus anciens servant encore à trouver vos prélèvements et vos revenus ; les lignes à vérifier sont demandées une fois par bénéficiaire, le plus gros d’abord, avec « Mettre le reste dans Divers » ; les impôts, emprunts et crédits, assurances et frais bancaires vont dans leurs propres enveloppes, créées quand vous avez de telles lignes.
- **Abonnements** : marquez un prélèvement comme « Abonnement ou contrat » et indiquez la fin de l’engagement, s’il se renouvelle automatiquement (tous les 1 à 24 mois) et s’il faut arrêter les prélèvements à la fin. Récurrents a un choix Tous · Abonnements : ce que coûtent vos abonnements par mois et par an, ceux qui se renouvellent bientôt, ceux auxquels vous êtes engagé et ceux que vous pouvez résilier tout de suite (« Renouvelé le 1 mars », « 29,99 € / mois »). Vos prélèvements d’une enveloppe Abonnements deviennent des abonnements à la mise à jour.
- **Notifications**, désactivées tant que vous ne les activez pas dans Réglages → Notifications : les prélèvements récurrents du lendemain (ou du jour) et ce qu’ils laissent dans leurs enveloppes (« Netflix demain : 13,49 € »), une enveloppe qu’un prélèvement automatique laisse bientôt à sec ou dépassée, et 30 et 7 jours avant la fin ou le renouvellement de l’engagement d’un abonnement. Choisissez les types, la veille ou le jour même, et l’heure. Elles sont écrites et programmées sur votre téléphone, pour les 30 jours suivants à chaque ouverture d’Envelo, et n’affichent aucun montant sur l’écran verrouillé.
- **Rapports**, avec le bouton en forme de graphique de l’accueil : vos dépenses de chacune des 6 ou 12 dernières périodes face à vos revenus, où est passé l’argent dans une période, enveloppe par enveloppe (« 412,10 € · 29 % »), et la moyenne de chaque enveloppe face à son montant, celles qui dépensent plus d’abord (« +25,00 € »). L’écran de chaque enveloppe montre aussi ses 6 dernières périodes face à son montant.

Vous utilisez déjà Envelo ? Votre budget et ses données sont conservés : au premier lancement, la mise à jour ajoute ce dont les abonnements ont besoin, sur votre téléphone, et vos prélèvements d’une enveloppe Abonnements deviennent des abonnements. Les notifications restent désactivées tant que vous ne les activez pas.

## 0.4.0 (2026-12-11)

importer depuis votre banque, et des écrans repensés

- « Nouveautés » montre les changements dans votre langue, mis en forme, avec chaque version que vous avez sautée depuis votre dernière mise à jour.
- **Importer un relevé bancaire**, dans Réglages → Importer : Envelo lit deux ou trois mois de fichiers OFX ou CSV de votre banque, sur votre téléphone, et propose des montants pour vos enveloppes, vos prélèvements récurrents et vos revenus. Vous vérifiez chaque ligne, appliquez, et pouvez annuler.
- **Partir d’un relevé bancaire**, à l’accueil : le démarrage rapide remplit vos revenus, vos enveloppes et vos prélèvements récurrents à partir de deux ou trois mois de votre compte.
- **Un écran pour chaque enveloppe** : appuyez sur une enveloppe de l’accueil, des enveloppes, ou sur l’icône d’une transaction pour voir ce qui reste, ses prélèvements récurrents et ses transactions de la période, et passer d’une période à l’autre. Les enveloppes changent de look : d’abord ce qui reste à allouer, puis vos enveloppes avec ce qui reste dans chacune. Appuyez un instant sur une enveloppe et faites-la glisser pour la déplacer ; les enveloppes archivées sont repliées sous la liste. L’éditeur d’enveloppe s’ouvre en plein écran, avec le montant en grand.
- **Récurrents, repensés** : ce que coûtent vos prélèvements par mois et sur 12 mois, puis ceux de la période (ceux déjà passés marqués « Prélevé »), ceux à venir plus tard, et les terminés repliés. L’éditeur de prélèvement s’ouvre en plein écran : le prix en grand, l’enveloppe en tuiles, le jour en pastilles ; la suppression est en bas de l’éditeur.
- **Foyer et revenus, repensé** : d’abord les revenus de la période, puis une carte par personne avec ses revenus, ce qui a été reçu quand il diffère, et « Ajouter un revenu ». L’éditeur de revenu s’ouvre en plein écran : le montant en grand, le jour de paie en pastilles.
- Correction : une enveloppe utilisée exactement en entier, comme un loyer payé au centime près, affiche « Dans les clous » au lieu de « Bientôt à sec ».

Vous utilisez déjà Envelo ? Votre budget et ses données sont conservés : au premier lancement, la mise à jour ajoute ce dont l’import a besoin, sur votre téléphone. Un loyer ou toute enveloppe utilisée exactement en entier affiche désormais « Dans les clous ».

## 0.3.0 (2026-12-09)

un logo, et un démarrage plus rapide

- Envelo a sa propre icône : une enveloppe ouverte où entre une pièce d'or. Elle suit votre thème sur l'écran de lancement, et prend vos couleurs avec les icônes thématiques d'Android 13.
- Au premier lancement, quatre courtes diapositives montrent ce que fait Envelo : les enveloppes, les prélèvements récurrents saisis une seule fois, un budget qui reste sur votre téléphone, des mises à jour libres et sans store.
- La configuration tient en trois courtes étapes : votre prénom et vos revenus, quand votre budget repart, et des enveloppes proposées avec des montants déjà calculés depuis vos revenus. Modifiez-les, retirez-les, ou ajoutez les vôtres.
- Après la configuration, une carte « Terminez la configuration » sur l'accueil propose le reste : les personnes de votre foyer, vos abonnements et factures régulières, un coup d'œil à vos enveloppes. Chaque ligne se coche une fois faite.
- Dans les réglages, À propos : une page « Ce que fait Envelo », avec les mêmes quatre points.
- Correction : en très grand texte, un mot long d'une transaction n'est plus coupé en deux.

Vous utilisez déjà Envelo ? Votre budget et ses données ne changent pas. Vous ne reverrez ni les diapositives ni les étapes de configuration ; la nouvelle icône et la page À propos sont là après la mise à jour.

## 0.2.0 (2026-12-08)

un nouveau style

- Un nouveau style : une police arrondie, des thèmes clair et sombre apaisés, des icônes d'enveloppes arrondies. Les écrans restent lisibles en très grand texte.
- Une barre flottante en bas, avec un « + » au centre pour ajouter une dépense depuis n'importe quel onglet.
- L'accueil en tuiles : le disponible de la période, par jour, ce qui reste à répartir, et vos enveloppes deux par deux. Les réglages s'ouvrent avec la roue crantée en haut.
- Ajouter une dépense : un pavé numérique, et avant d'enregistrer vous voyez ce qui restera dans l'enveloppe (« Il restera 18,20 € dans Courses »). Aujourd'hui, hier ou une autre date en un geste, et une note.
- Les réglages commencent par votre foyer : membres, revenus par mois, enveloppes et prélèvements récurrents.
- Les transactions : les jours de la période dans une bande (appuyez sur un jour pour ne voir que lui), chaque jour avec son total, et une recherche par note ou par enveloppe.

Votre budget et ses données ne changent pas.

## 0.1.0 (2026-12-07)

la première version

- Les enveloppes : donnez à chacune un montant par période, et voyez ce qui est dépensé, ce qui arrive et ce qui reste.
- Ajoutez une dépense ou un remboursement en quelques gestes, dans une enveloppe, avec une note.
- Les prélèvements récurrents (loyer, abonnements, factures) sont saisis une fois et ajoutés le jour venu, avec des prix qui peuvent changer avec le temps.
- Votre période de budget commence le jour que vous choisissez, comme le jour de paie, et les périodes passées restent consultables.
- Tout reste sur votre téléphone, sans compte. Sauvegardez votre budget dans un fichier et restaurez-le.
- Les mises à jour viennent de GitHub : Envelo vous prévient quand une nouvelle version sort, et l'installe quand vous le décidez.
