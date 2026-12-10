-- Transaction body run by PVLedger after backing up the database.
INSERT INTO pvl_expenses_categories (name)
SELECT 'Uncategorized'
WHERE EXISTS (SELECT 1 FROM pvl_expenses_planned)
  AND NOT EXISTS (SELECT 1 FROM pvl_expenses_categories WHERE name = 'Uncategorized');

ALTER TABLE pvl_expenses_planned RENAME TO pvl_expenses_planned_legacy;
CREATE TABLE pvl_expenses_planned (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    id_account INTEGER REFERENCES pvl_accounts_current (id) NOT NULL,
    amount REAL,
    name TEXT NOT NULL,
    description TEXT,
    date INTEGER,
    status INTEGER,
    id_currency INTEGER REFERENCES pvl_currencies (id) NOT NULL,
    id_category INTEGER REFERENCES pvl_expenses_categories (id) NOT NULL
);
INSERT INTO pvl_expenses_planned (id, id_account, amount, name, description, date, status, id_currency, id_category)
SELECT id, id_account, amount, name, description, date, status, id_currency,
       (SELECT MIN(id) FROM pvl_expenses_categories WHERE name = 'Uncategorized')
FROM pvl_expenses_planned_legacy;

-- Preserve deleted IDs as well as IDs still present in the rebuilt table.
UPDATE sqlite_sequence
SET seq = MAX(seq, COALESCE((SELECT seq FROM sqlite_sequence WHERE name = 'pvl_expenses_planned_legacy'), 0))
WHERE name = 'pvl_expenses_planned';
INSERT INTO sqlite_sequence (name, seq)
SELECT 'pvl_expenses_planned', seq FROM sqlite_sequence
WHERE name = 'pvl_expenses_planned_legacy'
  AND NOT EXISTS (SELECT 1 FROM sqlite_sequence WHERE name = 'pvl_expenses_planned');
DROP TABLE pvl_expenses_planned_legacy;

ALTER TABLE pvl_expenses_recurring
    ADD COLUMN period_months INTEGER NOT NULL DEFAULT 12 CHECK (period_months IN (1, 3, 6, 12));
UPDATE pvl_expenses_recurring
SET date = CASE WHEN typeof(date) = 'integer' AND date BETWEEN -62135596800 AND 253402300799
                THEN CAST(strftime('%s', date, 'unixepoch', 'start of day') AS INTEGER)
           END;

CREATE TABLE pvl_income_categories (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL,
    description TEXT
);
ALTER TABLE pvl_income ADD COLUMN id_category INTEGER REFERENCES pvl_income_categories (id);
ALTER TABLE pvl_income_planned ADD COLUMN id_category INTEGER REFERENCES pvl_income_categories (id);
