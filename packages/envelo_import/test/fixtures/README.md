# Bank export fixtures

Synthetic files in the layouts of real exports (spec 0009, "Known
layouts"): same headers, encodings, line endings, OFX shapes and label
shapes, with invented merchants, amounts, account numbers and ids. No line
comes from a real export.

| File | Layout |
| --- | --- |
| `creditmutuel.csv` | Crédit Mutuel CSV, default options: Windows-1252, CRLF, `;`, debits negative in Débit, a balance column. Three months. |
| `creditmutuel-money2003.ofx` | The same lines, OFX "Money 2003 and later": 1.02 SGML, `CHARSET:1252`, `NAME` cut at 32 characters. |
| `creditmutuel-quicken2000.ofx` | The same lines, OFX "Quicken 2000": 1.51, `…MSGSRSV2`, `ACCTTYPE2`. |
| `boursobank.csv` | BoursoBank CSV: UTF-8 with a BOM, quoted fields, ISO dates, newest first, two `Solde` columns (amount, then balance), merchant and categories. |
| `boursobank.ofx` | The same lines, BoursoBank OFX: 2.20 XML on one line, no signon, `CHECKINGS`, a `DTUSER` that is not a date. |
| `balances-only.csv` | Crédit Mutuel's "only the balance of all accounts". |
| `unknown-columns.csv` | Column names Envelo does not know and two amount columns: the person maps it. |
| `statement.qif` | QIF, not read. |

Git keeps their bytes as they are (`.gitattributes`).
