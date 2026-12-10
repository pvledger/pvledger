# PVLedger — Web Application Specification

**Document version:** v0.24\
**Date:** 2026-12-10\
**Product:** PVLedger  
**Application release:** 0.1.6 (released 2026-12-10)\
**Slogan:** “Manage your finances privately”\
**Database reference:** SQLite schema v0.7.4. [Database specification](pvledger_database_spec.md)\
**Target release:** v1 (SQLite-first)  
**Scope of this revision:** Application release 0.1.6.

> **Reading guide:** **Required** means supplied by the project owner or established in the attached database specification. **Proposed** is a starting implementation choice that may be changed. **Later** means explicitly deferred or not yet specified. The database specification and its source SQL govern the *existing* schema; this document must not be read as permission to modify it silently.

---

## 1. Project overview

PVLedger is a privacy-oriented, self-hosted web application for managing personal financial accounts, balances, expenses, actual and planned income, debts, taxes, and related reference information. It runs as a standalone C++ web server and provides a browser-based interface. Application records remain in the database selected by the operator; the first release uses a local SQLite database.

PVLedger is offered under AGPL-3.0-only or a separate written commercial license from Vadim Prishlyak for proprietary modifications. The full license text is in the repository root [LICENSE](../../LICENSE) and is included in native installations and the Docker image.

### 1.1 Goals

1. Allow users to manage their personal financial information through a straightforward, multilingual web UI.
2. Keep the application suitable for local/private hosting without requiring a third-party cloud service.
3. Separate application code, HTML templates, JavaScript menu behavior, YAML translations, data access, and plugins.
4. Support a first-run initialization workflow and safe future schema upgrades.
5. Make future database engines and extensions possible without redesigning the whole application.
6. Offer controlled file-based import/export and accessible financial reporting without requiring a cloud service.

### 1.2 Scope and terminology

- **Instance:** One running PVLedger installation backed by its configured database.
- **Current account:** Checking/current funds account stored in `pvl_accounts_current`.
- **Credit account:** Account whose `amount` is the remaining debt, not the credit limit.
- **Savings account:** Account whose `amount` is the current funds held.
- **Financial entry:** Actual or planned income, expense, planned expense, recurring expense, debt, or tax record.
- **Income record:** A named actual or planned income amount associated with an existing current/checking account. Planned income uses the application status labels. New actual income credits the linked current account.
- **Historical balance snapshot:** A dated *account balance* record in `pvl_account_history_current` or `pvl_account_history_savings`; it is not a transaction, cash flow, or live account balance.
- **Locale:** String such as `en_US`, `ru_RU`, `kk_KZ`, or `de_DE` corresponding to a YAML language file.
- **Plugin:** A locally installed extension discovered from the configured plugins directory and managed through the application registry.
- **Reference selector:** A form field backed by an existing database relationship; it stores the referenced record ID but shows a human-readable name/display name/username.
- **Import:** User-initiated file parsing, review, mapping and validated writes to existing PVLedger records; not bank synchronization.
- **Export:** User-initiated, authorized extraction of selected records into a downloadable file.
- **Report:** A filtered, read-only representation of persisted financial records, shown as charts and accessible tables.

**Outside v1 unless separately approved:** bank synchronization, online accounts/cloud services, investment portfolios, market-rate currency conversion, attachments, payment initiation, and automatic tax filing.

### 1.3 Release strategy

| Area | v1 | Later |
|---|---|---|
| Backend | C++ / Oat++ | Continue same core |
| Build | CMake; **statically linked core `pvledger` executable** | Platform/toolchain and plugin compatibility validation |
| Database | SQLite | PostgreSQL; MariaDB / MySQL |
| UI | Server-rendered HTML placeholders + JavaScript-generated **left-side vertical menu**, database-backed selectors | Optional richer UI |
| Languages | File-backed locale system; initial `en_US`, with `ru_RU`, `kk_KZ`, `de_DE` supported as language-pack targets | Additional YAML packs |
| Authentication | Local users and roles | External identity integrations only if approved |
| Plugin system | Discover, validate, enable/disable registered local plugins; minimal extension API | Wider extension API, distribution and compatibility guarantees |
| Financial features | Work with records represented by the current 20-table database, including current/savings balance history and actual/planned income; add user-driven CSV/QIF/OFX/QFX import, export and reports | Additional accounting/asset models after schema changes |

---

## 2. Technology and platform

### 2.1 Required stack

| Layer | Technology | Notes |
|---|---|---|
| Backend / HTTP | **C++ with Oat++** | Controllers, request/response DTOs, routing, web server |
| Build | **CMake** | Executable target and output filename **`pvledger`**; statically linked core release binary |
| Database — v1 | **SQLite** | Oat++ SQLite adapter or equivalent dedicated repository implementation |
| Database — later | **PostgreSQL**, **MariaDB / MySQL** | Backend interfaces and engine-specific SQL/migrations |
| Database scripts | **SQL** | Initial schema, seed data, incremental migrations |
| Server views | **HTML templates with placeholders** | No SPA framework required |
| Client behavior | **JavaScript** | Left-side vertical menu, database-backed selectors, import/export wizard steps, report chart interactions |
| Localization | **YAML files** | One file per locale, e.g. `en_US.yaml` |
| File configuration | **YAML** | `config.yaml` |
| Themes | CSS and related assets | Theme selected in database, resources loaded from themes path |

**Proposed technical baseline:** C++17 or newer, with dependency versions pinned and validated by CI. **Required release packaging:** link the `pvledger` executable and its required core dependencies statically on supported release targets; toolchain and compatibility requirements are specified in §13.4–13.9. Do not assume that PostgreSQL and MariaDB/MySQL share identical SQL or Oat++ adapters. Oat++ documents `oatpp-sqlite` and `oatpp-postgresql`; a MariaDB/MySQL data-access strategy still needs to be selected.

### 2.2 Runtime deployment (proposed)

- Run the same HTTP server on Linux x86-64 and Windows 10 or 11 x64. Windows also provides a notification-area helper.
- Bind to `127.0.0.1` by default. Configurable host exposure can be introduced explicitly for trusted networks.
- Serve the UI and the JSON API from the same origin.
- If the instance is reachable across a network, deploy HTTPS through a reverse proxy or an explicitly configured TLS server.
- No telemetry, remote account, or outbound network traffic is required for normal use.
- **Optional Docker deployment:** supply a root `Dockerfile` and `docker-compose.yaml` alongside direct/native CMake build and deployment. Docker must not be required to develop or run PVLedger.

---

## 3. Functional requirements

| ID | Requirement | Status | Priority |
|---|---|---|---|
| APP-001 | Launch `pvledger -c /path_to_config_file` | Required | Must |
| APP-002 | Support `pvledger --help` and `pvledger --version` | Required | Must |
| APP-003 | Load and validate file-based settings from `config.yaml` | Required | Must |
| APP-004 | Use SQLite in v1 and preserve an interface for future database backends | Required | Must |
| APP-005 | Detect uninitialized instance and start a first-run wizard | Required | Must |
| APP-006 | Create the first user during fresh setup or recover users during backup restore | Required | Must |
| APP-007 | Support multilingual UI from locale-specific YAML files | Required | Must |
| APP-008 | Allow an admin to change the instance name, locale, currency and theme | Required / database-backed | Must |
| APP-009 | Implement login/logout and server-side authorization | Proposed application requirement | Must |
| APP-010 | Display and manage current, savings and credit accounts | Required by database scope | Must |
| APP-011 | Display and manage banks, countries and currencies | Required by database scope | Must |
| APP-012 | Display and manage expenses, categories, planned/recurring entries | Required by database scope | Must |
| APP-013 | Display and manage debts and taxes | Required by database scope | Must |
| APP-014 | Support three seeded user roles | Required by database | Must |
| APP-015 | Discover and manage local plugins | Required capability | Must |
| APP-016 | Run ordered, data-preserving DB migrations on upgrade | Required by DB version design | Must |
| APP-017 | Generate the main navigation menu with JavaScript | Required | Must |
| APP-018 | Permit UI theme selection and loading from configured theme directory | Required by settings/path design | Should |
| APP-019 | Provide basic financial summaries on a dashboard | Proposed | Should |
| APP-020 | Offer API documentation and automated tests | Proposed | Should |
| APP-021 | Add PostgreSQL support | Later | Later |
| APP-022 | Add MariaDB / MySQL support | Later | Later |
| APP-023 | Organize C++ implementation under `src/` and header files under `src/headers/` | Required | Must |
| APP-024 | Keep web page HTML templates in root `templates/` and client JavaScript in root `js/` | Required | Must |
| APP-025 | Store documentation under `docs/`, including application and database specifications in `docs/spec/`; provide root `README.md` | Required | Must |
| APP-026 | Provide root `Dockerfile` and `docker-compose.yaml` for **optional** container build and deployment | Required deliverables; optional deployment | Should |
| APP-027 | Support historical balance records for current/checking accounts via `pvl_account_history_current` | Required by DB v0.6.1 | Must |
| APP-028 | Support historical balance records for savings accounts via `pvl_account_history_savings` | Required by DB v0.6.1 | Must |
| APP-029 | Enforce mandatory history `id_account`, `date`, and `amount` fields and their parent-account foreign keys | Required by DB v0.6.1 | Must |
| APP-030 | Append a timestamped absolute balance to the matching history table whenever an existing current or savings account balance changes | Required by owner, v0.9 | Must |
| APP-031 | Initialize new databases at v0.7.4 with one-time reference seeds and support data-preserving upgrades from earlier schema versions | Required | Must |
| APP-032 | Support `pvl_income` actual-income records against a required current/checking account | Required by DB v0.7.1 | Must |
| APP-033 | Support `pvl_income_planned` planned-income records against a required current/checking account | Required by DB v0.7.1 | Must |
| APP-034 | Require `id_account`, `name`, `amount`, and `date` for both income tables and `status` for planned income. Validate Unix timestamps and account references | Required by DB v0.7.4 | Must |
| APP-035 | Use the four application-defined status labels and integer codes for planned income and planned expenses | Required by owner, v0.7 | Must |
| APP-036 | Debit actual expenses and credit actual income when inserted, in the same transaction as the resulting account history. Planned entries are forecasts | Required by owner, v0.9 | Must |
| APP-037 | Provide account-scoped CRUD for actual and planned income in the browser and REST API, following the expenses workflow | Required by owner, v0.7 | Must |
| APP-038 | Support v0.6.1 → v0.7 additive income-table migration and v0.7 → v0.7.1 mandatory-date migration (only automatically for empty income tables) | Required by DB migration contract | Must |
| APP-039 | When migrating populated v0.7 income tables, block unsafe date-column enforcement pending accurate historic backfill and a reviewed table rebuild | Required by DB migration contract | Must |
| APP-040 | Preserve the existing current/savings balance-history behavior and the 430 seed records | Required by DB v0.7.1 | Must |
| APP-041 | Name the generated CMake executable and installed CLI command **`pvledger`** (not `vpledger`) | Required by owner, v0.5 | Must |
| APP-042 | Produce a **statically linked** `pvledger` core release binary and verify its linkage on each supported target | Required by owner, v0.5 | Must |
| APP-043 | Place a **vertical primary menu along the left edge** of the desktop web layout | Required by owner, v0.5 | Must |
| APP-044 | Populate fields representing database foreign keys from their referenced tables, displaying human-friendly names/display names/usernames while submitting actual IDs | Required by owner, v0.5 | Must |
| APP-045 | Provide a file-based **Import Wizard** accepting CSV, QIF and OFX/QFX inputs | Required by owner, v0.5 | Must |
| APP-046 | Provide a guided **Export Wizard** to select records, filters and file output, with safe download behavior | Required by owner, v0.5 | Must |
| APP-047 | Provide a **Reports** menu with pie charts for suitable categorical financial breakdowns | Required by owner, v0.5 | Must |
| APP-048 | Provide balance-versus-time charts based on stored current/savings history snapshots | Required by owner, v0.5 | Must |
| APP-049 | Import preview, account/column mapping, validation, duplicate review and error reporting occur before committing records | Proposed safeguards to satisfy import safely | Must |
| APP-050 | Exports and reports are role- and account-scoped, currency-aware and do not fabricate missing accounting data | Proposed safeguards to satisfy export/report safely | Must |
| APP-051 | Offer AGPL-3.0-only or a separately agreed commercial license and include the notice and full AGPL text in the root `LICENSE` file and packaged installations | Required by owner, v0.6 | Must |
| APP-052 | Display the copyright, linked contact email, linked source repository, and linked license name on the About page | Required by owner, v0.6 | Must |
| APP-053 | Use calendar pickers for all browser date fields and convert dates to UTC Unix seconds in the application | Required by owner, v0.7 | Must |
| APP-054 | Initialize currency selectors from `pvl_settings.default_currency` when creating records, mapping imports or opening currency filters except the all-currency estimates report. Preserve stored currency when editing records | Required by owner, v0.7 | Must |
| APP-055 | Supply a selectable dark theme alongside the light theme | Required by owner, v0.7 | Must |
| APP-056 | Add QIF, OFX and QFX transaction downloads to the Export Wizard alongside CSV | Required by owner, v0.7 | Must |
| APP-057 | Display “Manage your finances privately” during setup and on the About page. Show the application release version on About, in the CLI and in the version API | Required by owner, v0.8 | Must |
| APP-058 | Show system information on About and open its contact, project website, source and license links in a new tab or window | Required by owner, v0.8 and v0.15 | Must |
| APP-059 | Add Spending over time under Reports, with UTC daily totals of actual expenses by currency, a chart and a matching table | Required by owner, v0.8 | Must |
| APP-060 | Report daily actual and estimated cash flow and the total change for the selected period per currency across all authorized current accounts or one selected account | Required by owner, v0.10 and v0.16 | Must |
| APP-061 | Export tabular selections to ODS and XLSX workbooks | Required by owner, v0.10 | Must |
| APP-062 | Download and restore a complete ledger from Administration → Settings and offer restoration during initial setup | Required by owner, v0.10 | Must |
| APP-063 | Supply a SysV init script template for running PVLedger as a service with start, stop, restart and status actions | Required by owner, v0.11 | Must |
| APP-064 | Use nFPM to package the built application as Debian `.deb`, RPM for CentOS/Rocky Linux/Red Hat-compatible systems, and Arch/Artix/Manjaro `.pkg.tar.zst` | Required by owner, v0.11 | Must |
| APP-065 | Install the application and bundled assets under `/opt/pvledger`; preserve operator configuration and financial data across package upgrades and removal | Required location; data-preservation safeguard, v0.11 | Must |
| APP-066 | Maintain English and Russian Sphinx manuals in `docs/doc/` with screenshots, build and deployment instructions, user workflows, references and project progress. Generate standalone static HTML for future publication. | Required by owner, v0.12 | Must |
| APP-067 | Start the Windows helper in the notification area. Provide Open PVLedger, dynamic Start/Stop, Configuration, About and Exit. | Required by owner, v0.13 | Must |
| APP-068 | Edit `config.yaml` from the helper with OK, Cancel and Apply. Validate changes before saving. | Required by owner, v0.13 | Must |
| APP-069 | Build Windows x64 with Visual Studio or Linux-hosted MinGW-w64 and package both executables and required resources using NSIS. | Required by owner, v0.13 | Must |
| APP-070 | Install by default to `C:\pvledger`, create Start menu entries and support uninstall. Standard users can run the installed application. | Required by owner, v0.13 | Must |
| APP-071 | Provide an optional loan calculator with loan amount, term, interest, minimum monthly payment, overpayment and a payment schedule. | Required by owner, v0.18 | Must |
| APP-072 | Add cash flow estimates through the end of the week to the dashboard when `weekly_estimates` is enabled. | Required by owner, v0.18 | Must |

### 3.1 Main UI pages and modules

| UI section | Main pages / actions | Existing tables |
|---|---|---|
| Dashboard | Overview, balance totals by currency, outstanding debt, recent expenses | Aggregates from financial tables |
| Accounts | Current, savings, credit; list, create, view, edit, delete if unreferenced; view dated balance history for current and savings | `pvl_accounts_current`, `pvl_accounts_savings`, `pvl_accounts_credit`, `pvl_account_history_current`, `pvl_account_history_savings` |
| Expenses | Actual expenses, categories, planned expenses, recurring entries | `pvl_expenses`, `pvl_expenses_categories`, `pvl_expenses_planned`, `pvl_expenses_recurring` |
| Income | Actual and planned income, income categories, account and date filters, and a status filter for planned income | `pvl_income`, `pvl_income_planned`, `pvl_income_categories` |
| Liabilities | Debts, taxes | `pvl_debts`, `pvl_taxes` |
| Reference data | Banks, currencies, countries | `pvl_banks`, `pvl_currencies`, `pvl_countries` |
| Administration | Users, roles, plugins, instance settings, database backup and restore | `pvl_users`, `pvl_user_roles`, `pvl_plugins`, `pvl_settings` |
| Data import | Import wizard; upload file, select format, map fields/accounts, preview, validate, confirm and review results | File input → explicit mappings to existing tables; no new import table required |
| Data export | Export wizard; choose dataset, format, filters, fields and download | Read-only extraction from authorized existing tables |
| Reports | Category breakdowns, daily spending, planned vs. actual expenses, cash flow estimates, projected balances and balance history with accessible tables and applicable filters | Actual and planned entries, recurring expenses and recorded current/savings balances |
| System | Login, first-run setup, help/about, error pages | Application services |

The About page retains the application name, slogan, and version. It displays `(c) 2026 Vadim Prishlyak`, the email address `pvadimr@pvadimr.com` as a `mailto:` link, the project website `https://pvledger.ru`, the source repository URL `https://forge.pvadimr.com/pvledger/pvledger` as an HTTPS link, and the license name GNU Affero General Public License v3.0 (AGPL-3.0-only) linked to the GNU license text. A separate email link requests commercial licensing terms. Each link requests a new browser tab or window. The browser or operating system handles the email link using the configured mail application. A System information section lists the server OS and Linux kernel release or Windows build number, CPU architecture, running SQLite library version and database schema version from `pvl_settings.db_version`.

**Required navigation placement:** a **vertical sidebar on the left** on desktop/tablet layouts. **Proposed menu order:** Dashboard · Accounts (Current / Savings / Credit; Balance History on Current/Savings account detail) · Income (Actual / Planned) · Expenses (Actual / Planned / Recurring / Categories) · Debts · Taxes · Banks · **Reports** (Expense Breakdown / Spending over time / Cash flow estimates / Balance History / Projected balances / Fund distribution) · **Data** (Import / Export) · Administration (Users / Plugins / Settings) · Reference Data (Countries / Currencies) · About. Child items should expand beneath the parent item. On narrow screens, preserve the menu as a left-origin sliding drawer opened by an accessible menu control; do not change it to a top horizontal desktop menu.

**CRUD behavior:** All forms validate required relationships, show readable errors, and prevent deletion of records that are still referenced by foreign keys. Reference seeds must not be reset on application restarts. A Viewer can see only authorized records; menu hiding is cosmetic, not a security boundary.

### 3.2 Account and financial display rules

The following meanings are **required by the database specification**:

| Database field | Meaning in UI |
|---|---|
| `pvl_accounts_current.amount` | Current available funds in a current/checking account |
| `pvl_accounts_savings.amount` | Current funds in a savings account |
| `pvl_account_history_current.amount` | Historical funds balance at the recorded timestamp for its linked current/checking account |
| `pvl_account_history_savings.amount` | Historical funds balance at the recorded timestamp for its linked savings account |
| `pvl_accounts_credit.amount` | Remaining debt on a credit account |
| `pvl_debts.amount` | Currently outstanding debt |
| `pvl_taxes.amount` | Tax amount for the record |
| `pvl_expenses.amount` | Expense amount |
| `pvl_expenses_planned.amount` | Expected/planned expense amount |
| `pvl_expenses_recurring.amount` | Annual expense amount in the linked current account's currency |
| `pvl_income.amount` | Signed amount credited to the linked current account when the actual income row is inserted |
| `pvl_income_planned.amount` | Planned income amount for a linked current/checking account; not a received payment |

**Posting actual entries.** Inserting a row in `pvl_expenses` subtracts its signed amount from the linked current account. Inserting a row in `pvl_income` adds its signed amount. Income uses the account currency. An expense requires a numeric amount and the same currency as its account. If the starting balance is unknown, the user must set it before posting. Negative amounts apply the arithmetic in the opposite direction. Zero leaves the balance unchanged.

The entry, account update and any resulting history row commit together. Confirmed expense imports apply the rule to each selected row in source order within one transaction. Preview is read-only. Posting occurs on insertion only. Edits and deletions of actual entries have no automatic reversal or reposting effect. Planned and recurring entries have no posting effect.

**Status codes for planned expenses and planned income**

| Value | UI label |
|---:|---|
| `0` | Planned |
| `1` | Processed |
| `2` | Processed with changes |
| `3` | Declined |

Browser editors and filters use named dropdown choices and translate them to integer codes. New or changed non-null statuses must be one of these four codes. Planned expense status stays optional as defined by the schema. Existing unknown integers stay visible as legacy values and are preserved on unrelated edits. Status changes do not create records or post account movements.

Recurring expenses use a calendar date picker for the UTC start day and an interval selector with 1 month, 3 months, 6 months and 1 year. The app stores the start date at UTC midnight. Forecast occurrences use the linked current account's currency and the recorded signed amount.

**Timestamps:** The `date` fields of both account-history tables **and both income tables** are `INTEGER NOT NULL`. Other pre-existing `date` and `billing_date` fields retain their original nullability. Browser forms use native calendar pickers for date fields, billing dates, and date range bounds. The browser converts new or changed dates to midnight UTC in Unix epoch seconds. Range starts use midnight UTC and inclusive range ends use 23:59:59 UTC. Edits preserve the stored timestamp when its calendar day is unchanged. The API and SQLite continue to use integer UTC seconds. A snapshot uses the server clock at the balance update, including when the transaction has a backdated event date.

### 3.3 Historical balance snapshots (database v0.6.1)

The database adds **two** separate tables for account balances at specific points in time. The following schema shape is authoritative; page design and operations are proposed.

| Table | Required account relationship | Required snapshot fields | Meaning |
|---|---|---|---|
| `pvl_account_history_current` | `id_account INTEGER NOT NULL` → `pvl_accounts_current.id` | `date INTEGER NOT NULL`; `amount REAL NOT NULL` | Current/checking account funds held at the recorded time |
| `pvl_account_history_savings` | `id_account INTEGER NOT NULL` → `pvl_accounts_savings.id` | `date INTEGER NOT NULL`; `amount REAL NOT NULL` | Savings account funds held at the recorded time |

Each table also contains `id INTEGER PRIMARY KEY AUTOINCREMENT`. Both foreign keys use `NO ACTION` on update and delete, and every SQLite connection must have foreign-key enforcement enabled. A history record **must belong to an existing account**; the account's own `id_currency` determines the snapshot currency, because neither history table has an `id_currency` field.

**Snapshot capture.** An update that changes `pvl_accounts_current.amount` or `pvl_accounts_savings.amount` appends one row to the corresponding history table. The row contains the account ID, the server's current UTC Unix second and the resulting absolute balance in account currency. This includes setting a previously unknown balance. An existing numeric balance can be changed to another finite number, including zero. Account creation establishes an opening value. Unchanged values and metadata edits produce no snapshot.

The account detail screen provides read-only history with date filters and shows the snapshot time, amount and account currency. Changes in the same second retain distinct IDs. The detail view orders them newest first by timestamp and ID, and the chart uses ascending timestamp and ID.

History retention, retrospective corrections and chart downsampling are open decisions. Credit accounts have no history table.

### 3.4 Actual and planned income (database v0.7.1)

Both income tables require dates. Schema v0.7.3 removes the actual-income status column. The table defines the physical columns. Sections 3.2 and 3.3 define status codes, posting and history capture.

| Table | Field | SQLite type / requirement | Meaning |
|---|---|---|---|
| `pvl_income` | `id` | `INTEGER` primary key, autoincrement | Actual income record ID |
| `pvl_income` | `id_account` | `INTEGER NOT NULL`; FK → `pvl_accounts_current.id` | Existing associated current/checking account |
| `pvl_income` | `amount` | `REAL NOT NULL` | Recorded income amount |
| `pvl_income` | `name` | `TEXT NOT NULL` | Required income label |
| `pvl_income` | `description` | `TEXT NULL` | Optional notes |
| `pvl_income` | `date` | `INTEGER NOT NULL` | Income event Unix timestamp (UTC seconds by application convention) |
| `pvl_income` | `id_category` | Nullable FK → `pvl_income_categories.id` | Income category |
| `pvl_income_planned` | `id` | `INTEGER` primary key, autoincrement | Planned income record ID |
| `pvl_income_planned` | `id_account` | `INTEGER NOT NULL`; FK → `pvl_accounts_current.id` | Existing associated current/checking account |
| `pvl_income_planned` | `name` | `TEXT NOT NULL` | Required planned income label |
| `pvl_income_planned` | `amount` | `REAL NOT NULL` | Planned income amount |
| `pvl_income_planned` | `status` | `INTEGER NOT NULL` | Required application status code (see §3.2) |
| `pvl_income_planned` | `description` | `TEXT NULL` | Optional notes |
| `pvl_income_planned` | `date` | `INTEGER NOT NULL` | Expected/planned event Unix timestamp (UTC seconds by application convention) |
| `pvl_income_planned` | `id_category` | Nullable FK → `pvl_income_categories.id` | Income category |

Both income tables require an account and allow an optional category. All four references use `NO ACTION` on update and delete. Use the linked current account's currency for income amounts.

**Required UI behavior:** Display actual and planned income separately with account, amount, account currency and date. Provide account and calendar date range filters for both and a status filter for planned income. Administrators can maintain all records. Writers can maintain income for current accounts they own. Viewers have read access to their own records. Both add forms allow an optional description. Planned income requires one of the four named statuses.

Actual income follows the insert-time posting rule in §3.2. Planned income can be edited independently of actual income.

**Validation:** `date` must be an integer Unix timestamp, with UTC epoch seconds as the application convention. The database has no default for either `date` and no constraint enforcing timestamp units; missing values must be rejected. Both tables require a numeric `amount`. Planned income also requires an integer `status` validated by the application against §3.2.


### 3.5 Database-backed reference fields in the UI (v0.5)

**Required behavior:** In create/edit/filter forms and applicable tables, any field corresponding to a database foreign key must obtain selectable items from its *actual referenced table*. The submitted/persisted value remains the referenced primary-key ID; the visible UI label must be a human-readable field instead of an unexplained numeric ID. Where the source table has `name`, show it. For users prefer `displayname` when present, otherwise `username`; where display name is not populated and username is null, use a clearly identified safe fallback such as `User #<id>` only as a last resort. Do **not** change the stored schema or imply that labels are unique IDs.

| Relational field(s) / context | Lookup table | Primary visible label |
|---|---|---|
| `id_bank` on current/savings/credit accounts | `pvl_banks` | `name` |
| `pvl_banks.id_countries` | `pvl_countries` | `name` (optionally append `iso` to disambiguate) |
| `id_currency` on accounts/expenses/planned expenses, `pvl_settings.default_currency` | `pvl_currencies` | `name` (optionally append `iso`) |
| `id_user` on account forms | `pvl_users` | `displayname` → `username` |
| `pvl_users.id_role` | `pvl_user_roles` | `name` |
| `id_current_account` on credit account, and current-account `id_account` on expenses, planned/recurring expenses, debts, taxes, actual/planned income | `pvl_accounts_current` | `name` (optionally append user/currency if authorized) |
| `pvl_account_history_current.id_account` | `pvl_accounts_current` | `name` |
| `pvl_account_history_savings.id_account` | `pvl_accounts_savings` | `name` |
| Required `id_category` on actual, planned and recurring expenses | `pvl_expenses_categories` | `name` |
| Optional `id_category` on actual and planned income | `pvl_income_categories` | `name` |

**Proposed implementation:** A reusable lookup/select component queries authorized, filtered lookup endpoints; small lists may preload, while large lists should use paginated search/autocomplete. Populate before the user edits the field, keep the current selection visible, refresh when another selection affects valid choices, and localize validation/empty/loading states. The backend always verifies that the submitted ID exists, matches the required table and is allowed for the current user. Do not rely on the HTML label as the key or assume that all table columns named `id_*` have the same relationship. No new database tables are required.

### 3.6 Import Wizard — CSV, QIF and OFX/QFX (v0.5)

**Required:** Add a step-based Import Wizard reachable from the left navigation. It accepts local files in **CSV**, **QIF**, and **OFX/QFX** formats. OFX/QFX support is file parsing, not a bank connection or online synchronization. This wizard does **not** assume an unmodeled general transaction table exists.

The wizard imports actual expenses into a current account. Select the format, account, currency and parsing options, then review parsed rows, validation errors and potential duplicates before selecting and confirming rows. Show imported, skipped and failed counts and provide downloadable row-level details. CSV mapping supports delimiter, encoding, header, decimal separator and date-format choices. Day/month/year and month/day/year CSV timestamps accept an optional UTC offset and default to UTC. OFX/QFX supports SGML/XML variants and transaction identifiers and accepts a repeated transaction currency when it equals the statement currency and its rate is 1. Show errors for unsupported records or currency adjustments.

**Category assignment:** Each eligible row must have an editable category selector in the review. An optional default category prefills the selectors. Auto-mapping uses a mapped CSV category column, the QIF category field or the OFX/QFX memo when explicitly enabled. Trim source labels and compare existing category names exactly, including case. Offer to create a category for an unmatched label. Each auto-mapped selection can be overridden, and an included row requires a category before confirmation. Resolve source labels again when confirming the included rows so repeated labels share a single category.

**Data integrity and security:** Preview is read-only. Confirmation adds any required categories, debits the account and captures each changed balance under §3.2–3.3. A failed row rolls back the categories and the whole selected batch. Preserve dates and currencies. Validate file size, encoding, malformed OFX/XML, duplicate detection, category references and account/role permissions. Show duplicate candidates with an explicit skip or import choice.

### 3.7 Export Wizard

**Required:** Add an Export Wizard reachable from the left navigation. Users can choose which authorized data to export, such as accounts, history snapshots, expenses, actual/planned income, debts, taxes, and supported reference information. Offer filters (account, dates, status where defined, currency), a preview/count, and download of the resulting file.

**Formats:** CSV, ODS and XLSX support all listed datasets, filters and column selection. A workbook contains one sheet with a header row, literal text cells, numeric cells and blanks for nulls. Integers with more than 15 digits use text cells to preserve precision. Dates are UTC epoch seconds. The download limit is 5,000 rows and 8 MiB, including an 8 MiB limit on the generated worksheet XML. QIF, OFX and QFX support actual expenses and actual income, with a fixed transaction field set and one account and currency per file. All selected transactions must have valid dates and amounts. Exports invert stored expense amounts and retain stored income amounts. QIF uses bank transaction records with month/day/year dates. OFX and QFX use UTC timestamps, currency ISO codes and stable local account and transaction identifiers. Include the recorded account balance when it is available in the selected currency. OFX and QFX constrain name and description lengths to the format limits. The wizard presents one QFX option. QFX is an OFX-based export. Import into Quicken depends on its financial-institution requirements.

**Workflow:** Choose format and dataset, set filters and tabular columns, preview, then download. Exports must respect backend authorization, protect passwords/secrets, escape CSV spreadsheet-formula risks, use predictable filenames and UTF-8 where possible, stream larger files with resource limits, and clearly state which fields/formats cannot be represented. File generation must not change balances or other financial data.

### Expense and income list controls

Place a sort button and a text filter in each column header for actual, planned and recurring expenses and actual and planned income. A second click reverses the sort, and IDs break ties. Sort categories by name, dates by timestamp, and IDs and amounts numerically. Apply all header filters before pagination. Match literal substrings of stored values or reference labels, folding ASCII letter case. Date filters also accept ISO UTC date text. Keep the filters and order in the URL so paging preserves them. The income category catalog supplies optional categories to both income forms.

### 3.8 Reports and charts

**Required:** Include a left-sidebar **Reports** section supporting category **pie charts**, **Spending over time**, **Planned vs. actual expenses**, **balance history**, **projected balances** and **fund distribution**, with filtering and clear labels. Reports are read-only; access is checked server-side for every chart and its data endpoint.

| Report | Suggested visualization | Source/accuracy rule |
|---|---|---|
| Planned vs. actual expenses | Total and category rows for each currency, with planned, actual and actual-minus-planned amounts | Compare authorized dated transactions within the inclusive UTC date range. Start with the current UTC month and allow account and currency filters. Include plans in every status and use zero for a missing side of a category. Sum signed amounts from both ledgers. |
| Cash flow estimates | Daily table per currency showing entry type, income, expenses and net cash flow, with **Total change** above the table | Default to all authorized current accounts and currencies. Allow one account, currency and inclusive date limits. Through today (UTC), use actual income and expenses. From tomorrow, use planned entries with status 0, planned expenses with unset status, and recurring expenses. Group recurring expenses with planned expenses. Use the account currency for income and recurring expenses, and the recorded currency for actual and planned expenses. Sum signed amounts, subtract expenses from income and omit entries missing a date or amount. For each currency, sum the daily net cash flows within the selected period to calculate **Total change**. |
| Projected balances | Step chart, dated balance table, and **Total balance change** for each account and each currency total | Start at the recorded current and savings balances today (UTC). From tomorrow, add status 0 planned income and subtract planned expenses with status 0 or unset status in the account currency, along with recurring expenses. Group dated changes by UTC day. Sum each series' daily changes through the selected date, inclusive. Show zero change for series with no qualifying changes. Allow currency and through-date filters. Include only accounts with a recorded balance. |

| Fund distribution | Signed horizontal bars and exact balances by currency | Compare recorded current and savings balances for visible accounts. Show negative values to the left of zero. Credit account amounts represent debt and are displayed in the credit account section. Allow a currency filter. |
| Expense distribution by category | Pie chart with amounts and percentages, plus accessible table | `pvl_expenses` grouped by `pvl_expenses_categories`, respecting account/currency/date filtering |
| Spending over time | Daily line chart with points and a Day (UTC) / Amount table per currency | Sum recorded amounts from actual `pvl_expenses` by UTC calendar day and expense currency. Apply account access and inclusive date filters to individual expenses before grouping. Preserve signed amounts and omit rows without a usable date or amount. Show only days with qualifying records, in chronological order. |
| Expense distribution by account | Pie chart with legend and table | Actual `pvl_expenses` grouped by linked current account; one currency at a time |
| Income versus expenses over a period | Time series or grouped bars (proposed) | Actual `pvl_income` and `pvl_expenses` only |
| Current account balance history | Balance vs. time **line chart** with points | Actual snapshots from `pvl_account_history_current.date/amount` |
| Savings account balance history | Balance vs. time **line chart** with points | Actual snapshots from `pvl_account_history_savings.date/amount` |

Recurring expenses start on the recorded UTC calendar date and repeat every 1, 3, 6 or 12 months. Each occurrence uses the original day of the month. For subannual schedules in shorter months, use the last day of that month. Annual February 29 schedules occur in leap years. Both forecasts count occurrences from tomorrow (UTC), or the selected start if it is later, through the selected end inclusive. With no end, the schedule covers 12 months from the window start and extends through the last qualifying dated plan if it falls later. The forecasts include all qualifying dated plans when the end is blank.

**Required interpretation:** Balance histories use recorded Unix-second timestamps, displayed in the chosen UI locale; they do **not** synthesize daily balances between snapshots. Credit accounts have no balance-history table. Histories may contain multiple records at one timestamp; graph behavior for equal timestamps should be documented rather than treated as a database uniqueness guarantee. Do not merge values in different currencies without an approved exchange-rate model, and do not represent planned income as received income or planned expenses as actual spending.

**Proposed UI:** Chart type and filter controls, account/currency selector populated through §3.5, configurable date range, readable legends/units, a no-data state and a synchronized accessible tabular view. Chart calculations should be testable independently of the JavaScript chart renderer. Financial reports may also be downloadable through the Export Wizard; that is a proposed integration, not a new database requirement.

---

## 4. First-run wizard

### 4.1 Startup and detection

On startup, PVLedger loads its selected configuration, validates paths and database settings, and determines whether the database schema exists and whether initialization is complete. An initialized instance has the expected schema, **exactly one** `pvl_settings` row, and at least one usable administrator account. If there is a database version mismatch, the migration procedure runs before normal application routes become available.

**Proposed setup-safety rule:** Before an administrator exists, only setup routes are available and the server binds to loopback. If `config.yaml` has not yet been created, use an explicitly documented bootstrap address/port (proposed `127.0.0.1:8080`) and create the requested `-c` file only after the user saves validated settings. Do not expose an unclaimed administrator-creation route to the public Internet.

### 4.2 Wizard screens

After selecting a language the operator chooses a fresh instance or a database restore. Restore accepts a PVLedger SQLite backup, validates it as described below, persists a missing bootstrap configuration and opens login using the restored accounts and settings. The fresh-instance path follows these steps.

1. **Welcome / Language** — choose an available locale (`en_US`, `ru_RU`, `kk_KZ`, `de_DE`, etc.) and select **Apply language** to display the wizard in that locale.
2. **Database** — SQLite path for v1; future engines display host, port, database, username and password options but are disabled until supported.
3. **Application server** — choose listening port, confirm local/private network exposure and configuration file location.
4. **Instance preferences** — optional instance name (default blank), default currency, and theme. The default currency list stays visible and scrolls, supports selection by mouse and keyboard, and starts with the blank option selected.
5. **Administrator** — create the first user with username, password and optional display/personal names. Assign seeded role ID `1` (Administrator).
6. **Review and initialize** — show a redacted settings summary; validate paths, permissions, database write access and locale files; initialize schema and reference data.
7. **Complete** — confirm setup and direct the administrator to login/dashboard; setup routes become unavailable after successful completion.

### 4.3 Backup and restore

Administration → Settings offers administrators a downloadable SQLite online snapshot and a file upload to replace the ledger. A snapshot includes users and password hashes, preferences, plugin registrations, reference data, accounts, balances, history, and financial entries. Deployment YAML and filesystem assets are managed separately.

Both restore forms accept the same binary SQLite file up to 64 MiB. First-run restore requires the setup token and an unclaimed instance. Settings restore requires administrator authorization, a session CSRF token and confirmation in the form. Validate database integrity, schema, references, and the presence of a usable administrator in staging. Apply supported schema migrations to the staged copy. Replace the application records, including IDs and sequence counters, in one transaction without replaying posting triggers. On failure retain the current ledger and sessions. After success close setup, invalidate all sessions and sign in using restored credentials.

### 4.4 Wizard persistence and error handling

- Write database engine details, endpoint port, directories and database connection data to `config.yaml`.
- Write `db_version`, `lang`, `instance_name`, `default_currency`, `theme` and other relevant persisted preferences to the **single** `pvl_settings` record.
- On a **fresh** database, create all **21 v0.7.4 tables and four posting/history triggers** (including both account-history tables) and apply the **430 authoritative reference rows once**: 249 countries, 178 currencies and 3 roles. Create the first user separately; the SQL does not seed one. `CREATE TABLE IF NOT EXISTS` does **not** make fixed-ID seed `INSERT` statements repeatable: detect previous initialization and skip/reconcile seeds rather than blindly rerunning them.
- Run database changes inside transactions where supported. Never leave a half-initialized database silently marked complete.
- Create a settings record once; subsequent starts reuse it and do not reset user changes.
- Handle invalid locale, duplicate username, unwritable config, failed database connection and incomplete initialization with recoverable error messages.
- Write configuration atomically (temporary file then rename where supported), preserve restrictive permissions, and never log passwords or connection secrets.
- The v0.7.1 schema described by the updated database specification has no `DROP TABLE` statements. Treat fresh initialization and incremental upgrades as separate workflows; never run a full seed script as an upgrade or restart action.

---

## 5. Command-line interface

### 5.1 Required commands

```text
pvledger -c /path_to_config_file
pvledger --help
pvledger --version
```

| Option | Required behavior |
|---|---|
| `-c <path>` | Load the specified YAML configuration file; if not yet created, use this as the target path for first-run setup if its directory is writable. |
| `--help` | Print syntax, options and short descriptions, then exit successfully without starting the web server. |
| `--version` | Print application name and semantic version, and optionally build/commit details; do not require database access. |

**Proposed additions (not yet required):** `--check-config`, `--migrate`, `--backup <path>`, `--verbose` and `--log-level`. Whether plain `pvledger` without `-c` looks for a default config remains an open decision.

### 5.2 Startup state machine

```mermaid
flowchart TD
    A[Parse CLI] --> B{Help or version?}
    B -->|Yes| C[Print and exit]
    B -->|No| D[Load or bootstrap config]
    D --> E{Configuration valid?}
    E -->|No| F[Controlled setup or error]
    E -->|Yes| G[Open selected database]
    G --> H{Schema initialized?}
    H -->|No| I[Start first-run wizard]
    H -->|Yes| J{Migration required?}
    J -->|Yes| K[Backup, migrate and verify]
    J -->|No| L[Start normal application]
    K --> L
    I --> M[Initialize and create admin]
    I --> R[Restore validated backup]
    R --> L
    M --> L
```

---

## 6. Configuration model

Two stores are **required**. Configuration that must be known before database access belongs in `config.yaml`; mutable application/user-facing preferences belong in `pvl_settings`.

### 6.1 `config.yaml` — file-based bootstrap/runtime configuration

**Required categories:** database engine; corresponding database connection parameters; application port; language files path; plugins path; themes path.

**Example v1 configuration (proposed keys):**

```yaml
# PVLedger example config.yaml
app:
  host: "127.0.0.1"       # proposed security-oriented default
  port: 8080               # configurable

database:
  engine: "sqlite"         # sqlite | postgresql | mariadb | mysql (later)
  sqlite:
    path: "./data/pvledger.sqlite"
  # postgresql:             # later
  #   host: "127.0.0.1"
  #   port: 5432
  #   database: "pvledger"
  #   username: "pvledger"
  #   password_env: "PVLEDGER_DB_PASSWORD"
  # mariadb:                # later; MySQL analogous
  #   host: "127.0.0.1"
  #   port: 3306
  #   database: "pvledger"
  #   username: "pvledger"
  #   password_env: "PVLEDGER_DB_PASSWORD"

paths:
  languages: "./lang"
  plugins: "./plugins"
  themes: "./themes"
```

**Proposed security and validation rules:**

- `password_env` is a **proposed application feature**, not native YAML substitution. If implemented, PVLedger explicitly reads the named environment variable; document alternatives and supported precedence. Direct YAML `password` can be supported if truly needed, but must be redacted from logs/UI and protected with filesystem permissions.
- Resolve relative paths relative to the config file's directory, not the process working directory; document this as the chosen rule.
- Reject unknown database engines and invalid ports (`1`–`65535`); check required files/directories.
- Never print secrets with `--help`, `--version` or startup logs.
- Changing database engine in this file does **not** automatically migrate data between engines.

### 6.2 Database-backed preferences (`pvl_settings`)

The attached schema defines these fields:

| Field | Role / behavior |
|---|---|
| `id` | Row identifier; application enforces one-row invariant |
| `db_version` | Current database schema version for migration planning |
| `instance_name` | Customizable name in UI; blank initially |
| `lang` | Current application language, chosen at setup |
| `default_currency` | Optional FK to `pvl_currencies.id` |
| `demo_mode` | Integer flag; behavior/code mapping not yet specified |
| `theme` | Selected theme identifier/name |

**Proposed preference precedence:** `config.yaml` owns connectivity and directory paths; `pvl_settings` owns instance display/preferences. For locale, use a setup/browser fallback only before DB initialization. The single configured locale is instance-wide until a per-user preference model is added.

---

## 7. Localization and internationalization

### 7.1 Required behavior

- Translation files are UTF-8 YAML located in the configured language directory: `en_US.yaml`, `ru_RU.yaml`, `kk_KZ.yaml`, `de_DE.yaml`, etc.
- The application discovers installed languages and exposes them in the wizard and settings UI.
- Text strings in server-rendered templates, JavaScript menus, forms, validation messages, notifications and error pages use translation keys; avoid hardcoded English in business UI.
- `pvl_settings.lang` stores the selected locale identifier (`en_US`, etc.).
- Language changes should affect the next rendered response and dynamically rebuilt menu, without changing financial data.

### 7.2 Proposed YAML format

```yaml
# lang/en_US.yaml
meta:
  locale: en_US
  name: English (United States)
  direction: ltr
app:
  name: PVLedger
  slogan: "Manage your finances privately"
menu:
  dashboard: Dashboard
  accounts: Accounts
  current_accounts: Current accounts
  savings_accounts: Savings accounts
  credit_accounts: Credit accounts
  expenses: Expenses
  income: Income
  planned_income: Planned income
  reports: Reports
  expense_breakdown: Expense breakdown
  spending_timeline: Spending over time
  balance_trends: Balance history
  data: Data
  import: Import
  export: Export
  settings: Settings
wizard:
  title: Initial setup
  create_admin: Create administrator
  import_preview: Review import
  import_confirm: Import selected records
  export_select: Select export data
reports:
  no_data: No data for the selected filters
  balance_over_time: Balance over time
lookups:
  select_value: Select a value
  no_matches: No matching records
buttons:
  save: Save
  cancel: Cancel
errors:
  required: "{field} is required"
```

**Proposed fallback:** Requested locale → `en_US` string → visibly flagged missing-translation key in development (do not expose sensitive internals in production). Validate YAML parse errors at startup. Keep stable keys across languages; document variable interpolation and pluralization behavior before writing complete translation packs.

### 7.3 Dates, currency and number formatting

- Keep underlying amounts and timestamps independent from translations.
- Format dates/numbers consistently for the active locale; support Unicode and non-Latin alphabets.
- Currency labels should use the ISO code supplied in `pvl_currencies.iso` where present; names in the database remain the supplied localized names, not automatically translated versions.
- Cross-currency summation requires an approved exchange-rate model; it is not a localization feature.

---

## 8. Frontend templates, navigation and themes

### 8.1 Rendering model (proposed)

- Oat++ serves complete HTML pages based on templates, while JSON endpoints supply list/form data and selected dynamic content.
- Template placeholders use a documented syntax such as `{{page.title}}`, `{{current_user.display_name}}`, `{{content}}` and `{{asset.theme_css}}` (syntax is illustrative, not a committed template engine).
- **All substitutions are HTML-escaped by default.** Only controlled, explicitly trusted template fragments may contain HTML markup; avoid raw injection from user-provided text.
- **Required desktop layout:** header + persistent **left vertical navigation/sidebar** + main content to its right + footer. The vertical menu remains visible while navigating across ordinary pages; narrow screens use a left-origin accessible drawer. Templates must not store authentication/authorization policy.

**Illustrative base template:**

```html
<!doctype html>
<html lang="{{locale}}">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>{{page.title}} — {{app.name}}</title>
  <link rel="stylesheet" href="{{asset.theme_css}}">
</head>
<body>
  <header>{{app.name}}</header>
  <div class="app-layout">
    <aside id="sidebar" class="sidebar sidebar--left">
      <nav id="pvledger-menu" aria-label="Main navigation"></nav>
    </aside>
    <main id="main-content">{{content}}</main>
  </div>
  <script src="/assets/js/menu.js" defer></script>
</body>
</html>
```

### 8.2 JavaScript-generated menu

- `menu.js` builds a **left-aligned vertical navigation tree** from a stable menu definition (or from a server endpoint such as `GET /api/v1/ui/menu`).
- Use translation keys and current locale when creating visible labels.
- The server filters available menu entries by role and enabled plugin registrations.
- Child sections expand **vertically under their parent**; support active-route highlighting, keyboard focus/ARIA, and a compact left-edge mobile drawer (not a desktop top navigation bar). Reports and Data (Import/Export) are first-class menu groups.
- Client-side menu hiding must **never** substitute for backend route permission checks.
- Plugin menu items are validated and namespaced to avoid collisions.

### 8.3 Theme system

- Theme files live under `paths.themes`. The distribution provides Light (`default`) and Dark (`dark`). The dark stylesheet overrides the shared light stylesheet palette. Light is the fallback.
- `pvl_settings.theme` selects the active theme identifier.
- Themes should supply CSS, colors, static assets and optionally layout overrides if approved.
- Enforce path containment and only serve allowlisted static files; a theme identifier must not become arbitrary filesystem access.
- Administrators can select the instance-wide theme in setup and Settings.

---

## 9. Authentication, users and authorization

### 9.1 Source contract

- On a fresh instance, the first user is created by the setup wizard; no users are present in initial SQL seed data.
- Users live in `pvl_users`; roles in `pvl_user_roles`; every user requires a valid `id_role`.
- Seeded roles and fixed IDs: `1` **Administrator**, `2` **Read/Write**, `3` **Viewer**.
- The current database contract stores `pvl_users.password` as a 64-character hex **SHA-256** digest by application convention. The schema also permits `NULL`; new user creation should require credentials even though SQL does not enforce it.

**Security decision needed before production:** Plain SHA-256 is unsuitable for password storage, as it is fast and provides no built-in per-password salt/work factor. The owner-confirmed database convention is recorded here for fidelity, **not endorsed as a safe production scheme**. Prefer a salted adaptive password KDF such as Argon2id and a controlled migration of the password representation before an Internet-accessible release.

### 9.2 Proposed permissions

| Operation | Administrator | Read/Write | Viewer |
|---|---|---|---|
| View authorized financial/reference records | Yes | Yes | Yes |
| Create/update financial records | Yes | Yes | No |
| Delete eligible unreferenced financial records | Yes | Yes | No |
| Change instance settings | Yes | No | No |
| Manage users/roles/plugins | Yes | No | No |
| Apply DB migrations | Server maintenance process only | No | No |

**Undecided:** Whether financial records are visible to all users or only to their `id_user` owner. Current schema includes `id_user` on account tables but not directly on all child records. No role privileges are defined in SQL; the table above is a proposal. `pvl_users.is_admin` is present alongside `id_role` and needs a single, non-contradictory authorization rule.

### 9.3 Session and application security (proposed)

- Authenticate on server; use an HttpOnly, SameSite session cookie, with `Secure` when served over HTTPS.
- Regenerate session on login; enforce inactivity expiration and logout invalidation.
- Require CSRF defenses for cookie-authenticated state-changing requests.
- Validate DTOs and form inputs server-side; parameterize SQL; escape HTML; sanitize errors.
- Limit login attempts and avoid revealing whether a username exists.
- Protect configuration and DB files with restrictive permissions; never log credentials, cookies or financial record payloads.
- Disable setup and admin-creation endpoints after initialization; do not allow unsafe plugin code to run by default.

---

## 10. Database architecture and schema compatibility

### 10.1 Authoritative database reference

SQLite schema v0.7.4 contains 21 tables, 125 columns, 29 foreign keys, one explicit secondary index, four triggers and 430 seed records (249 countries, 178 currencies and three roles). [Database specification](pvledger_database_spec.md)

**Table inventory:**

| Category | Tables |
|---|---|
| Accounts | `pvl_accounts_current`, `pvl_accounts_savings`, `pvl_accounts_credit` |
| Balance history (new in DB v0.6) | `pvl_account_history_current`, `pvl_account_history_savings` |
| Expenses/planning | `pvl_expenses`, `pvl_expenses_categories`, `pvl_expenses_planned`, `pvl_expenses_recurring` |
| Income | `pvl_income`, `pvl_income_planned`, `pvl_income_categories` |
| Other financial | `pvl_debts`, `pvl_taxes` |
| Reference | `pvl_banks`, `pvl_countries`, `pvl_currencies` |
| Administration | `pvl_users`, `pvl_user_roles`, `pvl_settings`, `pvl_plugins` |

**Existing constraints and gotchas:**

- SQLite connections must enable `PRAGMA foreign_keys=ON`.
- There are 26 required foreign keys and three optional links for the default currency and the two income categories. All foreign keys use `NO ACTION` on deletes and updates. Both history tables require `id_account`, `date` and `amount`. Both income tables require `id_account`, `name`, `amount` and `date`. Planned income additionally requires `status`.
- The unique `ux_pvl_currencies_iso` index allows multiple `NULL` ISO codes; country ISO has no schema-level uniqueness constraint.
- Financial `amount` fields are SQLite `REAL`, not fixed precision. Earlier financial amounts remain nullable as originally defined; both history and both income `amount` fields are **NOT NULL**. Rounding and eventual decimal migration need a policy.
- The current and savings account history triggers store the absolute balance after a change. Multiple history rows may share an account ID and timestamp.
- Both income tables require `date INTEGER NOT NULL`. Planned income requires `status INTEGER NOT NULL` with the application mapping in §3.2. Income tables have no separate currency field or FK to one another.
- The v0.7.1 schema is a **derived** revision: do not run the unchanged `pvledger(7).sql` and claim its two income date columns exist.
- The v0.7.1 schema described by the reference has no `DROP TABLE` statements but uses non-idempotent fixed-ID reference inserts. Treat one-time seeding separately from repeatable schema detection.
- `pvl_settings` must contain exactly one row **by application rule**; SQL itself does not enforce it.
- `db_version` is a database schema version, **not** the document version or app binary version.
- Role permissions, other integer flags, and detailed billing/interest conventions are not specified by the schema.

### 10.2 Repository and adapter design (proposed)

Define interfaces such as `IDatabaseConnection`, `IAccountRepository`, `IAccountHistoryRepository`, `IIncomeRepository`, `IPlannedIncomeRepository`, `IExpenseRepository`, `ISettingsRepository`, `IUserRepository`, and `IMigrationRunner`. Oat++ controllers call services; services call repositories. Central business rules should not depend on SQLite-specific SQL. Use dedicated per-engine SQL when syntax differs.

**Engine policy:**

| Engine | Availability | Notes |
|---|---|---|
| `sqlite` | v1 | Local database file; Oat++ SQLite adapter available |
| `postgresql` | Later | Oat++ PostgreSQL adapter available; distinct SQL and sequence handling |
| `mariadb` | Later | Select and validate compatible data-access implementation |
| `mysql` | Later | Select and validate compatible data-access implementation |

An engine switch is a new connection target, **not an automatic cross-engine migration**. Cross-engine export/import, including primary-key mapping and type conversion, is separate future work.

### 10.3 Initialization and migration policy

1. **Fresh database only:** Create the **21-table, 125-column v0.7.4** schema and its four triggers from `db/pvledger.sql`. Import the 430 explicit-ID reference rows exactly once and create the first administrator separately. The schema uses `CREATE TABLE IF NOT EXISTS`, but the fixed-ID seed `INSERT`s are **not idempotent**; do not rerun the complete initializer on a populated instance.
2. **Existing database:** Read the singleton `pvl_settings.db_version`, compare against supported migration versions, make a backup and run only the missing incremental migrations. Commit/update the tracked schema version only after validation succeeds. Do not reset application settings or duplicate seed data.
3. **Earlier history migrations:** v0.5 → v0.6.1 adds the current/savings balance-history tables; v0.6 → v0.6.1 requires reconciling any `NULL pvl_account_history_current.id_account` links before rebuilding that table with `NOT NULL`. Do not discard orphaned history to force the migration.
4. **v0.6.1 → v0.7:** Add `pvl_income` and `pvl_income_planned` without recreating the previous 18 tables or reseeding data. The database specification references `pvledger_migration_v0.6.1_to_v0.7.sql` for this step (a named external artifact, **not included with this application-spec update**).
5. **v0.7 → v0.7.1:** Add `date INTEGER NOT NULL` to **both** income tables. The referenced `pvledger_migration_v0.7_to_v0.7.1.sql` is safe to execute automatically **only when both tables are empty**. The spec recommends running that SQLite script with `sqlite3 -bail`. Never blindly add a required column without a default to a populated SQLite table.
6. **Populated v0.7 income tables:** **Block automatic migration**; inspect existing rows, gather accurate historic timestamps and use a specifically reviewed, data-preserving backfill/table-rebuild procedure to enforce `date NOT NULL`. Do **not** invent timestamps, silently create defaults, delete records, or claim migration success before verifying row counts and data.
7. **General verification:** Check all 21 tables, both mandatory income dates, 26 required foreign keys (29 total), source seed counts, and stored user/finance data; use `PRAGMA foreign_keys=ON` on every SQLite connection and `PRAGMA foreign_key_check` as part of validation. Refuse unknown newer schema versions and unsupported downgrades. For future PostgreSQL/MySQL/MariaDB backends, use engine-specific migration SQL.
8. **v0.7.1 → v0.7.2.** Install four SQLite triggers. Preserve all existing balances, entries and history. Only subsequent writes invoke the triggers.
9. **v0.7.2 → v0.7.3.** Drop `pvl_income.status` using SQLite 3.35 or newer. Preserve income IDs and sequence counters, planned statuses, balances, history and all four triggers. Perform required stages automatically at startup after a SQLite backup. Validate before committing the schema version.

10. **v0.7.3 → v0.7.4.** Require an expense category on planned expenses and assign existing plans to the Uncategorized category. Add optional income categories and retain annual recurrence for existing entries. Store valid recurring start dates at UTC midnight. Legacy entries without a valid start date need one before they contribute to forecasts. [Migration SQL](../../db/migrations/0.7.3-to-0.7.4.sql)

**Integration note:** Oat++ has a schema migration facility, but its version bookkeeping must be reconciled with the project requirement to keep the current schema version in `pvl_settings.db_version`. Use one authoritative migration flow or an explicitly synchronized design; do not maintain conflicting migration versions.

---

## 11. REST API sketch (proposed)

The browser UI should use a versioned, same-origin API prefix `/api/v1`. This is a *route proposal*; exact payloads, status codes, RBAC filters and business transitions need implementation-level definitions. Controllers use Oat++ DTOs and services. Return JSON for API requests; use HTML views for browser navigation.

| Resource | Example routes | Typical functionality |
|---|---|---|
| Session | `POST /api/v1/auth/login`, `POST /api/v1/auth/logout`, `GET /api/v1/auth/me` | Authentication and current user |
| Dashboard | `GET /api/v1/dashboard` | Aggregated summary grouped by currency |
| Accounts | `/api/v1/accounts/current`, `/api/v1/accounts/savings`, `/api/v1/accounts/credit` | GET collection; POST create; GET/PATCH/DELETE `/{id}` |
| Current account balance history | `GET /api/v1/accounts/current/{id}/history` | Read snapshots captured on balance changes |
| Savings account balance history | `GET /api/v1/accounts/savings/{id}/history` | Read snapshots captured on balance changes |
| Banks | `/api/v1/banks` | CRUD |
| Countries | `/api/v1/countries` | Read/list; admin-managed edits if allowed |
| Currencies | `/api/v1/currencies` | Read/list; admin-managed edits if allowed |
| Expenses | `/api/v1/expenses` | CRUD |
| Expense categories | `/api/v1/expense-categories` | CRUD |
| Planned expenses | `/api/v1/planned-expenses` | CRUD and validated status changes |
| Recurring expenses | `/api/v1/recurring-expenses` | CRUD for calendar schedules with 1-, 3-, 6- or 12-month intervals used in both forecasts |
| Actual income | `/api/v1/income`, `/api/v1/income/{id}` | Account-scoped CRUD for actual income |
| Planned income | `/api/v1/planned-income`, `/api/v1/planned-income/{id}` | Account-scoped CRUD for planned income |
| Debts | `/api/v1/debts` | CRUD |
| Taxes | `/api/v1/taxes` | CRUD |
| Users | `/api/v1/users` | Admin CRUD; avoid exposing password digests |
| Roles | `/api/v1/roles` | Read roles; modification policy TBD |
| Reference lookup values | `GET /api/v1/lookups/{resource}` (or existing authorized list endpoints) | Resolve `{id,label}` options from the correct referenced table, including user displayname/username fallback |
| Import | `POST /api/v1/import/preview`, `POST /api/v1/import/commit` | Preview mapped CSV/QIF/OFX/QFX records, then commit selected rows with existing or source-derived categories |
| Export | `POST /api/v1/export/preview`, `POST /api/v1/export/download` (proposed) | Authorized dataset, filters and file download in CSV, ODS, XLSX, QIF, OFX or QFX |
| Reports | `GET /api/v1/reports/planned-vs-actual`, `GET /api/v1/reports/expense-categories`, `GET /api/v1/reports/spending`, `GET /api/v1/reports/balances`, `GET /api/v1/reports/estimates`, `GET /api/v1/reports/balance-projection`, `GET /api/v1/reports/fund-distribution` | Planned vs. actual expenses, category totals, daily spending, cash flow estimates, balance snapshots, projected balances and fund distribution |
| Settings | `GET/PATCH /api/v1/settings` | Admin preference changes |
| Plugins | `/api/v1/plugins`, `POST /api/v1/plugins/{id}/enable` | Admin management and plugin state |
| UI support | `GET /api/v1/ui/menu`, `GET /api/v1/i18n/{locale}` | Navigation / client translation data |
| System | `GET /api/v1/system/health`, `GET /api/v1/system/version` | Minimal non-sensitive status |
| Settings backup | `GET /api/v1/settings/backup`, `POST /api/v1/settings/restore` | Administrator snapshot download and transactional restore |
| Setup | `/setup`, `POST /api/v1/setup/restore` | Only available during secure first run |

**Proposed API conventions:**

- Validate all IDs and foreign-key references; `404` for not found, `409` for integrity conflicts, `400`/`422` for invalid input, `401`/`403` for auth failures. For history, enforce existing parent account and non-null timestamp/balance, and get snapshot currency from its parent account; never expose history from another account without authorization. For income, require an existing current account and non-NULL `name`, `amount` and integer Unix `date`; derive display currency only from the linked current account. Validate newly submitted planned-income and planned-expense status codes according to §3.2. Status changes do not post transactions.
- List routes support `page`, `page_size`, `sort` and allowlisted filter parameters; income filters accept `id_account`, inclusive `from` and `to` in Unix seconds, with an integer `status` code available for planned income. Existing legacy planned-income codes remain queryable through the API. Reference lookups must filter to authorized rows and return display labels alongside stable IDs; write routes must validate the submitted IDs against actual FKs.
- Import and export use size and row limits, authenticated sessions, CSRF protection for mutations and read-only previews. An import commit requires explicit row selection and a session-bound, ten-minute review token. Report and export requests must recheck access and protect user passwords and configuration secrets.
- Never expose password digest or database credentials in API responses.
- Return consistent error JSON, e.g. `{"error":{"code":"VALIDATION_ERROR","message":"..."}}`, with localized display text as a separate concern.
- The API must apply all authorization and user-data visibility rules independently of UI navigation.
- Provide a developer OpenAPI specification; `oatpp-swagger` is an optional documented integration.

---

## 12. Plugin architecture

### 12.1 Required capabilities

- Read the plugin base path from `config.yaml` (`paths.plugins`).
- Discover installed plugins from their directories or manifest files.
- Register plugin records in existing `pvl_plugins` (`id`, `name`, `enabled`, `path`).
- Allow an administrator to view, enable and disable installed plugins.
- Prevent incompatible or invalid plugins from loading and surface errors without crashing the host where practical.
- Let plugins contribute UI menu items and translations when supported by the extension API.

### 12.2 Manifest contract

```yaml
id: example.sample
name: Sample plugin
api_version: 1
menu_label: Sample plugin
text: This page is provided by a local PVLedger plugin manifest.
```

Each plugin supplies `plugin.yaml` in a directory under `paths.plugins`. The application discovers manifests on startup and registers new plugins with `enabled=0`. Administrators can set `enabled=1` or return it to `0` without restarting. Available, enabled plugins are accessible to all authenticated roles, subject to the usual permissions on any ledger data they use.

Manifest API v1 registers a menu entry and a page at `/plugins/{id}`. The application escapes the label and the supplied text. Manifest API v2 activates a compiled-in contribution selected by its manifest `id`. A v2 manifest supplies `id`, `name`, and `api_version: 2`. The supported IDs are `loan_calculator` and `weekly_estimates`. Plugin manifests must resolve inside the configured directory. The host ignores invalid manifests, duplicate IDs, unsupported versions and manifests with an `entrypoint`.

### 12.3 Bundled plugins

- **Loan calculator** adds a Plugins menu entry and a page with loan amount (0.01–1,000,000,000), term (1–600 whole months), annual interest (0–1,000%, up to four decimal places) and one **Calculate** button. The browser computes a fixed-rate, monthly amortization in the units entered. Each month's interest is the remaining principal times the annual percentage rate divided by 1200, rounded half up to two decimal places. The minimum monthly payment is the smallest amount in whole cents that repays the loan within the term. The final payment is capped at the remaining principal plus interest. Results show that minimum, total interest as overpayment, and the payment, principal, interest and remaining balance for every month through payoff. The calculation uses the three entered terms and keeps the values in the browser.
- **Weekly cash flow estimates** adds a dashboard section from today at 00:00:00 UTC through Sunday at 23:59:59 UTC, inclusive. It uses the Cash flow estimates report across all authorized current accounts and currencies, with today's actuals and tomorrow onward's outstanding plans and recurring expenses. The section shows the date range and daily income, expenses and net cash flow by currency. On Sundays it shows only that day's actuals. Empty results stay visible as an empty section with the date range. The dashboard API includes `weekly_estimates` with `from`, `to`, and `items` only while the plugin is available and enabled.

---

## 13. Proposed code structure and build

### 13.1 Component layering

```mermaid
flowchart TD
    Browser[Browser: HTML / JS / CSS] --> HTTP[Oat++ HTTP server]
    HTTP --> Controllers[Controllers and DTOs]
    Controllers --> Services[Application services / validation / authorization]
    Services --> Repos[Repository interfaces]
    Repos --> SQLite[SQLite adapter — v1]
    Repos -.-> PostgreSQL[PostgreSQL — later]
    Repos -.-> MySQL[MariaDB / MySQL — later]
    HTTP --> Templates[HTML template renderer]
    Services --> Locale[YAML locale service]
    Services --> Plugins[Plugin manager]
    Services --> ImportExport[Import / export mapping services]
    Services --> Reports[Reporting aggregation services]
    Bootstrap[CLI / config.yaml / first-run / migrations] --> HTTP
    Bootstrap --> Repos
```

### 13.2 Project repository structure

The following **top-level paths and their purposes are required** by the project owner. Nested modules and additional support directories shown in the tree are **proposed**, and can be adjusted as the implementation develops. All paths are relative to the repository root. Forward slashes in this document represent directory separators; the requested `src\headers` and `docs\spec` paths are `src/headers/` and `docs/spec/` on Linux.

```text
pvledger/
├── LICENSE                        # GNU Affero General Public License version 3
├── CMakeLists.txt                 # Root CMake build definition (required by build system)
├── README.md                      # Project overview, build and setup instructions
├── Dockerfile                     # Optional Docker image build
├── docker-compose.yaml            # Optional Docker deployment configuration
├── src/                           # C++ application source code
│   ├── main.cpp                   # Application entry point
│   ├── headers/                   # C++ header files (.h/.hpp)
│   │   ├── config/
│   │   ├── controllers/
│   │   ├── services/
│   │   ├── repositories/
│   │   └── plugins/
│   ├── cli/
│   ├── config/
│   ├── bootstrap/
│   ├── controllers/
│   ├── dto/
│   ├── services/                   # History, income, import/export and report services
│   ├── repositories/               # History/income and report query repositories
│   │   ├── interfaces/
│   │   └── sqlite/
│   ├── migrations/
│   ├── auth/
│   ├── i18n/
│   ├── plugins/
│   ├── import_export/             # Proposed CSV, QIF, OFX/QFX parsers/exporters
│   ├── reports/                   # Proposed report aggregation/data shaping
│   └── ui/                        # UI integration / HTML rendering C++ code
├── templates/                     # HTML templates for web pages
│   ├── layout.html
│   ├── login.html
│   ├── setup/
│   ├── pages/                     # Financial pages and reports
│   └── wizards/                   # Proposed import/export wizard templates
├── js/                            # JavaScript files
│   ├── menu.js
│   ├── import-wizard.js            # Proposed wizard interactions
│   ├── export-wizard.js            # Proposed wizard interactions
│   ├── reports.js                 # Proposed chart rendering
│   └── app.js
├── docs/                          # Documentation
│   ├── doc/                       # English and Russian Sphinx manuals
│   │   ├── en/                    # English pages and screenshots
│   │   └── ru/                    # Russian pages and screenshots
│   ├── spec/                      # Application, database and related specifications
│   │   ├── application_spec.md
│   │   └── database_spec.md
│   └── api/                       # Proposed API documentation
├── config/                        # Proposed example/runtime config location
│   └── config.example.yaml
├── lang/                          # Proposed default location for YAML language packs
│   ├── en_US.yaml
│   ├── ru_RU.yaml
│   ├── kk_KZ.yaml
│   └── de_DE.yaml
├── themes/                        # Bundled themes
│   ├── default/style.css          # Shared layout and light palette
│   └── dark/style.css             # Dark palette
├── plugins/                       # Proposed default plugin directory
│   └── README.md
├── sql/                           # Proposed database SQL scripts / migrations
│   ├── sqlite/
│   │   ├── schema_init.sql
│   │   ├── seed_reference.sql
│   │   └── migrations/             # Additive history/income and date-column upgrades
│   ├── postgresql/                # Later
│   └── mariadb/                   # Later
├── tests/                         # Proposed test suites
│   ├── unit/
│   ├── integration/
│   ├── fixtures/                  # Add safe CSV/QIF/OFX/QFX samples
│   └── reports/
└── cmake/                         # Proposed CMake helper modules
```

The root `Dockerfile` and `docker-compose.yaml` are **part of the project structure**; using Docker is **not mandatory**. `config/`, `lang/`, `themes/`, `plugins/`, `sql/`, `tests/` and `cmake/` are suggested support locations, not additional paths specified by the owner. The runtime paths for language packs, plugins and themes remain configurable through `config.yaml`.

### 13.3 Required directory and file responsibilities

| Path | Purpose / implementation rule |
|---|---|
| `src/` | C++ implementation and Oat++ application logic (`.cpp` and related source files). |
| `src/headers/` | Project-owned C++ declarations (`.h` / `.hpp`), optionally organized into module subdirectories. Do not introduce a separate top-level `include/` as the canonical header location. |
| `templates/` | Server-rendered HTML templates and reusable page/layout fragments. C++ rendering code belongs in `src/`, not here. |
| `js/` | Client-side JavaScript, including the required menu generator (`js/menu.js`). Do not put the canonical JavaScript source under `web/static/js/`. |
| `docs/` | Documentation root (guides, API material, developer notes). |
| `docs/doc/` | Sphinx sources, screenshots, shared configuration and build files for the English and Russian manuals. |
| `docs/spec/` | Application specification, database specification and future architecture/interface specifications. The filenames shown above are proposed. |
| `LICENSE` | Complete GNU Affero General Public License version 3 text. |
| `README.md` | Root-level overview, prerequisites, CMake build, configuration, startup, optional Docker instructions, and links to the manuals and specifications. |
| `Dockerfile` | Reproducible, optional Docker image build for PVLedger and its required runtime assets. |
| `docker-compose.yaml` | Optional container deployment definition with config/database persistence and a configurable web port. |
| `packaging/` | nFPM YAML template, SysV init template, companion systemd unit and package lifecycle hooks. |
| `cmake/Packaging.cmake`, `cmake/Package.cmake.in` | Configure service/package files, stage the PVLedger install component and invoke nFPM. |

### 13.4 CMake expectations

- Define an executable target **`pvledger`** (`add_executable(pvledger ...)`), C++ standard, warnings, and install rules; the final output filename and installed command must be `pvledger`.
- Treat `src/` as the C++ source root and `src/headers/` as the canonical project-header location (for example with `target_include_directories(pvledger PRIVATE src/headers)`).
- **Required static core release build:** link compatible, pinned **static** builds of Oat++, SQLite integration, YAML parsing, template rendering and other core dependencies. Use an explicit release static-link option/toolchain configuration and fail CI when required static libraries are unavailable; merely setting `BUILD_SHARED_LIBS=OFF` is insufficient to guarantee a static final binary.
- Use build options to turn optional database backends, plugin support and API documentation on/off without changing core application logic.
- Copy/install `templates/`, `js/`, `lang/`, `themes/` and example config into documented runtime locations; preserve the ability to override applicable paths through `config.yaml`.
- Configure CTest (or equivalent) with unit/integration test targets.
- Keep third-party dependency retrieval reproducible; avoid unpinned downloads in production build scripts.
- Generate `pvledger.cdx.json` in the CMake build directory as a CycloneDX 1.6 software bill of materials (SBOM). The `pvledger-sbom` target can generate the file on its own. Record the application version, target operating system, and the direct Oat++, yaml-cpp, SQLite, OpenSSL, JsonCpp and miniz dependencies, with resolved versions where available. Mark the inventory incomplete because it covers direct libraries only.
- **Native build is the primary supported workflow; Docker must remain optional.**
- Default native installation prefix is `/opt/pvledger`. The `PVLedger` install component includes only the app, runtime assets, examples, service templates and licenses, excluding dependency headers/static archives.
- Provide optional `packages`, `package-deb`, `package-rpm` and `package-archlinux` targets. Resolve nFPM only when packaging is requested; regular builds must not require it.

**Proposed native build commands:**

```bash
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DPVLEDGER_STATIC=ON
cmake --build build --parallel
ctest --test-dir build --output-on-failure
./build/pvledger --version
./build/pvledger -c ./src/config/config.yaml
```

These commands are implemented by the repository's `CMakeLists.txt`.

### 13.5 Static linking and plugin compatibility

**Required release artifact:** `pvledger` is a statically linked core C++ executable on each declared supported platform. Statically link Oat++/HTTP, SQLite, YAML and the other application libraries into the executable. Windows binaries may import DLLs supplied by the supported Windows versions. In a Linux release build, the selected toolchain should make the core binary self-contained; a musl-based toolchain is a **proposed** strategy if full static linking is required. Do not assume fully static glibc networking/name-service features are automatically portable or safe in every environment.

**Release verification (required):** CI must inspect the built binary with platform-appropriate tools (for example `file`, `readelf -d` and/or `ldd` on Linux) and run it in a minimal clean environment with `--help`, `--version`, SQLite initialization and a basic HTTP smoke test. Package templates, translations, themes and any plugins as **separate data/extension assets**; static linking does not embed those assets automatically.

**Plugin trade-off requiring a design decision:** Existing plugin requirements include optional loadable extensions. A fully static core does not mean that loadable native plugins are also statically embedded. If in-process `.so` plugins are retained, loading them dynamically is an explicit extension-time exception to a no-dynamic-code deployment policy and may have C runtime/ABI compatibility constraints; plugin failures must not prevent the core from starting. If **no dynamic loading at all** is required, choose an alternative (built-in plugins, out-of-process plugin executables with an IPC interface, or another approved sandboxed interface). Do not promise a pure-static executable and unrestricted in-process dynamic C++ plugins as an automatically compatible combination. This decision does **not** authorize changes to `pvl_plugins` in the database.

### 13.6 Optional Docker build and deployment

- **`Dockerfile`** must define how to build and package the **statically linked** `pvledger` core executable and its required runtime assets. A multi-stage CMake build is recommended to keep the runtime image smaller.
- Include `pvledger.cdx.json` alongside the runtime assets under `/usr/local/share/pvledger`.
- **`docker-compose.yaml`** must define a PVLedger service that can build from the root `Dockerfile` and optionally mount a `config.yaml`, the SQLite database location and other configurable asset directories as needed.
- Persistent SQLite data and local configuration must survive container replacement. Avoid baking real user data or secrets into images.
- The application still uses `pvledger -c <path>` inside the container; port mappings must be consistent with the configured application port and chosen bind address.
- Document volume ownership/permissions, backup behavior, network exposure, and where to supply local configuration. The deployment should default to private/local access rather than automatically publishing financial data to the public Internet.
- Docker Compose is an optional operational convenience, not a replacement for CMake or a dependency of normal application execution.

To use the published image from Docker Hub, run `docker compose up --no-build -d`. To build and run the checkout locally, set a local image tag.

```bash
PVLEDGER_IMAGE=pvledger:local docker compose up --build -d
docker compose down
```

The exact service configuration, image base, volume mappings, listening address, and exposed ports remain implementation decisions.

### 13.7 Native packages and service lifecycle

- **Required formats/tool:** nFPM produces `.deb`, `.rpm` and Zstandard-compressed Arch `.pkg.tar.zst` packages from the built app. The initial target is static Linux x86-64, mapped to Debian `amd64` and RPM/Arch `x86_64`. Package version follows `PROJECT_VERSION`; `PVLEDGER_PACKAGE_RELEASE` controls the package revision.
- **Build contract:** configure with `-DCMAKE_INSTALL_PREFIX=/opt/pvledger -DPVLEDGER_STATIC=ON`, then run `cmake --build build --target packages`. Individual format targets are also available. Staging/output stay under the build directory, require no root, and exclude source fixtures, runtime databases and development dependencies. Reject incompatible prefixes, layouts, platforms and non-static executables before packaging.
- **Layout:** executable `/opt/pvledger/bin/pvledger`; templates, JS, locales, themes, plugins, initial SQL, licenses and `pvledger.cdx.json` under `/opt/pvledger/share/pvledger`; generated examples and service templates under `/opt/pvledger/share/doc/PVLedger`. Only service-manager integration files reside outside `/opt/pvledger`: `/etc/init.d/pvledger` and `/usr/lib/systemd/system/pvledger.service`.
- **Account/state:** package hooks create the system account/group `pvledger` and mode-0700 `/opt/pvledger/var`. Both services run as that account with configuration `/opt/pvledger/var/config.yaml`; a fresh instance stores SQLite at `/opt/pvledger/var/data/pvledger.sqlite`. The application creates the configuration during setup. Immutable packaged files remain root-owned. Package contents never include the mutable configuration or database.
- **SysV template:** include LSB and chkconfig metadata and start/stop/restart/force-reload/status commands. Use util-linux `setpriv` for privilege dropping and `flock` to serialize lifecycle actions. Keep PID/lock files in root-owned `/run/pvledger`, validate process executable and start time before signaling, handle repeated start/stop and stale PIDs, and use a bounded graceful SIGTERM shutdown. Log to `/opt/pvledger/var/pvledger.log`; operators configure rotation. Root-owned `/etc/default/pvledger` may override template settings.
- **Current distributions:** supply a companion systemd unit so systemd hosts do not depend on SysV compatibility generators. Operators select one service manager. Artix OpenRC/runit/s6/dinit definitions are outside this revision; document manual SysV invocation and manager-specific integration needs.
- **Install/upgrade/remove:** do not automatically start, enable or restart the service. Document explicit activation and post-upgrade restart. Removal stops/disables the service and removes SysV boot registration where supported. Preserve the service account and runtime directory, including on Debian purge. Upgrades must not overwrite configuration/data or stop the running instance in the old package's removal hooks. Preserve local edits to the installed SysV script using package-manager configuration-file semantics.
- **Validation:** inspect all three generated artifacts for metadata, payload, permissions, licenses and static linkage; run CLI checks after extraction. Exercise real SysV start/status/restart/stop, privilege dropping, repeated actions, unrelated stale PID safety and failed startup in a temporary directory. Run the existing integration and minimal-runtime checks. CI publishes the validated artifacts. Native installation on every target distribution remains a release-platform check separate from archive validation.

---

### 13.8 Documentation and publishing

The [English manual](../doc/en/index.rst) and [Russian manual](../doc/ru/index.rst) cover source builds, Linux packages, Windows installation, Docker, first-run setup, daily ledger workflows, backups and release progress. Screenshots use demonstration data. The manuals link to the API contract, OpenAPI definition, specifications, changelog and license.

Sphinx generates both editions under `docs/doc/_build/html/` with a language chooser, links between corresponding pages and search in each language. The complete HTML directory can be deployed to a standalone static host. The [English publishing guide](../doc/en/publishing.rst) and [Russian publishing guide](../doc/ru/publishing.rst) document the build, local preview and optional canonical URL for deployment.

### 13.9 Windows tray and NSIS deployment

- **Build:** CMake builds `pvledger.exe` and the Win32 notification-area application `pvledger-win-helper.exe` for Windows 10 or 11 x64. Support Visual Studio 2022 natively and MinGW-w64 with POSIX threads on Linux. The `package-windows` target stages both executables and puts SQL, templates, scripts, translations, themes, plugins, licenses and the SBOM in `share/pvledger` before generating an NSIS installer.
- **Launch:** The helper starts with a notification-area icon and the server stopped. **Open PVLedger** starts the server if needed and opens the actual HTTP listening address in the default browser when it is ready. The Start/Stop item follows the server's state. **About** shows the helper's release version. **Exit** closes the helper and stops its managed server. The helper requests graceful shutdown and bounds the wait for it.
- **Configuration:** **Configuration** displays the YAML file in an editor. **Apply** validates and saves the edited YAML and keeps the window open. **OK** saves and closes it. **Cancel** discards changes since the last save. Configuration changes take effect on the next server start.
- **Installation:** The elevated installer defaults to `C:\pvledger`. It grants the built-in Users group read and execute access to the installation, creates the **PVLedger** and **Uninstall PVLedger** Start menu entries, and registers uninstall with Windows. The helper and managed server run with the user's existing privileges.
- **State:** The helper uses `%LOCALAPPDATA%\PVLedger\config.yaml` and defaults to `%LOCALAPPDATA%\PVLedger\data\pvledger.sqlite`. The Windows user profile provides write access. Upgrades and uninstallation retain this state. Exit the helper before upgrading or removing it.
- **Validation:** Inspect both MinGW executable architectures and DLL imports. On native Windows, run CLI and HTTP integration tests and verify installer and uninstaller exit status, the installed layout, Start menu entries, Users access rights and preserved state. In a desktop session exercise tray-only launch, browser opening, configuration buttons and validation, dynamic Start/Stop, About and Exit.

## 14. Non-functional requirements

| Topic | Requirement |
|---|---|
| Privacy | Self-hosted operation; no required cloud connection or telemetry; user controls database and configuration files |
| Security | Authentication, role checks, SQL parameterization, CSRF protection, HTML escaping, protected setup and plugin loading |
| Data integrity | Enforce all 26 foreign keys (25 required); require non-null history account/date/amount and non-null income account/name/amount/date and planned-income status; preserve historical records, income records and users on upgrade; use transactions for multi-record operations |
| Backup/restore | Test snapshot download, administrator and first-run recovery, rollback on invalid files and backup before migration |
| Internationalization | UTF-8 for database/UI/YAML; locale fallback; translation-key validation |
| Portability | Separate OS/platform paths and database integrations from business services; validate statically linked release output on each supported OS/toolchain |
| Reliability | Structured startup errors; reject bad configs/migrations; graceful shutdown and database close |
| Observability | Redacted structured logs, bounded log size and basic health checks |
| Accessibility | Semantic HTML; keyboard-accessible left vertical menu and drawers; correctly labeled lookup fields, charts with table alternatives, error messages and sufficient contrast |
| Performance | Pagination for large lists and lookup selectors; bounded import/export streaming; report query limits; indexed/parameterized queries; agree measurable targets during implementation |
| Compatibility | Versioned API, plugin ABI and migration compatibility checks |
| Testing | Unit, integration, end-to-end first-run, locale, plugin and authorization tests |

**v0.5 operational requirements:** The core executable must pass static-link verification; import processing must be reviewable and resilient to malformed or malicious source files; exports must be limited to an authenticated user's authorized data; reports must use only real persisted values and must not aggregate unrelated currencies.

### 14.1 Minimum test cases

- CMake target and installed filename are exactly `pvledger`; release builds pass platform static-link inspection and a minimal-runtime smoke test.
- nFPM produces all three native package formats under the supported `/opt/pvledger` layout, with complete resources/licenses and no database fixtures or dependency development files. SysV service actions run the server unprivileged and handle stale PIDs/startup failures; package upgrades/removal preserve configuration and financial data.
- Desktop menu is vertical at the left, includes Reports and Data (Import/Export), keeps submenu groups beneath their parents and is accessible on keyboard/mobile devices.
- Every FK form field uses its actual referenced table for selectable options and shows a readable label; user selectors prefer `displayname`, then `username`; IDs, never display labels, are submitted and validated server-side.
- CSV, QIF and OFX/QFX test fixtures (including encodings, malformed input, duplicated transactions, sign conventions and unusual dates) preview correctly; unrecognized records/errors cannot be silently committed.
- Import preview and duplicate review preserve the ledger. Confirming the selected rows creates only the missing categories those rows use and posts each selected expense once. Verify that an error writing any snapshot also rolls back category creation.
- Export Wizard returns authorized data in correctly escaped CSV, typed ODS/XLSX workbooks or fixed-field QIF/OFX/QFX transactions. Verify preview counts, signed amounts, dates, attachment types and filenames, text escaping, and errors for incompatible datasets or mixed account/currency selections.
- Reports render category breakdowns, daily spending totals and current/savings balance histories from recorded values; empty/duplicate-timestamp datasets have defined display behavior, mixed currencies are separated, and chart data equals its accessible table values.
- CLI help/version exit without loading the DB; invalid `-c` path shows actionable error.
- SQLite first-run wizard creates schema, exactly one settings row, correct reference counts and first administrator.
- Restart preserves data, selected language, theme, currency and instance name without rerunning seeds.
- Unauthenticated requests cannot access financial pages/API; Viewer cannot modify; Read/Write cannot change admin settings.
- Invalid FK, deletion with references and invalid planned-expense status yield controlled errors.
- Both income tables require `id_account`, `name`, `amount`, and valid integer `date` values. Planned income also requires `status`. Both accept optional `description`.
- Browser date pickers submit UTC epoch seconds and preserve existing times on unrelated edits. Income and planned expense status selectors display the four named choices and preserve legacy codes on unrelated edits.
- Creating actual income credits its authorized current account once. Viewing, editing, deleting and working with planned income have no posting effect.
- Creating history rows without `id_account`, `date` or `amount` fails; an account history entry cannot refer to a nonexistent current/savings account or the wrong account type.
- Each changed current or savings balance has a history row with the new amount and the update time. Verify negative balances, same-second changes and same-value updates.
- The schema itself permits more than one history record with an identical account/timestamp pair; tests do not assume a uniqueness constraint or `(id_account, date)` index exists.
- Fresh v0.7.4 initialization creates four posting/history triggers, 21 tables, 125 columns, 29 foreign keys (26 required), required income dates and 430 reference rows exactly once; subsequent starts do not rerun fixed-ID seed inserts.
- v0.5→v0.6.1 upgrade adds both history tables without destroying data; v0.6→v0.6.1 upgrade detects NULL current-history account links, blocks unsafe conversion and preserves the affected rows.
- v0.6.1→v0.7 adds only the two income tables, preserving prior records and seed data. v0.7→v0.7.1 succeeds for empty income tables and blocks safely for populated ones until exact timestamps can be backfilled and NOT NULL constraints enforced by a reviewed rebuild.
- Verify that raw `pvledger(7).sql` alone is *not* accepted as the v0.7.1 schema because it lacks both mandatory income `date` columns.
- All available locale packs parse, required translation keys exist or fall back, Cyrillic/Kazakh/German Unicode renders correctly.
- Malformed or incompatible plugin does not compromise startup; disabled plugin routes/menu are unavailable.
- Migration runs once, preserves user entries and refuses downgrade/unsupported schema.
- Forms and APIs handle missing values, SQL injection attempts, template escaping and CSRF checks.
- Multiple currencies display separately without fictitious conversion.

---

## 15. Implementation milestones (suggested)

| Phase | Deliverables | Completion check |
|---|---|---|
| **M0 — Skeleton** | CMake project following `src/`, `src/headers/`, `templates/`, `js/` and `docs/spec/`; root `README.md`, optional-deployment `Dockerfile` and `docker-compose.yaml`; `pvledger` statically linked release executable, CLI, Oat++ server and tests | Native binary passes static-link check and clean-environment smoke test; Docker packaging can be validated separately |
| **M1 — Storage & bootstrap** | YAML config, SQLite repo, 21-table v0.7.4 schema with posting/history triggers and one-time seed initialization, staged upgrades from v0.5 through v0.7.4 and singleton settings | Fresh setup and restart pass schema/integrity tests; no repeated fixed-ID seeds |
| **M2 — Localization & wizard** | YAML locale loader, setup UI, first admin, persisted locale/instance/theme/currency | End-to-end first-run works in at least one completed locale |
| **M3 — Security & base UI** | Login/logout, sessions, roles, templating, **left vertical JS menu**, themes, shared database reference selectors | Role enforcement and lookup label/ID behavior validated on pages and API |
| **M4 — Financial modules** | CRUD/forms for banks, accounts, expenses, categories, planned/recurring, debts and taxes; actual/planned income CRUD and status-aware forms; automatic capture and display of current and savings balance changes | Data validation, income required fields and dates, historical balance semantics and FK behaviors tested |
| **M5 — Import/export and reports** | CSV/QIF/OFX/QFX import preview/commit, CSV/ODS/XLSX/QIF/OFX/QFX export wizard, Reports menu with category pie charts, daily spending, account balance timelines, projected balances and fund distribution | Format fixtures, permissions, time-series accuracy and safe export tests pass |
| **M6 — Plugins & stabilization** | Plugin registry/loader compatible with static core strategy, safe defaults, documentation, backup/restore guidance, regression tests | Plugin enable/disable, static binary and upgrade tests pass |
| **M7 — Future databases** | PostgreSQL support, then MariaDB/MySQL adapters and migrations | Each backend passes common integration suite |

Each milestone may be split into issues. No schedule, team size, or release date is assumed.

---

## 16. Open decisions and risks

These are **not** settled by the attached database contract or the original application brief.

1. **Expense corrections.** Define a future workflow for reversing or adjusting an already posted expense.
2. **Password storage:** Keep the requested SHA-256 representation only for prototype compatibility, or approve migration to Argon2id before real deployment?
3. **User isolation:** May users view one another's finances? How do `id_user`, roles and child records establish ownership?
4. **`is_admin` vs. `id_role`:** Which field determines administrator privileges and how is conflicting data handled?
6. **Planned-expense processing:** How does “Processed with changes” create/link a real expense, and what happens to account balances?
7. **`REAL` money representation:** Preserve as-is in v1 or migrate to fixed precision; define rounding and currency minor units.
8. **Interest/billing fields:** What unit (percentage vs fraction), accrual rule and exact meaning does `billing_date` have?
9. **`demo_mode`, `enabled`, and flags:** Define `0`/`1`/`NULL` semantics and demo-data behavior.
10. **Currency conversion:** Whether to support exchange rates and consolidated multi-currency net worth (requires additional model).
11. **Instance language:** One global language only (current schema) or per-user locale preference (requires new storage)?
12. **Missing config and deployment:** HTTPS deployment strategy and future macOS support.
13. **MariaDB/MySQL integration:** Choose adapter/library, SQL dialect conventions, testing strategy and deployment support.
14. **Plugin compatibility:** Stable API/ABI, signing/distribution policy, plugin permission model and restart requirements.
15. **Settings details:** Should blank `instance_name` be `NULL` or `''`? Define valid `db_version` format.
16. **Future reports:** Choose a chart library and any additional metrics. Define timestamp and duplicate plotting policies for future charts for future balance charts.
17. **Data portability details:** Import/export wizards are now required. Define exact mapping templates, supported QIF/OFX variants, initial importable datasets, fidelity expectations, and whether cross-engine migration is needed.
18. **Scope of “assets”:** Whether to add non-bank assets (property, investments, vehicles, cash) after v1; not modeled today.
19. **Additional snapshots.** Are periodic balance observations also needed?
20. **Snapshot corrections.** Define how operators should annotate or correct an erroneous snapshot.
21. **History retention and account deletion:** Define what happens to a current/savings account with dependent snapshots, given `NO ACTION` foreign keys. Specify any archived-account approach separately.
22. **History performance:** Whether to add a composite index on `(id_account, date)` after measuring query needs; this index remains absent from DB v0.7.1.
23. **Migration recovery:** How to resolve legacy v0.6 current-history rows with `NULL id_account` before enforcing v0.6.1's NOT NULL constraint, without losing balances.
24. **Income status transitions:** Define any future workflow restrictions or automated actions associated with changes to the four status values.
25. **Income event timestamps:** Confirm when `pvl_income.date` is recorded (receipt versus booking), and the meaning of `pvl_income_planned.date`; confirm business rules for timestamp corrections.
26. **Income corrections.** Define a future workflow for reversing or adjusting an already posted income entry.
27. **Planned income lifecycle:** Whether planned income may be converted/reconciled to actual income, whether duplicates are allowed, and how a link would be represented (the schema has no planned→actual FK).
28. **Income currency and ownership:** Confirm using the linked current account's currency, and how record access is constrained through `id_account` and account `id_user`.
29. **Populated v0.7 upgrade:** Determine how historical dates will be recovered and how the two income tables can be safely rebuilt while preserving all records. Auto-migration must block until resolved.
30. **Static build targets:** Confirm any future OS or architecture targets and their runtime and toolchain requirements.
31. **Plugin loading versus static core:** Choose dynamic extension exception, built-in modules, or out-of-process plugin contract; define ABI/runtime compatibility and isolation.
32. **Import semantics:** Decide which existing table(s) each supported source format may populate and how to handle OFX/QFX variants, duplicate identifiers, signed amounts, and multi-currency data.
33. **Export compatibility:** Identify target financial applications for compatibility testing beyond the supported transaction export fields.

---

## 17. Acceptance criteria for a first usable release

A first usable release is ready for review when all of the following are demonstrated:

- [ ] The root and packaged installations include the AGPL v3 license text. The About page displays the slogan, application version, copyright and server system information. Its contact email, project website, source repository and license links open in a new tab or window according to browser and mail-handler preferences.
- [ ] The CMake output/installed executable is named **`pvledger`** (no remaining `vpledger` command) and `pvledger --help` / `pvledger --version` work without an initialized DB.
- [ ] `pvledger -c <config-path>` starts a local Oat++ web server or launches secure first-run setup.
- [ ] Valid YAML config controls SQLite path, port, language path, plugins path and themes path.
- [ ] The wizard can restore an initialized ledger with its users and settings. The fresh setup path selects a locale, configures settings, creates the first admin and finishes without exposing setup routes afterward.
- [ ] **Apply language** updates the setup wizard to the chosen locale. The default currency can be selected with a mouse or keyboard and is saved at initialization.
- [ ] Database matches the v0.7.4 contract with four posting/history triggers and **21 tables, 125 columns, 29 foreign keys (26 required, 3 optional), one explicit secondary index** and **430 reference rows imported once**.
- [ ] Exactly one `pvl_settings` record exists after setup; `db_version` is used for migrations.
- [ ] Users can log in/out and role checks are enforced on both UI and API routes.
- [ ] Browser pages and JavaScript-generated **vertical left-hand menu** display from YAML translations and HTML templates, with accessible nested groups and responsive left drawer.
- [ ] Forms with database relationships automatically list valid referenced records, displaying name/displayname/username as appropriate; values submitted/stored are FK IDs and the server independently enforces permissions.
- [ ] Import Wizard accepts CSV, QIF and OFX/QFX, performs mapping/preview/duplicate review/validation before explicit commit and reports row-level outcomes without unapproved balance changes.
- [ ] Export Wizard downloads authorized records in CSV, ODS and XLSX or actual transactions in QIF, OFX and QFX for a single account and currency.
- [ ] Reports includes category pie charts, Spending over time and current/savings balance history. Daily spending points equal the table totals for authorized actual expenses in the selected account, currency and UTC date range.
- [ ] Financial forms use date pickers, default new currency selectors to `pvl_settings.default_currency`, and show the four named statuses where applicable. Light and Dark are selectable instance themes.
- [ ] Actual and planned income can be added, edited and deleted by authorized users and listed by account and date, with status filtering for planned income. Forms and API enforce the required fields. Income edits do not change account balances or history.
- [ ] Current/savings account details can display historical absolute balances from their respective new history tables, with correct currency and timestamps; required history `id_account`, `date` and `amount` are validated.
- [ ] New actual expenses debit the current account and actual income credits it. Every resulting balance change produces one timestamped snapshot. Direct current and savings balance changes follow the same rule.
- [ ] Fresh startup does not repeat fixed-ID seed inserts; upgrades from v0.5, v0.6, v0.6.1 and v0.7 preserve existing data, including legacy v0.6 null history links and populated v0.7 income rows that need date backfill before a v0.7.1 migration.
- [ ] Plugin discovery, registration and controlled enable/disable work with at least one sample plugin.
- [ ] Loan calculator results reconcile to principal and total interest, including at zero interest and when the last payment is smaller than the regular payment.
- [ ] Weekly estimates appear only when enabled, use the report's account permissions, include the last second of Sunday and exclude the following Monday.
- [ ] No unsafe cross-currency aggregation or unapproved automatic balance mutation is performed.
- [ ] Cash flow estimates switch from actuals to plans at tomorrow’s UTC midnight, respect account ownership and currency, and show the sum of daily net cash flows per currency for the selected period.
- [ ] Projected balances show the net change over the selected period for each account and currency total, including zero for a flat series.
- [ ] The expense and income lists apply header sorting and text filters across all authorized rows before pagination.
- [ ] Planned vs. actual expenses shows per-currency totals and category subtotals for the inclusive period and honors account and currency filters.
- [ ] Both forecasts include recurring expenses from their UTC start dates at the selected intervals. Test short months, annual leap-day schedules, the forecast date boundaries and the linked account currency.
- [ ] Database downloads and both restore forms round-trip balances, history, settings and users. A failed restore preserves the live ledger.
- [ ] Restore/upgrade tests preserve an existing database; errors are logged without secrets.
- [ ] Required repository paths exist: `src/`, `src/headers/`, `templates/`, `js/`, `docs/`, `docs/doc/`, `docs/spec/`, root `README.md`, `Dockerfile` and `docker-compose.yaml`.
- [ ] CMake builds a **statically linked core `pvledger` release executable** without Docker, verified on each supported target; optional Docker build/Compose deployment persists SQLite data and does not require committing secrets. Any plugin dynamic-loading exception is documented.
- [ ] Source, build steps, configuration reference and extension guidelines are documented.
- [ ] Both Sphinx editions include screenshots, project progress and reference links. The generated static site supports switching languages and searching each edition.
- [ ] nFPM builds installable Debian, RPM and Arch-family packages for Linux x86-64, with application files under `/opt/pvledger`, declared service-tool dependencies and retained mutable data.
- [ ] On Windows, the NSIS installer creates Start menu entries and permits standard-user launch. The tray helper opens the browser, manages its server and saves validated configuration. Uninstallation preserves Local AppData.
- [ ] The SysV init template supports start/stop/restart/status as an unprivileged service account and rejects stale PIDs. Service activation, upgrades, removal and systemd/Artix integration limitations are documented and validated.

---

## 18. References

SQLite v0.7.4 adds planned-expense and income category links, the income category catalog, and recurrence intervals.

The schema and database specification are maintained in the repository. [SQLite schema](../../db/pvledger.sql) and [database specification](pvledger_database_spec.md).

**Technical implementation references (official Oat++ documentation; checked November 2026):**

- Oat++ starter project and CMake project layout: https://oatpp.io/docs/start/project/
- Oat++ ORM and documented database adapters: https://oatpp.io/docs/components/orm/
- SQLite adapter: https://oatpp.io/docs/modules/oatpp-sqlite/
- PostgreSQL adapter: https://oatpp.io/docs/modules/oatpp-postgresql/
- Example Oat++ CRUD / SQLite service: https://oatpp.io/examples/crud/
- Optional Swagger/OpenAPI integration: https://oatpp.io/docs/modules/oatpp-swagger/
- nFPM configuration and lifecycle hooks: https://nfpm.goreleaser.com/docs/configuration/
- nFPM package lifecycle guidance: https://nfpm.goreleaser.com/docs/tips/

**Change log:**

| Revision | Date | Changes |
|---|---|---|
| v0.1 | 2026-11-22 | Initial web application specification based on project requirements and database specification v0.5. |
| v0.2 | 2026-11-22 | Confirmed root folder structure (`src/headers/`, `templates/`, `js/`, `docs/spec/`), root `README.md`, and optional Dockerfile/Compose build and deployment; aligned CMake, milestones and acceptance criteria. |
| v0.3 | 2026-11-22 | Aligned with database spec v0.6.1: 18-table inventory; added current/savings balance histories and NOT NULL account/date/amount rules; clarified snapshot semantics/UI/API; added one-time seed safety, v0.5/v0.6 migration paths, tests, and unresolved snapshot policies. |
| v0.4 | 2026-11-23 | Aligned with database spec v0.7.1: 20 tables, 119 columns, 26 FKs; two actual/planned income tables with mandatory dates, amounts, account links, names and statuses; proposed UI/API/services, safe staged migrations, validation and tests; unresolved income statuses and posting retained. |
| v0.5 | 2026-11-23 | Corrected binary name to `pvledger`; required statically linked core build, vertical left sidebar, database-driven FK selectors, CSV/QIF/OFX/QFX import wizard, export wizard and chart reports; updated architecture, UI, API, milestones, tests, security and acceptance criteria without schema changes. |
| v0.6 | 2026-11-24 | Added AGPL-3.0-only licensing, license packaging, and About page attribution and links. |
| v0.7 | 2026-11-24 | Added actual and planned income CRUD, date pickers, default currency selection, dark theme, QIF/OFX/QFX export, and named status selectors. |
| v0.8 | 2026-11-24 | Specified the PVLedger 0.1.1 slogan, About system information and link behavior, and daily Spending over time report. |
| v0.9 | 2026-11-24 | Specified actual expense and income posting, current and savings balance history capture, atomic imports and the v0.7.2 database upgrade. |
| v0.10 | 2026-11-24 | Added cash flow estimates, ODS and XLSX exports, administrator and first-run backup recovery, and dual licensing. |
| v0.11 | 2026-11-25 | Added SysV service template, companion systemd unit, nFPM Debian/RPM/Arch packaging under `/opt/pvledger`, persistent service data, lifecycle rules and package/service validation. |
| v0.12 | 2026-11-25 | Documented the English and Russian Sphinx manuals, their screenshots and reference material, and the standalone static-site build. |
| v0.13 | 2026-11-25 | Specified the Windows tray helper, Visual Studio and Linux cross-builds, NSIS installation and uninstallation, and per-user mutable state. |
| v0.14 | 2026-11-26 | Released application 0.1.2. Specified the schema v0.7.3 startup migration, the single QFX export choice, projected balances and fund distribution. |
| v0.15 | 2026-11-30 | Specified the first-run language and currency controls, the About project link, and total balance change over the projected period. |
| v0.16 | 2026-11-30 | Released application 0.1.3. Specified total change for the selected period in Cash flow estimates. |
| v0.17 | 2026-12-02 | Specified annual recurring expenses in Cash flow estimates and Projected balances. |
| v0.18 | 2026-12-02 | Specified the bundled Loan calculator and Weekly cash flow estimates plugins and the manifest v2 contract. |
| v0.19 | 2026-12-02 | Released application 0.1.4 with bundled plugins and recurring expenses in forecasts. |
| v0.20 | 2026-12-07 | Specified per-entry import categories, source category auto-mapping, category creation on confirmation and CSV/OFX format handling. |
| v0.21 | 2026-12-07 | Released application 0.1.5 with per-entry expense import categories and expanded CSV, OFX and QFX format support. |
| v0.22 | 2026-12-10 | Specified schema v0.7.4, transaction list headers, planned vs. actual expenses and calendar recurrence intervals. |
| v0.23 | 2026-12-10 | Specified CycloneDX 1.6 SBOM generation and inclusion in Linux packages, the Windows installer and the Docker image. |
| v0.24 | 2026-12-10 | Released application 0.1.6 with expense comparison, calendar recurrence, transaction list controls, schema v0.7.4 and the packaged SBOM. |
