# Firestore

Recipe: [create-firestore-query](../skills/create-firestore-query/SKILL.md). Keep the schema below in sync with `lib/features/*/data/models/` in the same change that alters a model.

## Rules

- All user data lives under `/users/{userId}/…`. `firestore.rules` (repo root, source of truth) allows access only when `request.auth.uid == userId`. Deploy: `firebase deploy --only firestore:rules`.
- Lists are streamed with `.snapshots()`.
- Writes touching more than one document use a **batch** or **transaction** (e.g. a transaction + its category counter, an import batch).
- Compound queries need composite indexes (follow the link in the debug console error).
- Offline cache is on: writes queue and sync later, reads serve cache. BLoCs must not spin forever while offline.
- References (`category`, `accountFrom`, `accountTo`) store raw document ids. Deleting an account or category must handle its transactions.
- The notifications inbox and the weekly import reminder preference are in Hive, not Firestore.
- A new subcollection needs its own `match` block in `firestore.rules` (rules on `/users/{userId}` don't cascade). Deploy after adding one.

## Schema

### `/users/{userId}`

`uid`, `email`, `name?`, `photoUrl?` (URL or inline compressed base64 JPEG, since there is no Storage), `themePreference?`, `createdAt`.

### `accounts/{id}`

| Field | Type | Notes |
| :--- | :--- | :--- |
| `id`, `userId`, `name` | String | |
| `category` | String | Account type: `checking`, `credit_card`, `cash`. Legacy values (`investments`, `savings`, `daily_use`, unknown) read as `checking` |
| `dueDay` | Int? | Credit card bill day (1–31); only for `credit_card` |
| `createdAt` | Timestamp | |
| `deletedAt` | Timestamp? | Soft delete |

Accounts have **no balance**: a legacy `balance` field is ignored on read and not written. No transaction write ever touches an account document.

### `categories/{id}`

| Field | Type | Notes |
| :--- | :--- | :--- |
| `id`, `userId`, `name` | String | |
| `color` | String | Hex |
| `icon` | String | Icon id |
| `transactionCount` | Int | Counter kept in sync by batch writes; default 0 |
| `kind` | String | `spending` (default; missing or unknown reads as `spending`), `investment`, `ignored` |
| `createdAt` | Timestamp | |

Fixed document ids: system categories `system_investment` (`kind: investment`) and `system_ignored` (`kind: ignored`), created when missing; their stored `name` is a constant and the UI shows a localized name. Default categories seeded on first use (no categories at all) use `default_<key>` ids, written in one batch, so a repeated seed overwrites instead of duplicating.

### `transactions/{id}`

| Field | Type | Notes |
| :--- | :--- | :--- |
| `id`, `userId` | String | |
| `type` | String | `income`, `expense`. Legacy `transfer` still loads but can't be created and counts in no total |
| `amount` | Double | Always positive |
| `category` | String? | Category id |
| `accountFrom` / `accountTo` | String? | Source (expense) / destination (income); both on legacy transfers |
| `dueDate` / `paidDate` | Timestamp? | |
| `paid`, `isRecurring` | Boolean | |
| `frequency` | String? | `none`, `weekly`, `biWeekly`, `monthly`, `yearly` |
| `parentRecurringId` | String? | Recurring template id. A template (`isRecurring`, no parent) is also its series' first occurrence; `SyncRecurringTransactions` writes the missing monthly/yearly occurrences in one batch, always `paid: false` with no `paidDate` (TRX-014) |
| `description` | String? | What the item is (TRX-013). Imports store the statement memo here. Old documents don't have it: the UI falls back to `notes`, then the category name (`TransactionEntity.displayName`) |
| `notes` | String? | Optional free text ("More options" in the form). Legacy imports kept the memo here |
| `externalId` | String? | Import dedup key: `rawIdentifier\|amountInCents` (OFX, checking CSV) or `card\|rawDate\|title\|amountInCents\|occurrence` (card bill CSV) |
| `importSource` | String? | `ofx`, `csv`, or null (manual) |
| `createdAt` | Timestamp | When written, **not** when the money moved. Month grouping uses `paidDate ?? dueDate ?? createdAt` |

### `categoryRules/{key}`

Learned categorization rules: a normalized memo → category (CAT-005, CAT-006). No built-in seeds.

| Field | Type | Notes |
| :--- | :--- | :--- |
| `key` | String | `expense:<merchant>` or `income:<merchant>`; letters and single spaces only after the prefix |
| `categoryId` | String | A category id; a rule pointing to a deleted category is ignored on read |
| `updatedAt` | Timestamp | |

The document id is the key with `:` and spaces replaced by `_` (`CategoryRuleModel.docIdFor`), so it never holds a `/`. Rules are written only by the import batch and read once per import (`CategoryRuleRepository.getRules`).

## Import batch

`StatementImportRemoteDataSourceImpl.confirmImport` writes, in chunks of at most 450 writes: new transactions (`set`), scheduled transactions paid by a line (`update`, IMP-015), learned rules (`set`), and category counters (`FieldValue.increment`, `merge`). Counters follow category changes: a matched transaction moves one count from its previous category to the new one. It never writes an account document. Matching reads `getUnpaidExpenses` (`type == expense` and `paid == false`: two equality filters, no composite index).

## Delete all user data

"Delete all my data" deletes every document in `accounts`, `categories`, `transactions`, and `categoryRules` under `/users/{userId}` (soft-deleted accounts included) in batches of at most 450 writes, one collection at a time. The user document stays. Code: `UserDataRemoteDataSourceImpl`.
