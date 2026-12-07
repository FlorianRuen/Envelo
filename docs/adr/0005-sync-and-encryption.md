# 0005. Encrypted sync through per-device change logs

- Status: Accepted, to be implemented in phase 2
- Date: 2026-12-07

## Context

The app works offline and without an account. People who want it can sync
their phone and their computer through their own Google Drive, encrypted so
that Google only stores unreadable files.

A single shared file protected by a lock is fragile: Google Drive offers no
reliable atomic "write only if unchanged", and a phone that loses network in
the middle of a sync leaves a stale lock behind.

## Decision

- **Local-first**: each device has its full SQLite database and works
  without network. Sync is optional.
- **Per-device change logs**, no lock. Each device only ever writes its own
  files, so two devices never write the same file:

  ```
  appDataFolder/
  ├── vault.json             format version, salt, Argon2id parameters, wrapped data key
  ├── snapshot-<n>.bin       full encrypted state (periodic compaction)
  └── changes/<device-id>/<seq>.bin   encrypted batches of changes
  ```

- **Merge**: every field carries a hybrid logical clock and the device id;
  the most recent write wins, field by field. Deletions are tombstones. The
  result is the same on every device whatever the order the files arrive in.
- Only facts are synced (settings, household, envelopes, allocations,
  recurring rules, transactions). Balances are recomputed
  ([0003](0003-budget-model.md)).
- **End-to-end encryption**: a random data key encrypts the files; it is
  itself encrypted with a key derived from the person's passphrase
  (Argon2id). A recovery key is shown once at setup. Losing both means losing
  the synced data, and the app says so plainly.
- **Google Drive** with the `drive.appdata` scope only: the app sees its own
  hidden folder, nothing else of the person's Drive.
- Storage is behind a `SyncBackend` interface, so WebDAV/Nextcloud or a
  local folder (for Syncthing) can be added without touching the merge.

## Consequences

- No lock to get stuck, and offline edits on two devices both survive.
- Forks must register their own Google OAuth client id.
- Builds that must not depend on Google Play Services (F-Droid) can use
  another backend.
