# 0009. Set up the budget from a bank export

- Status: Implemented; R15, R17, R21, R23, R25, R31 and R36 amended by [0010](0010-import-fewer-lines-more-envelopes.md); R13, R17, R18, R24, R25, R27, R31, R32 and R36 amended by [0016](0016-import-ignore-insurers-car-gifts.md); R27, R30, R31, R33 and R36 amended by [0017](0017-import-every-envelope-empty-hidden.md)
- Roadmap: Bank import, "Set up from a bank export (CSV, OFX)" (#78)
- ADRs: [0008](../adr/0008-bank-statement-import.md) (bank exports read on the device), [0002](../adr/0002-money-and-dates.md) (money, dates), [0003](../adr/0003-budget-model.md) (budget model), [0004](../adr/0004-recurring-operations.md) (recurring operations), [0005](../adr/0005-sync-and-encryption.md) (sync)
- Specs: [0003](0003-onboarding-quick-start.md) (quick start, amended here), [0004](0004-modern-screens.md) (settings, envelope tiles), [0002](0002-design-language.md) (look, icons)
- Date: 2026-12-11

## Problem

Setting up a budget asks questions people cannot answer from memory: how
much goes on groceries in a month, which subscriptions come out and on
which day, how much really comes in. The quick start (spec 0003) fills
the envelopes with a fixed share of the income, so most people end up
with amounts that do not match their life, and find out a month later.
Their bank already has the answers, and lets them download them as a
file.

## Goals

- From a bank's CSV or OFX file, picked on the phone or pasted as text,
  work out and propose:
  1. each envelope's allocation, from what was spent in it per budget
     period;
  2. the recurring operations (subscriptions, bills, rent);
  3. the household's income amounts, from the salaries.
- Show how each proposed amount was calculated, line by line, so the
  person can check it.
- Place most lines without help, flag the guesses, and ask only about
  the rest.
- Do it in the quick start ("Start from a bank export") and, for an
  existing budget, from Settings → Import.
- Everything on the device, no network ([ADR 0008](../adr/0008-bank-statement-import.md)).

## Non-goals

- **Importing the bank lines as transactions**: roadmap "Later"; the
  import key it will need is described in
  [ADR 0008](../adr/0008-bank-statement-import.md). This version writes no
  transaction (C7).
- Bank connections, PDF statements, QIF: ruled out or later (ADR 0008,
  C2).
- Bank accounts, balances and reconciliation; split transactions: roadmap
  "Later".
- A screen to list and edit payee rules: rules change when the person
  moves a line during an import.
- Keeping the calculation details with the envelope after applying
  (C11): roadmap "Later".
- Foreign currencies: the budget has one currency
  ([ADR 0002](../adr/0002-money-and-dates.md)).

## Behaviour

### Where it starts

- **R1. Settings → Import.** Settings gets an "Import" row in its DATA
  group. It opens an Import page that lists the import sources, one row
  each (icon, name, one line of explanation). The first and only source
  now is **From a bank export** ("CSV or OFX: envelopes, recurring
  payments and income from what really happened"). The page is a list so
  that other sources can be added later (C8).
- **R2. Quick start.** Welcome (spec 0003, R1) gets a second button under
  "Get started": **Start from a bank export**. It leads to the same
  reading and review, inside the quick start (R34 to R37).

### Choosing the file

- **R3.** The source opens a screen with **Choose files** (the system
  picker, one file or several, such as the account and the card) and
  **Paste the content** (a text field for CSV or OFX copied from the
  bank's website). A line says how to get the file: "Download two or
  three full months from your bank's website or app, as OFX or CSV, with
  the operations of your current account." Two months at least are
  needed to find the recurring payments (R25). Several files are read
  together as one set of lines. The person picks one export per account;
  if the same account comes in both a CSV and an OFX file, a line in both
  (same date, same amount, one label the start of the other) counts once
  and keeps the longer label, the CSV's, since OFX `NAME` may be cut at
  32 characters.
- **R4.** A file is recognised by its content, not its name: OFX when it
  starts with an `OFXHEADER:` header or contains an `<OFX>` tag, CSV
  otherwise. Text is decoded as UTF-8 (with or without BOM) when it is
  valid UTF-8, as Windows-1252 otherwise; OFX's `CHARSET` header is
  followed when present. Lines may end with CRLF, LF or CR. Crédit
  Mutuel's CSV "format" choice (Excel 97, Excel 2000, Excel XP and later)
  is taken to change only the encoding and line endings until its
  fixtures show otherwise; all three must read the same.
- **R5.** A file with no line Envelo can read shows an error on the same
  screen, nothing changed: "This file could not be read. Download it
  again from your bank as OFX or CSV." Formats banks offer that Envelo
  does not read get their own message: an Excel file (recognised by its
  content: an `.xlsx` is a ZIP, an `.xls` an OLE file) and a QIF file
  (starting with `!Type:`) say "Envelo reads OFX and CSV files. Download
  the file again in one of these formats."; a file holding balances and
  no operations (Crédit Mutuel's "only the balance of all accounts")
  says "This file holds balances, not operations. Download the
  operations of your account." Proprietary formats such as Crédit
  Mutuel's CMI (CyberGestion) get the general message. A file in another currency than
  the budget's (OFX `CURDEF`, or a currency column whose lines are not in
  the budget's currency) is refused: "This file is in {currency}, your
  budget is in {budgetCurrency}." In the quick start, the budget's
  currency is the one on Welcome.

### Reading the lines

- **R6. OFX.** Each `STMTTRN` of a bank (`STMTRS`) or card (`CCSTMTRS`)
  statement is a line: date from `DTPOSTED` (first eight digits), amount
  from `TRNAMT` (a dot or a comma as decimal mark), label from `NAME`
  followed by `MEMO` when `MEMO` adds something, the type from `TRNTYPE`.
  Closing tags may be missing (OFX 1.x SGML: leaf elements have none,
  aggregates may or may not). Both message set versions are read
  (`SIGNONMSGSRSV1` / `BANKMSGSRSV1` with `ACCTTYPE`, and
  `SIGNONMSGSRSV2` / `BANKMSGSRSV2` with `ACCTTYPE2`). The file's range
  comes from `DTSTART` and `DTEND` when present (a time after the date is
  ignored). Line kinds (R13) come from the labels: some banks write only
  `DEBIT` and `CREDIT` in `TRNTYPE`. The reader is tolerant of what real
  files get wrong: a missing signon block, an unknown account type
  (`CHECKINGS`), a whole file on one line, and a `DTUSER` that is not a
  date (Envelo uses `DTPOSTED` only).
- **R7. CSV, detection.** Envelo finds, without asking:
  - the separator: `;`, `,`, `:`, tab or `|`, whichever splits the most
    rows into the same number of columns; quoted fields may hold
    separators. A colon is only taken as the separator when no other
    candidate fits, since it can appear in labels. A comma can be both the
    field separator and the decimal mark only when the amounts are quoted
    (`"-87,35"`); unquoted, `-87,35` is read as two fields, the column
    counts do not match, and the comma is not taken as the separator;
  - the header row: the first row naming a date column and an amount
    column (French or English: "Date", "Date opération", "Date Opération",
    "Libellé", "label", "Montant", "amount", "Débit", "Crédit",
    "Description"…); rows above it (account number, balance, export
    date) are skipped; with no header row, columns are recognised by
    their content. Header names may repeat (BoursoBank names two columns
    `Solde`: the first is the amount, the second the balance), so a
    column is chosen by its position and its content, never by its name
    alone; a balance column (each row's value follows from the previous
    row and its amount) is never taken as the amount;
  - the order of the rows: oldest first or newest first, both read;
  - the date: `dd/mm/yyyy`, `mm/dd/yyyy`, `dd/mm/yy`, `yyyy-mm-dd`,
    `dd-mm-yyyy`, `dd.mm.yyyy`; with two date columns (operation and
    value), the operation date. Day first or month first is decided, for
    the whole file, by:
    1. a date whose first or second number is over 12: that one is the
       day (`17/11/2026` is day first, `11/17/2026` month first);
    2. otherwise, the order under which the dates form one contiguous
       range of at most a few months, in the order of the rows (both
       orders for `03/11/2026` … `12/11/2026` give either 3–12 November
       or 11 March–11 December: only day first is contiguous);
    3. if both orders still fit, the mapping screen (R8) opens with the
       order detected as day first, for the person to confirm;
  - the decimal mark: a comma or a point, the one that leaves two
    decimals in the amounts (`1 234,56`, `1,234.56`, `1234.56`), decided
    per column: in one BoursoBank file the amount has a comma (`-26,78`)
    and the balance a point (`2608.12`);
  - the amount: one signed column, or a debit and a credit column (debit
    written with or without a minus sign; one of the two empty on each
    row); thousands separated by a space, a non-breaking space, a dot or
    an apostrophe;
  - the label, and, when the bank gives them, a cleaned merchant name and
    its own category (R11, R17).
- **R8. CSV, mapping.** When detection fails, or when the person taps
  "Columns" on the review, a mapping screen shows the first five rows as
  a table and lets them pick the Date column, the Label column, and
  either one Amount column or a Debit and a Credit column, plus the date
  order (day first or month first). The choice is remembered on this
  device for files with the same header row.
- **R9. Rows left out while reading**, counted as "not read" on the
  review: rows with no date or no amount, totals and balance rows
  ("Solde", "Total"), rows a status column marks as pending or cancelled,
  and zero amounts.

### Known layouts (C3)

The first banks are Crédit Mutuel and BoursoBank, the maintainer's. The
Crédit Mutuel layouts below were checked on real exports (a CSV and the
two OFX variants, about one month each); the fixtures are synthetic files
built from them (C3). The BoursoBank layouts were checked the same way,
on a real CSV and OFX export.

| Bank | Format | What is known |
| --- | --- | --- |
| Crédit Mutuel (and CIC, same platform) | The export page offers CMI (CyberGestion, proprietary), OFX, QIF, Excel and CSV, and "only the operations of the selected accounts", "only the balance of all accounts" or both. Envelo reads OFX and CSV with the operations. The person chooses the OFX variant (Money 98–2002, Money 2003 and later, Quicken 98, Quicken 2000, Tout Compte Fait 3.x; the user guide recommends "Money 2003 et suivants") and, for CSV, the "format" (Excel 97, Excel 2000, Excel XP and later), the dates (French dd/mm/yyyy or American mm/dd/yyyy), the separator (semicolon, comma, colon or tab), the amount in one signed column or two (debit, credit), and the decimal mark (comma or point): every combination must read (R4, R7). | **CSV** (default options): Windows-1252, CRLF, the header `Date;Date de valeur;Débit;Crédit;Libellé;Solde` on the first line, rows oldest first; debits written negative in Débit (`-13,97`), credits positive in Crédit, the other one empty; decimal comma, no thousands separator; labels up to about 80 characters. **OFX "Money 2003 and later"**: `VERSION:102`, `CHARSET:1252`, SGML (leaf elements without closing tags), `SIGNONMSGSRSV1` / `BANKMSGSRSV1`, `ACCTTYPE`; `TRNTYPE` only `DEBIT` or `CREDIT`; `DTPOSTED` and `DTUSER` as `yyyymmdd`, both the booking date; `TRNAMT` with a dot; a unique `FITID` per line; no `MEMO`; `NAME` cut at 32 characters. **OFX "Quicken 2000"**: the same with `VERSION:151`, `SIGNONMSGSRSV2` / `BANKMSGSRSV2` and `ACCTTYPE2`. **Label shapes**: card payments `<merchant> <town> <dd/mm> CARTE X<digits>`, sometimes prefixed by the payment processor (`CRV*<merchant> …`), the dd/mm being the purchase date, which can differ from the booking date; direct debits `PRLV SEPA <creditor> <reference>`; transfers `VIR INST <…>` (instant) and `VIR <payer> <…>`; deposits `VERS <…>`; withdrawals `RETRAIT DAB <digits> <town> <ATM operator> CARTE <…>`; loan instalments `ECH PRET <…>`; bank fees `F COTIS <package>`; deferred-debit totals `FACTURE CARTE DU …`. |
| BoursoBank | CSV and OFX, from the account's operations page. | **CSV**: UTF-8 with a BOM, CRLF or LF, `;`, text fields quoted, dates `yyyy-mm-dd`, rows newest first. Header `"Date Opération";"Date Valeur";Libellé;"Libellé Suggéré";Catégorie;"Catégorie Parente";Solde;Commentaire;"Numéro Compte";"Libellé Compte";Solde;Pointage`: the **first** `Solde` is the signed amount with a decimal comma (`-26,78`), the **second** the account balance with a decimal point (`2608.12`). `Libellé Suggéré` is a cleaned merchant name ("Intermarché Super"), `Catégorie` and `Catégorie Parente` the bank's own categories ("Alimentation" under "Vie quotidienne", "Téléphonie (fixe et mobile)" under "Abonnements & téléphonie", "Energie (électricité, gaz, fuel, chauffage…)" under "Logement", "Non catégorisé"). **OFX**: version 2.20, XML with closing tags, the whole file on one line, no signon block, `ACCTTYPE` `CHECKINGS`, `AVAILBAL`, a `FITID` per line, `NAME` up to about 40 characters, `DTPOSTED` as `yyyymmdd` and a `DTUSER` that is not a date. **Label shapes**: card payments `CARTE dd/mm/yy <merchant> CB*<4 digits>`, direct debits `PRLV SEPA <creditor>`. |

### The payee

- **R10.** Each line gets a **payee**: its label without what changes from
  one month to the next. Removed: the operation words ("PAIEMENT CB",
  "PAIEMENT PSC", "CARTE", "CB", "PRLV SEPA", "PRELEVEMENT", "VIR SEPA",
  "VIR SEPA RECU", "VIR INST", "VIR", "VIREMENT", "RETRAIT DAB",
  "FACTURE CARTE"), payment processor prefixes ("CRV*"), masked card
  numbers ("CARTE X4821", "CB*4821"), dates ("0211", "02/11",
  "02/11/26", "301126"), SEPA references ("ECH/…", "ID EMETTEUR/…",
  "MDT/…", "REF/…", "RUM …") and long digit runs. What is left is shown
  in title case.
  Examples:

  | Bank label | Payee shown |
  | --- | --- |
  | `CRV*CARREFOUR MARKET PARIS 02/11 CARTE X482` | Carrefour Market Paris |
  | `PHARMACIE DU MARCHE LYON 18/11 CARTE X482` | Pharmacie Du Marche Lyon |
  | `CARTE 02/11/26 CARREFOUR MARKET CB*4821` | Carrefour Market |
  | `PRLV SEPA NETFLIX.COM ECH/051126 ID EMETTEUR/FR12ZZZ` | Netflix.com |
  | `VIR ACME SAS SALAIRE NOVEMBRE` | Acme SAS Salaire Novembre |

- **R11.** When the file gives a cleaned merchant name (BoursoBank's
  `Libellé Suggéré`), it is the payee.
- **R12.** The payee in upper case, without accents, digits and the
  words of R10, is the **payee key**, used by rules and matching
  ("PARIS CARREFOUR MARKET").
  The key is built from the first 32 characters of the bank label only,
  because some OFX files cut `NAME` there: the CSV and the OFX of the
  same account then give the same keys, and a rule saved from one works
  with the other. The payee shown uses the whole label.

### What each line is

- **R13.** Each line is one of:
  - a **salary**: a credit whose label holds SALAIRE, PAIE, REMUNERATION,
    TRAITEMENT, FRANCE TRAVAIL or POLE EMPLOI, or a credit from the same
    payee at least twice, 25 to 35 days apart, within 10 % of each other
    and over 500 € (for the budget's currency, 500 of its major unit);
  - a **cash withdrawal**: "RETRAIT DAB", "RETRAIT", or OFX `TRNTYPE`
    `ATM` (C5);
  - a **card total**: the monthly total of a deferred-debit card
    ("FACTURE CARTE", "RELEVE DIFFERE", "DEPENSES CARTE"), which repeats
    the card's own lines (C5);
  - a **transfer to the person's own accounts**: "VIREMENT INTERNE",
    "VIR INTERNE", "VIR … VERS CPT", "TRANSFERT ENTRE COMPTES" (C5);
  - otherwise an **expense** (a debit) or a **refund** (a credit) (C4).
    A loan instalment ("ECH PRET") and bank fees ("F COTIS") are
    expenses; they go to an envelope by R17 and are recurring candidates
    (R25). "PRET" alone is not a loan ("PRET A MANGER" is a restaurant).
- **R14.** Card totals and transfers to own accounts are in an
  **Ignored** group, unticked, with the reason. The person can tick one
  back, and it becomes an expense to place. When the files hold a card
  total and no card payments in the same month, a hint says: "Your card
  is on deferred debit: add the card's own export to split its {amount}
  into envelopes."
- **R15.** Cash withdrawals go to the **Withdrawals** envelope
  ("Retraits" in French). If the budget has none, the import proposes to
  create it, with a new `cash` icon; it is recognised later by that icon,
  whatever its name.
- **R16.** Salaries feed the income amounts (R28, R29); they are not placed
  in envelopes. Refunds lower the spending of the envelope they are
  placed in (C4): a 23.00 € health insurance refund in Health takes 23 €
  off what Health spent.

### Placing each expense and refund

- **R17.** Each expense and refund is placed by the first of these that
  applies:
  1. a **payee rule** whose key the line's payee key contains (the
     longest when several apply);
  2. a **built-in keyword** of the table below, matched as a whole word
     of the payee key, which points to an envelope created from a setup
     template, found by its icon (renaming "Groceries" to "Food" keeps
     it working);
  3. the **bank's own category**, when the file has one (BoursoBank),
     through the same table's last column: the category first, then its
     parent; matched at the start, ignoring case and accents ("Energie
     (électricité, gaz, fuel, chauffage…)" matches "Énergie");
     "Non catégorisé" is no category;
  4. otherwise the line is **to check**: it has no envelope until the
     person chooses one (R31, R32).

  | Template (icon) | Keywords in the payee key | Bank categories |
  | --- | --- | --- |
  | Rent (`home`) | LOYER, FONCIA, NEXITY, CITYA, ORPI, OPH, HLM | Loyer |
  | Groceries (`groceries`) | CARREFOUR MARKET, CARREFOUR CITY, LIDL, ALDI, MONOPRIX, FRANPRIX, INTERMARCHE, SUPER U, PICARD, GRAND FRAIS, BIOCOOP, NATURALIA; *guesses*: CARREFOUR, LECLERC, AUCHAN, CASINO, CORA, HYPER U | Alimentation, Supermarché |
  | Transport (`transport`) | SNCF, RATP, NAVIGO, TOTAL ACCESS, ESSO, SHELL, AVIA, UBER, BLABLACAR, PEAGE, APRR, SANEF | Transports, Carburant |
  | Energy (`energy`) | EDF, ENGIE, ENI, EKWATEUR, VEOLIA, SUEZ; *guess*: TOTALENERGIES | Énergie, Eau |
  | Internet & phone (`internet`) | ORANGE, SFR, BOUYGUES TELECOM, FREE MOBILE, FREE TELECOM, SOSH, RED BY SFR | Téléphone, Téléphonie, Internet |
  | Subscriptions (`subscriptions`) | NETFLIX, SPOTIFY, DEEZER, DISNEY PLUS, CANAL, AMAZON PRIME, YOUTUBE; *guesses*: APPLE.COM, GOOGLE | Abonnements |
  | Health (`health`) | PHARMACIE, DOCTOLIB, CPAM, MUTUELLE, DENTISTE, OPTIC | Santé |
  | Outings (`outings`) | RESTAURANT, BRASSERIE, PRET A MANGER, CINEMA, UGC, PATHE, DELIVEROO, UBER EATS, MCDONALD, BURGER KING | Restaurants, Loisirs |
  | Savings (`savings`) | *guesses*: LIVRET A, LDDS, LEP, PEL, ASSURANCE VIE | Épargne |

  A template envelope that is archived, or not in the budget, is skipped.
- **R18. Guesses.** A line is a **guess** when its envelope comes from a
  keyword marked *guess* above (stores that sell many things, payment
  platforms, savings transfers), from the bank's category, or when its
  payee key matches keywords of two different envelopes (the first in
  the table wins). Guesses are marked on their row and gathered in a
  "Guesses to check" group at the top of the review (C9).
- **R19.** When the person moves a line to another envelope, a switch
  "Always for {payee}" appears, on by default (C6). On, the import saves
  a payee rule for that key when it is applied, and the other lines of
  that payee move too, right away. Confirming a guess ("Looks right")
  saves a rule the same way.
- **R20.** A line placed in an archived envelope by a rule is to check
  instead.

### Envelope amounts

- **R21. Per period.** For each envelope, the spending of a budget period
  is its expenses minus its refunds dated in that period. A period is
  **covered** by the files when their range (OFX `DTSTART`–`DTEND`, or the
  first and last line's dates, give or take 3 days) includes the whole
  period. The proposed amount is the **average over the covered periods**;
  when no period is covered (a 3-week file, or a period starting on the
  25th with a file from the 1st to the 30th), it is the spending of the
  whole range brought to one period (spending × days in the current
  period ÷ days in the range) and marked "estimated from {days} days"
  (C10).
- **R22. Rounding.** The proposed amount is rounded up to a multiple of
  10 (10 €, 10 $): 200.15 € → 210 €, 780 € → 780 €. A spending of zero or
  less proposes nothing.
- **R23. Breakdown.** Each proposed amount opens its breakdown: the lines
  that make it up, newest first, with the date, the payee and the amount
  (refunds with a minus), then the sum, the number of periods and the
  result: "Carrefour Market 87.35 € + E.Leclerc 112.80 € = 200.15 € in 1
  period → 210 €" (C9). Each line can be moved to another envelope (R19)
  or **left out of the calculation** (a yearly insurance, a one-off
  purchase); the amount updates at once.
- **R24. Existing budget.** On an existing budget, each envelope shows
  its current allocation and the proposed one ("400 € → 420 €"), ticked
  when they differ by 10 € or more. A ticked one adds an allocation from
  the current period ([ADR 0003](../adr/0003-budget-model.md)); past
  periods keep theirs. Envelopes with no line in the files are not
  shown.

### Recurring payments

- **R25. Found.** A payee is **recurring** when:
  - the files hold two lines or more of it, 25 to 35 days apart, with
    amounts within 10 % of each other ("every month"); or
  - one line is a direct debit ("PRLV SEPA", OFX `DIRECTDEBIT`), a loan
    instalment ("ECH PRET") or bank fees ("F COTIS"), or a card payment
    whose payee key holds a keyword of Subscriptions in R17 ("looks like
    a subscription").

  Salaries, withdrawals and ignored lines are never recurring. **With a
  single month** (a Crédit Mutuel export covers about one month, such as
  29 September to 28 October), only the second case can apply: recurring
  payments are found from these words and suggested unticked, and
  amounts come from one covered period, or are estimated (R21). The
  how-to line and the user guide recommend two or three full months.
- **R26. Already known.** A recurring payee matches an existing recurring
  operation when the operation has the same payee key (it was created
  from an earlier import), or when the amount is equal to the cent and
  the date within 5 days of a due date. A match proposes nothing, unless
  the latest amount differs: then a **new price** is proposed, ticked,
  from the next due date ("Netflix 13.49 € → 15.99 €") (C6).
- **R27. Suggestions.** Each new recurring payee is a suggestion: name
  (the payee), amount (the latest line's), day of the month (the latest
  line's), envelope (the line's, or to choose), monthly, fixed price.
  Ticked when found from two lines or more, unticked from one. Tapping it
  opens the recurring editor filled in. An applied suggestion **starts on
  its next due date after today**, so nothing is posted for the past
  ([ADR 0004](../adr/0004-recurring-operations.md)), and remembers its
  payee key.

### Incomes

- **R28. Per period.** A salary's amount per period follows R21 (average
  over covered periods, or brought to one period), not rounded.
- **R29. Existing budget.** A salary matches an income when the income has
  the same payee key, or when its planned amount is within 10 % and its
  pay day within 5 days. A match whose amount differs proposes a new
  planned amount from the current period, ticked ("Acme SAS 2,350 € →
  2,410 €"). A salary with no match proposes a new income for the first
  household member, labelled with the payee, with its pay day, ticked
  (C4).
- **R30.** Every proposal can be unticked (C4).

### Checking and applying

- **R31. Review.** One screen, top to bottom: the summary ("64 lines · 2
  Sep – 28 Nov · 2 periods"), Guesses to check, To check, the envelopes
  with their proposed amounts (R24), the recurring payments (R26, R27),
  the incomes (R29), then the closed groups Ignored and "not read". On a
  CSV, a "Columns" action opens the mapping (R8). Tapping a line opens a
  sheet: the bank label as written, the payee, the date, the amount,
  envelope tiles (as in Add expense, spec 0004), "Always for {payee}"
  (R19), "Leave out of the calculation".
- **R32. Before applying.** When the person taps Apply:
  - if guesses are left unconfirmed, a dialog: "{count} guesses not
    checked" with **Check them** (back to the group) and **They look
    right** (each confirmed, R19);
  - then, if lines are still to check, a dialog: "{count} lines without
    an envelope" with **Put them in Misc** and **Place them**. Place them
    goes back to the To check group, and Apply stays disabled until each
    is placed or left out of the calculation (C9).
- **R33. Applying** (existing budget) saves in one database transaction
  the ticked allocations, recurring operations and prices, incomes and
  income amounts, the Withdrawals envelope if needed (R15), and the payee
  rules. A summary follows ("3 allocations changed, 2 recurring payments
  added, 1 income updated") with **Undo** and Done. Undo removes what was
  added and restores what was changed; it is offered until the person
  leaves the summary. Leaving the review before Apply asks "Discard this
  import?"; nothing is saved.

### The quick start from a bank export (C1)

```
Welcome ──> Bank export ──> 1. You ──> 2. Period ──> 3. Envelopes ──> 4. Recurring ──> Home
  │           (R3)          name,      start day     from the         suggestions
  │                         income     (payday       files (R36)      (R37)
  │                         (R34)      suggested,
  │                                    R35)
  ├──> Get started (spec 0003 as today)
  └──> Restore a backup
```

- **R34. Step 1, you.** As in spec 0003, R2, with the income filled in
  from the salaries found (R28), one line per payee with a switch ("Acme
  SAS · 2,410 € a month · around the 26th"), and the total. Typing in the
  total replaces them with one income. No salary found: the field is
  empty, as today.
- **R35. Step 2, period.** As in spec 0003, R3. When a salary was found,
  a line says "Your salary arrives around the {day}" under "On payday".
  The period chosen here is the one R21 uses.
- **R36. Step 3, envelopes.** Replaces the template step: the template
  envelopes of spec 0003, R4 (shares of the income are not used), plus
  Withdrawals when there are withdrawals, plus Misc, each with its
  proposed amount (R21 to R23) and its switch. Envelopes with no line
  start switched off at 0, and can be switched on and given an amount.
  Guesses and lines to check are shown above the envelopes, as in R31,
  and R32 runs on "Next". The left-to-allocate counter of spec 0003 stays.
- **R37. Step 4, recurring.** The suggestions of R27, ticked as R27 says;
  "Start" creates the budget with everything ticked, and opens Home. The
  progress reads "Step 1 of 4". Back keeps every answer and the files;
  nothing is saved before Start (spec 0003, R6). "Finish setting up"
  ticks its recurring item when a recurring operation was created
  (spec 0003, R7).

### Examples

**Quick start, Crédit Mutuel, one month.** Alex picks "Start from a bank
export" and chooses the CSV of November 2026 (`;`, decimal comma,
Windows-1252, CRLF, the header on the first line, debits written
negative). Merchants, amounts and card digits are invented:

```
Date;Date de valeur;Débit;Crédit;Libellé;Solde
02/11/2026;02/11/2026;-780,00;;PRLV SEPA FONCIA GESTION LOYER NOV;…
03/11/2026;03/11/2026;-87,35;;CRV*CARREFOUR MARKET PARIS 02/11 CARTE X482;…
05/11/2026;05/11/2026;-13,49;;PRLV SEPA NETFLIX.COM ECH/051126;…
06/11/2026;06/11/2026;-64,20;;PRLV SEPA EDF CLIENTS PARTICULIERS;…
08/11/2026;08/11/2026;-55,10;;TOTAL ACCESS PARIS 07/11 CARTE X482;…
12/11/2026;12/11/2026;-19,99;;PRLV SEPA FREE MOBILE;…
14/11/2026;14/11/2026;-60,00;;RETRAIT DAB 1411 PARIS 11 ATM PLUS CARTE X482;…
17/11/2026;17/11/2026;-112,80;;E.LECLERC PARIS 16/11 CARTE X482;…
19/11/2026;19/11/2026;-31,60;;PHARMACIE DU MARCHE PARIS 18/11 CARTE X482;…
21/11/2026;21/11/2026;-38,00;;LA TABLE DE ZOE PARIS 20/11 CARTE X482;…
24/11/2026;24/11/2026;;23,00;VIR CPAM PARIS REMBT SOINS;…
26/11/2026;26/11/2026;;2410,00;VIR ACME SAS SALAIRE NOVEMBRE;…
27/11/2026;27/11/2026;-200,00;;VIR INST VERS LIVRET A;…
28/11/2026;28/11/2026;-300,00;;VIREMENT INTERNE VERS CPT 00012345601;…
```

- Step 1: first name "Alex"; income "Acme SAS · 2,410 € a month · around
  the 26th", total 2,410 €.
- Step 2: "On the 1st of the month", kept. November is covered (lines
  from the 2nd to the 28th, within 3 days of 1 and 30 November): 1
  period.
- Step 3: Guesses to check: E.Leclerc 112.80 € in Groceries, Livret A
  200.00 € in Savings. To check: La Table De Zoe 38.00 €. Envelopes:
  Rent 780 €, Groceries 210 € (87.35 + 112.80 = 200.15 €), Transport
  60 € (55.10 €), Energy 70 € (64.20 €), Internet & phone 20 € (19.99 €),
  Subscriptions 20 € (13.49 €), Health 10 € (31.60 − 23.00 = 8.60 €),
  Savings 200 €, Withdrawals 60 €, Misc 0 €. Outings: 0 €, switched off.
  Ignored: the internal transfer of 300 €. Alex moves La Table De Zoe to
  Outings ("Always for" on: Outings becomes 40 €, switched on), confirms
  both guesses. Allocated: 1,470 €; left to allocate: 940 €.
- Step 4: Rent (Foncia, 780 €, on the 2nd), Netflix.com (13.49 €, on the
  5th), EDF (64.20 €, on the 6th), Free Mobile (19.99 €, on the 12th),
  each from one line: unticked. Alex ticks the four. Start: the budget
  starts with these envelopes, one income of 2,410 €, four recurring
  operations whose first occurrences are in December, and rules for
  E.Leclerc, Livret A and La Table De Zoe.

**Existing budget, BoursoBank, three months.** Sam's budget (period from
the 1st) has Groceries at 400 €, a recurring "Netflix" at 13.49 € on the
5th created by hand, and an income "Salary" of 2,350 € paid on the 26th.
In Settings → Import → From a bank export, Sam pastes the CSV of
September to November:

```
"Date Opération";"Date Valeur";Libellé;"Libellé Suggéré";Catégorie;"Catégorie Parente";Solde;Commentaire;"Numéro Compte";"Libellé Compte";Solde;Pointage
2026-11-26;2026-11-26;"VIR SEPA ACME SAS SALAIRE";"Acme Sas";Salaires;Revenus;2410,00;;…;…;3120.45;Non
2026-11-05;2026-11-05;"PRLV SEPA NETFLIX.COM";Netflix;"Abonnements numériques";"Abonnements & téléphonie";-15,99;;…;…;710.45;Non
2026-11-03;2026-11-03;"CARTE 02/11/26 CARREFOUR MARKET CB*4821";"Carrefour Market";Alimentation;"Vie quotidienne";-87,35;;…;…;726.44;Non
…
```

- The files cover September, October and November: 3 periods.
- Groceries spent 380.20 €, 445.60 € and 412.10 €: average 412.63 €,
  proposed 420 €, shown "400 € → 420 €", ticked.
- Netflix matches the existing operation by amount and date in
  September and October (13.49 €); in November it is 15.99 €: "Netflix
  13.49 € → 15.99 € from 5 December", ticked.
- Spotify, 11.12 € on the 9th of each month, three lines: a new
  suggestion, ticked.
- Acme SAS matches "Salary" (2,410 € is within 10 % of 2,350 €, the 26th
  is its pay day): "Salary 2,350 € → 2,410 €", ticked.
- Sam applies: Groceries is 420 € from the current period, October keeps
  400 €.

## Data

| Data | Stored | Synced (phase 2) | In the backup |
| --- | --- | --- | --- |
| Envelopes, allocations, recurring operations and prices, incomes and income amounts the person applies | yes, as today | yes | yes |
| Payee rules (C6) | yes, new table | yes | yes |
| A recurring operation's and an income's payee key | yes, new columns | yes | yes |
| CSV column mappings (R8) | yes, device preferences | no | no |
| The files, their lines, the breakdowns (C11) | no | no | no |
| Spending per period, proposed amounts, guesses | no, computed | no | no |

Schema version 2, with a migration from 1 and a schema dump, following
CONTRIBUTING.md:

- `payee_rules` (synced row): `payee_key` (text), `envelope_id` (text).
  Saving a rule for a key that has one replaces its envelope.
- `recurring_rules`: `payee_key` (nullable text).
- `incomes`: `payee_key` (nullable text).
- Existing rows get nulls; nothing else changes. No transaction column:
  the import keys of [ADR 0008](../adr/0008-bank-statement-import.md) come
  with the transaction import.

The backup format becomes version 2 with the new table and columns;
version 1 backups are still read. The new `cash` icon key is added to the
envelope icons (spec 0002); it needs no schema change.

## Screens and text

- **Settings**: a new row "Import" in DATA.
- **Import** page (R1): title, one row per source.
- **Bank export** (R3): the two choices, the how-to line, errors (R5), a
  progress indicator while reading.
- **Columns** (R8): the first five rows, a selector over each column
  (Date, Label, Amount, Debit, Credit, Not used), the date order,
  Continue; errors when Date or the amount is missing.
- **Review** (R31) and its **line sheet**; the **breakdown** sheet (R23);
  the two dialogs of R32; the **summary** (R33).
- **Quick start**: the Welcome button (R2), the bank export screen as a
  step before "1 of 4", the filled steps (R34 to R37).

| Key | English | French |
| --- | --- | --- |
| `settingsImport` | Import | Importer |
| `importTitle` | Import | Importer |
| `importSourceBank` | From a bank export | Depuis un relevé bancaire |
| `importSourceBankHint` | CSV or OFX: envelopes, recurring payments and income from what really happened | CSV ou OFX : enveloppes, prélèvements et revenus d’après ce qui s’est vraiment passé |
| `onboardingFromBank` | Start from a bank export | Partir d’un relevé bancaire |
| `importChooseFiles` | Choose files | Choisir des fichiers |
| `importPaste` | Paste the content | Coller le contenu |
| `importPasteHint` | Paste the CSV or OFX text here | Collez ici le texte CSV ou OFX |
| `importRead` | Read | Lire |
| `importHowTo` | Download two or three full months from your bank's website or app, as OFX or CSV, with the operations of your current account. | Téléchargez deux ou trois mois complets depuis le site ou l’appli de votre banque, en OFX ou CSV, avec les opérations de votre compte courant. |
| `importUnreadable` | This file could not be read. Download it again from your bank as OFX or CSV. | Ce fichier n’a pas pu être lu. Téléchargez-le à nouveau depuis votre banque, en OFX ou CSV. |
| `importUnsupportedFormat` | Envelo reads OFX and CSV files. Download the file again in one of these formats. | Envelo lit les fichiers OFX et CSV. Téléchargez à nouveau le fichier dans l’un de ces formats. |
| `importBalancesOnly` | This file holds balances, not operations. Download the operations of your account. | Ce fichier contient des soldes, pas des opérations. Téléchargez les opérations de votre compte. |
| `importWrongCurrency` | This file is in {currency}, your budget is in {budgetCurrency}. | Ce fichier est en {currency}, votre budget est en {budgetCurrency}. |
| `importColumnsTitle` | Columns | Colonnes |
| `importColumnDate` | Date | Date |
| `importColumnLabel` | Label | Libellé |
| `importColumnAmount` | Amount | Montant |
| `importColumnDebit` | Debit | Débit |
| `importColumnCredit` | Credit | Crédit |
| `importColumnUnused` | Not used | Non utilisée |
| `importDayFirst` | Day first (31/12) | Jour d’abord (31/12) |
| `importMonthFirst` | Month first (12/31) | Mois d’abord (12/31) |
| `importNeedDate` | Choose a date column | Choisissez une colonne de date |
| `importNeedAmount` | Choose an amount column, or a debit and a credit column | Choisissez une colonne de montant, ou une colonne de débit et une de crédit |
| `importContinue` | Continue | Continuer |
| `importSummary` | {count, plural, =1{1 line} other{{count} lines}} · {from} – {to} · {periods, plural, =0{no full period} =1{1 period} other{{periods} periods}} | {count, plural, =1{1 ligne} other{{count} lignes}} · {from} – {to} · {periods, plural, =0{aucune période complète} =1{1 période} other{{periods} périodes}} |
| `importGuesses` | Guesses to check | Suppositions à vérifier |
| `importToCheck` | To check | À vérifier |
| `importLooksRight` | Looks right | C’est bon |
| `importIgnored` | Ignored | Ignorées |
| `importNotRead` | {count, plural, =1{1 row not read} other{{count} rows not read}} | {count, plural, =1{1 ligne non lue} other{{count} lignes non lues}} |
| `importReasonCardTotal` | Card total, its payments are counted one by one | Total carte, ses paiements sont comptés un par un |
| `importReasonTransfer` | Transfer between your accounts | Virement entre vos comptes |
| `importDeferredCard` | Your card is on deferred debit: add the card's own export to split its {amount} into envelopes. | Votre carte est à débit différé : ajoutez l’export de la carte pour répartir ses {amount} dans les enveloppes. |
| `importWithdrawals` | Withdrawals | Retraits |
| `importCreateWithdrawals` | Create a Withdrawals envelope | Créer une enveloppe Retraits |
| `importBankLabel` | As written by the bank | Tel qu’écrit par la banque |
| `importAlwaysFor` | Always for {payee} | Toujours pour {payee} |
| `importLeaveOut` | Leave out of the calculation | Ne pas compter dans le calcul |
| `importProposedChange` | {current} → {proposed} | {current} → {proposed} |
| `importEstimated` | Estimated from {days} days | Estimé sur {days} jours |
| `importBreakdownResult` | {total} in {periods, plural, =1{1 period} other{{periods} periods}} → {amount} | {total} sur {periods, plural, =1{1 période} other{{periods} périodes}} → {amount} |
| `importRecurringTitle` | Recurring payments | Prélèvements récurrents |
| `importRecurringMonthly` | {amount} on the {day} of each month | {amount} le {day} de chaque mois |
| `importRecurringOneLine` | Looks like a subscription | Ressemble à un abonnement |
| `importNewPriceFrom` | {old} → {new} from {date} | {old} → {new} à partir du {date} |
| `importIncomesTitle` | Income | Revenus |
| `importSalaryLine` | {payee} · {amount} a month · around the {day} | {payee} · {amount} par mois · vers le {day} |
| `importSalaryDay` | Your salary arrives around the {day} | Votre salaire arrive vers le {day} |
| `importApply` | Apply | Appliquer |
| `importGuessesLeftTitle` | {count, plural, =1{1 guess not checked} other{{count} guesses not checked}} | {count, plural, =1{1 supposition non vérifiée} other{{count} suppositions non vérifiées}} |
| `importCheckThem` | Check them | Les vérifier |
| `importTheyLookRight` | They look right | C’est bon |
| `importToCheckLeftTitle` | {count, plural, =1{1 line without an envelope} other{{count} lines without an envelope}} | {count, plural, =1{1 ligne sans enveloppe} other{{count} lignes sans enveloppe}} |
| `importPutInMisc` | Put them in Misc | Les mettre dans Divers |
| `importPlaceThem` | Place them | Les placer |
| `importDiscardTitle` | Discard this import? | Abandonner cet import ? |
| `importDiscardBody` | Nothing has been changed yet. | Rien n’a encore été modifié. |
| `importDiscard` | Discard | Abandonner |
| `importNothingToChange` | Your budget already matches this file | Votre budget correspond déjà à ce fichier |
| `importDoneAllocations` | {count, plural, =1{1 allocation changed} other{{count} allocations changed}} | {count, plural, =1{1 allocation modifiée} other{{count} allocations modifiées}} |
| `importDoneRecurring` | {count, plural, =1{1 recurring payment added} other{{count} recurring payments added}} | {count, plural, =1{1 prélèvement ajouté} other{{count} prélèvements ajoutés}} |
| `importDoneIncomes` | {count, plural, =1{1 income updated} other{{count} incomes updated}} | {count, plural, =1{1 revenu mis à jour} other{{count} revenus mis à jour}} |
| `importUndone` | Import undone | Import annulé |
| `done` | Done | Terminé |

Existing strings are reused for Undo, Cancel, Next, Start, the step
counter ("Step {current} of {total}") and the template names. "Misc" in
`importPutInMisc` follows the default envelope's name (`defaultEnvelopeName`).

## Edge cases

- **One file shorter than a period**, or a period starting on the 25th
  with a calendar-month file: no covered period, amounts estimated
  (R21).
- **Several files** (account and card, or two months): read together;
  the same line in two files (same date, amount and label, and not two
  in either file) counts once.
- **Deferred-debit card** without the card's export: the total is
  ignored and the hint of R14 shown; the person can tick the total back
  and place it.
- **Yearly or one-off payments** in the files (car insurance 480 €, a
  sofa): they inflate the average; the breakdown lets the person leave
  them out (R23).
- **Savings transfers**: placed in Savings as guesses (R17, R18);
  transfers to other own accounts are ignored (R13).
- **Refunds larger than the spending** of an envelope: the spending is 0
  or less, nothing is proposed (R22).
- **Archived envelopes**: keywords skip them; lines a rule sends there are
  to check (R20).
- **No template envelope left** (renamed with other icons, or archived):
  keywords place nothing; rules and bank categories still do.
- **Withdrawals envelope archived**: a new one is proposed (R15).
- **Two salaries** from the same employer in a month (bonus): summed in
  that period before averaging.
- **Recurring payment with a varying amount** (energy, within 10 %): one
  suggestion at the latest amount, fixed price; the person can switch to
  per-month prices in the editor.
- **Foreign currency lines**: a card payment in dollars is in the
  account's currency already (OFX `ORIGCURRENCY` ignored, `TRNAMT` used).
- **Huge files**: 5,000 lines read and worked out in the background with
  a progress indicator; the review builds rows as they scroll.
- **Malformed files**: unreadable rows counted (R9), the rest used; no
  readable row refuses the file (R5).
- **Encoding**: Windows-1252 accents and `€` read correctly; a UTF-8 BOM
  is dropped.
- **Several devices**: payee rules sync with the budget (phase 2); two
  devices applying the same file add the same allocations twice only if
  both apply it, like any two edits.
- **Leaving the app** during the review or the quick start: nothing
  saved; the import starts again from the files.

## Acceptance criteria

- [ ] **AC1.** Settings has an Import row; the Import page lists "From a
  bank export" as its only source (R1). Welcome has "Start from a bank
  export" (R2).
- [ ] **AC2.** An OFX 1.x file without closing tags and an OFX 2.x XML
  file give the same lines (R6).
- [ ] **AC3.** The Crédit Mutuel fixtures (synthetic files with the real
  layouts: CSV, OFX "Money 2003 and later", OFX "Quicken 2000") are read
  without the mapping screen and give the same dates, signed amounts and
  payee keys from the CSV and the two OFX (R6, R7, R12). The BoursoBank
  fixtures (synthetic CSV and OFX with the real layouts) give the same
  lines from both files, with the CSV's merchant names and categories
  (R11, R17).
- [ ] **AC4.** A Windows-1252 file with "Libellé", "Débit" and "€" reads
  them correctly (R4).
- [ ] **AC5.** An unknown CSV shows the mapping screen; a second file
  with the same header row skips it (R8).
- [ ] **AC6.** The labels of R10's table give the payees shown.
- [ ] **AC7.** The example's lines are classified as R13 says: salary,
  withdrawal, internal transfer ignored, a card total ignored with the
  hint when there are no card payments.
- [ ] **AC8.** Placement follows R17's order; guesses are those of R18;
  a line with no match is to check, not in Misc.
- [ ] **AC9.** Moving a line with "Always for" on moves the other lines
  of that payee and saves a rule on apply (R19).
- [ ] **AC10.** The example's amounts: Groceries 210 € from one period;
  420 € from the three periods of the second example; Health 10 € after
  the refund; an estimate from a 3-week file (R21, R22).
- [ ] **AC11.** The breakdown lists the lines, the sum and the result;
  leaving a line out updates the amount (R23).
- [ ] **AC12.** Recurring payments: two monthly lines give a ticked
  suggestion, one direct debit an unticked one; a known operation gives
  a new price only when the amount changed; an applied operation posts
  nothing before today (R25 to R27).
- [ ] **AC13.** Salaries: the second example proposes 2,350 € → 2,410 €;
  an unknown salary proposes a new income (R29).
- [ ] **AC14.** Apply asks about unchecked guesses, then about lines to
  check; "Place them" blocks Apply until each is placed (R32).
- [ ] **AC15.** Applying saves everything ticked in one transaction;
  Undo restores the budget as it was (R33). Nothing is saved before
  Apply, or before Start in the quick start.
- [ ] **AC16.** The quick start from a bank export goes through the four
  steps of R34 to R37 and creates the budget of the first example.
- [ ] **AC17.** No transaction is created by an import.
- [ ] **AC18.** The migration from schema 1 keeps every row; a version 1
  backup restores; a version 2 backup holds the payee rules.
- [ ] **AC19.** No network call during an import.
- [ ] **AC20.** Every string above exists in English and French; the
  screens pass at 200 % text size.
- [ ] **AC21.** The user guide, in English and French, explains how to
  download the export and use it. For Crédit Mutuel: choose OFX (or
  CSV), "only the operations of the selected accounts", the current
  account, and a range of two or three full months; Excel, QIF and CMI
  are not read. The same for BoursoBank.
- [ ] **AC22.** An Excel file, a QIF file and a balances-only file each
  show their message of R5; nothing is changed.
- [ ] **AC23.** The same Crédit Mutuel lines exported with every CSV
  combination (Windows-1252 or UTF-8, with or without BOM, CRLF or LF;
  dates dd/mm/yyyy or mm/dd/yyyy; separator `;`, `,`, `:` or tab; one
  signed amount column or debit and credit; decimal comma or point,
  quoted when the comma is also the separator) and every OFX variant
  give the same lines. A file whose days are all 12 or less is ordered by
  R7's contiguity rule, and one still ambiguous opens the mapping screen
  with day first proposed (R7, R8).
- [ ] **AC24.** The BoursoBank layouts read without the mapping screen:
  the first of the two `Solde` columns is the amount and the second is
  ignored, the comma and the point are each read in their own column,
  the BOM is dropped, rows newest first give the same result as oldest
  first; the OFX on one line, with no signon, `CHECKINGS` and an invalid
  `DTUSER`, gives the dates of `DTPOSTED`. A line categorised
  "Energie (électricité…)" under "Logement" goes to Energy, not Rent; a
  "Non catégorisé" line with no keyword is to check (R6, R7, R17).

## Open questions

None.

## Decisions

The maintainer's answers to the questions Q1 to Q11 are referred to as
C1 to C11 in the rules.

- 2026-12-11, C7 (centre of the feature): the first version does not
  import the bank lines as transactions. It sets up the budget from them:
  allocations, recurring operations, income amounts. Importing the lines
  moves to the roadmap's "Later".
- 2026-12-11, Q1: both the allocation proposals and a "Start from a bank
  export" entry in the quick start, now (R2, R34 to R37).
- 2026-12-11, Q2: CSV and OFX first; QIF only if asked.
- 2026-12-11, Q3: Crédit Mutuel and BoursoBank first, with real
  anonymised exports from the maintainer as fixtures.
- 2026-12-11, Q4: a salary sets a household income amount; other credits
  are refunds that lower the envelope's spending; each can be unticked
  (R13, R16, R29, R30).
- 2026-12-11, Q5: cash withdrawals go to a "Withdrawals" envelope,
  created if missing; deferred-debit card totals and transfers to own
  accounts are ignored by default (R13 to R15).
- 2026-12-11, Q6: "Always for {payee}" is on by default; payee rules are
  stored, in the backup and synced later; a recurring operation takes
  the bank's amount (R19, R26).
- 2026-12-11, Q7: moot, no transaction is written; how lines over
  several periods become one amount is R21, with C10.
- 2026-12-11, Q8: Settings gets an Import page listing sources, the
  first being "From a bank export"; the quick start leads to the same
  flow (R1, R2).
- 2026-12-11, Q9: lines still to check at the end: the person chooses
  Misc, or goes back and must place them. Added: guesses are flagged and
  reviewed specifically, and each proposed amount shows its breakdown
  (R18, R23, R32).
- 2026-12-11, Q10 (C10): the proposed amount is the average of the
  covered periods; with no covered period, an estimate from the days the
  files cover, marked as such (R21).
- 2026-12-11, Q11 (C11): the calculation details are shown during the
  review only, and not kept; keeping them with the envelope is in the
  roadmap's "Later".
- 2026-12-11, C3, fixtures: the maintainer's Crédit Mutuel exports
  (CSV, OFX "Money 2003 and later", OFX "Quicken 2000") were read to
  check the layouts; they are not anonymised and never enter the
  repository. The fixtures are synthetic files built from their layouts.
  The spec's Crédit Mutuel description, the payee key's 32 characters
  (R12), the CSV/OFX overlap (R3) and the one-month case (R25) follow
  from them.
- 2026-12-11, C3, BoursoBank: the maintainer's BoursoBank exports (CSV
  and OFX) were read the same way and never enter the repository. They
  corrected the CSV header (French names, `Libellé Suggéré`, two `Solde`
  columns), the per-column decimal mark, the newest-first order, the
  tolerant OFX reading and the category matching (R6, R7, R11, R17,
  AC24).

## Implementation notes

- Order and pull requests, each with its tests:
  1. `packages/envelo_import`: the new package (pubspec, workspace, CI),
     Windows-1252 decoding, the OFX reader, CSV detection and mapping,
     statement lines. Fixtures are **synthetic** files built from the
     Crédit Mutuel layouts (same headers, encoding, line endings, SGML
     shape and label shapes), with invented merchants, amounts, account
     numbers and ids; never lines of a real export. The same for the
     BoursoBank CSV and OFX. No app change.
  2. `envelo_core`: payee cleaning, line kinds (R13), placement and
     guesses (R17, R18), spending per period and proposals (R21, R22,
     R24), recurring (R25 to R27), salaries (R28, R29). Pure functions.
  3. `envelo_data`: schema version 2 and its migration, payee rules,
     payee keys, applying a proposal in one transaction and undoing it,
     backup version 2.
  4. `app/`: Settings → Import, the bank export screens, the review, the
     quick start from a bank export (amends spec 0003), the `cash` icon,
     strings, screenshots (spec 0001), the user guide in English and
     French.
- No new runtime dependency ([ADR 0008](../adr/0008-bank-statement-import.md));
  `file_picker` is already there.
- CSV column mappings go in `shared_preferences`, keyed by a hash of the
  header row.
- Placement must not depend on the app's language: keywords are matched
  on the payee key, and template envelopes are found by icon.
