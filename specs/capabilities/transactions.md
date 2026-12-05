# Transactions

## Purpose
Record what was spent or received, on which date, from which account, and in which category.

## Requirements

### TRX-001: Only income and expense can be created
A transaction is either income or expense. `transfer` can't be chosen in the form or in the history filter.

#### Scenario: creating a transaction
- **Given** the transaction form is open
- **When** the user opens the type selector
- **Then** only Income and Expense are offered

### TRX-002: Legacy transfers load but count nowhere
Stored documents with `type: transfer` still load and appear in history, and are excluded from every dashboard total.

#### Scenario: a legacy transfer in the month
- **Given** a paid transfer of R$ 500 dated in the selected month
- **When** the dashboard is computed
- **Then** Spent, Income, and Invested don't change because of it

### TRX-003: Effective date
A transaction's effective date is `paidDate`; if missing, `dueDate`; if both are missing, `createdAt`. Month grouping uses the effective date only.

#### Scenario: imported last quarter, written today
- **Given** a transaction with `paidDate` 2026-07-10 and `createdAt` 2026-10-04
- **When** the effective date is computed
- **Then** it is 2026-07-10

#### Scenario: legacy document without dates
- **Given** a transaction with no `paidDate` and no `dueDate`, `createdAt` 2026-05-02
- **Then** its effective date is 2026-05-02

### TRX-004: Transactions don't touch accounts
Adding, editing, deleting, or generating (recurrence) a transaction never reads or writes an account document.

#### Scenario: adding a paid expense
- **Given** a checking account
- **When** a paid expense on that account is added
- **Then** only the transaction (and its category counter) is written

### TRX-005: History is the Transactions tab
The Transactions tab opens the transaction list, newest effective date (TRX-003) first, filtered to the current month by default. Tapping an item opens its details (view, edit, delete). There is no separate History screen and no create form on this tab (creating is via "+", NAV-002). Projected occurrences (DSH-011) aren't listed.

#### Scenario: opening the tab
- **Given** today is 2026-10-06
- **When** the user opens Transactions
- **Then** only transactions with effective date in October 2026 are listed, newest first

### TRX-006: Filters
The list can be filtered by:
- **month:** previous/next, or "All months";
- **category:** any one category, or Uncategorized (no category or deleted category);
- **account:** matches the account the money left from or arrived in;
- **type:** income or expense.

Filters combine with AND and use the effective date. Active filters are visible, and one action clears all of them back to the current month. Home can open the tab with filters preset (DSH-012). Filtering doesn't change bill reminders.

#### Scenario: combining filters
- **Given** September has 5 Food expenses on "Nubank card" and 2 Food expenses on "Nubank"
- **When** the user filters September, Food, and "Nubank card"
- **Then** 5 items are listed

#### Scenario: uncategorized
- **Given** a transaction whose category was deleted
- **When** the Uncategorized filter is applied
- **Then** that transaction is listed

#### Scenario: clearing
- **When** the user clears all filters
- **Then** the list shows the current month with no other filter

### TRX-007: Search by description
A search field filters the list, together with TRX-006, to transactions whose **display name** contains the text, case- and accent-insensitive. Empty text means no search filter. To search across months, the user picks "All months".

#### Scenario: accents and case
- **Given** a transaction with description "Compra no débito - PADARIA SÃO JOÃO"
- **When** the user types "padaria sao"
- **Then** it is listed

#### Scenario: legacy notes
- **Given** a legacy transaction with no description and notes "Uber trip"
- **When** the user types "uber"
- **Then** it is listed

### TRX-008: Manual form fields and order
The manual form ("+" → "Add manually", and edit from details) shows, in order:
1. type: **Expense** (default) | **Income**;
2. amount, focused with the numeric keyboard when a new form opens;
3. **description** (required);
4. category (optional);
5. account (optional, one field for both types);
6. date (default today);
7. **Paid** switch (TRX-010);
8. repeat: Doesn't repeat (default) / Monthly / Yearly (TRX-011);
9. "More options", collapsed by default, containing notes.

Saving requires an amount > 0 and a non-blank description. Otherwise the field shows an error and nothing is saved. The account is stored as `accountFrom` for an expense and `accountTo` for an income; the other field is cleared. There is no transfer (TRX-001) and no separate "from"/"to" field.

#### Scenario: quick expense
- **Given** the form is open
- **When** the user types 25,90, description "Bakery", and saves
- **Then** a paid expense of R$ 25.90 dated today with description "Bakery" is saved

#### Scenario: missing description
- **When** the user enters an amount, leaves the description blank, and saves
- **Then** the description field shows "Enter a description" and nothing is saved

#### Scenario: switching to income
- **Given** an expense draft with account "Nubank"
- **When** the user switches to Income and saves
- **Then** the transaction has `accountTo` = Nubank and no `accountFrom`

### TRX-009: Category suggested from the description
While the user hasn't picked a category by hand, finishing the description (focus leaves the field or the user submits it) looks up the learned rule for its key (CAT-005, with the form's direction) and fills the category if the rule points to an existing category. Once the user picks or clears a category by hand, the description no longer changes it. The manual form never creates or changes rules.

#### Scenario: known merchant
- **Given** a rule `expense:padaria sao joao` → Food
- **When** the user types the description "Padaria São João" on an expense
- **Then** the category becomes Food

#### Scenario: user already chose
- **Given** the user picked Leisure first
- **When** they type a description with a rule to Food
- **Then** the category stays Leisure

#### Scenario: no rule
- **When** the description has no rule
- **Then** the category stays empty

### TRX-010: Paid is derived from the date
The Paid switch follows the date: on when the date is today or earlier, off when it is in the future. The user can flip it. Changing the date sets it again from the new date. On save:
- **paid:** `paid = true`, `paidDate` = the date, `dueDate` = the date;
- **not paid:** `paid = false`, no `paidDate`, `dueDate` = the date.

Editing an existing transaction opens with its stored paid state. The switch only changes when the user changes the date or flips it.

#### Scenario: future bill
- **Given** today is 2026-10-06
- **When** the user sets the date to 2026-10-20 and saves
- **Then** the transaction is unpaid, due 2026-10-20, with no `paidDate`

#### Scenario: past bill not yet paid
- **Given** the date is 2026-10-03 and the switch shows Paid
- **When** the user turns Paid off and saves
- **Then** the transaction is unpaid and due 2026-10-03 (overdue)

#### Scenario: paid today
- **When** the user saves with today's date
- **Then** `paid` is true and `paidDate` is today

### TRX-011: Repeat
Repeat offers Doesn't repeat, Monthly, and Yearly. Monthly or Yearly saves a template (`isRecurring = true`, that `frequency`) that is also the first occurrence on the chosen date (TRX-014). Legacy weekly/bi-weekly items open with "Doesn't repeat" selected.

#### Scenario: monthly rent
- **When** the user saves "Rent", R$ 2,000, 2026-10-10, Monthly
- **Then** one template due 2026-10-10 with frequency monthly is saved

### TRX-012: Last used account
A new form starts with the account used in the last manual save on this device, if it still exists. The value is stored on the device and survives restarts. With no stored account, the field starts empty.

#### Scenario: second entry
- **Given** the user saved an expense on "Nubank card"
- **When** they open a new form
- **Then** the account is "Nubank card"

#### Scenario: account deleted
- **Given** the last used account was deleted
- **When** a new form opens
- **Then** the account field is empty

### TRX-013: Description is stored and shown
Transactions have a `description` field. Lists, details, category detail, schedule, upcoming dues, match chips, and reminders show the display name.

#### Scenario: legacy imported item
- **Given** a stored transaction with no description and notes "Compra no débito - PADARIA"
- **Then** it is shown as "Compra no débito - PADARIA"

#### Scenario: legacy item without text
- **Given** a stored transaction with no description, no notes, and category Food
- **Then** it is shown as "Food"

### TRX-014: Recurring occurrences
On app start (after sign-in), for every monthly or yearly template, the app creates every missing occurrence:
- **monthly:** one per month after the template's due-date month; **yearly:** one per year after it, in the same calendar month;
- due on the template's day of month, clamped to the month's last day;
- up to the **last day of next month** (relative to today);
- skipped when an occurrence of that template already has a due date in that month.

Occurrences copy the template's type, amount, description, notes, category, and account. They are **always unpaid**, with no `paidDate`, and never touch accounts. Missed past months are created too, so they show as overdue. Weekly and bi-weekly templates don't generate occurrences. Deleting a template keeps its occurrences and stops new ones. Editing a template changes only occurrences created afterwards.

#### Scenario: rent through next month
- **Given** today is 2026-10-06 and a monthly template "Rent" due 2026-08-10 with no occurrences
- **When** the app starts
- **Then** unpaid Rent occurrences due 2026-09-10, 2026-10-10, and 2026-11-10 exist, and none for December

#### Scenario: no duplicates
- **Given** the September, October, and November occurrences exist
- **When** the app starts again on 2026-10-07
- **Then** nothing is created

#### Scenario: day clamping
- **Given** a monthly template due 2026-08-31
- **Then** the September occurrence is due 2026-09-30

#### Scenario: yearly
- **Given** today is 2026-10-06 and a yearly template "IPVA" due 2026-01-20
- **Then** no occurrence is created (next is January 2027, after the end of November 2026)

#### Scenario: template was paid
- **Given** a paid monthly template
- **When** the next occurrence is created
- **Then** it is unpaid
