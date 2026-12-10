# PVLedger changelog

## 0.1.6 — Released 2026-12-10

- Added **Reports → Planned vs. actual expenses** with planned amounts, actual amounts, and variance by currency and category for the selected period.
- Added recurring expenses every 1, 3, 6, or 12 months from a calendar start date. Cash flow estimates and Projected balances use the selected schedule.
- Added optional categories for actual and planned income and required categories for planned expenses. The SQLite 0.7.4 migration backs up the ledger, assigns existing planned expenses to **Uncategorized**, and keeps existing recurring expenses on annual schedules.
- Added sorting and text filters to expense and income list headers, including sorting by category name where available.
- Generate a CycloneDX 1.6 software bill of materials during the build and include it in Linux packages, the Windows installer, and the Docker image.

## 0.1.5 — Released 2026-12-07

- Select expense categories per import row, or auto-map source labels and create missing categories when confirming the import.
- Accept CSV day/month/year and month/day/year timestamps with an optional UTC offset, and OFX/QFX rows that repeat the statement currency at a rate of 1.

## 0.1.4 — Released 2026-12-02

- Added the **Loan calculator** plugin for fixed-rate monthly payments, total interest and payment schedules.
- Added the **Weekly cash flow estimates** dashboard plugin for daily estimates from today through Sunday (UTC).
- Included annual recurring expenses in **Cash flow estimates** and **Projected balances**.

## 0.1.3 — Released 2026-11-30

- Added **Total change** per currency for the selected period in **Reports → Cash flow estimates**.
- Fixed mouse selection of the default currency during initial setup with a scrollable list. Renamed the language button to **Apply language**.
- Added the project website link to **About**.
- Added **Total balance change** for each account and currency total in **Reports → Projected balances**.

## 0.1.2 — Released 2026-11-26

- Added a Windows tray helper that starts and stops PVLedger, opens the default browser when the server is ready, and edits `config.yaml` with validation.
- Added x64 NSIS installers built with Visual Studio or Linux-hosted MinGW-w64. The installer provides Start menu shortcuts, standard-user runtime access, and uninstallation that preserves each user's configuration and ledger.
- Added Windows build and installation checks in CI and updated the English and Russian manuals and application specification.

- Added nFPM build targets for Debian `.deb`, CentOS/Rocky Linux/Red Hat-compatible `.rpm`, and Arch/Artix/Manjaro `.pkg.tar.zst` packages. Native installations default to `/opt/pvledger`; generated packages are written to `build/packages/`.
- Added a SysV init template with start, stop, restart and status commands, privilege dropping, terminal detachment and stale PID protection, plus a companion systemd unit. Service activation remains an explicit operator action.
- Native packages create a dedicated `pvledger` account and preserve configuration and financial data in `/opt/pvledger/var` across upgrades, removal and Debian purge.
- Added package inspection and SysV lifecycle tests, CI package artifacts and Debian install/upgrade/purge checks. Updated deployment documentation and application specification v0.11.
- Added **Reports → Cash flow estimates** for all accessible current accounts or one selected account. Daily totals show income, expenses and net cash flow by currency. The report uses actual entries through today (UTC) and outstanding plans starting tomorrow.
- Added OpenDocument (.ods) and Excel (.xlsx) downloads to the Export wizard with the same datasets, filters, column selection and preview as CSV. Workbooks preserve literal text, numeric amounts and large identifiers.
- Added a complete SQLite backup download and restore form under **Administration → Settings**. An administrator can replace the ledger from a validated backup of up to 64 MiB. After recovery, users sign in with credentials from the backup.
- Added **Restore from a backup** to initial setup, alongside the option to create an instance and its first administrator.
- Added a commercial licensing option for proprietary modifications alongside AGPL-3.0-only. Commercial agreements are available from the copyright holder. [Licensing terms](LICENSE)
- Actual expenses now debit their current account and actual income credits it. Changes to current and savings balances record a timestamped balance snapshot. Existing installations upgrade to database schema 0.7.2.
- Removed status from actual income forms, filters, exports and API records. Startup upgrades to SQLite schema 0.7.3 after taking a backup and preserves posted entries, balances and history.
- Kept one QFX choice in the Export wizard alongside OFX and QIF.
- Added **Reports → Projected balances** with daily charts and tables for individual accounts and currency totals, based on recorded balances and outstanding income and expense plans.
- Added **Reports → Fund distribution** with signed balance bars for current and savings accounts by currency.

## 0.1.1 — 2026-11-24

- Added **Spending over time** with daily actual expense totals grouped by currency.
- Updated the About page with the application version, server platform, SQLite and schema versions, and links to the maintainer, source and license.
