Get started
===========

First run
---------

Open http://127.0.0.1:8080/setup. Select a language and click **Apply language**.
Expand **Set up a fresh instance** and scroll the **Default currency** list to
select a currency. Set your preferences and create the first administrator with
a password of at least 12 characters. Then sign in. To bring over an existing
instance, select **Restore from a backup** and sign in using credentials from
that backup. See :ref:`backups`.

.. figure:: images/setup.png
   :alt: Setup page with language, instance preferences and administrator fields

   First-run setup with the fresh instance form expanded.

Setup binds to loopback in a standard installation. For a server running on
another machine, use an SSH tunnel, then open the same local URL.

.. code-block:: sh

   ssh -L 8080:127.0.0.1:8080 user@server

If you configured a non-loopback address, restart after setup to apply it.
For deployed HTTPS access, use an HTTPS reverse proxy and set
``app.secure_cookie: true`` in the server configuration.

Accounts and entries
--------------------

#. Add a bank in **Reference data → Banks**.
#. Create a current account in **Accounts → Current accounts**. Choose the
   bank, owner, currency and opening balance.
#. Add an expense category under **Expenses → Expense categories**, then enter
   an actual expense or income and check the resulting balance in **Dashboard**.

Actual and planned expenses require an expense category. To categorize income,
create a category under **Income → Income categories** and select it on an
actual or planned income entry. Click an expense or income list header to sort
by that column, or enter text in its filter and press Enter.

Saving actual income credits the account. Saving an actual expense debits it in
the account currency. Editing or deleting a posted entry changes the record
alone. Correct the balance on the account when needed. Changes to an existing
current or savings balance record a new history snapshot.

.. figure:: images/dashboard.png
   :alt: Dashboard with account totals by currency and recent expenses

   Dashboard with a sample balance and recent expenses.

Reports
-------

Open **Reports → Cash flow estimates** to see daily income, expenses and
net cash flow by currency. The report includes actual entries through today
in UTC and outstanding plans and recurring expenses starting tomorrow. Filter
by current account, currency or date range. **Total change** above each currency
table sums its daily net cash flow for the selected dates, including both boundary
dates.

.. figure:: images/cash-flow.png
   :alt: Cash flow table with actual and planned rows for the demo account

   Daily cash flow showing actual entries and a planned expense.

**Projected balances** starts with today's recorded current and savings
balances. From tomorrow (UTC), outstanding planned income increases the
projected current balance and outstanding planned expenses in the same
currency and recurring expenses decrease it. See each currency total or expand
an account to view its step chart and daily changes. Savings balances contribute
to the total and stay flat. Select a currency or a through date to narrow the
view. **Total balance change** shows the sum of daily projected changes for each
account and currency through the selected date, inclusive.

To schedule a payment in both forecasts, add it under **Expenses → Recurring
expenses**. Pick the start date and choose an interval of 1, 3, 6, or 12 months.
Both forecasts use the linked current account's currency. For intervals shorter
than a year, a payment falls on the last day of a month when its scheduled day
is absent. Annual February 29 payments fall in leap years.
With the end date blank, the reports include all upcoming dated plans and one
year of recurring expenses from tomorrow or the selected start date, whichever
is later. The recurring period extends through the last dated plan if it falls
later.

**Planned vs. actual expenses** compares planned and actual expenses for the
selected date range. It shows totals by currency and expense category and
calculates variance as actual minus planned. The comparison includes plans
with any status. Use the account and currency filters to narrow the results.

**Fund distribution** compares recorded current and savings balances by
currency. Negative balances extend to the left of zero. The table gives the
exact amounts.

**Spending over time** shows daily actual expenses. **Expenses by category**
groups spending within each currency. **Balance history** shows current and
savings account snapshots, including multiple changes at the same timestamp.
Report results follow the signed-in user's account access.

Users and preferences
---------------------

Administrators can manage users, plugins and instance settings.
Read/Write users can edit finances linked to their own accounts and shared
reference data. Editing countries and currencies requires an administrator.
Viewers can read their own finances and shared reference data. Sessions expire
after 30 minutes of inactivity and on server restart. Administrators can
select the instance language, default currency and theme in
**Administration → Settings**. The Russian application locale uses English
for strings that have yet to be translated.
