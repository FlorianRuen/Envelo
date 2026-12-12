# 0016. Bank import: ignore the rest, insurers, Car, Gifts, health refunds, yearly payments

- Status: Implemented; R2, R19, R25, R34, R35 and R36 amended by [0017](0017-import-every-envelope-empty-hidden.md)
- Roadmap: Phase 3, "Bank import: ignore the rest, insurers, Car, Gifts, health refunds, yearly payments" (#116)
- ADRs: [0008](../adr/0008-bank-statement-import.md) (bank exports read on the device), [0009](../adr/0009-synthetic-bank-fixtures.md) (synthetic test data), [0003](../adr/0003-budget-model.md) (budget model, no rollover), [0004](../adr/0004-recurring-operations.md) (recurring operations, yearly ones posted in one go), [0002](../adr/0002-money-and-dates.md) (money, dates)
- Specs: [0009](0009-bank-statement-import.md) (amended here: R13, R17, R18, R24, R25, R27, R31, R32, R36), [0010](0010-import-fewer-lines-more-envelopes.md) (amended here: R7, R10, R11, R13, decision Q2), [0011](0011-subscriptions.md) (amended here: R10, decision Q6, AC8), [0003](0003-onboarding-quick-start.md) (amended here: R4), [0002](0002-design-language.md) (envelope icons)
- Date: 2026-12-12

## Problem

The maintainer tried `v0.5.0` with real Crédit Mutuel and BoursoBank
exports (#116). Several things got in the way:

- At the end of the review, the lines nobody could place had only two
  ways out: place them one by one, or put them all in Misc, which then
  grew by their total. Often they are small one-off purchases that
  should count nowhere.
- The insurance payments landed in Insurance, as spec 0010 wanted, but
  the recurring payments created from them showed in Recurring →
  Subscriptions: spec 0011, R10 flags as a subscription every
  suggestion of an Insurance envelope, and every suggestion found from
  one line. Insurance is insurance, not a subscription.
- A Crédit Mutuel tax direct debit, `PRLV SEPA DIRECTION GENERALE DE
  SOLDE IMPOT …`, stayed "to check": the payee key is built from the
  first 32 characters of the label (spec 0009, R12), "DIRECTION GENERALE
  DE", and the word IMPOT comes after.
- Many insurers are unknown (ACM, the Crédit Mutuel group's insurer,
  among them), and so are the shops of everyday categories people
  expect an envelope for: the car (fuel, tolls, parking, the garage),
  the house, clothes, children, pets, holidays, gifts.
- Taxes and Insurance only exist after an import; a budget set up
  without one does not have them.
- Gifts bought in December make the next proposed amounts too high.
- Health refunds from the national health insurance (CPAM) or a mutual
  insurer are not always recognised as refunds.
- A yearly payment seen once (property tax, car insurance, a yearly
  subscription) is either proposed as monthly or not at all.

## Goals

- **Ignore the rest**: one tap to count the lines left to check in no
  envelope, while they still help find recurring payments.
- Insurance, loans, taxes and bank fees are **never created as
  subscriptions** by the import.
- Find keywords in the **whole label**, not only in its first 32
  characters, so the Crédit Mutuel tax label goes to Taxes.
- More **insurers**, and health mutual insurers in **Health**.
- New envelopes the import proposes when lines go there: **Car**,
  **Home**, **Clothing**, **Children**, **Pets**, **Holidays** and
  **Gifts**.
- **Taxes, Insurance and Gifts** among the quick start's suggested
  envelopes.
- **Gifts** at 0 €: what goes there does not raise any proposed amount.
- **Health refunds** lower Health's proposed amount, and are never
  taken for a salary.
- **Looks yearly**: a yearly recurring payment proposed for a known
  yearly payment seen once.

## Non-goals

- Importing the bank lines as transactions: still the roadmap's
  "Later" (spec 0009, C7). Health refunds and ignored lines change the
  proposed amounts only; no transaction is written.
- Spreading a yearly payment over twelve months (a sinking fund): needs
  rollover ([ADR 0003](../adr/0003-budget-model.md), "No rollover in
  V1"); the roadmap's "Later" ("Rollover and savings envelopes,
  spreading yearly payments").
- A screen to edit the keyword table, or to list and edit payee rules:
  unchanged from spec 0009.
- Finding an envelope by several icons (a "Fuel" envelope with the
  `fuel` icon taken as Car): one icon per row, as today (edge cases).
- Correcting the subscription flags that `v0.5.0` imports already set
  (Q14): the person switches them off in the editor.
- Smarter placement by a model on the phone: the roadmap's "Later".
- Everything else in specs 0009, 0010 and 0011 is unchanged.

## Behaviour

### Ignore the rest

- **R1. The button** (amends spec 0010, R7). Under the To check rows,
  next to **Put the rest in Misc**, a second button **Ignore the rest**.
  It takes every payee still to check in the sizing period (spec 0010,
  R1) out of the calculation: their lines count in no envelope, like a
  line left out with "Leave out of the calculation" (spec 0009, R23).
  No payee rule is saved: the next import asks about them again.
- **R2. What they still do.** Ignored lines still count, over the whole
  files, for finding recurring payments (spec 0009, R25; R30 below).
  Salaries are never to check, so the incomes do not change. A recurring
  suggestion whose latest line was ignored has its envelope to choose,
  as a line without an envelope has today (spec 0009, R27); applied
  without one, it goes to Misc, as today.
- **R3. No confirmation, an undo.** Nothing is saved before Apply, so
  the button acts at once and a snackbar says "{count} lines not
  counted" with **Undo**, which puts them back to check.
- **R4. Where they go.** The ignored lines leave To check and appear in
  the closed **Ignored** group (spec 0009, R14), one row per payee (as
  spec 0010, R5), with the reason "Not counted in any envelope". Tapping
  a row opens the payee's sheet: choosing an envelope places its lines
  there and counts them again (with "Always for" as in spec 0010, R6).
- **R5. Before applying** (amends spec 0009, R32). The dialog "{count}
  lines without an envelope" gets a third button: **Ignore them**, which
  does what R1 does, then applies. The other two buttons are unchanged.
- **R6. Summaries.** The review's summary lines (spec 0009, R31; spec
  0010, R3) are unchanged. The summary after Apply (spec 0009, R33) is
  unchanged: ignored lines save nothing.
- **R7. Quick start.** Step 3 from a bank export (spec 0009, R36) has
  the same button, snackbar and dialog choice.

### Subscriptions from the import

- **R8. What is created as a subscription** (replaces spec 0011, R10).
  A recurring suggestion the import creates is a subscription only when:
  - its payee key holds a keyword of the Subscriptions row (R17: NETFLIX,
    SPOTIFY, AMAZON PRIME…); or
  - its envelope has the icon `subscriptions`, `internet` or `phone`.

  Never when its envelope has the icon `insurance`, `loans`, `taxes` or
  `bankFees`, even if one of the cases above applies (a rule moved a
  streaming payment to Insurance). Being found from a single line no
  longer makes a subscription. No commitment date is set, as today.
- **R9. The one-line hint** (amends spec 0009, R25 and spec 0010, R13).
  Insurers and loan companies paid by card are still found as recurring
  from one line (spec 0010, R13) and suggested unticked. The hint under
  a suggestion found from one line reads "Looks like a subscription"
  only when R8 makes it a subscription, "Seen once in the files"
  otherwise.
- **R10. Existing recurring payments** are not changed: the import does
  not touch the flag of a recurring payment it matches (spec 0009, R26),
  and no migration changes stored flags. The person can switch
  "Subscription or contract" off, or on for a contract they want to
  follow, in the editor (spec 0011, R1).

### Where keywords are looked for

- **R11. The payee key, then the whole label** (amends spec 0009, R17,
  step 2). Built-in keywords are looked for, as whole words:
  1. in the payee key (spec 0009, R12): when it holds a keyword of any
     row, the key decides, as today;
  2. otherwise, in the **label's words**: the whole bank label cleaned
     as for the payee shown (spec 0009, R10: operation words, card
     numbers, dates, SEPA references and digits removed), in upper case
     without accents, with no 32-character cut.

  Payee rules (step 1) and bank categories (step 3) are unchanged.
  Example: `PRLV SEPA DIRECTION GENERALE DE SOLDE IMPOT 7740123456` has
  the key "DIRECTION GENERALE DE", which holds no keyword; its words are
  "DIRECTION GENERALE DE SOLDE IMPOT", which hold IMPOT: Taxes, not a
  guess.
- **R12. Whole words.** Every keyword, short ones included (ACM, MMA,
  GMF, AXA, BP, ASF), matches whole words only, in the key and in the
  label's words: ACM matches "ACM IARD", not "LACMA"; MMA matches "MMA
  IARD", not "EMMA". This is how the key is matched today; R11 keeps it
  for the label's words.
- **R13. The same search elsewhere.** The words that make a line
  recurring (spec 0009, R25: a Subscriptions keyword; spec 0010, R13:
  an insurer or a loan company), a subscription (R8), a health refund
  (R26) or a yearly payment (R30) are looked for the same way: the key
  first, then the label's words.
- **R14.** A CSV line and the OFX line of the same payment can now be
  placed differently when the keyword is after the 32nd character (OFX
  `NAME` is cut there, spec 0009, R12): the CSV one is placed, the OFX
  one is to check. Both have the same payee key, so a rule saved from
  either places both.

### Which keyword wins

- **R15. Priority** (replaces spec 0009, R17's "the first row wins" and
  R18's tie rule). When the key (or the label's words) holds keywords
  of several rows:
  1. a sure keyword beats a guess;
  2. then the **longest** keyword wins, in characters once normalised
     ("UBER EATS", Outings, beats "UBER", Transport; "INTERMARCHE
     STATION", Car, beats "INTERMARCHE", Groceries; "ASSURANCE VIE",
     Savings, beats "ASSURANCE", Insurance);
  3. then the row that comes first in the table.

  As today, a line matched by keywords of two different rows is a guess
  (spec 0009, R18), and so is a line matched by a guess keyword.
- **R16. Card or direct debit.** TOTALENERGIES and ENI sell both
  electricity or gas and fuel. In Energy they match only direct debits
  (spec 0009, R25's definition: "PRLV SEPA", "PRELEVEMENT", OFX
  `DIRECTDEBIT`); in Car they match only the other lines (card
  payments). `PRLV SEPA TOTALENERGIES ELECTRICITE` goes to Energy (a
  guess, as today); `TOTALENERGIES LYON 05/11 CARTE X482` goes to Car.

### The placement table

- **R17. The full table** (replaces spec 0009, R17's table and spec
  0010, R10's). In this order; *guesses* in italics. Keywords are written
  as they are matched: upper case, no accents, every character that is
  not a letter replaced by a space (`H&M` is `H M`, `AG2R` is `AG R`,
  `BOOKING.COM` holds `BOOKING`). Bank categories are matched at the
  start of the bank's category, then of its parent, ignoring case and
  accents, as today. Changes from today are in **bold**.

  | # | Envelope (icon) | Keywords | Bank categories |
  | --- | --- | --- | --- |
  | 1 | Rent (`home`) | LOYER, FONCIA, NEXITY, CITYA, ORPI, OPH, HLM | Loyer |
  | 2 | Groceries (`groceries`) | CARREFOUR MARKET, CARREFOUR CITY, LIDL, ALDI, MONOPRIX, FRANPRIX, INTERMARCHE, SUPER U, PICARD, GRAND FRAIS, BIOCOOP, NATURALIA; *CARREFOUR, LECLERC, AUCHAN, CASINO, CORA, HYPER U* | Alimentation, Supermarché |
  | 3 | Transport (`transport`) | SNCF, RATP, NAVIGO, **OUIGO, TRAINLINE**, UBER, **BOLT, HEETCH**, BLABLACAR (**fuel and tolls moved to Car**) | Transports (**Carburant moved to Car**) |
  | 4 | Energy (`energy`) | EDF, ENGIE, ENI (**direct debits only**), EKWATEUR, VEOLIA, SUEZ; *TOTALENERGIES* (**direct debits only**) | Énergie, Eau |
  | 5 | Internet & phone (`internet`) | ORANGE, SFR, BOUYGUES TELECOM, FREE MOBILE, FREE TELECOM, SOSH, RED BY SFR | Téléphone, Téléphonie, Internet |
  | 6 | Subscriptions (`subscriptions`) | NETFLIX, SPOTIFY, DEEZER, DISNEY PLUS, CANAL, AMAZON PRIME, PRIME VIDEO, AMZN PRIME, YOUTUBE; *APPLE COM, GOOGLE* | Abonnements |
  | 7 | Health (`health`) | PHARMACIE, DOCTOLIB, CPAM, **AMELI**, MUTUELLE, DENTISTE, OPTIC, **OPTICIEN, AFFLELOU, KRYS, MEDECIN, CENTRE MEDICAL, CABINET MEDICAL, KINESITHERAPEUTE, ORTHODONTISTE, MGEN, AESIO, MALAKOFF HUMANIS, ALAN SA, ALAN INSURANCE, REMBT SOINS, REMB SOINS, REMBOURSEMENT SOINS, PRESTATIONS SANTE, FRAIS DE SANTE**; ***MALAKOFF, AG R, LABORATOIRE*** | Santé |
  | 8 | Outings (`outings`) | RESTAURANT, BRASSERIE, PRET A MANGER, CINEMA, UGC, PATHE, DELIVEROO, UBER EATS, MCDONALD, BURGER KING | Restaurants, Loisirs |
  | 9 | Savings (`savings`) | *LIVRET A, LDDS, LEP, PEL, ASSURANCE VIE* | Épargne |
  | 10 | Taxes (`taxes`) | DGFIP, **DRFIP, DDFIP, FINANCES PUBLIQUES**, IMPOT, IMPOTS, TRESOR PUBLIC, TAXE FONCIERE, TAXE HABITATION | Impôts, Taxes |
  | 11 | Loans and credits (`loans`) | ECH PRET, PRET IMMO, CREDIT IMMO, COFIDIS, CETELEM, SOFINCO, FLOA, ONEY, FRANFINANCE | Crédits, Emprunts, Prêts |
  | 12 | Insurance (`insurance`) | MAIF, MACIF, MATMUT, AXA, ALLIANZ, GROUPAMA, GMF, MAAF, DIRECT ASSURANCE, **ACM, ASSURANCES DU CREDIT MUTUEL, LUKO, GENERALI, MMA, PACIFICA, SOGESSUR, BPCE ASSURANCES, BPCE IARD, CARDIF, SWISS LIFE, SWISSLIFE, HISCOX, LEOCARE, LOVYS, ABEILLE IARD, ABEILLE VIE, ABEILLE ASSURANCES, AVIVA, AMV**; *ASSURANCE, **ASSURANCES*** | Assurance |
  | 13 | Bank fees (`bankFees`) | F COTIS, COTIS CARTE, FRAIS TENUE, FRAIS BANCAIRES, COMMISSION INTERVENTION, AGIOS, INTERETS DEBITEURS | Frais bancaires |
  | 14 | **Car (`car`)** | Fuel: ESSO, SHELL, AVIA, TOTAL ACCESS, TOTALENERGIES and ENI (card payments only), DYNEFF, CARBURANT, CARBURANTS, STATION SERVICE, CARREFOUR STATION, LECLERC STATION, STATION LECLERC, INTERMARCHE STATION, STATION INTERMARCHE, STATION U, AUCHAN CARBURANT; electric charging: IONITY, FASTNED, IZIVIA, CHARGEMAP; tolls: PEAGE, APRR, SANEF, VINCI AUTOROUTES, AUTOROUTES, COFIROUTE, ASF, ESCOTA, ULYS, BIP GO; parking: PARKING, STATIONNEMENT, INDIGO, SAEMES, EFFIA, ONEPARK, ZENPARK, PAYBYPHONE, FLOWBIRD, EASYPARK; garage and tyres: NORAUTO, FEU VERT, SPEEDY, MIDAS, POINT S, EUROMASTER, VULCO, CARGLASS, FRANCE PARE BRISE, ROADY, AUTOBACS, ELEPHANT BLEU; roadworthiness test: CONTROLE TECHNIQUE, DEKRA, AUTOSUR, SECURITEST; other: AUTO ECOLE, ANTAI; *BP, AREA* | Carburant, Péage, Parking, Stationnement, Entretien véhicule, Auto |
  | 15 | **Home (`furniture`)** | LEROY MERLIN, CASTORAMA, BRICO DEPOT, BRICOMARCHE, BRICORAMA, MR BRICOLAGE, WELDOM, LAPEYRE, POINT P, IKEA, CONFORAMA, MAISONS DU MONDE, ALINEA, DARTY, JARDILAND, BOTANIC; *BUT, BOULANGER, GIFI, TRUFFAUT* | Bricolage, Jardin, Ameublement, Mobilier, Électroménager, Équipement de la maison |
  | 16 | **Clothing (`clothes`)** | KIABI, ZARA, UNIQLO, CELIO, JULES, PRIMARK, BERSHKA, PULL BEAR, PROMOD, CAMAIEU, ETAM, JENNYFER, BRICE, GEMO, ZALANDO, SHEIN, ERAM, COURIR, FOOT LOCKER, SAN MARINA; *H M, MANGO, LA HALLE, VINTED* | Vêtements, Habillement, Chaussures |
  | 17 | **Children (`children`)** | CRECHE, PAJEMPLOI, ASSISTANTE MATERNELLE, CANTINE, RESTAURATION SCOLAIRE, PERISCOLAIRE, GARDERIE, CENTRE DE LOISIRS, OKAIDI, OBAIBI, VERTBAUDET, SERGENT MAJOR, DU PAREIL AU MEME, JACADI, AUBERT; *ECOLE* | Enfants, Garde d'enfants, Scolarité, Crèche |
  | 18 | **Pets (`pets`)** | VETERINAIRE, ANIMALERIE, ANIMALIS, MAXI ZOO, ZOOPLUS, BITIBA, WANIMO, TOM CO | Animaux |
  | 19 | **Holidays (`holidays`)** | AIRBNB, BOOKING, EXPEDIA, ABRITEL, OPODO, LASTMINUTE, VVF, PIERRE ET VACANCES, CENTER PARCS, BELAMBRA, ODALYS, CLUB MED, GITES DE FRANCE, AIR FRANCE, EASYJET, RYANAIR, TRANSAVIA, VOLOTEA, VUELING, ACCOR, IBIS, NOVOTEL, CAMPANILE, KYRIAD; *HOTEL, CAMPING, MERCURE, ESF* | Voyages, Vacances, Hôtel, Hébergement |
  | 20 | **Gifts (`gifts`)** | CADEAU, CADEAUX, FLEURISTE, INTERFLORA, MONCEAU FLEURS, SMARTBOX, WONDERBOX, LEETCHI; *KING JOUET, JOUECLUB, LA GRANDE RECRE, PICWICTOYS, TOYS R US, NATURE ET DECOUVERTES, AQUARELLE* | Cadeaux |

  Rows 1 to 9 point to template envelopes (spec 0003, R4) and, from
  this spec, rows 10, 12 and 20 too (R36). Rows 10 to 20 have an
  envelope the import creates when the budget has none (R19). Keywords
  marked as guesses are shops or words that also mean something else:
  a toy shop is often a gift but not always, BUT and MANGO are common
  words, BOULANGER is a chain of household appliances but bakeries can
  hold the word, HOTEL is also in "HOTEL DE VILLE", ECOLE in a school
  canteen or a driving school (AUTO ECOLE, longer, goes to Car by R15).
  FNAC, CULTURA, AMAZON, DECATHLON and CDISCOUNT sell too many kinds of
  things: they are not keywords; their lines stay to check.
- **R18. Keyword checks.** As spec 0010, R10 asked, the implementation
  checks the table against the label shapes of the maintainer's real
  exports, reporting counts only ([ADR 0009](../adr/0009-synthetic-bank-fixtures.md)),
  and the pull request lists any keyword it changes.

### New envelopes

- **R19. Created when lines go there** (extends spec 0010, R10). Like
  Taxes, Loans and credits, Insurance and Bank fees, each new row is
  found in the budget by its icon, whatever its name; when the budget
  has none that is not archived and lines go there, the import proposes
  to create it, ticked, with its name and icon:

  | Envelope | Id before it exists | Icon | English | French |
  | --- | --- | --- | --- | --- |
  | Car | `import:new-car` | `car` (new, R21) | Car | Automobile |
  | Home | `import:new-home` | `furniture` | Home | Maison |
  | Clothing | `import:new-clothing` | `clothes` | Clothing | Vêtements |
  | Children | `import:new-children` | `children` | Children | Enfants |
  | Pets | `import:new-pets` | `pets` | Pets | Animaux |
  | Holidays | `import:new-holidays` | `holidays` | Holidays | Vacances |
  | Gifts | `import:new-gifts` | `gifts` | Gifts | Cadeaux |

  The ids follow spec 0010's (`import:new-taxes`, `import:new-loans`,
  `import:new-insurance`, `import:new-bank-fees`) and
  `import:new-withdrawals`; the app replaces them with real ids when it
  applies the import.
- **R20. Order of the proposals.** In the review's create rows and in
  the quick start's step 3 (spec 0010, R11): Taxes, Loans and credits,
  Insurance, Bank fees, Car, Home, Clothing, Children, Pets, Holidays,
  Gifts, then Withdrawals and Misc. In the quick start, Taxes, Insurance
  and Gifts are templates (R36) and keep their template place instead.
- **R21. The `car` icon.** A new envelope icon key `car`, shown as the
  car Material icon (`directions_car_rounded`), with the transport
  icon's suggested colour. The `transport` key, whose envelope now holds
  trains, metro, buses and ride-hailing, is shown as a train
  (`train_rounded`) instead of the car, so that Transport and Car do not
  look the same side by side. Only the picture changes: the stored key
  `transport` stays (spec 0002, keys are never renamed). Both can be
  chosen in the envelope editor.

### Gifts

- **R22. Left out by default.** A line that goes to Gifts, by a keyword,
  a rule, a bank category or the person, starts **left out of the
  calculation** (spec 0009, R23): Gifts' proposed amount does not count
  it, and no other envelope does either. A line moved out of Gifts to
  another envelope counts again. In Gifts' breakdown, each line shows
  "Leave out of the calculation" on, and the person can switch it off to
  count it.
- **R23.** Gifts' breakdown starts with the line "Gifts are one-off
  spending: their lines are left out of the calculation."
- **R24. Its amount.** With its lines left out, Gifts proposes 0 €: a
  new Gifts envelope (from the import or the quick start) is created at
  0 € (R34); an existing one keeps its allocation, nothing is proposed.
  The person sets an amount before Christmas or a birthday.

### Envelopes whose lines are all left out

- **R25. Still listed** (amends spec 0009, R24 and R36). An envelope
  with lines in the sizing period that are all left out (Gifts, a
  yearly payment, or lines the person left out) stays in the review's
  list, so its breakdown can be opened and a line counted again:
  - on an existing budget, an existing envelope shows its current
    allocation and "No line counted"; nothing is proposed, unticked;
  - an envelope the import creates (R19) is proposed at **0 €**,
    ticked, so that it exists for its lines and its recurring payments;
  - in the quick start from a bank export, a template envelope is
    switched on at 0 €.

### Health refunds

- **R26. What is a health refund.** A credit whose key or label's words
  (R11) hold a keyword of the Health row (CPAM, AMELI, MUTUELLE, MGEN,
  ALAN SA, REMBT SOINS…) is a **refund** placed in Health.
- **R27. Never a salary** (amends spec 0009, R13). Such a credit is not
  a salary, even when its label holds a salary word ("VIR HARMONIE
  MUTUELLE REMBT TRAITEMENT" holds TRAITEMENT) or it repeats every month
  above 500 €. Exception: daily sick-leave allowances, whose label holds
  "INDEMNITES JOURNALIERES", "IND JOURNALIERES" or "IJSS", are salaries,
  as FRANCE TRAVAIL is (spec 0009, R13): they replace pay.
- **R28. How they count.** As every refund (spec 0009, R16): they lower
  Health's spending in the sizing period, and Health's proposed amount
  is what is left, rounded up to 10 € (spec 0009, R22); zero or less
  proposes nothing. No transaction is written.
  Example: pharmacy 46.40 € in November, refunds of 17.50 € (CPAM) and
  12.00 € (Harmonie Mutuelle): 16.90 €, proposed 20 €.
- **R29. How they show.** In Health's breakdown and in the payee rows
  (spec 0010, R5), a refund's amount has a minus and the word "Refund"
  ("−17.50 € · Refund"). A credit "REMBT" with no Health word (a shop
  refunding a return) is a refund placed by its other words, or to
  check, as today: it is not taken for a health refund.

### Looks yearly

- **R30. A yearly payment seen once.** A payee with a **single expense
  line** in all the files is proposed as a **yearly** recurring payment,
  instead of a monthly one, when:
  1. its key or label's words (R11) hold a yearly word: TAXE FONCIERE,
     TAXE HABITATION, ANNUEL, ANNUELLE, ANNUAL, YEARLY, COTISATION
     ANNUELLE, ABONNEMENT ANNUEL; or
  2. its envelope is Insurance (icon `insurance`) and the amount is
     **150** or more of the budget's major unit (150 €); or
  3. its envelope is Subscriptions (icon `subscriptions`) and the amount
     is **50** or more (50 €: AMAZON PRIME at 69.90 € a year, not 6.99 €
     a month).

  Not when its label also holds MENSUEL, MENSUELLE, MENSUALITE,
  MENSUALISATION or MONTHLY (a property tax paid monthly).
- **R31. Monthly stays monthly.** A payee found every month (two lines
  or more, spec 0009, R25) is monthly, whatever its words or amounts. A
  single line that R30 does not make yearly is proposed as today:
  monthly, unticked, when spec 0009, R25 finds it.
- **R32. The suggestion.** Unticked, named after the payee, with the
  amount of the line, yearly, due on the line's day and month, starting
  on the next such date after today (nothing is posted for the past,
  [ADR 0004](../adr/0004-recurring-operations.md)), in the line's
  envelope. Its row reads "{amount} every year on {date}" and "Looks
  yearly" ("482.30 € every year on 2 Oct"). Tapping it opens the
  recurring editor filled in, as today. Its subscription flag follows R8
  (a yearly AMAZON PRIME is a subscription; a yearly MAIF is not).
- **R33. Out of the monthly amount.** When the line is in the sizing
  period, it starts left out of the calculation, as Gifts' lines do: a
  480 € car insurance must not make Insurance 480 € a month. Its
  breakdown line shows "Looks yearly" and can be counted again. Once
  applied, the yearly payment is posted in one go in its month (ADR
  0004); spreading it is the roadmap's "Later".

### Applying

- **R34.** Applying (spec 0009, R33) creates the ticked new envelopes
  with their proposed amount, 0 € included, and saves the rest as
  today. A new envelope that is unticked is not created; its lines'
  recurring payments go to Misc, as today.

### The quick start

- **R35. Suggested envelopes** (amends spec 0003, R4; supersedes spec
  0010, decision Q2 for Taxes and Insurance). Without a bank export,
  step 3 suggests three more envelopes, switched on:

  | Envelope | Share |
  | --- | --- |
  | Rent | 30 % |
  | Groceries | 12 % |
  | Transport | 8 % |
  | Outings | 6 % |
  | Energy | 4 % |
  | Internet & phone | 3 % |
  | Subscriptions | 2 % |
  | Health | 2 % |
  | **Insurance** | **3 %** |
  | **Taxes** | **2 %** |
  | **Gifts** | **0 %** |
  | Savings | 10 % |

  The rest (18 %) is left to allocate, and Misc starts at 0, as today.
  Gifts starts at 0 €, switched on: an envelope to put presents in,
  filled when needed. Loans and credits, Bank fees, Car, Home, Clothing,
  Children, Pets and Holidays are not suggested: they are created by the
  import when lines go there, or by hand.
- **R36. From a bank export** (amends spec 0009, R36). Taxes, Insurance
  and Gifts are template envelopes there too: switched on with their
  proposed amount when lines go there (Gifts and envelopes whose lines
  are all left out at 0 €, R25), switched off at 0 otherwise. The new
  envelopes of R19 other than Gifts are added when lines go there, as
  spec 0010, R11 does.

### Examples

**Existing budget, three months, Crédit Mutuel.** Sam's budget starts
on the 1st and has Rent, Groceries, Transport (60 €), Energy, Internet &
phone, Subscriptions (with a recurring Netflix at 15.99 € on the 5th),
Health and Misc. Sam imports a CSV from 1 September to 30 November
2026: November sizes the envelopes. Merchants, amounts, references and
card digits are invented:

```
03/11/2026;03/11/2026;-42,60;;PRLV SEPA ALLIANZ IARD ECH/031126;…
05/11/2026;05/11/2026;-15,99;;PRLV SEPA NETFLIX.COM;…
06/11/2026;06/11/2026;-61,30;;TOTALENERGIES LYON 05/11 CARTE X482;…
08/11/2026;08/11/2026;-18,40;;APRR VILLEFRANCHE 07/11 CARTE X482;…
12/11/2026;12/11/2026;-9,00;;INDIGO GARE PART DIEU 11/11 CARTE X482;…
14/11/2026;14/11/2026;-74,00;;PRLV SEPA TOTALENERGIES ELECTRICITE;…
15/11/2026;15/11/2026;-312,00;;PRLV SEPA DIRECTION GENERALE DE SOLDE IMPOT 7740123456;…
18/11/2026;18/11/2026;-69,90;;AMAZON PRIME FR 17/11 CARTE X482;…
20/11/2026;20/11/2026;-45,00;;INTERFLORA 19/11 CARTE X482;…
21/11/2026;21/11/2026;-38,97;;KIABI LYON 20/11 CARTE X482;…
22/11/2026;22/11/2026;-46,40;;PHARMACIE DES HALLES 21/11 CARTE X482;…
24/11/2026;24/11/2026;;17,50;VIR CPAM DU RHONE REMBT SOINS;…
25/11/2026;25/11/2026;;12,00;VIR HARMONIE MUTUELLE REMBT TRAITEMENT;…
26/11/2026;26/11/2026;-6,20;;BOULANGERIE MARTIN 26/11 CARTE X482;…
27/11/2026;27/11/2026;-23,00;;LE COMPTOIR 27/11 CARTE X482;…
28/11/2026;28/11/2026;;2410,00;VIR ACME SAS SALAIRE NOVEMBRE;…
```

The Allianz, Netflix and TotalEnergies electricity direct debits are
also in September and October, at the same amounts; a single
`PRLV SEPA MAIF CONTRAT AUTO` of 482.30 € is on 2 October.

- Placement: Allianz → Insurance; TotalEnergies by card, APRR and
  Indigo → Car; TotalEnergies by direct debit → Energy (a guess); the
  tax line → Taxes, from its label's words (R11); Amazon Prime →
  Subscriptions; Interflora → Gifts, left out (R22); Kiabi → Clothing;
  the two refunds → Health (R26), the Harmonie Mutuelle one not a
  salary (R27).
- To check: "Le Comptoir · 1 line · 23.00 €", "Boulangerie Martin · 1
  line · 6.20 €". Sam taps **Ignore the rest**: "2 lines not counted",
  Undo; they move to Ignored, "Not counted in any envelope". Misc gets
  nothing.
- Sam opens Taxes' breakdown and leaves the 312 € tax balance out: it
  is a one-off.
- Envelopes:
  - Subscriptions 20 € (15.99 €; Amazon Prime left out, R33);
  - Health 20 € (46.40 − 17.50 − 12.00 = 16.90 €, R28);
  - Transport: no line in November any more (fuel went there before),
    not listed, stays at 60 €;
  - new, ticked: Taxes 0 € (its only line left out, R25), Insurance
    50 € (42.60 €), Car 90 € (61.30 + 18.40 + 9.00 = 88.70 €), Clothing
    40 € (38.97 €), Gifts 0 € (R24).
- Recurring:
  - Allianz, 42.60 € on the 3rd, every month, ticked, **not** a
    subscription (R8);
  - TotalEnergies electricity, 74.00 € on the 14th, ticked;
  - Amazon Prime Fr, "69.90 € every year on 18 Nov", "Looks yearly",
    unticked; a subscription if ticked (R8, R30);
  - Maif, "482.30 € every year on 2 Oct", "Looks yearly", unticked, not
    a subscription (R30, case 2);
  - Direction Generale De Solde Impot, 312.00 € on the 15th, "Seen once
    in the files", unticked (R9).
- Apply: five envelopes created (Taxes and Gifts at 0 €), allocations
  changed, the ticked recurring payments added. In Recurring →
  Subscriptions, Allianz is not listed.

**Quick start, no bank export.** Income 2,400 €: Rent 720 €, Groceries
290 €, Transport 190 €, Outings 140 €, Energy 100 €, Internet & phone
70 €, Subscriptions 50 €, Health 50 €, Insurance 70 € (3 % is 72 €),
Taxes 50 € (2 % is 48 €), Gifts 0 €, Savings 240 €: 1,970 € allocated,
430 € left to allocate.

**BoursoBank, home insurance by category.** A CSV line
`"PRLV SEPA HABITAT PROTECT 0042"`, merchant "Habitat Protect",
category "Assurance habitation et RC" under "Logement", −24.10 €: no
keyword matches; the category starts with "Assurance": Insurance, a
guess (spec 0009, R18). Not Rent, not Home.

## Data

| Data | Stored | Synced (phase 2) | In the backup |
| --- | --- | --- | --- |
| The new envelopes the person applies, 0 € ones included | yes, as any envelope | yes | yes |
| Their icon keys (`car` new; `furniture`, `clothes`, `children`, `pets`, `holidays`, `gifts` existing) | yes, the envelope's icon text | yes | yes |
| Yearly recurring payments applied | yes, as any recurring payment (frequency, month) | yes | yes |
| Subscription flags set by the import | yes, as today (R8 decides them) | yes | yes |
| Payee rules saved from a payee row | yes, as today | yes | yes |
| Ignored lines, left-out lines, refunds, "looks yearly" | no, computed during the review | no | no |

**No schema change, no migration, no backup format change.** `car` is a
new icon key, stored as text like any other (spec 0009 did the same for
`cash`, spec 0010 for `bankFees`). Changing how `transport` is drawn
changes no stored value. Stored subscription flags are not changed
(R10). Payee rules saved by earlier imports keep their priority over the
new keywords (spec 0009, R17, step 1).

## Screens and text

- **Review** (spec 0009, R31): "Ignore the rest" next to "Put the rest
  in Misc" (R1); the snackbar (R3); the Ignored group's new reason and
  payee rows (R4); the third button of the dialog (R5); the refund word
  on credits (R29); "No line counted" on an existing envelope whose
  lines are all left out (R25); the Gifts line in its breakdown (R23);
  "Looks yearly" on a breakdown line (R33); the recurring rows' yearly
  line and hints (R9, R32); the create rows of the seven new envelopes
  (R19).
- **Quick start**: step 3's three new suggestions (R35); from a bank
  export, the same review changes (R7, R36).
- **Envelope editor**: the `car` icon, and Transport's new picture
  (R21).

| Key | English | French |
| --- | --- | --- |
| `importIgnoreRest` | Ignore the rest | Ignorer le reste |
| `importIgnoredCount` | {count, plural, =1{1 line not counted} other{{count} lines not counted}} | {count, plural, =1{1 ligne non comptée} other{{count} lignes non comptées}} |
| `importIgnoreThem` | Ignore them | Les ignorer |
| `importReasonNotCounted` | Not counted in any envelope | Comptée dans aucune enveloppe |
| `importNoLineCounted` | No line counted | Aucune ligne comptée |
| `importGiftsLeftOut` | Gifts are one-off spending: their lines are left out of the calculation. | Les cadeaux sont des dépenses ponctuelles : leurs lignes ne comptent pas dans le calcul. |
| `importRecurringSeenOnce` | Seen once in the files | Vu une seule fois dans les fichiers |
| `importRecurringYearly` | {amount} every year on {date} | {amount} chaque année le {date} |
| `importLooksYearly` | Looks yearly | Semble annuel |
| `templateCar` | Car | Automobile |
| `templateHome` | Home | Maison |
| `templateClothing` | Clothing | Vêtements |
| `templateChildren` | Children | Enfants |
| `templatePets` | Pets | Animaux |
| `templateHolidays` | Holidays | Vacances |
| `templateGifts` | Gifts | Cadeaux |

`{date}` in `importRecurringYearly` is a day and a month, as the other
short dates of the review ("2 Oct", "2 oct."). Existing strings are
reused: `undo` for the snackbar, `refund` ("Refund", "Remboursement")
for R29, `importRecurringOneLine` ("Looks like a subscription") only
where R9 says, `importLeaveOut`, `importCreateEnvelope`, `templateTaxes`
and `templateInsurance` for the quick start. "Misc" stays the default
envelope's name, as in `importPutRestInMisc`.

## Edge cases

- **Ignore the rest, then Undo after other changes**: Undo puts back to
  check only the lines that the button took out and that are still
  without an envelope; a line placed since then stays placed.
- **Ignore the rest with nothing to check**: the button is not shown, as
  "Put the rest in Misc" is not.
- **An ignored line in a recurring payment**: still found (R2); its
  envelope is to choose, or Misc when applied without one.
- **A rule from an earlier import** to Transport for TOTAL ACCESS, or to
  Insurance for a mutual insurer: rules come first (spec 0009, R17), the
  line follows the rule, not the new table.
- **Fuel in Transport before**: from this version, fuel and tolls go to
  Car; Transport's proposal drops by as much, and a Car envelope is
  proposed. Sam can untick Car, then move the lines back with "Always
  for", which saves rules.
- **An envelope of the person with one of the icons**: found as that
  row's envelope, whatever its name ("Bricolage" with the `furniture`
  icon is Home), as spec 0010 says. A "Fuel" envelope with the `fuel`
  icon is not Car: one icon per row; Car is proposed, and the person can
  untick it and move the lines with "Always for".
- **Archived Car, Home… envelope**: a new one is proposed, as for the
  other import envelopes (spec 0010).
- **A town holding a keyword** (ORANGE, MALAKOFF): matched as today when
  it is in the key; MALAKOFF alone is a guess for that reason. A town
  past the 32nd character matters only when the key holds no keyword
  (R11).
- **APRIL**, an insurer, is also an English month name: spec 0009, R10
  removes month names from the key and the label's words, so APRIL lines
  are matched by ASSURANCE or ASSURANCES (guesses) or are to check.
- **"PRELEVEMENT A LA SOURCE"**: PRELEVEMENT is an operation word removed
  from the key (spec 0009, R10), and the instalments of income tax
  withheld at source are debited with DGFIP or IMPOT in their label: no
  keyword is needed.
- **A large insurer credit** (a claim paid, 1,500 €): a refund in
  Insurance; Insurance's spending becomes 0 or less and nothing is
  proposed (spec 0009, R22). The person leaves the credit out from the
  breakdown.
- **A health refund in a later month than the care**: the sizing period
  holds what it holds; a refund of October's care received in November
  lowers November's Health, as every refund does today.
- **Sick-leave allowances** (R27): proposed as an income, ticked, as a
  salary is; the person unticks it when the leave is over.
- **A yearly payment outside the sizing period** (MAIF in October with
  November sizing): proposed as yearly (R30), and not in any amount
  anyway (spec 0010, R2).
- **A monthly property tax seen once** without a monthly word in its
  label: proposed as yearly, unticked; the person changes it to monthly
  in the editor.
- **A yearly subscription already in the budget as yearly**: matched by
  payee key or by amount and date (spec 0009, R26), a new price only if
  the amount changed.
- **A one-month export** (Crédit Mutuel's default): every payee has one
  line; only R30's words and amounts make a yearly payment; the rest
  follows R31.
- **Gifts with a rule from the person** to another envelope (FLEURISTE
  → Outings): the rule wins; the line counts in Outings.
- **Gifts unticked**: not created; its lines, already left out, count
  nowhere; a recurring payment there goes to Misc.
- **Currencies**: the amounts of R30 (150, 50) are in the budget's major
  unit, as spec 0009's 500 for salaries.
- **Several devices**: nothing new is synced beyond envelopes, rules and
  recurring payments, as today.

## Acceptance criteria

- [ ] **AC1.** "Ignore the rest" leaves every payee to check of the
  sizing period out of the calculation, without rules; Misc's proposal
  does not change; the snackbar's Undo puts them back to check (R1, R3).
- [ ] **AC2.** Ignored lines are in the Ignored group, one row per payee
  with "Not counted in any envelope"; choosing an envelope there counts
  them again (R4).
- [ ] **AC3.** Ignored lines still make a payee recurring from three
  monthly lines (R2).
- [ ] **AC4.** The "lines without an envelope" dialog has "Ignore them",
  which ignores and applies (R5); the quick start's step 3 has the same
  button and choice (R7).
- [ ] **AC5.** A recurring suggestion of an insurer, a loan, taxes or
  bank fees, found from one line or from three, in a new or existing
  envelope, is created with "Subscription or contract" off; Netflix from
  one line, and a payment in an Internet & phone envelope, are created
  with it on (R8).
- [ ] **AC6.** One-line suggestions read "Looks like a subscription"
  only when they will be a subscription, "Seen once in the files"
  otherwise (R9).
- [ ] **AC7.** Applying an import does not change the subscription flag
  of an existing recurring payment (R10).
- [ ] **AC8.** `PRLV SEPA DIRECTION GENERALE DE SOLDE IMPOT 7740123456`
  goes to Taxes, not as a guess; its key is "DIRECTION GENERALE DE"
  (R11).
- [ ] **AC9.** ACM, MMA, GMF and AXA match whole words only: "ACM IARD"
  and "MMA IARD" go to Insurance, "LACMA" and "EMMA" do not (R12).
- [ ] **AC10.** Priority: "UBER EATS" goes to Outings (a guess), "UBER"
  to Transport, "INTERMARCHE STATION" to Car (a guess), "ASSURANCE VIE"
  to Savings (a guess), "CARREFOUR MARKET" to Groceries (R15).
- [ ] **AC11.** A TotalEnergies direct debit goes to Energy (a guess), a
  TotalEnergies card payment to Car (R16).
- [ ] **AC12.** One synthetic label per new keyword group lands in its
  row of R17: fuel, tolls, parking, garage and test in Car; SNCF stays
  in Transport; each of Home, Clothing, Children, Pets, Holidays and
  Gifts; the new insurers in Insurance; MGEN and ALAN SA in Health; FNAC
  and AMAZON alone stay to check.
- [ ] **AC13.** `PRLV SEPA ALLIANZ IARD` lines (invented references) go
  to Insurance and give a monthly recurring payment that is not a
  subscription (R8, R17).
- [ ] **AC14.** A BoursoBank line categorised "Assurance habitation et
  RC" under "Logement" goes to Insurance as a guess, not Rent or Home;
  "Carburant" under "Transports" goes to Car; "Impôts & Taxes" to Taxes
  (R17).
- [ ] **AC15.** When the budget has none, each of the seven envelopes of
  R19 is proposed for creation, ticked, with its name, icon and id; an
  envelope of the person with the same icon is used instead; an archived
  one is not (R19).
- [ ] **AC16.** The `car` icon can be chosen in the envelope editor;
  `transport` is drawn as a train; no stored value changes (R21).
- [ ] **AC17.** A line placed in Gifts starts left out, counts in no
  envelope, and counts again when moved out; a new Gifts is proposed at
  0 €, ticked; an existing one keeps its allocation, unticked (R22 to
  R25).
- [ ] **AC18.** An existing envelope whose lines are all left out shows
  "No line counted" and can open its breakdown; a new one is created at
  0 € when ticked (R25, R34).
- [ ] **AC19.** The example's Health amount: 46.40 − 17.50 − 12.00 →
  20 €; "VIR HARMONIE MUTUELLE REMBT TRAITEMENT" is not a salary; "VIR
  CPAM … INDEMNITES JOURNALIERES" is; refunds show "Refund" (R26 to
  R29).
- [ ] **AC20.** A single MAIF debit of 482.30 € and a single AMAZON PRIME
  card payment of 69.90 € are suggested yearly, unticked, on their day
  and month, starting after today; a MAIF debit of 38.20 € in each of
  three months stays monthly; a single DGFIP TAXE FONCIERE
  MENSUALISATION debit is not yearly (R30 to R32).
- [ ] **AC21.** A yearly line in the sizing period starts left out and
  shows "Looks yearly" in the breakdown (R33).
- [ ] **AC22.** The quick start without an export suggests Insurance
  3 %, Taxes 2 % and Gifts 0 €, in the order of R35; the example gives
  1,970 € allocated, 430 € left (R35). From an export, Taxes, Insurance
  and Gifts follow R36.
- [ ] **AC23.** The full example above gives its placements, rows,
  amounts and recurring suggestions.
- [ ] **AC24.** Every new string exists in English and French; the
  review and step 3 pass at 200 % text size.
- [ ] **AC25.** The user guide, in English and French, explains Ignore
  the rest, the new envelopes, Gifts, health refunds, "Looks yearly",
  and that insurance is not a subscription.
- [ ] **AC26.** Every test uses invented labels, amounts and references
  ([ADR 0009](../adr/0009-synthetic-bank-fixtures.md)); no line of a
  real export is in the repository.

## Open questions

None.

## Decisions

All recommended by the agent, accepted in advance by the maintainer, to
review after testing (2026-12-12):

- Q1, Ignore the rest: a second button next to "Put the rest in Misc";
  the lines are left out of every envelope but still find recurring
  payments; no rule saved; no dialog, a snackbar with Undo; the lines
  go to the Ignored group, payee rows "Not counted in any envelope";
  the Apply dialog gets "Ignore them"; the summaries are unchanged
  (R1 to R7).
- Q2, insurance never in Subscriptions: the import flags a suggestion as
  a subscription only for a Subscriptions keyword or a Subscriptions,
  Internet & phone or Phone envelope, never for Insurance, Loans, Taxes
  or Bank fees, and no longer because it was found from one line; the
  one-line hint says "Seen once in the files" otherwise; no stored flag
  is changed, the person switches it in the editor (R8 to R10; replaces
  spec 0011, R10 and Q6).
- Q3, the Crédit Mutuel tax label: built-in keywords are looked for in
  the payee key, then, when it holds none, in the whole label's words;
  the same for recurring, subscription, refund and yearly words; new
  Taxes keywords DRFIP, DDFIP, FINANCES PUBLIQUES; no keyword for
  "PRELEVEMENT A LA SOURCE" (R11 to R14, edge cases).
- Q4, insurers: ACM, ASSURANCES DU CREDIT MUTUEL, LUKO, GENERALI, MMA,
  PACIFICA, SOGESSUR, BPCE ASSURANCES, BPCE IARD, CARDIF, SWISS LIFE,
  HISCOX, LEOCARE, LOVYS, ABEILLE (with IARD, VIE or ASSURANCES), AVIVA,
  AMV added, and ASSURANCES as a guess; every keyword matches whole
  words, as the key already does; APRIL cannot be matched (a month
  name) (R12, R17).
- Q5, health mutual insurers go to **Health**, not Insurance: a
  "mutuelle" premium is a health cost in people's minds, the existing
  MUTUELLE keyword already goes there, and their refunds then lower the
  same envelope. MGEN, AESIO, MALAKOFF HUMANIS, ALAN SA, ALAN INSURANCE
  sure; MALAKOFF (a town) and AG2R guesses; general insurers that also
  sell health cover (MAIF, MACIF…) stay in Insurance (R17).
- Q6, Car: "Car" in English, "Automobile" in French, a new `car` icon,
  and Transport drawn as a train; fuel, electric charging, tolls,
  parking, garages, roadworthiness tests, driving schools and traffic
  fines (ANTAI) move or go to Car; Transport keeps trains, metro, buses
  and ride-hailing; car insurance stays in Insurance; TotalEnergies and
  ENI split by direct debit (Energy) or card (Car); created by the
  import when lines go there, `import:new-car` (R16, R17, R19, R21).
- Q7, priority: a sure keyword beats a guess, then the longest keyword,
  then the table order; two rows matching still make a guess. The full
  order is R17's table (R15, R17).
- Q8, quick start: Insurance 3 % and Taxes 2 % among the suggestions,
  and Gifts at 0 €, switched on; 18 % left to allocate; this replaces
  spec 0010's decision Q2 for Taxes and Insurance; Loans and Bank fees
  stay import-only (R35, R36).
- Q9, Gifts: an envelope at 0 € whose lines start left out of the
  calculation, so they raise no proposed amount; created by the import
  when lines go there and suggested by the quick start at 0 €; sure
  keywords for gift words, florists and gift boxes, toy shops and
  NATURE ET DECOUVERTES as guesses, FNAC and CULTURA not keywords
  (R17, R19, R22 to R24, R35).
- Q10, Home, Clothing, Children, Pets, Holidays: created by the import
  only when lines go there, with existing icons (`furniture`, `clothes`,
  `children`, `pets`, `holidays`) and R17's keywords; children's clothes
  shops go to Children, toy shops to Gifts, SNCF stays in Transport,
  airlines and hotels go to Holidays (R17, R19).
- Q11, health refunds: credits with a Health word are refunds in Health,
  never salaries, except sick-leave allowances, which are salaries;
  they lower Health's proposed amount and show "Refund"; no transaction
  is written (R26 to R29).
- Q12, Looks yearly: a payee seen once with a yearly word, or in
  Insurance from 150 €, or in Subscriptions from 50 €, and no monthly
  word, is suggested yearly, unticked, on the line's day and month;
  "{amount} every year on {date}" and "Looks yearly"; the line starts
  left out of its envelope's amount; monthly payees stay monthly
  (R30 to R33).
- Q13, envelopes whose lines are all left out: still listed; an
  existing one proposes nothing ("No line counted"), a new one is
  created at 0 € when ticked (R25, R34).
- Q14, data: no schema change, no migration, no backup change; `car` is
  a new icon key stored as text; existing subscription flags are not
  touched (Data, R10).
- Q15, tests: synthetic labels only, including the Crédit Mutuel tax
  form, `PRLV SEPA ALLIANZ IARD` lines and the BoursoBank category
  "Assurance habitation et RC", with invented references (AC8, AC13,
  AC14, AC26).

## Implementation notes

- **Order and pull requests**, each with its tests and the changelog:
  1. `envelo_core` (`bank_import`): the label's words (R11) and their use
     for placement, recurring, subscription, refund and yearly words
     (R13); the priority of R15 and R16; R17's table, with `car` and the
     seven new rows and their `import:new-…` ids added to the map of
     envelopes the import creates; Gifts' and yearly lines left out by
     default (R22, R33); envelopes whose lines are all left out in the
     proposals (R25); health refunds before salaries (R26, R27); yearly
     candidates and their next due date (R30 to R32); the subscription
     rule (R8); "Ignore the rest" and its undo in `ImportReview` (R1 to
     R4). Pure functions, tested with the examples of this spec and
     every case of AC5 to AC21, with invented labels
     ([ADR 0009](../adr/0009-synthetic-bank-fixtures.md)). Existing
     placement tests are kept; any whose result changes because of R15
     (UBER EATS) is updated and listed in the PR.
  2. `app/`: the review's buttons, snackbar, dialog, Ignored rows, hints,
     refund word, yearly rows and Gifts line; the create rows and names
     of the seven envelopes; the quick start's templates (R35, R36);
     the `car` icon and Transport's picture in the icon catalogue; the
     strings; the user guide in English and French; the subscription
     flag passed when applying (R8).
- No `envelo_data` change: no schema, migration or backup change.
- **Screenshots** (spec 0001) that change: `import-review` (the "Ignore
  the rest" button next to "Put the rest in Misc"), `onboarding-envelopes`
  (Insurance, Taxes and Gifts; Transport's picture), `envelope-editor`
  (the icon grid). Commit CI's images and say what changed on screen.
- The keyword check against the real exports (R18) is done on the
  maintainer's machine, counts only.
- No new dependency, no network call.
