# Roadmap

## Phase 0: foundations ✅ in progress

- [x] Architecture decisions ([ADRs](adr/README.md))
- [x] Pub workspace: `packages/envelo_core` + `app/`
- [x] Budget engine in pure Dart, tested: money, dates, periods, allocations
      over time, recurring rules, period summary
- [x] App shell: navigation, light/dark/system theme, French and English
- [x] Continuous integration: format, analyze, tests, Android build

## Phase 1: usable on Android, offline

- [ ] `packages/envelo_data`: SQLite storage (drift), migrations
- [ ] Setup assistant: language, currency, household and incomes, period
      start day, envelopes from a template, existing subscriptions
- [ ] Envelopes: create, edit, reorder, archive; allocation changes
- [ ] Transactions: quick add (amount, envelope, description, expense or
      refund), edit, delete with undo, list per period
- [ ] Recurring operations: fixed or per-month prices, automatic posting and
      catch-up
- [ ] Home: left to allocate, envelopes with progress, upcoming payments, daily
      allowance, days until the next period
- [ ] Browse past periods
- [ ] Backup and restore to a file
- [ ] Signed release APKs on GitHub, in-app updater
- [ ] User guide (French and English)

## Phase 2: sync and desktop

- [ ] Encryption: passphrase, recovery key
- [ ] Per-device change logs and merge
- [ ] Google Drive backend
- [ ] Linux, Windows and macOS builds

## Phase 3: comfort

- [ ] Web version (PWA)
- [ ] Charts and reports
- [ ] Notifications: upcoming payment, envelope at 80 %
- [ ] App lock (PIN, biometrics), hide amounts

## Later

- Accounts and reconciliation, CSV/OFX import, split transactions
- Rollover and savings envelopes, spreading yearly payments
- WebDAV / Nextcloud / local folder sync, F-Droid build
- Several budgets, more languages and currencies, home-screen widget
- Moving the period start off weekends and bank holidays
