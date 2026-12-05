# Dashboard

## Purpose
Answer "how much did I spend this month, on what?" with numbers that only count what happened in that month.

## Requirements

### DSH-001: Month selector
The dashboard shows one calendar month, the current one by default. The user can step to the previous or next month; the title shows the month and year.

#### Scenario: going back
- **Given** the dashboard on October 2026
- **When** the user taps "previous month"
- **Then** every total is recomputed for September 2026

### DSH-002: Totals are bounded to the selected month
Only transactions whose effective date (TRX-003) is within the selected month (first day 00:00 to last day 23:59:59, local time) count in that month's totals and category breakdown.

#### Scenario: importing three months at once
- **Given** today is 2026-10-04 and July, August, and September statements were imported today
- **When** the dashboard shows October 2026
- **Then** none of those transactions count
- **And** September 2026 shows only September's transactions

### DSH-003: Spent
Spent = sum of **paid** expenses in the month whose category kind is `spending`. Uncategorized expenses count as spending. Unpaid expenses don't count.

#### Scenario: mixed month
- **Given** paid expenses R$ 100 Food, R$ 50 uncategorized, R$ 1,000 *Investment*, R$ 2,000 *Ignored*, and an unpaid R$ 300 Bills due this month
- **Then** Spent is R$ 150

### DSH-004: Income
Income = sum of paid income in the month whose category kind isn't `ignored`.

#### Scenario: card refund left uncategorized
- **Given** a paid salary R$ 5,000 and an uncategorized card refund R$ 40 in the month
- **Then** Income is R$ 5,040

### DSH-005: Invested
Invested = sum of paid expenses in the month with an `investment` category. It is shown on the dashboard and never added to Spent.

#### Scenario: monthly investment
- **Given** paid expenses R$ 1,000 *Investment* and R$ 200 Food
- **Then** Invested is R$ 1,000 and Spent is R$ 200

### DSH-006: Spending by category
The category breakdown includes only what counts in Spent (DSH-003), grouped by category; uncategorized expenses form their own group.

#### Scenario: Ignored doesn't appear
- **Given** a paid R$ 2,000 card bill payment in *Ignored*
- **Then** *Ignored* is not in the breakdown

### DSH-007: No balances on the dashboard
The dashboard shows no account balance or projected balance.

#### Scenario: opening the dashboard
- **Then** no "current balance" or "projected balance" is shown

### DSH-008: Home layout by month kind
Home shows, top to bottom:
1. Month selector (DSH-001).
2. Spent with comparison (DSH-009); Income and Invested below it.
3. Planned (DSH-010).
4. Uncategorized warning (DSH-012).
5. Spending by category (DSH-013).
6. Upcoming dues (DSH-015).

Past months show 1, 2, 4, 5. The current month shows all. Future months show 1 and 3 only.

#### Scenario: past month
- **Given** today is 2026-10-06
- **When** Home shows September 2026
- **Then** Spent, comparison, Income, Invested, warning (if any), and categories are shown, and Planned and dues are not

#### Scenario: future month
- **When** Home shows November 2026
- **Then** only the month selector and Planned are shown

### DSH-009: Spent vs previous month
Below Spent, Home shows "↑ N% vs <previous month>" when Spent is higher, "↓ N%" when lower, "Same as <previous month>" when N rounds to 0. N = |Spent − Previous| / Previous × 100, rounded to an integer.

*Previous* is what counted as Spent in the previous month:
- **current month:** day 1 through today's day of month, limited to the previous month's last day; Spent covers day 1 through today;
- **past month:** the full previous month.

When Previous is 0, no comparison is shown.

#### Scenario: same period mid-month
- **Given** today is 2026-10-06, R$ 600 spent Oct 1–6, R$ 500 spent Sep 1–6, R$ 3,000 spent in all of September
- **Then** Home shows "↑ 20% vs September"

#### Scenario: past month
- **Given** August Spent R$ 4,000 and September Spent R$ 3,000
- **When** Home shows September
- **Then** it shows "↓ 25% vs August"

#### Scenario: short previous month
- **Given** today is 2026-03-31
- **Then** Previous covers all of February

#### Scenario: nothing last month
- **Given** no spending in the previous month
- **Then** no comparison is shown

### DSH-010: Planned
For current and future months, Home shows "Planned by month end: R$ X (+ R$ Y in N bills)":
- Y = sum and N = count of unpaid bills with due date in the selected month (including overdue ones in that month) plus projected occurrences (DSH-011);
- X = Spent + Y.

An **unpaid bill** is an unpaid expense whose category kind is `spending` or that is uncategorized, **including unpaid monthly/yearly templates** (their first occurrence). Weekly/bi-weekly templates are excluded. The same definition applies to DSH-015. When N is 0, the parenthesis is omitted. Unpaid bills from earlier months and unpaid *Investment*/*Ignored* items aren't included. Past months show no Planned.

#### Scenario: current month
- **Given** today is 2026-10-06, Spent R$ 1,500, unpaid Electricity R$ 180 due Oct 20, unpaid Internet R$ 100 due Oct 3, unpaid Rent R$ 2,000 due Sep 28, unpaid R$ 1,000 *Investment* due Oct 15
- **Then** Home shows "Planned by month end: R$ 1,780 (+ R$ 280 in 2 bills)"

#### Scenario: new monthly template this month
- **Given** today is 2026-10-06, Spent R$ 500, and a new unpaid monthly template "Gym" R$ 100 due Oct 15
- **Then** Home shows "Planned by month end: R$ 600 (+ R$ 100 in 1 bill)"

### DSH-011: Recurring bills are estimated, not stored
For current and future months, every recurring expense template (`isRecurring`, no parent) with frequency monthly or yearly and kind `spending` (or uncategorized) adds one **projected occurrence** to the month when all of these hold:
- **monthly:** the month is after the template's due-date month;
- **yearly:** the month has the template's due-date calendar month, in a later year;
- the day is the template's due day, clamped to the month's last day;
- no transaction with `parentRecurringId` = template id has a due date in that month.

A projected occurrence is unpaid, has the template's amount, description, and category, and counts in Planned (DSH-010) and upcoming dues (DSH-015). It is computed each time and never written to Firestore or the device. It isn't listed in Transactions. Weekly and bi-weekly templates aren't projected.

#### Scenario: rent next month
- **Given** a monthly template "Rent" R$ 2,000 due 2026-08-10
- **When** Home shows November 2026
- **Then** Planned includes R$ 2,000 for Rent due Nov 10, counted as 1 bill

#### Scenario: instance already exists
- **Given** the same template and a generated instance due 2026-10-10
- **When** Home shows October 2026
- **Then** Rent is counted once, from the instance

#### Scenario: yearly
- **Given** a yearly template "IPVA" R$ 1,200 due 2026-01-20
- **Then** it is projected in January 2027 and in no other month of 2026 or 2027

#### Scenario: day clamping
- **Given** a monthly template due 2026-08-31
- **When** Home shows November 2026
- **Then** the occurrence is due Nov 30

### DSH-012: Uncategorized warning
When the selected month has N > 0 expenses counting as spending without a category (missing or deleted), Home shows "N uncategorized". Tapping it opens the Transactions tab filtered to that month and Uncategorized (TRX-006). It's hidden when N = 0 and on future months.

#### Scenario: after an import
- **Given** 8 uncategorized paid expenses in September
- **When** Home shows September and the user taps "8 uncategorized"
- **Then** Transactions shows September, Uncategorized, with those 8 items

### DSH-013: Spending by category list
Every group from DSH-006 is listed, sorted by amount (highest first). Each row shows the category name (localized for system categories, "Uncategorized" for the group without category), amount, share of Spent as a whole percent, and a bar proportional to that share. The list ends with "Manage categories", which opens Settings › Categories.

#### Scenario: twelve categories
- **Given** spending in 12 categories
- **Then** all 12 are listed, highest first

#### Scenario: share
- **Given** Spent R$ 2,000 and Food R$ 500
- **Then** the Food row shows R$ 500 and 25%

### DSH-014: Category detail
Tapping a row in DSH-013 opens the category detail for the selected month:
- the total;
- the comparison vs the previous month (DSH-009 rules, restricted to that category);
- the transactions counted in that total, newest effective date first.

Tapping a transaction opens its details. An "Edit" action opens the category form (system categories follow CAT-003). The Uncategorized group has no Edit.

#### Scenario: Food in September
- **Given** September Food R$ 800 in 12 transactions and August Food R$ 1,000
- **When** the user taps Food on Home showing September
- **Then** the detail shows R$ 800, "↓ 20% vs August", and the 12 transactions

#### Scenario: categorizing from the detail
- **Given** the Uncategorized detail with 3 items
- **When** the user opens one, assigns Food, and returns
- **Then** the detail lists 2 items and the total drops accordingly

### DSH-015: Upcoming dues
On the current month, Home lists unpaid bills, real and projected (DSH-011), that are overdue (any earlier date) or due from today through today + 10 days, sorted by due date, at most 5. Each shows description (or category name), amount, and "Overdue", "Today", "Tomorrow", or "In N days". "See all" opens the Schedule tab. When the list is empty, Home shows "Nothing due in the next 10 days".

#### Scenario: mixed dues
- **Given** today is 2026-10-06, unpaid Internet due Oct 3, unpaid Electricity due Oct 12, unpaid Gym due Oct 25
- **Then** Home lists Internet (Overdue) and Electricity (In 6 days), not Gym

### DSH-016: Nothing else on Home
Home shows no insight, budget, or "highest category" warning, no greeting, and no account filter. All totals cover every account.

#### Scenario: opening Home
- **Then** none of the removed elements are shown and totals include every account
