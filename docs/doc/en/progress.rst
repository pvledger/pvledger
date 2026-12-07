Project progress
================

Version 0.1.5 (released 7 December 2026)
--------------------------------------------------

* Select an expense category for each import row, or map source categories
  automatically and create missing categories when confirming the import.
* CSV accepts day/month/year and month/day/year timestamps with an optional UTC
  offset. OFX and QFX accept rows that repeat the statement currency at a rate
  of 1.

Version 0.1.4 (released 2 December 2026)
--------------------------------------------------

* Loan calculator plugin for fixed-rate monthly payments, total interest and
  payment schedules.
* Weekly cash flow estimates dashboard plugin covering today through Sunday
  (UTC).
* Annual recurring expenses in Cash flow estimates and Projected balances.

Version 0.1.3 (released 30 November 2026)
--------------------------------------------------

* Total change for the selected period in Cash flow estimates, by currency.
* Total balance change for each account and currency total in Projected balances.
* Fixed mouse selection of the default currency during setup and renamed the
  language button to Apply language.
* Added the project website to the About page.

Version 0.1.2 (released 26 November 2026)
--------------------------------------------------

* Windows tray helper, editable YAML configuration and a per-user SQLite ledger.
* NSIS installers for Windows x64, built with Visual Studio or MinGW-w64.

* Linux packages for Debian, RPM-based and Arch-based systems, with systemd and
  SysV init integration and a dedicated service account.
* Cash flow estimates for all accessible current accounts or one account.
* ODS and XLSX export, with column selection, filters and preview.
* SQLite backup and restore in Settings and restore during first-run setup.
* Balance updates when posting actual income or expenses, with timestamped
  current and savings balance history.
* Schema 0.7.3 startup migration removes actual-income status after a backup.
* Projected balance charts and tables for each account and currency total.
* Fund distribution charts compare current and savings balances by currency.
* A single QFX choice in the Export wizard.
* Commercial licensing alongside AGPL-3.0-only.

Version 0.1.1 (24 November 2026)
--------------------------------

* Added the Spending over time report with daily totals by currency.
* Expanded the About page with platform, application and database versions,
  and links to the maintainer, source and license.

:download:`Full repository changelog <../../../CHANGELOG.MD>`.
