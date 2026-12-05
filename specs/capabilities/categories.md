# Categories

## Purpose
Group transactions so spending can be read by category.

## Requirements

### CAT-001: Category kind
Each category has a `kind`: `spending`, `investment`, or `ignored`. A category without `kind` reads as `spending`. User-created categories are always `spending`.

#### Scenario: legacy category
- **Given** a stored category with no `kind`
- **When** categories load
- **Then** it is a spending category

### CAT-002: System categories exist
*Investment* (`kind: investment`) and *Ignored* (`kind: ignored`) always exist with fixed ids. If missing when categories are loaded, they are created. Their names are shown localized from the kind, not from the stored name.

#### Scenario: existing user without system categories
- **Given** a user with categories but no *Investment*/*Ignored*
- **When** categories load
- **Then** both are created once and listed

#### Scenario: language switch
- **Given** the app in Portuguese
- **Then** the system categories read "Investimento" and "Ignorado"

### CAT-003: System categories are protected
*Investment* and *Ignored* can't be renamed or deleted. Color and icon can be changed.

#### Scenario: trying to delete Ignored
- **Given** the categories screen
- **When** the user opens *Ignored*
- **Then** no delete action and no name field are available

### CAT-004: Default categories on first use
When a user has no categories at all, the app creates, in one batch, the system categories plus spending categories Food, Groceries, Transport, Housing, Bills, Health, Leisure, Shopping, Subscriptions, Education, Other, Salary, Other income, named in the current app language. This never runs again once any category exists.

#### Scenario: new user
- **Given** a user with no categories, app in English
- **When** categories load
- **Then** 15 categories exist: the 13 defaults in English plus *Investment* and *Ignored*

#### Scenario: user deleted some defaults
- **Given** a user who deleted Education
- **When** categories load again
- **Then** Education is not recreated

### CAT-005: Memo normalization
A statement memo is normalized into a rule key by:
1. lowercasing and removing accents;
2. removing a known Nubank prefix: `compra no debito -`, `transferencia enviada pelo pix -`, `transferencia recebida pelo pix -`, `pagamento de boleto efetuado -`, `transferencia enviada -`, `transferencia recebida -`;
3. keeping only the text before the first ` - ` (the main merchant or person);
4. removing digits and the installment marker `N/M`;
5. replacing every non-letter with a space, collapsing spaces, and trimming.

The key is prefixed with the direction: `expense:` or `income:`. A memo that normalizes to empty has no key.

#### Scenario: Pix to a person
- **Given** the checking memo "Transferência enviada pelo Pix - JOÃO DA SILVA - •••.123.456-•• - NU PAGAMENTOS"
- **Then** the key is `expense:joao da silva`

#### Scenario: card installment
- **Given** the card title "Loja X - Parcela 3/10" as a purchase
- **Then** the key is `expense:loja x`

#### Scenario: same name, other direction
- **Given** a Pix received from "JOÃO DA SILVA"
- **Then** the key is `income:joao da silva`, a different rule from the expense

### CAT-006: Learned categorization rules
A categorization rule maps a key (CAT-005) to a category id. Rules belong to the user and are synced. There are no built-in seed rules.

#### Scenario: first import
- **Given** a new user
- **Then** they have no rules and every item without a built-in category (IMP-008) arrives uncategorized
