# Schedule & reminders

## Purpose
Remind the user of what's coming up and of the weekly import, using on-device notifications only.

## Requirements

### SCH-001: Weekly import reminder
When enabled (default), a local notification repeats every Sunday at 19:00 local time, titled and worded in the current app language ("Time to import your Nubank statement"). Tapping it opens the import screen (cold start or running). It is scheduled on app start and when enabled, cancelled when disabled, and rescheduled when the language changes.

#### Scenario: Sunday evening
- **Given** the reminder is enabled
- **When** it is Sunday 19:00
- **Then** the notification appears and tapping it opens the import

#### Scenario: disabled
- **Given** the user turned the reminder off
- **Then** no Sunday notification appears

### SCH-002: Bill reminder refresh keeps the import reminder
Rescheduling bill and card reminders (SCH-006) cancels only those, never the weekly import reminder.

#### Scenario: transactions change
- **Given** the weekly reminder is scheduled
- **When** transactions change and bill reminders are rescheduled
- **Then** the weekly reminder is still scheduled

### SCH-003: Notification permission (Android 13+)
The app requests the notification permission once after sign-in, and again when the user enables the weekly reminder. If denied, the toggle stays as chosen and nothing breaks.

#### Scenario: first launch on Android 14
- **When** the user signs in for the first time
- **Then** the system notification permission dialog is shown

### SCH-004: Bill reminders
For every unpaid expense with a due date (including templates and occurrences), when push alerts are enabled, the app schedules a local notification at **09:00** local time **1 day before** the due date and another **on** the due date. Times already past are skipped. Each shows the display name and the amount formatted in R$, in the current app language. Overdue items get no OS notification. Inbox entries are added as today.

#### Scenario: electricity
- **Given** today is 2026-10-06 and an unpaid "Electricity" R$ 180 due 2026-10-12
- **Then** notifications are scheduled for 2026-10-11 09:00 ("due tomorrow") and 2026-10-12 09:00 ("due today"), each with "Electricity" and "R$ 180,00" (pt) / "R$180.00" (en)

#### Scenario: paid before the due date
- **Given** the reminders above
- **When** Electricity is marked paid
- **Then** both are cancelled

#### Scenario: due today after 09:00
- **Given** it is 2026-10-12 10:00 and an unpaid bill is due today
- **Then** no notification is scheduled for it

### SCH-005: Credit card bill reminders
For every `credit_card` account with a due day, when push alerts are enabled, the app schedules a local notification at **09:00** on **3 days before** and **on** each of the account's next two due dates (the due day clamped to the month's last day). Times already past are skipped. The text names the account and the due date, without an amount ("Nubank card bill due Oct 7" / "Nubank card bill due today"). Checking and cash accounts get none.

#### Scenario: due day 7
- **Given** today is 2026-10-02 and "Nubank card" with due day 7
- **Then** notifications are scheduled for Oct 4 and Oct 7 at 09:00, and for Nov 4 and Nov 7 at 09:00

#### Scenario: inside the window
- **Given** today is 2026-10-05 10:00 and due day 7
- **Then** Oct 7, Nov 4, and Nov 7 at 09:00 are scheduled, and Oct 4 is not

#### Scenario: due day 31
- **Given** due day 31 and today is 2026-11-01
- **Then** the due dates are Nov 30 and Dec 31

#### Scenario: due day removed
- **When** the account becomes checking
- **Then** its card reminders are cancelled

### SCH-006: When reminders are refreshed
Bill (SCH-004) and card (SCH-005) reminders are recomputed from the current transactions and accounts:
- on app start after sign-in;
- whenever transactions or accounts change (add, edit, delete, import, recurring generation);
- when the app language changes;
- when push alerts are turned on or off (off cancels them).

They are cancelled on sign-out and by "Delete all my data" (SET-001). Refreshing never cancels the weekly import reminder (SCH-002), and doesn't depend on any screen being open or on Transactions filters.

#### Scenario: language change
- **Given** a scheduled bill reminder in English
- **When** the user switches to Portuguese
- **Then** the reminder is rescheduled with Portuguese text

#### Scenario: sign-out
- **Given** scheduled bill and card reminders
- **When** the user signs out
- **Then** none of them remain

#### Scenario: push alerts off
- **When** the user turns push alerts off
- **Then** no bill or card reminder remains scheduled

### SCH-007: Localized notification channels
Android notification channels have names and descriptions in the current app language (bill reminders: "Bill reminders" / "Lembretes de contas"). No user-visible notification text is hardcoded.

#### Scenario: English app
- **Given** the app is in English
- **When** the user opens Android's notification settings for DueDay
- **Then** the bill channel reads "Bill reminders"
