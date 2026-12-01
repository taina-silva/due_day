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
Rescheduling bill reminders (on transaction load) cancels only bill reminders, never the weekly import reminder.

#### Scenario: transactions reload
- **Given** the weekly reminder is scheduled
- **When** transactions load and bill reminders are rescheduled
- **Then** the weekly reminder is still scheduled

### SCH-003: Notification permission (Android 13+)
The app requests the notification permission once after sign-in, and again when the user enables the weekly reminder. If denied, the toggle stays as chosen and nothing breaks.

#### Scenario: first launch on Android 14
- **When** the user signs in for the first time
- **Then** the system notification permission dialog is shown
