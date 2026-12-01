# Settings

## Purpose
Let the user control their data and app preferences.

## Requirements

### SET-001: Delete all my data
The settings (profile) screen has "Delete all my data". After a confirmation dialog that states it can't be undone, every account, category, transaction, and categorization rule of the user is deleted. Login, profile, and app preferences stay. On the next category load, defaults are created again (CAT-004). All bill reminders are cancelled; the weekly import reminder follows its toggle (SET-002).

#### Scenario: confirming
- **Given** a user with accounts, categories, rules, and 300 transactions
- **When** they tap "Delete all my data" and confirm
- **Then** their accounts, categories, rules, and transactions are deleted, they stay signed in, and the dashboard shows zero totals

#### Scenario: cancelling
- **When** they tap "Delete all my data" and cancel
- **Then** nothing is deleted

#### Scenario: failure
- **Given** the delete returns an error
- **Then** an error message is shown, the user stays on the screen, and can retry

#### Scenario: rules are deleted
- **Given** a user with 50 learned rules
- **When** they delete all data and import again
- **Then** every item arrives uncategorized (except IMP-008 items)

#### Scenario: weekly reminder survives
- **Given** the weekly reminder is enabled
- **When** the user deletes all data
- **Then** the weekly reminder is still scheduled

### SET-002: Weekly import reminder toggle
Settings shows "Weekly import reminder (Sundays, 19:00)" with a switch, on by default. The value is stored on the device and survives restarts; it applies SCH-001 immediately.

#### Scenario: turning it off
- **When** the user turns the switch off and restarts the app
- **Then** the switch is still off and no reminder is scheduled
