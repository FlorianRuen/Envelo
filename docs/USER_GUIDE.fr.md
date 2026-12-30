# Guide d’utilisation d’Envelo

[English version](USER_GUIDE.md)

Envelo est un budget par enveloppes. Vous répartissez une fois vos revenus
dans des enveloppes (loyer, courses, sorties…). À chaque période, chaque
enveloppe repart du même montant, et chaque dépense est prise dans l’une
d’elles. Vous savez d’un coup d’œil combien il vous reste à dépenser, et pour
quoi.

Tout reste sur votre téléphone. Il n’y a pas de compte à créer, et
l’application fonctionne hors ligne.

- [Premiers pas](#premiers-pas)
- [Accueil](#accueil)
- [Ajouter une dépense](#ajouter-une-dépense)
- [Enveloppes](#enveloppes)
- [Prélèvements récurrents](#prélèvements-récurrents)
- [Transactions et périodes passées](#transactions-et-périodes-passées)
- [Rapports](#rapports)
- [Foyer et revenus](#foyer-et-revenus)
- [Importer un relevé bancaire](#importer-un-relevé-bancaire)
- [Notifications](#notifications)
- [Sauvegarde et restauration](#sauvegarde-et-restauration)
- [Repartir de zéro](#repartir-de-zéro)
- [Mises à jour](#mises-à-jour)
- [Support et À propos](#support-et-à-propos)
- [Questions](#questions)

## Premiers pas

La toute première fois que vous ouvrez Envelo, quatre diapositives
montrent ce qu’il fait : les enveloppes, les prélèvements récurrents, un
budget qui reste sur votre téléphone, et les mises à jour sans store.
Faites-les glisser ou appuyez sur **Suivant** ; **Continuer**, sur la
dernière, ouvre l’accueil. Dans la version de GitHub Releases, la dernière
demande à la place s’il faut rechercher les nouvelles versions :
**Pas maintenant** ou **Activer** ouvre l’accueil (voir
[Mises à jour](#mises-à-jour)). Elles ne s’affichent qu’une fois : la fois
suivante, l’application s’ouvre sur l’accueil. Les mêmes points sont dans
**Réglages → À propos**.

Ensuite, au premier lancement, trois courtes questions, puis votre budget s’ouvre.
Chaque réponse a une valeur de départ : souvent, **Suivant** suffit. Tout se
modifie ensuite, sauf la devise. Rien n’est enregistré avant la dernière
étape : si vous fermez l’application en route, elle reprend à l’accueil.

- **Bienvenue** : la langue et la devise viennent de votre téléphone (un
  téléphone en français : français et euro ; aux États-Unis : anglais et
  dollar ; sinon anglais et euro). Appuyez sur la ligne « Français · € »
  en haut pour les changer. Si vous avez déjà une sauvegarde Envelo,
  appuyez sur **Restaurer une sauvegarde** : votre budget s’ouvre tel
  qu’il était, sans questions.
- **Étape 1, vous** : votre prénom, et combien entre chaque mois après
  impôts, pour tout le foyer (2 400 €, par exemple). Les autres personnes
  du foyer s’ajoutent ensuite, dans les réglages.
- **Étape 2, période** : quand votre budget repart : le 1er du mois, ou le
  jour de la paie (choisissez le jour). La ligne en dessous indique quand
  commence la prochaine période. Les mois trop courts (le 31 en février…),
  le dernier jour du mois est utilisé.
- **Étape 3, enveloppes** : des enveloppes proposées, chacune avec un
  montant tiré de vos revenus (30 % pour le loyer, 12 % pour les
  courses, 3 % pour les assurances, 2 % pour les impôts…, arrondi à
  10 €). **Cadeaux** commence à 0 € : remplissez-la avant un anniversaire
  ou Noël. Changez un montant, appuyez sur un nom pour le renommer, ou
  ajoutez les vôtres. Toutes les enveloppes de la liste sont créées :
  celle dont vous n’avez pas encore besoin, laissez-la à 0 (ou vide) ;
  elle n’apparaît pas sur l’accueil tant que vous ne l’utilisez pas, et
  se trouve sous **Sans plafond** dans les enveloppes. La ligne au-dessus
  de **C’est parti** indique ce qui reste à allouer, ou ce qu’il y a de
  trop. **Divers** est toujours là, pour ce qui
  n’entre nulle part ailleurs.

La flèche de retour revient à l’étape précédente et garde vos réponses.

**Partir d’un relevé bancaire**, à l’accueil, fait la même chose à partir
de deux ou trois mois de votre compte (voir
[Importer un relevé bancaire](#importer-un-relevé-bancaire) pour les
télécharger). Une fois les fichiers lus, quatre étapes :

- **Étape 1, vous** : les salaires trouvés, une ligne chacun avec son
  interrupteur (« Acme SAS · 2 410 € par mois · vers le 26 »), et leur
  total comme revenu. Taper un autre montant les remplace par un seul
  revenu.
- **Étape 2, période** : comme plus haut, avec le jour où arrive votre
  salaire.
- **Étape 3, enveloppes** : les enveloppes proposées, puis Emprunts et
  crédits, Frais bancaires, Automobile, Maison, Vêtements, Enfants,
  Animaux et Vacances quand des lignes y vont, Retraits si vous retirez
  des espèces, et Divers, chacune avec le montant calculé sur ce que vous
  avez dépensé. Une enveloppe proposée sans ligne est vide, à 0. Toutes
  sont créées. Les bénéficiaires à vérifier viennent d’abord, comme dans
  la revue de l’import, avec **Mettre le reste dans Divers** et **Ignorer
  le reste**. Un bénéficiaire peut aller dans n’importe quelle enveloppe,
  Automobile ou Maison comprises même si aucune de vos lignes n’y est
  encore allée : elle est alors ajoutée à la liste, avec son montant.
- **Étape 4, prélèvements récurrents** : les paiements qui reviennent
  chaque mois, et ceux qui reviennent chaque année vus une seule fois,
  chacun avec son enveloppe (« Dans Assurances »). Touchez-en un pour
  changer son enveloppe : les montants de l’étape 3 suivent. **C’est
  parti** crée le budget avec ceux qui sont cochés.

Rien n’est enregistré avant **C’est parti**, et les lignes de la banque ne
deviennent pas des transactions.

L’accueil affiche ensuite une carte **Terminez la configuration** avec ce
que les questions ont laissé de côté : ajouter les personnes de votre
foyer, ajouter vos abonnements et factures régulières, vérifier vos
enveloppes. Chaque ligne ouvre le bon écran et se coche une fois faite. La
carte disparaît quand les trois sont cochées, ou quand vous la fermez avec
sa **×** ; elle ne revient pas. Une sauvegarde restaurée ne l’affiche pas.

## Accueil

La barre en bas de l’écran mène à l’accueil, aux enveloppes, aux transactions
et aux récurrents. Le **+** rond en son milieu ajoute une dépense, depuis
n’importe lequel. Les **Rapports** s’ouvrent avec le bouton en forme de
graphique en haut de l’accueil, les **Réglages** avec la roue crantée en haut
à droite.

L’accueil montre la période en cours, avec pour titre son mois (« Décembre »)
ou ses dates (« 28 nov. – 27 déc. ») quand elle ne commence pas le 1er :

- **Disponible** : ce que vous pouvez encore dépenser sur la période dans
  toutes les enveloppes, une fois mis de côté les prélèvements récurrents à
  venir, et les jours restants. Sous la barre, ce qui est dépensé et ce qui
  est à venir (« 1 333,29 € dépensés · 26,98 € à venir »), et le total des
  enveloppes (« sur 1 445,00 € dans les enveloppes »).
- En dessous, vos **revenus** et ce qui n’est encore dans aucune enveloppe :
  « Revenus 2 400,00 € · 955,00 € à allouer ». Cela devient **alloués en
  trop**, en rouge, quand les enveloppes dépassent vos revenus (« · 45,00 €
  alloués en trop »). Appuyez dessus pour ouvrir les enveloppes.
- Vos enveloppes, deux par deux : ce qui reste (« Reste 41,60 € », ou
  « 22,50 € de trop » en rouge quand elle est dépassée), la barre, et ce qui
  est dépensé sur le montant (« 278,40 € dépensés sur 320,00 € »), ou ce qui
  est dépensé et à venir (« 13,49 € dépensés · 26,98 € à venir »). Une
  étiquette signale une enveloppe bientôt à sec ou dépassée. Appuyez sur
  l’une d’elles pour ouvrir son écran ; **Tout voir** ouvre les enveloppes.
  L’accueil ne montre que les enveloppes **utilisées** sur la période :
  celles qui ont un montant, une dépense ou un remboursement sur la
  période, ou un prélèvement encore à venir, et toujours Divers. Une
  enveloppe à 0 € sans rien sur la période est sous **Sans plafond** dans
  les enveloppes. Cadeaux à 0 € apparaît sur l’accueil le jour où vous
  notez un cadeau de 45 €, « 45,00 € de trop », et en repart la période
  suivante si rien n’y est dépensé. Une période passée montre les
  enveloppes utilisées sur cette période.
- Les **prochains prélèvements** d’ici la fin de la période.

Chaque barre montre ce qui reste, sur la longueur du montant : la partie
pleine est ce qui reste, la partie plus claire qui la suit les prélèvements
récurrents à venir, le reste en gris ce qui est dépensé. Elle raccourcit à
mesure que vous dépensez ; quand un prélèvement récurrent passe, sa partie
claire devient grise et la partie pleine ne bouge pas. Une enveloppe
dépassée a une barre vide.

Une enveloppe est **bientôt à sec** (orange) quand ce que vous dépensez
vous-même atteint 80 % de ce qu’elle a une fois mis de côté ses
prélèvements récurrents de la période. Voiture, 60 € par période avec une
assurance de 55,30 € le 20, a 4,70 € pour le reste : elle reste dans les
clous tant que vous dépensez moins de 3,76 € de parking. Un prélèvement
récurrent ne rend jamais une enveloppe bientôt à sec, ni avant, ni le jour
même, ni après ; il la rend **dépassée** (rouge) quand il n’y tient pas.
Une enveloppe utilisée exactement en entier, comme un loyer payé, est dans
les clous.

## Ajouter une dépense

Appuyez sur le **+** rond en bas de l’écran, ou sur le **+** en haut des
transactions.

1. Tapez le montant sur le pavé de l’écran. Un clavier, sur une tablette ou un
   ordinateur, fonctionne aussi.
2. Choisissez l’enveloppe parmi les tuiles, qui montrent ce qui reste dans
   chacune. Les enveloppes utilisées sur la période viennent d’abord, puis
   celles sans plafond, marquées « Sans plafond ». Aucune n’est choisie
   d’avance : chaque dépense va dans une
   enveloppe choisie exprès, Divers compris. Une fois choisie, une ligne dit
   ce qui y restera (« Il restera 18,20 € dans Courses »), en orange quand
   elle approche de sa limite et en rouge quand elle sera dépassée.
3. La date est celle du jour ; appuyez sur **Hier**, ou sur **Autre date**
   pour le calendrier.
4. Si vous voulez, ajoutez une note.
5. Passez sur **Remboursement** si de l’argent est revenu (un article retourné,
   un ami qui vous rembourse) : le montant est rendu à l’enveloppe.
6. Appuyez sur **Ajouter**, qui rappelle le montant.

Appuyez sur une transaction dans les transactions pour la modifier sur le même
écran, ou pour la supprimer avec la corbeille en haut (**Annuler** la fait
revenir).

## Enveloppes

L’onglet Enveloppes commence par **À allouer** : vos revenus qui ne sont
encore dans aucune enveloppe, une barre de ce qui est alloué sur les revenus,
et les deux montants (« 2 400,00 € de revenus · 1 445,00 € alloués »). Cela
devient **Trop alloué**, en rouge, quand les enveloppes dépassent vos
revenus.

En dessous, vos enveloppes dans leur ordre : le montant par période, ce qui
reste sur la période dans la couleur de son état (« Reste 41,60 € »,
« 22,50 € de trop »), son état quand elle n’est pas dans les clous, et la
barre de ce qui reste. Divers dit à quoi elle sert au lieu de son montant.

En dessous, **Sans plafond** liste les enveloppes non utilisées sur la
période : à 0 €, sans dépense, sans remboursement et sans prélèvement à
venir (« Absentes de l’accueil tant qu’elles n’ont ni montant ni
dépense. »). Chacune montre « 0,00 € par période » ; appuyez dessus, puis
sur **Modifier**, pour lui donner un montant : elle retrouve alors sa place
dans la liste et sur l’accueil. Elles restent proposées quand vous ajoutez
une dépense ou un prélèvement.

- **Créer**, avec le **+** en haut.
- **Ouvrir** une enveloppe : appuyez dessus (voir plus bas).
- **Réordonner** : appuyez un instant sur une enveloppe jusqu’à ce qu’elle se
  soulève, puis faites-la glisser à sa place. Avec un lecteur d’écran,
  utilisez les actions **Monter** et **Descendre**. L’ordre est le même sur
  l’accueil et quand vous ajoutez une dépense. Les enveloppes sans plafond
  gardent leur place : une enveloppe qui reçoit un montant apparaît là où
  elle était.
- Les enveloppes **archivées** sont sous la liste, repliées (« Archivées ·
  2 »). Appuyez pour les déplier, puis sur l’une d’elles pour voir ses
  périodes passées. Une enveloppe archivée ne peut plus être modifiée ni
  ressortie : pour vous en resservir, créez-en une nouvelle.

### L’écran d’une enveloppe

Ouvrez-le depuis les enveloppes, depuis une enveloppe de l’accueil, ou depuis
l’icône d’une transaction dans les transactions. Il montre une période, celle
en cours d’abord :

- **Reste** : ce qui reste, dans la couleur de son état (**Dépassement** et
  ce qui est en trop quand elle est dépassée), une étiquette quand elle est
  bientôt à sec ou dépassée, la barre, et ce qui est dépensé sur le montant
  (« 278,40 € dépensés sur 320,00 € », ou « 13,49 € dépensés · 26,98 € à
  venir, sur 45,00 € » quand des prélèvements récurrents ne sont pas encore
  passés). Sur la période en cours, ce qui reste pour chaque jour,
  aujourd’hui compris : « Reste 41,60 € pour 20 jours, soit environ 2,08 €
  par jour », ou « Reste 12,30 € pour aujourd’hui » le dernier jour. Rien
  n’est affiché quand il ne reste rien.
- Les flèches mènent aux périodes précédente et suivante ; **Revenir à
  aujourd’hui** ramène à celle en cours.
- **6 dernières périodes** : ce que l’enveloppe a dépensé dans chacune des 6
  dernières périodes, en barres, avec un trait à son montant de chaque
  période. Une barre au-dessus de son trait est en rouge. Appuyez sur une
  barre pour afficher sa période. Elle apparaît dès que l’enveloppe a une
  période passée.
- **Récurrents** : les prélèvements récurrents de l’enveloppe qui ne sont pas
  terminés, avec ce qui reste à payer d’un achat en plusieurs fois
  (« 2 échéances restantes · 200,00 € »). Appuyez sur l’un d’eux pour le
  modifier.
- **Cette période** : ses transactions, jour par jour. Appuyez sur l’une
  d’elles pour la modifier ou la supprimer.
- Le **+** en haut ajoute une dépense avec cette enveloppe déjà choisie ;
  **Modifier** ouvre l’éditeur.

Une enveloppe archivée s’ouvre sur sa dernière période, sans **Modifier** ni
**+**.

### L’éditeur d’enveloppe

Il s’ouvre en plein écran, depuis le **+** des enveloppes ou **Modifier** sur
l’écran d’une enveloppe :

- L’icône telle qu’elle apparaîtra, et le nom à côté.
- **Par période** : le montant, tapé avec le clavier du téléphone. Un nouveau
  montant s’applique à partir de la période en cours ; les périodes passées
  gardent le leur.
- **Icône** et **Couleur**. Chaque icône apporte sa couleur (vert pour les
  courses, violet pour les sorties…) tant que vous n’en choisissez pas une
  vous-même.
- **Archiver l’enveloppe**, en bas, quand vous modifiez une enveloppe : après
  confirmation, elle disparaît de la période en cours et des suivantes, et
  ses transactions passées restent dans l’historique. L’enveloppe Divers ne
  peut pas être archivée.

**Créer** ou **Enregistrer**, en bas, ferme l’éditeur.

Dans cette version, les montants ne sont pas reportés : une enveloppe repart
de son montant à chaque période, qu’il soit resté de l’argent ou qu’elle ait
été dépassée.

## Prélèvements récurrents

Chaque prélèvement récurrent a un **type** :

- **Prélèvement** : un montant à date fixe, sans rien à résilier ni à
  renouveler : le loyer, l’énergie, un crédit, un impôt.
- **Abonnement** : ce qui se résilie, comme un forfait, le streaming ou une
  salle de sport, avec son engagement et son renouvellement.
- **En plusieurs fois** : un achat payé en plusieurs fois, comme un
  lave-linge à 400 € en 4 fois : Envelo divise le total, prélève une
  échéance par mois et s’arrête après la dernière.

L’onglet Récurrents commence par ce que coûtent vos prélèvements : **Par mois
(moyenne)** et **Sur 12 mois**. En dessous, un groupe par type, chacun avec
une ligne de résumé :

- **Prélèvements**, « 850,00 € par mois » : par date de leur prélèvement de
  la période, ou du prochain. Ceux déjà passés le disent (« Prélevé ·
  1 déc. », avec une coche).
- **Abonnements**, « 80,47 € par mois · 965,64 € par an » : d’abord ceux
  qui se renouvellent, ou dont l’engagement se termine, dans les 60 jours,
  par date, avec une étiquette **Renouvelé bientôt** ou **Fin d’engagement
  proche** : c’est le moment de résilier ou de renégocier. Puis ceux engagés
  jusqu’à une date plus lointaine (« Engagé jusqu’au 25 juin 2027 »), puis
  les autres, du plus cher au moins cher (« Sans engagement », ou
  « Renouvelé le 1 mars »). Chacun montre son prix par mois (« 15,99 € /
  mois ») ou, s’il est annuel, par an (« 480,00 € / an »).
- **En plusieurs fois**, « 200,00 € restant à payer » : chaque achat avec ce
  qui reste (« 2 échéances restantes · 200,00 € · Divers ») et son échéance
  de la période, ou la prochaine. Le jour de la dernière, il indique
  « Soldé ».
- **Terminés**, repliés : les prélèvements de tout type dont le dernier
  paiement est passé. Un achat terminé montre son nombre d’échéances et son
  total (« 4 échéances · 400,00 € »). Appuyez pour les déplier.

Un groupe vide est masqué. Appuyez sur un prélèvement pour le modifier ou le
supprimer ; le **+** en haut en ajoute un.

### L’éditeur de prélèvement

Il s’ouvre en plein écran. En haut, **Type** : **Prélèvement**,
**Abonnement** ou **En plusieurs fois**, avec une ligne qui dit à quoi il
sert. Un nouveau prélèvement commence en Prélèvement.

Pour un **prélèvement** ou un **abonnement**, de haut en bas :

- Le **nom** (« Netflix, loyer, salle de sport… »).
- **Prix** : **Toujours le même**, tapé en grand, ou **Mois par mois** pour
  les factures qui varient : une ligne par mois avec son montant, et
  **Ajouter un mois**. Un mois sans montant reprend le dernier saisi avant
  lui. Pour changer un prix fixe, tapez le nouveau : une ligne **Nouveau prix
  à partir du** permet de choisir à partir de quelle date.
- **Enveloppe** : les tuiles, qui défilent sur le côté.
- Pour un abonnement, la section **Contrat** :
  - **Engagé jusqu’au** : la date de fin de votre engagement, si vous en
    avez un.
  - **Se renouvelle automatiquement**, une fois cette date choisie : le
    contrat se renouvelle tout seul pour 1, 3, 6, 12 ou 24 mois (12 au
    départ). Envelo montre alors la prochaine date de renouvellement :
    engagé jusqu’au 1er mars 2026 et renouvelé tous les 12 mois, il est
    renouvelé le 1er mars 2027.
  - **Arrêter les prélèvements à la fin**, quand il ne se renouvelle pas :
    le dernier prélèvement devient la date de fin d’engagement, et la suit
    si elle change. Désactivez-le pour effacer le dernier prélèvement. Sans
    lui, les prélèvements continuent après l’engagement, qui se termine
    simplement.

  Repasser un abonnement en Prélèvement oublie le contrat à
  l’enregistrement.
- **Mensuel** ou **Annuel** (un prélèvement annuel est compté une fois, à son
  jour et son mois).
- **Jour du prélèvement** : des pastilles de 1 à 31, qui défilent sur le
  côté. Le 29, le 30 ou le 31, les mois plus courts prennent leur dernier
  jour. Pour un prélèvement annuel, le **mois** aussi.
- **Premier prélèvement** et **Dernier prélèvement (résiliation)** : appuyez
  pour choisir la date. Renseignez le dernier prélèvement quand vous résiliez
  un abonnement.

Pour un achat **en plusieurs fois** :

- Le **nom** (« Lave-linge, canapé, téléphone… »).
- **Total** : ce que coûte l’achat, 400 €.
- **Nombre d’échéances** : **2**, **3**, **4**, **10**, **12**, ou **Autre**
  pour un nombre de 2 à 60.
- **Première échéance** : aujourd’hui au départ. Une date passée ajoute
  toutes les échéances dues depuis, chacune à sa date, pour un achat déjà
  commencé.
- Une ligne résume : « 4 échéances de 100,00 €, la dernière le 8 févr.
  2027 ». Quand le total ne se divise pas juste, les centimes en trop vont
  sur la première échéance : 100 € en 3 fois donne « 33,34 €, puis
  2 échéances de 33,33 € ».
- **Enveloppe**, comme pour les autres types.

Les échéances tombent chaque mois le jour de la première (le dernier jour
d’un mois plus court : à partir du 31 janvier, le 28 février puis le
31 mars), et s’arrêtent après la dernière.

Dès qu’une échéance est passée, un prélèvement ne peut plus passer en
plusieurs fois ni l’inverse : supprimez-le et ajoutez-en un nouveau. Un
achat déjà commencé garde la date de sa première échéance, et son nombre
d’échéances ne peut pas descendre sous celles déjà passées. Un nouveau total
ou nombre redivise l’achat et modifie aussi les échéances déjà passées, sauf
celles que vous avez changées vous-même : saisi à 1 200 € en 4 fois au lieu
de 1 000 €, les 300 € déjà prélevés deviennent 250 €.

**Supprimer le paiement récurrent**, en bas, quand vous modifiez un
prélèvement : plus aucun prélèvement n’est ajouté, et ceux déjà passés
restent dans leur enveloppe.

**Créer** ou **Enregistrer**, en bas, ferme l’éditeur.

À sa date, le prélèvement est ajouté tout seul à son enveloppe, comme une
transaction. Si l’application n’a pas été ouverte pendant un moment, les
prélèvements manqués sont ajoutés à la prochaine ouverture.

Pour changer un seul mois (une facture plus élevée que d’habitude), modifiez la
transaction qu’il a créée. Si vous supprimez cette transaction, ce prélèvement
est sauté et n’est pas ajouté à nouveau.

Une échéance d’un achat en plusieurs fois indique laquelle elle est après son
enveloppe, dans Transactions et sur l’écran de l’enveloppe : « Divers · 2/4 »,
et « Divers · Dernière échéance » pour la dernière. Elle garde son numéro si
vous changez son montant ou sa date.

## Transactions et périodes passées

L’onglet Transactions liste les transactions de la période, par jour, avec ce
qui a été dépensé chaque jour. En haut, leur nombre et leur total.

- La bande des jours de la période : aujourd’hui est cerclé, les jours avec
  des transactions sont sur un disque. Appuyez sur un jour pour ne voir que
  lui, et de nouveau pour revoir toute la période.
- Les pastilles en dessous filtrent par enveloppe.
- La loupe cherche dans les transactions de la période, par note ou par nom
  d’enveloppe.

Appuyez sur une transaction pour la modifier, ou faites-la glisser sur le côté
pour la supprimer (**Annuler** la fait revenir). Appuyez sur son icône pour
ouvrir l’écran de son enveloppe.

Les flèches en haut de l’accueil, des transactions et de l’écran d’une
enveloppe passent à la période précédente ou suivante. Ces écrans suivent la
même période. Appuyez sur **Revenir à aujourd’hui** sur l’accueil ou sur
l’écran d’une enveloppe, ou sur le nom de la période au-dessus des jours dans
les transactions, pour revenir à la période en cours.

## Rapports

Ouvrez les rapports avec le bouton en forme de graphique en haut de l’accueil.
Ils montrent vos **6 dernières périodes**, ou **12 périodes** avec le choix en
haut (Envelo s’en souvient sur ce téléphone). Elles se terminent par la
période en cours, comptée avec ce qui est dépensé jusqu’ici.

- **Dépensé par période** : une barre par période, la plus ancienne à
  gauche, avec un trait aux revenus de la période. Une barre au-dessus de ses
  revenus est en rouge ; celle de la période en cours est plus claire, car la
  période n’est pas finie. Au-dessus du graphique, la dépense moyenne et les
  revenus moyens des périodes terminées (« En moyenne 1 402,00 € par
  période »). Les remboursements comptent : ils diminuent la dépense de la
  période.
- Appuyez sur une barre pour choisir une période ; celle en cours est choisie
  d’abord.
- **Par enveloppe** : où est passé l’argent dans la période choisie, la plus
  grosse dépense d’abord : ce que chaque enveloppe a dépensé, sa part de la
  période (« 412,10 € · 29 % ») et, sous sa barre, son montant (« sur
  420,00 € »), en rouge quand il est dépassé. Appuyez sur une enveloppe pour
  ouvrir son écran sur cette période.
- **Moyennes** : la dépense moyenne de chaque enveloppe sur les périodes
  terminées, face à son montant actuel (« 405,20 € en moyenne · 420,00 €
  alloués »). Les enveloppes qui dépensent plus que leur montant viennent
  d’abord, avec l’écart en rouge (« +25,00 € ») : leur montant est peut-être
  trop petit.

Un nouveau budget n’a que sa période en cours : les rapports disent alors
« Les rapports se remplissent au fil des périodes. » et montrent où est passé
l’argent dans cette période.

Les rapports sont calculés sur votre téléphone à partir de vos transactions,
et rien n’en est enregistré.

## Foyer et revenus

Les réglages commencent par votre foyer : qui en fait partie, depuis quand vous
utilisez Envelo, vos revenus par mois, et combien vous avez d’enveloppes et de
prélèvements récurrents. Appuyez sur **Modifier** pour ouvrir **Foyer et
revenus**.

L’écran commence par **Revenus de la période** : ce que le budget compte pour
la période en cours, les montants habituels ou ce qui a été reçu quand vous
l’avez saisi. En dessous, une carte par personne : son initiale, son nom et
ses revenus (« Salaire · versé le 25 », 2 400,00 €). Un revenu reçu avec un
autre montant l’indique (« Reçu 2 550,00 € »). Les revenus de personne en
particulier ont leur propre carte, **Personne en particulier**.

- Le **+** en haut ajoute une personne.
- **Modifier**, sur la carte d’une personne, la renomme ou la retire. Ses
  revenus restent, sous **Personne en particulier**.
- **Ajouter un revenu**, en bas d’une carte, en ajoute un à cette personne.
  Appuyez sur un revenu pour le modifier.

### L’éditeur de revenu

Il s’ouvre en plein écran, de haut en bas :

- Le **nom** (« Salaire »).
- **Par mois** : le montant habituel, en grand. Un nouveau montant habituel
  (une augmentation) s’applique à partir de la période en cours ; les
  périodes passées gardent l’ancien.
- **Reçu cette période (facultatif)** : ne le remplissez que si le montant
  diffère de l’habituel (prime, heures sup). Sinon, le montant habituel est
  utilisé.
- **Jour de paie** : **Non renseigné**, ou des pastilles de 1 à 31, qui
  défilent sur le côté.
- **Ne plus compter ce revenu**, en bas, en modification, pour un revenu qui
  s’arrête : il ne compte plus à partir de la période en cours, et les
  périodes passées le gardent.

**Créer** ou **Enregistrer**, en bas, ferme l’éditeur.

**Réglages → Début de la période budgétaire** change le jour où le budget
recommence. Toutes les périodes sont recalculées à partir de ce jour, passées
comprises. Les montants et les transactions sont conservés.

## Importer un relevé bancaire

Envelo peut lire ce qui s’est vraiment passé sur votre compte et proposer
des montants pour vos enveloppes, les prélèvements récurrents qu’il trouve et
vos revenus. Rien ne part en ligne : le fichier est lu sur votre téléphone.

1. Sur le site de votre banque, téléchargez deux ou trois mois complets de
   votre compte courant, en **OFX** ou en **CSV**. Plusieurs fichiers sont
   lus ensemble ; une ligne présente dans deux fichiers compte une fois.
2. Dans **Réglages → Données et sauvegarde → Importer → Depuis un
   relevé bancaire**, choisissez les fichiers, ou collez leur contenu.
3. Si Envelo ne connaît pas les colonnes d’un fichier CSV, il demande
   laquelle est la date, le libellé et le montant, une fois. Il s’en souvient
   au prochain import de la même banque.

**Télécharger le fichier.** Au **Crédit Mutuel** (et au CIC), ouvrez la
page de téléchargement de vos comptes et choisissez :

- le format **OFX**, variante « Money 2003 et suivants » (ou **CSV**, avec
  n’importe laquelle de ses options) ;
- « seulement les opérations des comptes sélectionnés » ;
- votre compte courant ;
- deux ou trois mois complets, du premier jour d’un mois au dernier jour
  d’un autre.

Les fichiers Excel, QIF et CMI ne sont pas lus. Chez **BoursoBank**,
ouvrez les opérations de votre compte courant et exportez-les en **CSV** ou
en **OFX**, sur deux ou trois mois complets. Le CSV garde les noms de
commerçants et les catégories de BoursoBank, ce qui aide Envelo à placer
les lignes.

**Les lignes qui calculent les enveloppes.** Les enveloppes sont calculées
sur la **dernière période complète** des fichiers seulement : avec des
fichiers du 2 septembre au 28 novembre et un budget qui commence le 1er,
sur novembre. Les lignes plus anciennes servent encore à trouver les
prélèvements récurrents et vos revenus. Quand les fichiers ne contiennent
aucune période complète, les montants sont estimés sur leurs 30 derniers
jours. La revue le dit sous sa première ligne : « Les enveloppes sont
calculées sur novembre ; les autres lignes servent à trouver les
prélèvements et les revenus. »

La revue montre ensuite :

- **Suppositions à vérifier** : les bénéficiaires placés dans une
  enveloppe d’après leur libellé (« CARREFOUR » dans Courses), une ligne
  chacun avec le nombre de lignes du relevé et leur total. Touchez **C’est
  bon**, ou touchez la ligne pour choisir une autre enveloppe.
- **À vérifier** : les bénéficiaires qu’Envelo n’a pas su placer, une ligne
  chacun, le plus gros total d’abord (« La Table De Zoe · 2 lignes ·
  76,00 € »). Touchez-en un pour voir ses lignes et choisir son enveloppe :
  toutes ses lignes y vont. Toutes les enveloppes sont proposées : les
  vôtres, et celles que l’import peut créer (Automobile, Maison, Emprunts
  et crédits…). Celles qui sont utilisées viennent d’abord ; les autres
  suivent sous **Sans plafond**. En choisir une que l’import crée,
  Automobile par exemple, l’ajoute au groupe Enveloppes avec son montant. Avec **Toujours pour…** activé, les prochains
  imports placent aussi ce bénéficiaire. **Ne pas compter dans le calcul**
  écarte un achat exceptionnel du montant proposé. **Mettre le reste dans
  Divers** place tous les bénéficiaires restants dans votre enveloppe par
  défaut. **Ignorer le reste** ne les compte dans aucune enveloppe :
  souvent de petits achats exceptionnels (« 2 lignes non comptées », avec
  **Annuler**). Ils passent dans **Ignorées** et servent encore à trouver
  les prélèvements récurrents ; le prochain import les redemande.
- **Enveloppes** : le montant actuel et celui proposé, calculé sur ce que
  vous avez dépensé pendant la dernière période complète, arrondi aux 10 €
  supérieurs. Touchez une enveloppe pour voir les lignes derrière, et en
  déplacer une seule. Une coche veut dire que le nouveau montant est
  retenu. Envelo cherche les noms connus dans tout le libellé de la
  banque : « PRLV SEPA DIRECTION GENERALE DE SOLDE IMPOT » va dans Impôts.
  Les impôts, emprunts et crédits, assurances et frais bancaires sont
  placés sans aide (« DGFIP », « ECH PRET », « MATMUT », « F COTIS »),
  comme **Automobile** (carburant, péages, stationnement, garage :
  « TOTALENERGIES » par carte, « APRR », « INDIGO »), **Maison** (« LEROY
  MERLIN », « IKEA »), **Vêtements** (« KIABI »), **Enfants**
  (« CRECHE »), **Animaux** (« VETERINAIRE »), **Vacances** (« AIRBNB »,
  « EASYJET ») et **Cadeaux** (« INTERFLORA ») : quand votre budget n’a
  pas une telle enveloppe, la revue la crée (« Créer une enveloppe
  Automobile · 190 € »), sans case à cocher. Une de vos enveloppes avec la
  même icône est utilisée à la place, quel que soit son nom. Pour ne pas
  en créer une, déplacez ses lignes vers une autre enveloppe, ou
  archivez-la ensuite. Transports garde les trains, le métro, les bus et les VTC ; son
  icône est maintenant un train.
- **Cadeaux** sont des dépenses ponctuelles : leurs lignes commencent hors
  du calcul, et une nouvelle enveloppe Cadeaux est créée à 0 €. Mettez un
  montant avant un anniversaire ou Noël. Dans ses lignes, cochez-en une
  pour la compter.
- **Les remboursements de santé** de l’Assurance maladie (CPAM, ameli) ou
  d’une mutuelle diminuent ce que Santé a dépensé (« −17,50 € ·
  Remboursement ») : 46,40 € de pharmacie et 29,50 € remboursés proposent
  20 €. Ils ne sont jamais pris pour un salaire ; les indemnités
  journalières (« INDEMNITES JOURNALIERES ») le sont.
- Une enveloppe dont toutes les lignes sont hors du calcul reste dans la
  liste : la vôtre garde son montant (« Aucune ligne comptée »), une
  nouvelle est créée à 0 € (« 0 € · Aucune ligne comptée »), comme une
  nouvelle où va un prélèvement coché.
- **Prélèvements récurrents** : les paiements qui reviennent chaque mois,
  avec leur jour, et les nouveaux prix de ceux que vous avez déjà. Chaque
  nouveau dit son enveloppe : « Dans Assurances », ou « Enveloppe à
  choisir · dans Divers en attendant » quand rien n’a placé son
  bénéficiaire. Un tel bénéficiaire n’est pas dans À vérifier : ses lignes
  comptent dans Divers jusqu’à votre choix. Touchez la ligne pour choisir
  son enveloppe : toutes les lignes du bénéficiaire y vont, les plus
  anciennes aussi, et **Toujours pour…** le place lors des prochains
  imports ; la case le coche ou le décoche. Un bénéficiaire qui correspond
  à l’un de vos prélèvements va dans son enveloppe. Un prélèvement est
  payé par son enveloppe : ses lignes comptent déjà dans le montant de
  l’enveloppe, et appliquer n’y ajoute rien. Streamly à 1,99 € et Netflix
  à 15,99 € dans Abonnements font 17,98 € : Abonnements reste à 20 €. Un seul
  prélèvement ou paiement par carte à un abonnement, un assureur ou un
  organisme de crédit est proposé aussi, sans coche : « Ressemble à un
  abonnement » quand il en sera un, « Vu une seule fois dans les
  fichiers » sinon. Un paiement annuel vu une seule fois est proposé
  chaque année, sans coche : « 482,30 € chaque année le 2 oct. »,
  « Semble annuel ». C’est un paiement avec un mot annuel dans son libellé
  (TAXE FONCIERE, ANNUEL…), une assurance de 150 € ou plus, ou un
  abonnement de 50 € ou plus. Sa ligne ne compte pas dans le montant du
  mois : une assurance auto de 480 € ne met pas Assurances à 480 € par
  mois ; elle est prélevée en une fois, dans son mois.
  Les prélèvements au nom d’un abonnement (Netflix, Spotify, Amazon
  Prime…), ou qui vont dans une enveloppe à l’icône d’abonnements,
  d’internet ou de téléphone, sont créés comme abonnements, sans date
  d’engagement : ajoutez-la dans leur éditeur. Les assurances, emprunts,
  impôts et frais bancaires ne sont jamais créés comme abonnements ;
  choisissez le type **Abonnement** dans l’éditeur pour un contrat que
  vous voulez suivre. Les autres sont des prélèvements ; l’import ne crée
  jamais d’achat en plusieurs fois, et ne propose jamais de nouveau prix
  pour l’un d’eux.
- **Revenus** : les salaires trouvés, et les nouveaux montants des revenus
  que vous avez.
- **Ignorées** : les totaux de carte à débit différé et les virements entre
  vos propres comptes, et les bénéficiaires d’**Ignorer le reste**
  (« Comptée dans aucune enveloppe »). Cochez un total de carte ou un
  virement pour le compter quand même ; touchez un bénéficiaire pour
  choisir son enveloppe.

**Appliquer** change le budget en une fois. Les lignes pas encore vérifiées
sont demandées d’abord : vous pouvez les placer, les ignorer, ou les mettre
dans votre enveloppe par défaut. Les bénéficiaires récurrents n’en font
pas partie ; celui laissé dans Divers en attendant est appliqué dans
Divers. Ensuite, **Annuler** sur le dernier écran remet tout
comme avant.

Envelo n’ajoute pas les lignes de la banque à vos transactions : l’import
sert seulement à mettre en place le budget. Si un paiement est dans
« Prélèvements récurrents », un loyer de 800 € par exemple, le montant de
son enveloppe le comprend.

## Notifications

Envelo peut vous parler de votre budget quand l’application est fermée. Les
notifications sont désactivées tant que vous ne les activez pas. Envelo ne
demande rien à l’installation, mais il vous dit qu’elles existent :

- **Sur l’accueil**, dès que votre budget a un prélèvement récurrent, une
  carte indique **Les notifications sont désactivées**, avec **Activer** et
  **Pas maintenant**. Elle vient après « Terminez la configuration », jamais
  en même temps. **Pas maintenant** la masque pour de bon sur ce téléphone.
  Une fois les notifications activées, elle ne revient jamais.
- **Dans les réglages**, la ligne **Notifications** indique « Désactivées »
  avec un bouton **Activer**, tant qu’elles sont désactivées. Activées,
  elle indique « Activées » et le rythme : « Activées · Chaque jour ».

**Activer** fait comme l’interrupteur de **Réglages → Notifications** :
Android demande si Envelo peut envoyer des notifications. Si vous acceptez,
elles sont activées avec les réglages de départ : chaque jour, la veille de
chaque prélèvement, à 09:00. Si vous refusez, elles restent désactivées et
Envelo indique qu’Android les bloque. Après deux refus, Android ne demande
plus : touchez **Ouvrir les réglages du téléphone** (sur la carte, sur la
ligne des réglages, ou sous la ligne de la page Notifications), autorisez
les notifications pour Envelo, et revenez. Elles sont alors activées. Le
même bouton sert si vous avez désactivé les notifications d’Envelo dans les
réglages du téléphone ; la ligne des réglages indique alors « Désactivées ·
bloquées par le téléphone ».

Une fois activées, le **Rythme** choisit leur fréquence :

- **Chaque jour**, au départ : au plus une notification par jour,
  seulement les jours où il y a quelque chose à dire. Un jour avec deux
  prélèvements et un rappel d’abonnement donne une seule notification :
  « 2 prélèvements demain : 41,02 € », puis « Gym 29,90 € · Spotify
  11,12 € · 1 rappel d’abonnement ».
- **Résumé de la semaine** : une notification le lundi, à l’heure choisie,
  sur la semaine jusqu’au dimanche, et rien d’autre. « Cette semaine :
  3 prélèvements, 61,01 € » ; dépliée, une ligne par prélèvement (« mar. 8
  · Forfait mobile 19,99 € · Internet et téléphone »), puis les rappels
  d’abonnement de la semaine, puis, dans le premier résumé après
  l’ouverture d’Envelo, les enveloppes bientôt à sec ou dépassées
  (« Courses est bientôt à sec : 41,60 € restants »). Une semaine calme
  n’envoie rien. La toucher ouvre l’accueil.
- **L’essentiel seulement** : seulement ce qui demande d’agir. Un
  prélèvement qui va dépasser son enveloppe (« Demain, Internet et
  téléphone sera dépassée de 0,99 € »), les rappels d’abonnement, et une
  enveloppe qui est dépassée. Un prélèvement qui ne dépasse pas son
  enveloppe n’envoie rien.

Puis trois interrupteurs choisissent ce que vous recevez, tous activés au
départ, quel que soit le rythme : un interrupteur désactivé retire son type
de toutes les notifications, résumés compris.

- **Prélèvements à venir** : les prélèvements récurrents du lendemain, en
  une notification par jour. « Netflix demain : 13,49 € », puis « Depuis
  Abonnements · 4,53 € restants après ». Avec plusieurs prélèvements,
  « 2 prélèvements demain : 24,61 € », et une ligne par prélèvement quand
  vous la dépliez. Un prélèvement qui laisse son enveloppe dépassée le dit :
  « Abonnements dépassée de 12,40 € ». Un prélèvement récurrent ne rend
  jamais une enveloppe bientôt à sec : aucune ligne ne finit par un
  pourcentage.
- **Enveloppes bientôt à sec** : une enveloppe qu’un prélèvement récurrent,
  passé automatiquement, laisse dépassée : « Internet et téléphone est
  dépassée de 0,99 € ». Le résumé de la semaine cite aussi les enveloppes
  bientôt à sec ou dépassées, comme l’accueil les montre (« Courses est
  bientôt à sec : 41,60 € restants »). Une fois par enveloppe et par
  période. Plusieurs enveloppes à la fois
  arrivent en une seule notification : « 2 enveloppes à surveiller ». Une
  dépense que vous ajoutez vous-même n’envoie rien : l’écran d’ajout montre
  déjà ce qu’elle laisse. Ces alertes arrivent tout de suite, quand Envelo
  passe les prélèvements dus ; le résumé de la semaine n’en envoie aucune,
  et L’essentiel seulement n’envoie que celles des enveloppes dépassées.
- **Abonnements** : 30 jours et 7 jours avant la fin ou le renouvellement
  de l’engagement d’un abonnement : « Forfait mobile : fin d’engagement le
  12 juin ».

**Quand** choisit si les prélèvements à venir sont annoncés **La veille** ou
**Le jour même** ; il est masqué pour le résumé de la semaine, toujours le
lundi. **Heure** est l’heure de toutes les notifications, 09:00 au départ,
quel que soit le rythme ; les alertes d’enveloppe arrivent tout de suite.

Toucher une notification ouvre Récurrents, l’écran de l’enveloppe (l’écran
Enveloppes quand elle parle de plusieurs), Récurrents à son groupe
Abonnements, ou l’accueil
pour le résumé de la semaine.

Bon à savoir :

- Envelo prépare les notifications des **30 prochains jours** sur votre
  téléphone, chaque fois que vous l’ouvrez et chaque fois que votre budget
  change. Si vous n’ouvrez pas Envelo pendant plus de 30 jours, les
  notifications s’arrêtent jusqu’à la prochaine ouverture.
- Une notification peut arriver avec quelques minutes de retard : Android
  les regroupe pour économiser la batterie.
- Sur un téléphone verrouillé qui masque les contenus sensibles, une
  notification n’affiche que « Envelo », pas les montants.
- Rien ne passe par un serveur : les notifications sont écrites et
  programmées sur votre téléphone. Leurs réglages appartiennent à ce
  téléphone : ils ne sont pas synchronisés et pas dans la sauvegarde.
- Après un changement de fuseau horaire ou d’heure d’été, une notification
  peut être décalée d’une heure jusqu’à la prochaine ouverture d’Envelo.
- Les réglages Android d’Envelo listent séparément les prélèvements à
  venir, les enveloppes, les abonnements et le résumé de la semaine, pour
  changer leur son ou en couper un.
- Le rythme et l’invitation appartiennent à ce téléphone, comme les autres
  réglages des notifications.

## Sauvegarde et restauration

Dans **Réglages → Données et sauvegarde** :

- **Exporter une sauvegarde** enregistre tout votre budget dans un fichier.
  Gardez-le en lieu sûr : un ordinateur, un espace en ligne, un e-mail à
  vous-même. Le fichier n’est pas chiffré.
- **Restaurer une sauvegarde** remplace tout ce qui se trouve sur cet appareil
  par le contenu du fichier. Exportez d’abord une sauvegarde si vous voulez
  garder les données actuelles.

Exportez une sauvegarde avant de changer de téléphone, et de temps en temps.

## Repartir de zéro

Pour tout effacer et repartir de rien, par exemple après avoir essayé
Envelo avec des montants inventés ou avant de donner votre téléphone :
**Réglages → Données et sauvegarde → Tout réinitialiser**, tout en bas.

1. Un premier message dit ce qui est effacé. **Exporter d’abord une
   sauvegarde** enregistre une sauvegarde, comme la ligne au-dessus, puis
   affiche à nouveau le message. Appuyez sur **Continuer** pour poursuivre,
   ou sur **Annuler**.
2. Un second message demande une dernière fois : **Tout effacer** efface,
   **Annuler** garde tout.

Sur ce téléphone, Envelo efface alors :

- tout le budget : foyer, revenus, enveloppes, transactions, prélèvements
  et abonnements, et ce que l’import a retenu ;
- tous les réglages de ce téléphone : thème, langue, notifications, la
  durée des Rapports, les colonnes choisies pour l’import ;
- les notifications prévues, et celles encore affichées ;
- une mise à jour téléchargée mais pas encore installée.

Les fichiers de sauvegarde que vous avez exportés ne sont pas touchés, ni
les autorisations données dans les réglages d’Android. Envelo redémarre
ensuite comme au premier lancement : les quatre diapositives, dans la
langue du téléphone, puis l’accueil.

Impossible d’annuler. Pour retrouver votre budget, choisissez **Restaurer
une sauvegarde** sur l’accueil avec un fichier exporté
(`envelo-backup-2026-12-20.json`, par exemple). Les réglages comme le thème
ne sont pas dans les sauvegardes : choisissez-les à nouveau.

## Mises à jour

Envelo est publié sur
[GitHub Releases](https://github.com/FlorianRuen/Envelo/releases). Les
versions téléchargées depuis cette page peuvent rechercher une nouvelle
version une fois par jour, sur GitHub, et vous la proposer. Elles ne le font
que si vous le voulez : la dernière diapositive du premier lancement vous le
demande, et **Réglages → Mises à jour → Vérifier automatiquement** l’active
ou le désactive à tout moment. D’ici là, Envelo ne fait aucun appel réseau.
Activée au premier lancement, la première vérification a lieu la fois
suivante où vous ouvrez l’application.

Les nouvelles versions viennent de GitHub Releases, pas du store d’où vous
avez peut-être installé Envelo. Pour vérifier une fois sans activer la
vérification automatique, appuyez sur **Rechercher** dans
**Réglages → Mises à jour**.

Si vous avez mis à jour depuis la version 0.7.0 ou une plus ancienne, qui
vérifiait sans demander, la vérification automatique reste activée :
désactivez-la dans les Réglages si vous préférez.

Avant de mettre à jour, **Nouveautés** montre ce qui a changé, dans la langue
de l’application. Si vous avez sauté des versions, vous les voyez toutes
depuis la vôtre, de la plus récente à la plus ancienne.

Lors d’une mise à jour, Envelo télécharge la version adaptée à votre téléphone
et vérifie que le fichier est intact. Il ouvre ensuite l’installateur
d’Android. La première fois, Android vous demande d’autoriser Envelo à
installer des applications. Autorisez-le, revenez, et appuyez sur
**Installer**. Vos données sont conservées.

## Support et À propos

**Réglages → Support** ouvre GitHub, dans votre navigateur ou l’app GitHub :

- **Guide d’utilisation** : ce guide, dans la langue de l’application, pour
  votre version.
- **Signaler un bug** : le formulaire de bug, avec votre version d’Envelo
  déjà remplie. Rien d’autre n’est envoyé : écrivez le reste vous-même,
  avec des montants inventés, car les tickets sont publics.
- **Proposer une fonctionnalité** : le formulaire pour une idée. Décrivez
  d’abord votre situation.
- **Mettre une étoile à Envelo sur GitHub** : la page du projet ; une
  étoile aide d’autres personnes à le trouver.

Si aucune app du téléphone ne peut ouvrir le lien, Envelo le dit et
propose **Copier le lien**, pour le coller dans un navigateur.

**Réglages → À propos** montre la version, ce que fait Envelo, un lien vers
le code source, et la licence : Envelo est un logiciel libre sous licence
GNU GPL v3.

## Questions

**Où sont mes données ?** Dans une base de données à l’intérieur de
l’application, uniquement sur votre téléphone. Personne d’autre ne peut les
voir, et rien n’est envoyé nulle part. La seule connexion réseau est la
recherche de mises à jour auprès de GitHub, si vous l’activez ou appuyez
sur **Rechercher**.

**Et si je désinstalle l’application ?** Les données sont supprimées avec
elle. Exportez d’abord une sauvegarde.

**Puis-je l’utiliser sur deux appareils ?** Pas encore. Une synchronisation
chiffrée via votre propre Google Drive est prévue. Voir la
[feuille de route](ROADMAP.md).

**J’ai trouvé un bug ou j’ai une idée.** Dans **Réglages → Support**,
appuyez sur **Signaler un bug** ou **Proposer une fonctionnalité**. Vous
pouvez aussi ouvrir une
[issue sur GitHub](https://github.com/FlorianRuen/Envelo/issues) directement.
