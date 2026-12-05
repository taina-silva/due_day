# Navigation

## Purpose
Organize the app around the user's tasks: see spending, find a transaction, see what's due, change settings, and add data from anywhere.

## Requirements

### NAV-001: Tabs
The bottom bar shows, in order: **Home**, **Transactions**, a central **"+"**, **Schedule**, **Settings**. The app opens on Home. Each tab keeps its own state when switching. Accounts and Categories aren't tabs.

#### Scenario: opening the app
- **Given** a signed-in user
- **When** the app starts
- **Then** Home is selected and the bar shows Home, Transactions, "+", Schedule, Settings

#### Scenario: tab state is kept
- **Given** the Transactions tab filtered by "Food"
- **When** the user goes to Home and back to Transactions
- **Then** the "Food" filter is still applied

### NAV-002: Central "+"
Tapping "+" opens a sheet with **Import statement** (first) and **Add manually**. Import opens the import screen full screen (same flow as IMP-001…IMP-019). Add manually opens the transaction form as a sheet. Closing the sheet keeps the current tab. "+" never becomes the selected tab.

#### Scenario: importing from Home
- **Given** Home is open
- **When** the user taps "+" then "Import statement"
- **Then** the file picker of the import screen opens

#### Scenario: manual entry
- **When** the user taps "+" then "Add manually"
- **Then** the transaction form opens, and after saving the user is back on the same tab

### NAV-003: Settings holds accounts and categories
The Settings tab replaces the profile screen. Accounts and Categories open from Settings as pages with a back action, under the bottom bar. There is no avatar shortcut in the app bars; the notifications bell is on Home's app bar only.

#### Scenario: editing an account
- **Given** the Settings tab
- **When** the user taps "Accounts"
- **Then** the accounts list opens, and back returns to Settings
