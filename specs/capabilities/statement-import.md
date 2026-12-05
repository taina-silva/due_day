# Statement import

## Purpose
Bring Nubank statements into the app with the least effort and without duplicates.

## Requirements

### IMP-001: Any file can be picked
The picker accepts any file. The format is validated after reading; a file that isn't a supported statement shows "unsupported file" and nothing is imported.

#### Scenario: OFX on Android
- **Given** an Android device and a Nubank `.ofx` file
- **When** the user opens the picker
- **Then** the file can be selected and is parsed

#### Scenario: a PDF
- **When** the user picks a `.pdf`
- **Then** an "unsupported file" error is shown

### IMP-002: Encoding fallback
File bytes are decoded as UTF-8 (BOM removed); if that fails, as Latin-1.

#### Scenario: Latin-1 CSV
- **Given** a CSV saved in Latin-1 with "Descrição" and "Padaria São João"
- **When** it is imported
- **Then** the header is recognized and the memo reads "Padaria São João"

### IMP-003: Format detected by content
The format is detected from the content, not the file name:
- **Checking OFX:** contains `<OFX>` (or `OFXHEADER`).
- **Checking CSV:** header `Data,Valor,Identificador,Descrição`.
- **Card bill CSV:** header `date,title,amount`.

Anything else is unsupported (IMP-001).

#### Scenario: renamed file
- **Given** a card bill CSV renamed to `fatura.txt`
- **When** it is imported
- **Then** it is parsed as a card bill

### IMP-004: Matching account type first
After parsing, the account picker lists accounts of the matching type first: `checking` for checking OFX/CSV, `credit_card` for card bills. Other accounts are still selectable.

#### Scenario: card bill
- **Given** accounts "Nubank" (checking) and "Nubank card" (credit card)
- **When** a card bill is parsed
- **Then** "Nubank card" is listed first

### IMP-005: Card bill lines
In a card bill CSV, `date` is `yyyy-MM-dd` and `amount` uses `.` as decimal separator. A positive amount is a purchase (expense); a negative amount is a credit (income). Rows with an invalid date or amount are skipped.

#### Scenario: purchase and refund
- **Given** rows `2026-09-03,Padaria,25.90` and `2026-09-05,Estorno Loja,-40.00`
- **Then** an expense of R$ 25.90 on 2026-09-03 and an income of R$ 40.00 on 2026-09-05 are listed

### IMP-006: Card bill dedup id
A card bill line's external id is built from its raw date, title, amount in cents, and its occurrence index among identical (date, title, amount) lines in the same file. Re-importing the same file creates nothing new; two identical purchases on the same day are both kept.

#### Scenario: two coffees
- **Given** two rows `2026-09-03,Cafe,8.00`
- **When** the file is imported twice
- **Then** the first import creates 2 transactions and the second creates none

### IMP-007: Card purchases dated on purchase, installments by month billed
Card purchases are paid transactions dated on the line's date. A title with an installment marker `N/M` (e.g. `Loja X - Parcela 3/10`) is dated line date + (N−1) months (day clamped to the month's last day). The external id still uses the raw line date.

#### Scenario: third installment
- **Given** row `2026-06-15,Loja X - Parcela 3/10,100.00`
- **Then** the expense is dated 2026-08-15

#### Scenario: day clamping
- **Given** row `2026-01-31,Loja Y - Parcela 2/3,50.00`
- **Then** the expense is dated 2026-02-28

### IMP-008: Bill payment pre-categorized as Ignored
The card bill payment in a checking statement (memo starting with "Pagamento de fatura") and the payment received in a card bill (title starting with "Pagamento recebido") arrive in the review list already categorized as *Ignored*, case- and accent-insensitive. The user can change it.

#### Scenario: checking statement
- **Given** a checking line "Pagamento de fatura" of −R$ 2,000
- **Then** it appears in review as an expense in *Ignored*

#### Scenario: card bill
- **Given** a card line `2026-09-10,Pagamento recebido,-2000.00`
- **Then** it appears in review as income in *Ignored*

### IMP-009: Other card credits arrive uncategorized
Negative card lines that aren't the bill payment (refunds, chargebacks) arrive as uncategorized income.

#### Scenario: refund
- **Given** `2026-09-05,Estorno Loja,-40.00`
- **Then** it is listed as uncategorized income

### IMP-010: Import doesn't touch accounts
Confirming an import writes only transactions (created and matched), category counters, and categorization rules, in one batch (split into chunks only under Firestore's write cap, for very large imports). The chosen account is stored on each transaction; no account document changes.

#### Scenario: confirming 30 items with 2 matches
- **When** an import of 28 new items and 2 matches is confirmed
- **Then** 28 transactions are created, 2 are updated, rules are written, and no account document is updated

### IMP-011: Items arrive pre-categorized by learned rules
When the review list is built, each new item whose key has a rule pointing to an existing category arrives with that category. A learned rule wins over the built-in *Ignored* suggestion (IMP-008). A rule pointing to a deleted category is ignored. Already-imported items aren't categorized.

#### Scenario: known merchant
- **Given** a rule `expense:padaria sao joao` → Food
- **When** a statement with "Compra no débito - PADARIA SAO JOAO" is parsed
- **Then** the item arrives in Food

#### Scenario: category deleted
- **Given** a rule `expense:cinema` → Leisure and Leisure was deleted
- **Then** the "Cinema" item arrives uncategorized

### IMP-012: Confirming an import teaches rules
On confirm, every imported or matched item with a category saves (creates or overwrites) the rule for its key, in the same batch as the transactions. Items left uncategorized, items without a key, and unselected items don't change rules.

#### Scenario: correcting a suggestion
- **Given** a rule `expense:uber` → Transport
- **When** the user changes an "Uber" item to Leisure and confirms
- **Then** the rule becomes `expense:uber` → Leisure and the next import suggests Leisure

#### Scenario: left uncategorized
- **Given** a rule `expense:amazon` → Shopping
- **When** the user clears the category of an "Amazon" item and confirms
- **Then** the rule stays `expense:amazon` → Shopping

### IMP-013: Review list order
The review list shows, in order: **Uncategorized** (selected new items without a category, with a count), **Categorized** (other new items, including matches), then **Already imported**. Assigning a category moves the item out of Uncategorized. The confirm button stays enabled with uncategorized items.

#### Scenario: mixed import
- **Given** 40 new items, 32 pre-categorized, and 5 already imported
- **Then** the first section reads "Uncategorized (8)"

#### Scenario: confirm with uncategorized
- **Given** 3 uncategorized items
- **When** the user confirms
- **Then** they are saved without category

### IMP-014: Match candidates
A new imported **expense** has as candidates every transaction that is an expense, unpaid, and **not a weekly/bi-weekly template**, with due date within ±5 days of the item's date and amount within ±15% of the item's amount. Unpaid monthly/yearly templates are candidates, because a template is its own first occurrence (TRX-014). Candidates are sorted by date distance, then amount distance. A scheduled item can be matched by only one item in the same import; the closest item (same sort) gets it. Income items are never matched.

#### Scenario: electricity bill
- **Given** an unpaid "Electricity" R$ 180 due 2026-09-10
- **When** a statement line of −R$ 192.40 on 2026-09-12 is reviewed
- **Then** the item shows a match with "Electricity"

#### Scenario: out of range
- **Given** an unpaid R$ 180 due 2026-09-10
- **Then** a line of −R$ 210 (+16.7%) or one dated 2026-09-16 (6 days) has no match

#### Scenario: unpaid first occurrence
- **Given** a new unpaid monthly template "Rent" R$ 2,000 due 2026-09-10
- **When** a statement line of −R$ 2,000 on 2026-09-10 is reviewed
- **Then** the item matches Rent, and confirming marks the template paid

### IMP-015: Default action on a match
An item with candidates is pre-linked to the first one and shown as "Pays <description/category> · <due date>". On confirm, the scheduled transaction is updated instead of a new one being created: `paid = true`, `paidDate` and amount from the statement, account = import account, `externalId` and `importSource` set; its category is kept unless the user changed the item's category. Re-importing the same file creates nothing (IMP-006 dedup via `externalId`).

#### Scenario: confirming a match
- **Given** the Electricity match above
- **When** the import is confirmed
- **Then** Electricity is paid on 2026-09-12 for R$ 192.40, no new transaction exists, and the summary counts it as "matched"

### IMP-016: Choosing or refusing a match
Tapping the match lets the user pick another candidate (when there are several) or choose "Not this one", which imports the item as a new transaction. The choice applies only to that item.

#### Scenario: two subscriptions
- **Given** two unpaid R$ 39.90 subscriptions due 2026-09-08 and 2026-09-09
- **When** the user picks the second one for a line dated 2026-09-08
- **Then** the second is marked paid and the first stays unpaid

#### Scenario: not this one
- **When** the user chooses "Not this one"
- **Then** a new transaction is created and the scheduled item stays unpaid

### IMP-017: Open with / Share to DueDay (Android)
DueDay is offered when the user opens or shares a CSV/OFX file (`ACTION_VIEW` and `ACTION_SEND`; MIME `text/csv`, `text/comma-separated-values`, `application/x-ofx`, `application/ofx`, `text/plain`, `application/octet-stream`). The app opens the import with that file already read, skipping the file picker; the normal flow follows (format validation IMP-001/IMP-003, account picker, review). If the user isn't signed in (or the app is locked), the file is kept and the import opens right after sign-in/unlock. Works from cold start and while the app is running.

#### Scenario: from a Gmail attachment
- **Given** the app is closed and the user is signed in
- **When** they tap "Open with → DueDay" on a Nubank `.ofx`
- **Then** the app opens on the import with the account picker for that file

#### Scenario: shared while running
- **Given** the app is open on the dashboard
- **When** the user shares a card bill CSV to DueDay
- **Then** the import opens with that file

#### Scenario: unsupported file
- **When** a `.txt` that isn't a statement is shared to DueDay
- **Then** the import shows "unsupported file" (IMP-001)

### IMP-018: Create an account from the import picker
The import account picker ends with "+ New account". It opens the account form with the type matching the file (IMP-004) preselected. After saving, the new account is selected and the import continues to review; cancelling returns to the picker.

#### Scenario: first import ever
- **Given** a user with no accounts
- **When** they parse a card bill and tap "+ New account", fill "Nubank card" with due day 7, and save
- **Then** the review list opens for "Nubank card"

### IMP-019: Import summary
The success message reports created, matched, already imported, and skipped counts.

#### Scenario: summary
- **Given** an import with 30 new, 2 matched, 5 already imported, 1 unselected
- **Then** the message states 30 imported, 2 matched, 5 already imported, 1 skipped

### IMP-020: Memo is the description
Imported transactions store the statement memo (checking) or title (card bill) as `description`, and leave `notes` empty. A matched scheduled item (IMP-015) keeps its own description.

#### Scenario: card purchase
- **Given** card line `2026-09-03,Padaria,25.90`
- **When** it is imported
- **Then** the transaction's description is "Padaria" and notes are empty
