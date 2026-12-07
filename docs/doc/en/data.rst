Import, export and backups
==========================

Import expenses
---------------

Open **Data → Import** and select a CSV, QIF, OFX or QFX file. Choose its
encoding and map the destination current account, currency, expense
sign and date format. You can also choose a default category to prefill
the review. For CSV, select the delimiter, header and source columns.
Day/month/year and month/day/year timestamps can include ``HH:MM:SS``.
If the CSV uses local clock times, enter its **Source UTC offset**, for
example ``+03:00``. Leave it blank for UTC.

.. figure:: images/import.png
   :alt: Import wizard with file and encoding controls

   The first step in the import wizard.

In the preview, check for errors and possible duplicates. Choose a
category for each expense you include, or click **Auto-map categories**.
Auto-mapping uses the selected **Source category** column in CSV, the
category field in QIF, or the memo in OFX/QFX when you enable **Use the
OFX/QFX memo as the source category**. It trims the source label and
reuses a category with the same name, including case. When the label
has no match, the row shows an option to create the category. You can
override any suggestion before confirming.

Confirmation creates missing categories used by the included rows and
saves them together with the expenses and their balance updates.
The wizard accepts up to 500 records in a 512 KiB file. It supports
bank, cash and credit-card QIF
sections and single bank or credit-card statements in OFX or QFX. Each
expense must use the destination account's currency. OFX/QFX records
may repeat the statement currency at a rate of 1.

Export records
--------------

Open **Data → Export**, choose a dataset, output format, filters and columns,
then review the count and sample before downloading. Accounts, history,
financial entries and reference data can be exported as UTF-8 CSV, ODS or
XLSX. For actual transactions from one account in one currency, you can also
choose QIF, OFX or QFX. Downloads support up to 5,000 rows and 8 MiB.
Use filters to split larger exports. Dates in CSV and workbook datasets use
UTC epoch seconds.

.. _backups:

Back up and restore
-------------------

Open **Administration → Settings** and select **Download database backup**.
The snapshot includes financial records, users, password hashes and settings.
Store it privately. Save the server's YAML configuration and any custom
themes, locale files and plugin files separately.

.. figure:: images/backup.png
   :alt: Administration settings with database backup and restore controls

   The backup and restore controls in Settings.

To recover a ledger, choose **Restore from a backup** in Settings or during
first-run setup and select the SQLite backup file. Restoring from Settings
requires confirmation and replaces the ledger. After recovery, sign in with
credentials from the backup. The application checks the database, schema and
administrator account before replacement. Browser backup and restore support
up to 64 MiB.

For larger databases, use SQLite's online backup command or stop PVLedger
before copying the database. For an offline restore, stop PVLedger and point
the configuration at a verified working copy of the backup. Keep the original
database until you have checked the restored records. PVLedger makes a sibling
backup before automatically upgrading a database schema.
