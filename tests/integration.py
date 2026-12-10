"""Run PVLedger over HTTP against disposable databases and migration fixtures."""

import calendar
import contextlib
import csv
import io
import hashlib
import http.client
import json
import platform
import re
import shutil
from pathlib import Path
import socket
import sqlite3
import subprocess
import sys
import tempfile
import time
import zipfile
from urllib.parse import urlencode
from xml.etree import ElementTree

BINARY = Path(sys.argv[1]).resolve()
ROOT = Path(__file__).resolve().parents[1]
PASSWORD = "local-integration-password"
SCHEMA = (ROOT / "db/pvledger.sql").read_text()


class Client:
    def __init__(self, port):
        self.port = port
        self.cookie = ""
        self.csrf = ""

    def request(self, path, status=200, method="GET", payload=None, csrf=None, form=False):
        headers = {"X-CSRF-Token": self.csrf if csrf is None else csrf, "Cookie": self.cookie}
        body = None
        if payload is not None:
            headers["Content-Type"] = "application/x-www-form-urlencoded" if form else "application/json"
            if isinstance(payload, bytes):
                headers["Content-Type"] = "application/octet-stream"
                body = payload
            else:
                body = urlencode(payload) if form else json.dumps(payload)
        connection = http.client.HTTPConnection("127.0.0.1", self.port, timeout=3)
        try:
            connection.request(method, path, body=body, headers=headers)
            reply = connection.getresponse()
            cookie = reply.getheader("Set-Cookie")
            self.mime = reply.getheader("Content-Type", "").split(";")[0]
            text = reply.read()
            if self.mime.startswith("text/") or self.mime in ("application/json", "application/x-ofx",
                                                               "application/qif", "application/vnd.intu.qfx"):
                text = text.decode()
            assert reply.status == status, (method, path, status, reply.status, text)
            self.attachment = reply.getheader("Content-Disposition")
            if cookie is not None:
                self.cookie = cookie.split(";")[0]
            if text and "application/json" in reply.getheader("Content-Type", ""):
                return json.loads(text)
            return text
        finally:
            connection.close()

    def login(self, username):
        result = self.request("/api/v1/auth/login", method="POST",
                              payload={"username": username, "password": PASSWORD}, csrf="login")
        self.csrf = result["csrf"]


def config(directory):
    with socket.socket() as sock:
        sock.bind(("127.0.0.1", 0))
        port = sock.getsockname()[1]
    path = directory / "config.yaml"
    path.write_text(f"""app:
  host: 127.0.0.1
  port: {port}
database:
  engine: sqlite
  sqlite:
    path: ledger.sqlite
paths:
  languages: {ROOT / 'lang'}
  plugins: {ROOT / 'src/plugins'}
  themes: {ROOT / 'themes'}
""")
    return path, port


@contextlib.contextmanager
def server(path, port):
    process = subprocess.Popen([BINARY, "-c", path], stdout=subprocess.PIPE,
                               stderr=subprocess.STDOUT, text=True)
    try:
        for _ in range(100):
            if process.poll() is not None:
                raise AssertionError(process.stdout.read())
            try:
                Client(port).request("/api/v1/system/health")
                break
            except OSError:
                time.sleep(0.03)
        else:
            raise AssertionError("HTTP startup timed out")
        yield Client(port)
    finally:
        if process.poll() is None:
            process.terminate()
            try:
                process.communicate(timeout=5)
            except subprocess.TimeoutExpired:
                process.kill()
                process.communicate()
                raise AssertionError("Server did not shut down")


def verify_schema(db):
    tables = [name for name, in db.execute(
        "SELECT name FROM sqlite_schema WHERE type='table' AND name LIKE 'pvl_%'")]
    assert len(tables) == 21
    columns = sum(len(db.execute(f"PRAGMA table_info({table})").fetchall()) for table in tables)
    keys = sum(len(db.execute(f"PRAGMA foreign_key_list({table})").fetchall()) for table in tables)
    assert (columns, keys) == (125, 29)
    assert "status" not in {row[1] for row in db.execute("PRAGMA table_info(pvl_income)")}
    assert "status" in {row[1] for row in db.execute("PRAGMA table_info(pvl_income_planned)")}
    assert {r[0] for r in db.execute("SELECT name FROM sqlite_schema WHERE type='trigger'")} == {
        "pvl_post_expense", "pvl_post_income", "pvl_current_balance_history", "pvl_savings_balance_history"}
    assert list(db.execute("PRAGMA foreign_key_check")) == []
    for table, count in [("pvl_countries", 249), ("pvl_currencies", 178), ("pvl_user_roles", 3)]:
        assert db.execute(f"SELECT count(*) FROM {table}").fetchone()[0] == count


def verify_workbook(client, selection, names):
    for fmt in ("ods", "xlsx"):
        payload = {**selection, "format": fmt}
        preview = client.request("/api/v1/export/preview", method="POST", payload=payload)
        assert preview["total"] == 2
        data = client.request("/api/v1/export/download", method="POST", payload=payload)
        assert client.attachment == f'attachment; filename="pvledger-expenses.{fmt}"'
        with zipfile.ZipFile(io.BytesIO(data)) as book:
            assert book.testzip() is None
            for path in book.namelist():
                if path.endswith((".xml", ".rels")):
                    ElementTree.fromstring(book.read(path))
            if fmt == "xlsx":
                assert client.mime == "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
                sheet = ElementTree.fromstring(book.read("xl/worksheets/sheet1.xml"))
                rows = sheet.findall(".//{*}row")
                assert [c.findtext(".//{*}t") for c in rows[0]] == selection["columns"]
                for row, name in zip(rows[1:], names):
                    assert row[0].findtext(".//{*}t") == "Checking"
                    assert row[1].get("t") == "inlineStr" and row[1].findtext(".//{*}t") == name
                    assert row[2].findtext("{*}v") == "12.5" and row[2].get("t") is None
                assert sheet.find(".//{*}f") is None
            else:
                assert book.namelist()[0] == "mimetype" and book.getinfo("mimetype").compress_type == zipfile.ZIP_STORED
                assert book.read("mimetype").decode() == client.mime == "application/vnd.oasis.opendocument.spreadsheet"
                # LibreOffice identifies the ODS from the first local ZIP header, before the directory.
                assert int.from_bytes(data[22:26], "little") == len(client.mime)
                assert data[38:38 + len(client.mime)].decode() == client.mime
                sheet = ElementTree.fromstring(book.read("content.xml"))
                rows = sheet.findall(".//{*}table-row")
                assert [c.findtext("{*}p") for c in rows[0]] == selection["columns"]
                office = "{urn:oasis:names:tc:opendocument:xmlns:office:1.0}"
                for row, name in zip(rows[1:], names):
                    assert row[0].findtext("{*}p") == "Checking"
                    assert row[1].get(office + "value-type") == "string"
                    paragraph = row[1].find("{*}p")
                    assert (paragraph.text or "") + "".join(" " + (space.tail or "") for space in paragraph) == name
                    assert row[2].get(office + "value-type") == "float" and row[2].get(office + "value") == "12.5"
            assert len(rows) == 3


def data_workflows(client, account, savings, database):
    api = "/api/v1/"
    assert client.request(api + "lookups/users")[0] == {"id": 1, "label": "admin"}
    assert len(client.request(api + "lookups/countries?page=3")) == 49
    assert client.request(api + "lookups/accounts/current") == [{"id": account, "label": "Checking"}]
    current = api + f"accounts/current/{account}"
    opening = client.request(current)["amount"]
    existing_history = client.request(current + "/history")
    category = client.request(api + "expense-categories", 201, "POST", {"name": "Food"})["id"]
    names = ['=SUM(1,2)', 'Обед & <чай>, "takeaway"']
    valid = {"name": names[0], "amount": 12.5, "date": 1700000000, "source_id": "A"}
    mapping = {"dataset": "expenses", "id_category": category, "id_currency": 1, "id_account": account}
    payload = {**mapping, "rows": [valid, valid, {**valid, "date": "unknown"},
                                   {**valid, "currency": "unmapped"}, {**valid, "name": names[1], "source_id": "B"}]}
    preview = client.request(api + "import/preview", method="POST", payload=payload)
    assert [r.get("duplicate") for r in preview["rows"]] == [False, True, None, None, False]
    assert preview["rows"][2]["error"] and preview["rows"][3]["error"] == "currency_mismatch"
    assert client.request(api + "expenses")["total"] == 0
    commit = {"token": preview["token"], "rows": [0, 4], "confirm": True}
    client.request(api + "import/commit", 422, "POST", {**commit, "rows": [0, 2]})
    client.request(api + "import/commit", 409, "POST", {**commit, "confirm": False})
    client.request(api + "import/commit", 403, "POST", commit, csrf="")
    # A failure to append the second snapshot must also undo the first posting.
    with sqlite3.connect(database) as db:
        db.execute(f"""CREATE TRIGGER fail_second_snapshot BEFORE INSERT ON pvl_account_history_current
                    WHEN NEW.amount={opening - 25} BEGIN SELECT RAISE(ABORT,'test rollback'); END""")
    client.request(api + "import/commit", 409, "POST", commit)
    assert client.request(current)["amount"] == opening
    assert client.request(current + "/history") == existing_history
    assert client.request(api + "expenses")["total"] == 0
    with sqlite3.connect(database) as db:
        db.execute("DROP TRIGGER fail_second_snapshot")
    start = int(time.time())
    assert client.request(api + "import/commit", method="POST", payload=commit) == {"imported": 2, "skipped": 3, "failed": 0}
    client.request(api + "import/commit", 409, "POST", commit)
    history = client.request(current + "/history")
    assert history["total"] == existing_history["total"] + 2
    assert [row["amount"] for row in history["items"][:2]] == [opening - 25, opening - 12.5]
    assert all(start <= row["date"] <= int(time.time()) for row in history["items"][:2])
    preview = client.request(api + "import/preview", method="POST", payload={**mapping, "rows": [valid]})
    assert preview["rows"][0]["duplicate"]
    client.request(api + "import/preview", 422, "POST", {**payload, "dataset": "income"})
    other_expense = {"id_currency": 2, "id_account": account, "id_category": category,
                     "name": "Other", "amount": 7, "date": 1700000001}
    assert client.request(api + "expenses", 422, "POST", other_expense)["error"]["code"] == "posting_currency_mismatch"
    client.request(api + "import/preview", 422, "POST", {**payload, "id_currency": 2})
    other = client.request(api + "accounts/current", 201, "POST", {
        "name": "Other currency", "id_bank": client.request(current)["id_bank"], "id_user": 1, "id_currency": 2, "amount": 0})["id"]
    client.request(api + "expenses", 201, "POST", {**other_expense, "id_account": other})
    assert client.request(api + f"accounts/current/{other}")["amount"] == -7
    groups = client.request(api + "reports/expense-categories")["items"]
    assert [(r["id_currency"], r["category"], r["amount"]) for r in groups] == [(1, "Food", 25), (2, "Food", 7)]
    assert client.request(api + "reports/expense-categories?from=1700000001&id_currency=1")["items"] == []
    for kind, parent, amounts in [("current", account, [220.5, 221]), ("savings", savings, [900])]:
        rows = client.request(api + f"reports/balances?account_type={kind}&id_account={parent}&to=1700000001")["items"]
        assert [r["amount"] for r in rows] == amounts
    expense_export = {"dataset": "expenses", "columns": ["id_account_label", "name", "amount"],
                      "filters": {"id_currency": 1}, "format": "csv"}
    output = client.request(api + "export/preview", method="POST", payload=expense_export)
    assert output["total"] == 2 and all(r["id_account_label"] == "Checking" for r in output["items"])
    output = client.request(api + "export/download", method="POST", payload=expense_export)
    assert list(csv.reader(io.StringIO(output))) == [expense_export["columns"], ["Checking", "'" + names[0], "12.5"],
                                                    ["Checking", names[1], "12.5"]]
    verify_workbook(client, expense_export, names)
    # Legacy SQLite data may contain 64-bit IDs or characters XML cannot represent.
    with sqlite3.connect(database) as db:
        db.execute("INSERT INTO pvl_expenses_categories(id,name) VALUES(?,?)", (987654321012345678, "bad\uffff"))
    for fmt in ("ods", "xlsx"):
        payload = {"dataset": "expense-categories", "format": fmt}
        client.request(api + "export/download", 422, "POST", {**payload, "columns": ["name"]})
        workbook = client.request(api + "export/download", method="POST", payload={**payload, "columns": ["id"]})
        with zipfile.ZipFile(io.BytesIO(workbook)) as book:
            xml = book.read("content.xml" if fmt == "ods" else "xl/worksheets/sheet1.xml")
            assert b">987654321012345678<" in xml
            assert b"<v>987654321012345678" not in xml and b'office:value="987654321012345678"' not in xml
    with sqlite3.connect(database) as db:
        db.execute("DELETE FROM pvl_expenses_categories WHERE id=?", (987654321012345678,))
    for dataset in ("accounts/current", "accounts/savings", "accounts/credit", "history/current", "history/savings",
                    "income", "planned-income", "planned-expenses", "recurring-expenses", "debts", "taxes", "banks",
                    "countries", "currencies", "expense-categories", "income-categories"):
        result = client.request(api + "export/preview", method="POST", payload={"dataset": dataset})
        assert "password" not in result["columns"]
        if dataset in {"income", "planned-income"}:
            assert ("status" in result["columns"]) == (dataset == "planned-income")
    client.request(api + "export/preview", 422, "POST", {"dataset": "income", "filters": {"status": 0}})
    client.request(api + "export/preview", 422, "POST", {"dataset": "income", "columns": ["status"]})
    selection = {"dataset": "expenses", "filters": {"id_account": account, "id_currency": 1}}
    for format in ("qif", "ofx", "qfx"):
        request = {**selection, "format": format}
        preview = client.request(api + "export/preview", method="POST", payload=request)
        assert preview["total"] == 2 and [row["amount"] for row in preview["items"]] == [-12.5, -12.5]
        body = client.request(api + "export/download", method="POST", payload=request)
        assert client.attachment == f'attachment; filename="pvledger-expenses.{format}"'
        if format == "qif":
            assert body.splitlines() == ["!Type:Bank", "D11/14/2023", "T-12.5", "P" + names[0], "^",
                                        "D11/14/2023", "T-12.5", "P" + names[1], "^"]
        else:
            xml = ElementTree.fromstring(body)
            assert xml.findtext(".//CURDEF")
            assert float(xml.findtext(".//LEDGERBAL/BALAMT")) == opening - 25
            rows = xml.findall(".//STMTTRN")
            assert [row.findtext("NAME") for row in rows] == names
            assert all(row.findtext("DTPOSTED") == "20231114221320" for row in rows)
            assert all(row.findtext("TRNAMT") == "-12.5" and row.findtext("TRNTYPE") == "DEBIT" for row in rows)
            assert len({row.findtext("FITID") for row in rows}) == 2
    body = client.request(api + "export/download", method="POST", payload={"dataset": "income", "format": "ofx"})
    assert ElementTree.fromstring(body).findtext(".//STMTTRN/TRNAMT") == "123.25"
    client.request(api + "export/preview", 422, "POST", {"dataset": "expenses", "format": "ofx"})
    client.request(api + "export/download", 422, "POST", {"dataset": "accounts/current", "format": "qif"})
    client.request(api + "export/download", 422, "POST", {**expense_export, "format": "ofx"})
    client.request(api + "export/download", 403, "POST", {"dataset": "users"})
    client.request(api + "export/download", 422, "POST", {**expense_export, "columns": ["password"]})
    assert client.request(current)["amount"] == opening - 25
    assert client.request(current + "/history") == history

    expense = {"id_account": account, "id_currency": 1, "id_category": category, "name": "Daily expense"}
    client.request(api + "expenses", 422, "POST", {**expense, "amount": None})
    for date, amount in [(-1, 8), (0, 2.5), (3600, -2.5), (None, 10)]:
        client.request(api + "expenses", 201, "POST", {**expense, "date": date, "amount": amount})
    plan = {"id_account": account, "id_currency": 1, "name": "Planned", "amount": 90, "date": 0, "status": 0}
    client.request(api + "planned-expenses", 422, "POST", plan)
    client.request(api + "planned-expenses", 409, "POST", {**plan, "id_category": 999999})
    existing_plan = client.request(api + "planned-expenses", 201, "POST", {**plan, "id_category": category})
    auto = client.request(api + "expense-categories", 201, "POST", {"name": "Auto"})["id"]
    new_plan = client.request(api + "planned-expenses", 201, "POST",
                              {**plan, "id_category": auto, "status": 2, "name": "Fuel 25%", "amount": 20, "date": 3600})
    assert new_plan["id_category"] == auto
    planned = api + "planned-expenses"
    for sort in ("id_category", "-date", "-id", "amount", "name"):
        first = client.request(planned + f"?sort={sort}&page_size=1")
        assert first["total"] == 2 and first["items"] == [new_plan]
    assert client.request(planned + "?sort=-id_category&page_size=1")["items"] == [existing_plan]
    assert client.request(planned + "?filter_id_category=AU&filter_name=25%25&filter_date=1970-01-01")["items"] == [new_plan]
    assert client.request(planned + "?filter_name=%25&page_size=1&page=2")["total"] == 1
    client.request(planned + "?sort=-invalid", 422)
    client.request(planned + "?filter_password=anything", 422)
    assert client.request(planned + "?filter_name=%27%20OR%201%3D1")["items"] == []
    assert client.request(api + "expenses?sort=-amount&page_size=1")["items"][0]["amount"] == 12.5
    spending = api + "reports/spending"
    rows = client.request(spending)["items"]
    assert [(r["currency"], r["day"], r["amount"]) for r in rows] == [
        ("AED", -86400, 8), ("AED", 0, 0), ("AED", 1699920000, 25), ("AFN", 1699920000, 7)]
    assert client.request(spending + f"?id_currency=1&id_account={account}&from=3600&to=3600")["items"] == [
        {"id_currency": 1, "currency": "AED", "day": 0, "amount": -2.5}]
    assert client.request(spending + "?id_currency=2")["items"] == rows[-1:]
    assert client.request(spending + "?id_account=99999")["items"] == []
    client.request(spending + "?from=1&to=0", 422)
    compare = api + "reports/planned-vs-actual"
    client.request(compare, 422)
    client.request(compare + "?from=1&to=0", 422)
    rows = client.request(compare + "?from=-1&to=1700000001")["items"]
    assert [(r["id_currency"], r["category"], r["planned"], r["actual"], r["variance"]) for r in rows] == [
        (1, None, 110, 33, -77), (1, "Auto", 20, 0, -20), (1, "Food", 90, 33, -57),
        (2, None, 0, 7, 7), (2, "Food", 0, 7, 7)]
    assert client.request(compare + "?from=-1&to=1700000001&id_currency=2")["items"] == rows[-2:]
    assert client.request(compare + f"?from=3600&to=3600&id_account={account}")["items"][0]["actual"] == -2.5
    assert 'data-route="reports/planned-vs-actual"' in client.request("/reports/planned-vs-actual")
    today = int(time.time()) // 86400 * 86400
    tomorrow = today + 86400
    base = {"id_account": account, "name": "Estimate boundary"}
    salary = client.request(api + "income-categories", 201, "POST", {"name": "Salary"})["id"]
    bonus = client.request(api + "income-categories", 201, "POST", {"name": "Bonus"})["id"]
    for date in (today - 1, tomorrow - 1, tomorrow):
        income_category = salary if date < tomorrow else bonus
        client.request(api + "income", 201, "POST", {**base, "id_category": income_category, "amount": 12, "date": date})
        client.request(api + "expenses", 201, "POST", {**expense, "amount": 3, "date": date})
        client.request(api + "planned-income", 201, "POST",
                       {**base, "id_category": income_category, "amount": 40, "date": date, "status": 0})
        client.request(planned, 201, "POST", {**base, "id_currency": 1, "id_category": category, "amount": 10, "date": date})
    for resource in ("income", "planned-income"):
        rows = client.request(api + resource + "?sort=id_category&filter_name=estimate")["items"]
        assert [row["id_category"] for row in rows] == [bonus, salary, salary]
        rows = client.request(api + resource + "?filter_id_category=SAL")["items"]
        assert [row["date"] for row in rows] == [tomorrow - 1, today - 1]
    client.request(api + f"income-categories/{salary}", 409, "DELETE")
    for status in (1, 2, 3):
        client.request(api + "planned-income", 201, "POST", {**base, "amount": 90, "date": tomorrow, "status": status})
        client.request(api + "planned-expenses", 201, "POST", {**base, "id_currency": 1, "id_category": category,
                                                              "amount": 60, "date": tomorrow, "status": status})
    client.request(api + "planned-income", 201, "POST", {**base, "id_account": other, "amount": 70,
                                                          "date": tomorrow, "status": 0})
    recurring = api + "recurring-expenses"
    payment = {**base, "id_category": category, "name": "Annual payment", "period_months": 12}
    balance_before = client.request(current)["amount"]
    history_before = client.request(current + "/history")
    stored_tomorrow = calendar.timegm((2000, *time.gmtime(tomorrow)[1:3], 17, 0, 0))
    stored_today = calendar.timegm((2400, *time.gmtime(today)[1:3], 17, 0, 0))
    for date, amount in ((stored_tomorrow, 8), (stored_today, 99), (stored_tomorrow, None)):
        row = client.request(recurring, 201, "POST", {**payment, "date": date, "amount": amount})
        assert row["period_months"] == 12 and row["date"] == date // 86400 * 86400
    client.request(recurring, 422, "POST", {**payment, "date": None, "amount": 95})
    client.request(recurring, 422, "POST", {**payment, "date": tomorrow, "period_months": 2})
    assert client.request(current)["amount"] == balance_before
    assert client.request(current + "/history") == history_before

    estimates = api + f"reports/estimates?from={today - 1}&to={tomorrow}"
    rows = client.request(estimates)["items"]
    assert [(r["id_currency"], r["day"], r["basis"], r["income"], r["expenses"], r["net"]) for r in rows] == [
        (1, today - 86400, "actual", 12, 3, 9), (1, today, "actual", 12, 3, 9),
        (1, tomorrow, "planned", 40, 18, 22), (2, tomorrow, "planned", 70, 0, 70)]
    assert client.request(estimates + f"&id_account={account}")["items"] == rows[:3]
    assert client.request(estimates + "&id_currency=2")["items"] == rows[3:]
    assert 'data-route="reports/estimates"' in client.request("/reports/estimates")

    weekday = time.gmtime(today).tm_wday
    sunday_end = today + (7 - weekday) * 86400 - 1
    income_plan = {**base, "status": 0}
    dates = (sunday_end, sunday_end + 1) if weekday != 6 else (sunday_end + 1,)
    boundaries = [client.request(api + "planned-income", 201, "POST",
                                 {**income_plan, "date": date, "amount": 1000})["id"] for date in dates]
    weekly = client.request(api + "dashboard")["weekly_estimates"]
    assert (weekly["from"], weekly["to"]) == (today, sunday_end)
    assert weekly["items"] == client.request(api + f"reports/estimates?from={today}&to={sunday_end}")["items"]
    assert rows[1] in weekly["items"]
    if weekday != 6:
        assert any(row["day"] == tomorrow and row["expenses"] == 18 for row in weekly["items"])
        assert sum(row["income"] for row in weekly["items"]) == 1122
    else:
        assert weekly["items"] == [rows[1]]
    for plan in boundaries:
        client.request(api + f"planned-income/{plan}", 204, "DELETE")

    projection = api + "reports/balance-projection"
    distribution = api + "reports/fund-distribution"
    later = tomorrow + 3 * 86400
    client.request(api + "planned-expenses", 201, "POST",
                   {**base, "id_currency": 1, "id_category": category, "amount": 45, "date": later, "status": 0})
    client.request(api + "planned-expenses", 201, "POST",
                   {**base, "id_currency": 2, "id_category": category, "amount": 99, "date": later, "status": 0})
    checking = client.request(current)["amount"]
    foreign = client.request(api + f"accounts/current/{other}")["amount"]
    saving = client.request(api + f"accounts/savings/{savings}")["amount"]
    rows = client.request(projection + f"?to={later}")["items"]
    assert [(r["id_currency"], r["day"], r["delta"], r["amount"]) for r in rows if r["id_account"] is None] == [
        (1, today, 0, checking), (1, tomorrow, 22, checking + 22), (1, later, -45, checking - 23),
        (2, today, 0, foreign + saving), (2, tomorrow, 70, foreign + saving + 70)]
    assert [(r["day"], r["amount"]) for r in rows
            if r["account_type"] == "current" and r["id_account"] == account] == [
        (today, checking), (tomorrow, checking + 22), (later, checking - 23)]
    assert [(r["day"], r["amount"]) for r in rows if r["account_type"] == "savings"] == [(today, saving)]
    assert client.request(projection + f"?id_currency=1&to={tomorrow + 86399}")["items"] == [
        row for row in rows if row["id_currency"] == 1 and row["day"] <= tomorrow]

    year = time.gmtime(tomorrow).tm_year
    leap_year = next(candidate for candidate in range(year + 2, year + 10) if calendar.isleap(candidate))
    following_leap = next(candidate for candidate in range(leap_year + 1, leap_year + 9) if calendar.isleap(candidate))
    leap_day = calendar.timegm((leap_year, 2, 29, 0, 0, 0))
    following_leap_day = calendar.timegm((following_leap, 2, 29, 0, 0, 0))
    non_leap_march = calendar.timegm((leap_year + 1, 3, 1, 0, 0, 0))
    client.request(recurring, 201, "POST", {**payment, "id_account": other, "amount": -6,
                                           "date": leap_day + 86399})
    foreign_estimates = api + f"reports/estimates?id_account={other}&id_currency=2"
    foreign_projection = projection + "?id_currency=2"
    rows = client.request(foreign_estimates + f"&from={leap_day}&to={following_leap_day}")["items"]
    assert [(r["day"], r["basis"], r["expenses"], r["net"]) for r in rows] == [
        (leap_day, "planned", -6, 6), (following_leap_day, "planned", -6, 6)]
    assert client.request(foreign_estimates + f"&from={leap_day + 1}&to={non_leap_march}")["items"] == []
    assert all(r["day"] < leap_day for r in client.request(foreign_estimates)["items"])
    assert [r["day"] for r in client.request(foreign_estimates + f"&from={leap_day}")["items"]] == [leap_day]
    assert all(r["day"] < leap_day for r in client.request(foreign_projection)["items"])
    client.request(api + "planned-income", 201, "POST", {**base, "id_account": other, "amount": 15,
                                                          "date": non_leap_march, "status": 0})
    rows = client.request(foreign_estimates)["items"]
    assert [(r["day"], r["net"]) for r in rows if r["day"] >= leap_day] == [(leap_day, 6), (non_leap_march, 15)]
    rows = client.request(foreign_projection)["items"]
    for account_id in (None, other):
        points = [r for r in rows if r["id_account"] == account_id]
        balance = [r["amount"] for r in points if r["day"] < leap_day][-1]
        assert [(r["day"], r["delta"], r["amount"]) for r in points if r["day"] >= leap_day] == [
            (leap_day, 6, balance + 6), (non_leap_march, 15, balance + 21)]

    def midnight(month, day):
        return calendar.timegm((leap_year, month, day, 0, 0, 0))

    for interval, amount in ((1, 1), (3, 10), (6, 100)):
        client.request(recurring, 201, "POST", {**payment, "id_account": other, "period_months": interval,
                                                "date": midnight(1, 31), "amount": amount})
    expected = [(midnight(1, 31), 111), (midnight(2, 29), -5), (midnight(3, 31), 1),
                (midnight(4, 30), 11), (midnight(5, 31), 1), (midnight(6, 30), 1), (midnight(7, 31), 111)]
    from_date = midnight(1, 1)
    assert [(r["day"], r["expenses"]) for r in
            client.request(foreign_estimates + f"&from={from_date}&to={midnight(7, 31)}")["items"]] == expected
    assert [(r["day"], r["delta"]) for r in client.request(foreign_projection + f"&to={midnight(7, 31)}")["items"]
            if r["id_account"] == other and r["day"] >= from_date] == [(date, -amount) for date, amount in expected]
    assert client.request(foreign_estimates + f"&from={midnight(1, 31) + 1}&to={midnight(2, 29) - 1}")["items"] == []

    client.request(projection + "?id_account=1", 422)
    client.request(distribution + "?to=0", 422)
    client.request(current, 200, "PATCH", {"amount": -5})
    assert {(r["account_type"], r["id_account"], r["id_currency"], r["amount"])
            for r in client.request(distribution)["items"]} == {
        ("current", account, 1, -5), ("current", other, 2, foreign), ("savings", savings, 2, saving)}
    client.request(current, 200, "PATCH", {"amount": checking})
    for route in ("balance-projection", "fund-distribution"):
        assert f'data-route="reports/{route}"' in client.request("/reports/" + route)


def import_categories(client, account, database):
    api = "/api/v1/"
    lookup = api + "lookups/expense-categories"
    categories = client.request(lookup)
    food = next(row["id"] for row in categories if row["label"] == "Food")
    current = api + f"accounts/current/{account}"
    opening = client.request(current)["amount"]
    history = client.request(current + "/history")
    rows = [{"name": f"Category test {i}", "date": 1700000000, "amount": 2, "category": label}
            for i, label in enumerate(["  Travel  ", "Travel", "Unselected", "Overridden", "Food", ""])]
    preview = client.request(api + "import/preview", method="POST",
                             payload={"dataset": "expenses", "id_account": account, "id_currency": 1, "rows": rows})
    assert [row.get("category") for row in preview["rows"]] == ["Travel", "Travel", "Unselected", "Overridden", "Food", None]
    assert client.request(lookup) == categories
    selected = [{"index": i, "use_source_category": True} for i in (4, 1, 0)]
    selected.append({"index": 3, "id_category": food})
    commit = {"token": preview["token"], "confirm": True, "rows": selected}
    for bad in ({"index": 0, "id_category": food}, {"index": 2, "id_category": 1000000}, 5,
                {"index": 5, "use_source_category": True}):
        client.request(api + "import/commit", 422, "POST", {**commit, "rows": selected + [bad]})
    with sqlite3.connect(database) as db:
        db.execute(f"""CREATE TRIGGER fail_category_import BEFORE INSERT ON pvl_account_history_current
                    WHEN NEW.id_account={account} AND NEW.amount={opening - 4}
                    BEGIN SELECT RAISE(ABORT,'test import rollback'); END""")
    client.request(api + "import/commit", 409, "POST", commit)
    assert client.request(lookup) == categories
    assert client.request(current + "/history") == history
    assert client.request(current)["amount"] == opening
    assert client.request(api + "expenses")["total"] == 0
    with sqlite3.connect(database) as db:
        db.execute("DROP TRIGGER fail_category_import")
    assert client.request(api + "import/commit", method="POST", payload=commit) == {"imported": 4, "skipped": 2, "failed": 0}
    updated = client.request(lookup)
    assert [row["label"] for row in updated if row not in categories] == ["Travel"]
    with sqlite3.connect(database) as db:
        expenses = db.execute("""SELECT e.name,c.name FROM pvl_expenses e
                              JOIN pvl_expenses_categories c ON c.id=e.id_category
                              WHERE e.id_account=? ORDER BY e.id""", (account,)).fetchall()
        assert expenses == [(rows[i]["name"], category) for i, category in
                            [(0, "Travel"), (1, "Travel"), (3, "Food"), (4, "Food")]]
    assert client.request(current)["amount"] == opening - 8


def backup_workflows(client, directory):
    settings = "/api/v1/settings"
    restore = settings + "/restore"
    setup_restore = "/api/v1/setup/restore"
    assert restore in client.request("/settings")
    data = client.request(settings + "/backup")
    assert client.mime == "application/vnd.sqlite3" and data.startswith(b"SQLite format 3\0")
    assert client.attachment == 'attachment; filename="pvledger-backup.sqlite"'
    saved = directory / "saved.sqlite"
    saved.write_bytes(data)
    with sqlite3.connect(saved) as db:
        verify_schema(db)
        dump = list(db.iterdump())
        assert db.execute("PRAGMA integrity_check").fetchone() == ("ok",)
        db.execute("UPDATE pvl_users SET password='pbkdf2-sha256$invalid' WHERE id_role=1")
    second = Client(client.port)
    second.login("viewer")
    second.request(settings + "/backup", 403)
    second.request(restore, 403, "POST", data)
    client.request(setup_restore, 404, "POST", data)
    client.request(restore, 403, "POST", data, csrf="wrong")
    client.request(restore, 415, "POST", {})
    client.request(settings, method="PATCH", payload={"instance_name": "After backup"})
    for invalid in (b"", b"not a database", data[:100], data[:-1], saved.read_bytes()):
        client.request(restore, 422, "POST", invalid)
        assert client.request(settings)["instance_name"] == "After backup"
    client.request(restore, 204, "POST", data)
    client.request(settings, 401)
    second.request("/api/v1/auth/me", 401)
    client.login("admin")
    assert client.request(settings)["instance_name"] == "<Local & private>"
    with sqlite3.connect(directory / "ledger.sqlite") as db:
        assert list(db.iterdump()) == dump

    with tempfile.TemporaryDirectory() as new:
        destination = Path(new)
        path, port = config(destination)
        with server(path, port) as fresh:
            form = fresh.request("/setup")
            token = re.search(r'name="csrf" value="([a-f0-9]{64})"', form)[1]
            assert setup_restore in form
            fresh.request(setup_restore, 403, "POST", data, csrf="wrong")
            fresh.request(setup_restore, 422, "POST", b"bad backup", csrf=token)
            assert fresh.request("/api/v1/system/health")["status"] == "setup"
            fresh.request(setup_restore, 204, "POST", data, csrf=token)
            fresh.request("/setup", 404)
            fresh.request(setup_restore, 404, "POST", data, csrf=token)
        with server(path, port) as restored:
            restored.login("admin")
            assert restored.request(settings)["instance_name"] == "<Local & private>"
            with sqlite3.connect(destination / "ledger.sqlite") as db:
                assert list(db.iterdump()) == dump


def exercise(directory):
    path, port = config(directory)
    database = directory / "ledger.sqlite"
    with server(path, port) as client:
        client.request("/", 303)
        client.request("/api/v1/income", 404)
        for locale, title, button in [
            ("ru_RU", "Первоначальная настройка", "Применить язык"),
            ("kk_KZ", "Бастапқы баптау", "Тілді қолдану"),
            ("de_DE", "Ersteinrichtung", "Sprache anwenden"),
        ]:
            localized = client.request("/setup?lang=" + locale)
            assert title in localized and f'<button type="submit">{button}</button>' in localized
        page = client.request("/setup")
        assert "Manage your finances privately" in page
        assert '<button type="submit">Apply language</button>' in page
        setup_token = re.search(r'name="csrf" value="([a-f0-9]{64})"', page)[1]
        fields = {"lang": "en_US", "theme": "default", "default_currency": "1",
                  "username": "admin", "password": PASSWORD, "instance_name": "<Local & private>"}
        client.request("/setup", 422, "POST", fields, form=True)
        fields["csrf"] = setup_token
        client.request("/setup", 303, "POST", fields, form=True)
        client.request("/api/v1/income", 401)
        client.request("/api/v1/reports/spending", 401)
        client.request("/setup", 404)
        client.request("/api/v1/auth/login", 403, "POST", {"username": "admin", "password": PASSWORD})
        client.login("admin")
        assert "&lt;Local &amp; private&gt;" in client.request("/")
        about = client.request("/about")
        version = client.request("/api/v1/system/version")["version"]
        assert subprocess.check_output([BINARY, "--version"], text=True).strip() == "PVLedger " + version
        assert f"<p>{version}</p>" in about and "Manage your finances privately" in about
        assert "(c) 2026 Vadim Prishlyak" in about
        new_tab = 'target="_blank" rel="noopener noreferrer"'
        assert f'<a href="mailto:pvadimr@pvadimr.com" {new_tab}>pvadimr@pvadimr.com</a>' in about
        assert f'<a href="https://pvledger.ru" {new_tab}>https://pvledger.ru</a>' in about
        source_url = "https://forge.pvadimr.com/pvledger/pvledger"
        assert f'<a href="{source_url}" {new_tab}>{source_url}</a>' in about
        assert (f'<a href="https://www.gnu.org/licenses/agpl-3.0.html" {new_tab}>'
                'GNU Affero General Public License v3.0 (AGPL-3.0-only)</a>') in about
        assert "<h2>System information</h2>" in about
        if sys.platform == "win32":
            assert re.search(r"<dd>Windows(?: build [0-9]+)?</dd>", about)
            assert "<dd>x86_64</dd>" in about or "<dd>arm64</dd>" in about
        else:
            assert f"<dd>{platform.system()} {platform.release()}</dd>" in about
            assert f"<dd>{platform.machine()}</dd>" in about
        assert re.search(r"<dt>SQLite version</dt><dd>\d+\.\d+\.\d+", about)
        assert "<dt>Database schema version</dt><dd>0.7.4</dd>" in about
        assert client.request("/assets/js/app.js").startswith('"use strict"')
        api = "/api/v1/"
        menu = client.request(api + "ui/menu")
        assert len(menu) > 10 and {"href": "/reports/spending", "label": "Spending over time", "group": "Reports"} in menu
        assert 'data-route="reports/spending"' in client.request("/reports/spending")
        assert client.request(api + "i18n/de_DE")["dashboard"] == "Übersicht"
        dashboard = client.request(api + "dashboard")
        assert dashboard["current_accounts"] == [] and "weekly_estimates" not in dashboard
        assert "password" not in client.request(api + "users/1")
        client.request(api + "banks", 403, "POST", {"name": "Blocked", "id_countries": 1}, csrf="")
        client.request(api + "banks", 409, "POST", {"name": "Bad reference", "id_countries": 99999})
        bank = client.request(api + "banks", 201, "POST", {"name": "Bank", "id_countries": 1})["id"]
        account = client.request(api + "accounts/current", 201, "POST",
                                 {"name": "Checking", "id_bank": bank, "id_currency": 1,
                                  "id_user": 1, "amount": 500.5})["id"]
        savings = client.request(api + "accounts/savings", 201, "POST",
                                 {"name": "Savings", "id_bank": bank, "id_currency": 2,
                                  "id_user": 1, "amount": 200})["id"]
        client.request(api + f"banks/{bank}", 409, "DELETE")
        client.request(api + "planned-expenses", 422, "POST",
                       {"name": "Expense", "id_account": account, "id_currency": 1, "status": 4})
        for role, username in [(2, "writer"), (3, "viewer")]:
            client.request(api + "users", 201, "POST",
                           {"username": username, "password": PASSWORD, "id_role": role})
        client.request(api + "settings", 200, "PATCH", {"lang": "de_DE"})
        assert "Übersicht" in client.request("/")
        client.request(api + "settings", 200, "PATCH", {"lang": "en_US"})
        assert '<option value="dark">Dark</option>' in client.request("/settings")
        client.request(api + "settings", 200, "PATCH", {"theme": "dark", "default_currency": 2})
        assert client.request(api + "auth/me")["default_currency"] == 2
        dark_css = client.request("/assets/theme.css")
        assert "color-scheme: dark" in dark_css and ".form-panel" in dark_css
        plugins = client.request(api + "plugins")
        sample = next(plugin for plugin in plugins if plugin["path"] == "example.sample")
        client.request("/plugins/example.sample", 404)
        client.request(api + f"plugins/{sample['id']}/enable", method="POST")
        assert "local PVLedger plugin" in client.request("/plugins/example.sample")
        client.request(api + f"plugins/{sample['id']}/disable", method="POST")
        client.request("/plugins/example.sample", 404)
        loan = next(plugin for plugin in plugins if plugin["path"] == "loan_calculator")
        weekly = next(plugin for plugin in plugins if plugin["path"] == "weekly_estimates")
        assert all(plugin["available"] and plugin["enabled"] == 0 for plugin in (loan, weekly))
        client.request("/plugins/loan_calculator", 404)
        client.request(api + f"plugins/{loan['id']}/enable", method="POST")
        client.request(api + f"plugins/{weekly['id']}/enable", method="POST")
        menu = client.request(api + "ui/menu")
        assert {"href": "/plugins/loan_calculator", "label": "Loan calculator", "group": "Plugins"} in menu
        assert all(item["href"] != "/plugins/weekly_estimates" for item in menu)
        assert 'data-route="plugins/loan_calculator"' in client.request("/plugins/loan_calculator")
        assert "export function loanCalculator" in client.request("/assets/js/loan-calculator.js")
        client.request("/plugins/weekly_estimates", 404)
        with sqlite3.connect(database) as db:
            db.execute("PRAGMA foreign_keys=ON")
            verify_schema(db)
            assert db.execute("SELECT count(*) FROM pvl_settings").fetchone() == (1,)
            for name in ("pvl_income", "pvl_income_planned"):
                row = {"id_account": account, "name": "Income", "amount": 123.25, "date": 1_700_000_000}
                if name == "pvl_income_planned":
                    row["status"] = 17
                db.execute(f"INSERT INTO {name}({','.join(row)}) VALUES({','.join('?' for _ in row)})",
                           tuple(row.values()))
                for key in row:
                    try:
                        db.execute(f"UPDATE {name} SET {key}=NULL")
                    except sqlite3.IntegrityError:
                        continue
                    raise AssertionError(f"{name}.{key} allowed NULL")
            db.executemany("INSERT INTO pvl_account_history_current(id_account,date,amount) VALUES (?,?,?)",
                           [(account, 1_700_000_000, 220.5), (account, 1_700_000_000, 221)])
            db.execute("INSERT INTO pvl_account_history_savings(id_account,date,amount) VALUES (?,?,?)",
                       (savings, 1_700_000_001, 900))
        for route in ("income", "planned-income"):
            query = f"?id_account={account}&from=1700000000"
            planned = route == "planned-income"
            if planned:
                query += "&status=17"
            else:
                client.request(api + route + query + "&status=17", 422)
            result = client.request(api + route + query)
            assert result["total"] == 1
            assert ("status" in result["items"][0]) == planned
            assert ("status" in {field["name"] for field in result["fields"]}) == planned
            assert result["writable"]
            assert result["items"][0]["date"] == 1_700_000_000
            legacy = result["items"][0]
            updated = client.request(api + route + f"/{legacy['id']}", 200, "PATCH", {"description": "Legacy record"})
            assert updated.get("status") == (17 if planned else None)
            entry = {"id_account": account, "name": "Salary", "amount": 42.75, "date": 1735689600}
            if planned:
                entry["status"] = 0
            for key in entry:
                client.request(api + route, 422, "POST", {k: v for k, v in entry.items() if k != key})
            client.request(api + route, 422, "POST", {**entry, "status": 4})
            created = client.request(api + route, 201, "POST", entry)
            assert all(created[key] == value for key, value in entry.items())
            detail = api + route + f"/{created['id']}"
            if planned:
                assert client.request(detail, 200, "PATCH", {"status": 2})["status"] == 2
            else:
                client.request(detail, 422, "PATCH", {"status": 2})
            client.request(detail, 204, "DELETE")
        # Both a direct SQL actual income insert and the API insert posted once.
        assert client.request(api + f"accounts/current/{account}")["amount"] == 666.5
        assert [r["amount"] for r in client.request(api + f"accounts/current/{account}/history")["items"]] == [
            666.5, 623.75, 221, 220.5]
        assert client.request(api + f"accounts/savings/{savings}/history")["items"][0]["amount"] == 900
        data_workflows(client, account, savings, database)
        for kind, parent in [("current", account), ("savings", savings)]:
            target = api + f"accounts/{kind}/{parent}"
            earlier = client.request(target + "/history")["items"]
            start = int(time.time())
            client.request(target, 200, "PATCH", {"amount": 91.25})
            client.request(target, 200, "PATCH", {"amount": 91.25, "description": "Reviewed"})
            client.request(target, 422, "PATCH", {"amount": None})
            if kind == "current":
                client.request(api + "income", 201, "POST",
                               {"id_account": parent, "name": "Zero", "date": 0, "amount": 0})
            rows = client.request(target + "/history")["items"]
            assert rows[1:] == earlier
            assert rows[0]["id_account"] == parent and rows[0]["amount"] == client.request(target)["amount"] == 91.25
            assert start <= rows[0]["date"] <= int(time.time())
        client.request(api + "auth/logout", method="POST")
        client.request(api + "auth/me", 401)
        client.login("viewer")
        client.request(api + f"plugins/{weekly['id']}/disable", 403, "POST")
        assert 'data-route="plugins/loan_calculator"' in client.request("/plugins/loan_calculator")
        assert client.request(api + "dashboard")["weekly_estimates"]["items"] == []
        assert client.request(api + "lookups/accounts/current") == []
        assert client.request(api + "lookups/users") == [{"id": 3, "label": "viewer"}]
        assert client.request(api + "reports/balances")["items"] == []
        assert client.request(api + "reports/expense-categories")["items"] == []
        assert client.request(api + "reports/planned-vs-actual?from=0&to=3600")["items"] == []
        assert client.request(api + "reports/estimates")["items"] == []
        assert client.request(api + "reports/balance-projection")["items"] == []
        assert client.request(api + "reports/fund-distribution")["items"] == []
        assert client.request(api + f"reports/estimates?id_account={account}")["items"] == []
        for fmt in ("ods", "xlsx"):
            assert client.request(api + "export/preview", method="POST",
                                  payload={"dataset": "expenses", "format": fmt})["total"] == 0
        assert client.request(api + f"reports/spending?id_account={account}")["items"] == []
        assert client.request(api + "export/preview", method="POST", payload={"dataset": "income"})["total"] == 0
        client.request(api + "import/preview", 403, "POST", {})
        client.request("/data/import", 403)
        assert client.request(api + "income")["total"] == 0
        client.request(api + "income", 403, "POST", {"id_account": account})
        client.request(api + f"accounts/current/{account}/history", 404)
        client.request(api + "banks", 403, "POST", {"name": "Viewer", "id_countries": 1})
        client.login("writer")
        client.request(api + "import/preview", 422, "POST", {"dataset": "expenses", "id_account": account,
                       "id_currency": 1, "id_category": 1, "rows": []})
        client.request(api + "settings", 403, "PATCH", {"lang": "ru_RU"})
        client.request(api + "income/1", 404)
        client.request(api + "debts", 422, "POST", {"name": "Other account", "id_account": account})
        owned_account = client.request(api + "accounts/current", 201, "POST",
                                       {"name": "Owned by writer", "id_bank": bank, "id_currency": 1})["id"]
        owned = api + f"accounts/current/{owned_account}"
        entry = {"id_account": owned_account, "name": "Owned income", "amount": 30, "date": 0}
        assert client.request(api + "income", 422, "POST", entry)["error"]["code"] == "opening_balance_required"
        client.request(owned, 200, "PATCH", {"amount": 0})
        for route in ("income", "planned-income"):
            payload = {**entry, "status": 1} if route == "planned-income" else entry
            client.request(api + route, 422, "POST", {**payload, "id_account": account})
            client.request(api + route, 201, "POST", payload)
        assert [r["amount"] for r in client.request(owned + "/history")["items"]] == [30, 0]
        owned_rows = client.request(api + "reports/estimates")["items"]
        assert owned_rows == [{"id_currency": 1, "currency": "AED", "day": 0,
                               "basis": "actual", "income": 30, "expenses": 0, "net": 30}]
        assert [(r["id_account"], r["amount"]) for r in client.request(api + "reports/balance-projection")["items"]] == [
            (None, 30), (owned_account, 30)]
        assert [r["id_account"] for r in client.request(api + "reports/fund-distribution")["items"]] == [owned_account]

    with server(path, port) as client:
        client.login("admin")
        assert client.request("/api/v1/settings")["instance_name"] == "<Local & private>"
        assert client.request("/api/v1/settings")["theme"] == "dark"
        assert client.request("/api/v1/accounts/current")["total"] == 3
        assert client.request(owned)["amount"] == 30
        assert client.request(owned + "/history")["total"] == 2
        both = client.request(api + "reports/estimates?from=0&to=3600&id_currency=1")["items"]
        assert len(both) == 1 and both[0]["income"] == 30 and both[0]["expenses"] == 0
        assert "weekly_estimates" in client.request(api + "dashboard")
        assert "Loan calculator" in client.request("/plugins/loan_calculator")
        client.request(api + f"plugins/{weekly['id']}/disable", method="POST")
        client.request(api + f"plugins/{loan['id']}/disable", method="POST")
        assert "weekly_estimates" not in client.request(api + "dashboard")
        assert all(item["href"] != "/plugins/loan_calculator" for item in client.request(api + "ui/menu"))
        client.request("/plugins/loan_calculator", 404)
        with sqlite3.connect(database) as db:
            verify_schema(db)
        backup_workflows(client, directory)
        client.login("writer")
        import_categories(client, owned_account, database)


def migration(directory, version, blocked=False):
    path, port = config(directory)
    database = directory / "ledger.sqlite"
    with sqlite3.connect(database) as db:
        schema = SCHEMA.replace(", id_category INTEGER REFERENCES pvl_income_categories (id)", "")
        schema = schema.replace(", id_category INTEGER REFERENCES pvl_expenses_categories (id) NOT NULL);", ");")
        schema = schema.replace(", period_months INTEGER NOT NULL DEFAULT 12 CHECK (period_months IN (1, 3, 6, 12))", "")
        if version != "0.7.3":
            schema = schema.replace(
                "amount REAL NOT NULL, name TEXT NOT NULL, description TEXT, date INTEGER NOT NULL",
                "amount REAL NOT NULL, name TEXT NOT NULL, status INTEGER NOT NULL, description TEXT, date INTEGER NOT NULL", 1)
        db.executescript(schema)
        db.execute("DROP TABLE pvl_income_categories")
        if version not in {"0.7.2", "0.7.3"}:
            for name, in db.execute("SELECT name FROM sqlite_schema WHERE type='trigger'").fetchall():
                db.execute(f"DROP TRIGGER {name}")
        db.execute("PRAGMA foreign_keys=OFF")
        db.execute("INSERT INTO pvl_users(id,username,password,id_role) VALUES(1,'admin',?,1)",
                   (hashlib.sha256(PASSWORD.encode()).hexdigest(),))
        db.execute("INSERT INTO pvl_settings(id,db_version,instance_name) VALUES(1,?,'Legacy ledger')", (version,))
        db.execute("INSERT INTO pvl_banks(id,name,id_countries) VALUES (1,'Legacy bank',1)")
        db.execute("INSERT INTO pvl_accounts_current(id,id_bank,id_user,id_currency,name,amount) "
                   "VALUES(1,1,1,1,'Legacy current',?)", (21 if version in {"0.7.2", "0.7.3"} else 33,))
        db.execute("INSERT INTO pvl_account_history_current(id,id_account,date,amount) VALUES (7,1,100,10.5)")
        if version in {"0.7.1", "0.7.2", "0.7.3"}:
            db.execute("INSERT INTO pvl_income(id,id_account,name,amount,date" +
                       (",status) VALUES(5,1,'Existing income',12,100,1)" if version != "0.7.3"
                        else ") VALUES(5,1,'Existing income',12,100)"))
            db.execute("UPDATE sqlite_sequence SET seq=19 WHERE name='pvl_income'")
            db.execute("INSERT INTO pvl_income_planned(id_account,name,amount,status,date) VALUES(1,'Existing plan',14,2,100)")
        if version == "0.7.3":
            db.execute("INSERT INTO pvl_expenses_categories(id,name) VALUES(7,'Household')")
            db.execute("INSERT INTO pvl_expenses_planned(id,id_account,id_currency,name,amount,date,status) "
                       "VALUES(2,1,1,'Existing expense plan',8,100,2)")
            db.execute("UPDATE sqlite_sequence SET seq=30 WHERE name='pvl_expenses_planned'")
            db.executemany("INSERT INTO pvl_expenses_recurring(id_account,id_category,name,date,amount) "
                           "VALUES(1,7,'Legacy repeat',?,17)", [(-1,), (None,), (253402300800,)])
        if version in {"0.5", "0.6", "0.6.1"}:
            db.execute("DROP TABLE pvl_income")
            db.execute("DROP TABLE pvl_income_planned")
        if version == "0.5":
            db.execute("DROP TABLE pvl_account_history_current")
            db.execute("DROP TABLE pvl_account_history_savings")
        if version == "0.6":
            db.execute("DROP TABLE pvl_account_history_current")
            db.execute("CREATE TABLE pvl_account_history_current (id INTEGER PRIMARY KEY AUTOINCREMENT, "
                       "id_account INTEGER REFERENCES pvl_accounts_current(id), date INTEGER NOT NULL, amount REAL NOT NULL)")
            db.execute("INSERT INTO pvl_account_history_current(id,id_account,date,amount) VALUES (7,?,100,10.5)",
                       (None if blocked else 1,))
        if version == "0.7":
            for table in ("pvl_income", "pvl_income_planned"):
                db.execute(f"ALTER TABLE {table} DROP COLUMN date")
            if blocked:
                db.execute("INSERT INTO pvl_income_planned(id_account,name,amount,status) VALUES(1,'Legacy',14,9)")
    if blocked:
        failure = subprocess.run([BINARY, "-c", path], capture_output=True, text=True, timeout=5)
        assert failure.returncode != 0 and "Migration blocked:" in failure.stderr, failure.stderr
        with sqlite3.connect(database) as db:
            assert db.execute("SELECT db_version FROM pvl_settings").fetchone() == (version,)
            if version == "0.7":
                assert db.execute("SELECT name,amount FROM pvl_income_planned").fetchone() == ("Legacy", 14)
                assert not any(row[1] == "date" for row in db.execute("PRAGMA table_info(pvl_income)"))
            else:
                assert db.execute("SELECT id_account,amount FROM pvl_account_history_current").fetchone() == (None, 10.5)
    else:
        with server(path, port) as client:
            client.login("admin")
            assert client.request("/api/v1/settings")["db_version"] == "0.7.4"
            assert client.request("/api/v1/accounts/current/1")["amount"] == 33
            history = client.request("/api/v1/accounts/current/1/history")
            if version != "0.5":
                assert history["total"] == (2 if version in {"0.7.2", "0.7.3"} else 1)
                assert history["items"][-1]["id"] == 7 and history["items"][-1]["amount"] == 10.5
            if version in {"0.7.1", "0.7.2", "0.7.3"}:
                old = client.request("/api/v1/income/5")
                assert old["name"] == "Existing income" and old["amount"] == 12 and "status" not in old
                assert client.request("/api/v1/planned-income/1")["status"] == 2
                created = client.request("/api/v1/income", 201, "POST",
                                         {"id_account": 1, "name": "New", "amount": 12, "date": 100})
                assert created["id"] == 20
                assert client.request("/api/v1/accounts/current/1/history")["items"][0]["amount"] == 45
                backup, = directory.glob("*.backup")
                client.request("/api/v1/settings/restore", 204, "POST", backup.read_bytes())
                client.login("admin")
                assert client.request("/api/v1/settings")["db_version"] == "0.7.4"
                assert client.request("/api/v1/income")["total"] == 1
                assert client.request("/api/v1/accounts/current/1")["amount"] == 33
            if version == "0.7.3":
                existing = client.request("/api/v1/planned-expenses/2")
                assert (existing["name"], existing["amount"], existing["status"], existing["date"]) == (
                    "Existing expense plan", 8, 2, 100)
                assert client.request(f"/api/v1/expense-categories/{existing['id_category']}")["name"] == "Uncategorized"
                new = client.request("/api/v1/planned-expenses", 201, "POST",
                                     {**{key: existing[key] for key in ("id_account", "id_currency", "id_category")},
                                      "name": "New expense plan"})
                assert new["id"] == 31
                occurrences = client.request("/api/v1/recurring-expenses")["items"]
                assert [(r["date"], r["period_months"]) for r in occurrences] == [(-86400, 12), (None, 12), (None, 12)]
                assert client.request("/api/v1/income/5")["id_category"] is None
            with sqlite3.connect(database) as db:
                verify_schema(db)
                assert db.execute("SELECT password FROM pvl_users").fetchone()[0].startswith("pbkdf2-sha256$")
    backup, = list(directory.glob("*.backup"))
    with sqlite3.connect(backup) as db:
        assert db.execute("PRAGMA integrity_check").fetchone() == ("ok",)
        assert db.execute("SELECT db_version FROM pvl_settings").fetchone() == (version,)


with tempfile.TemporaryDirectory() as temporary:
    exercise(Path(temporary))
with tempfile.TemporaryDirectory() as temporary:
    directory = Path(temporary)
    database = directory / "ledger.sqlite"
    shutil.copyfile(ROOT / "db/pvledger.db", database)
    path, port = config(directory)
    with server(path, port) as client:
        assert client.request("/api/v1/system/health")["status"] == "setup"
        with sqlite3.connect(database) as db:
            verify_schema(db)
            for table in ("pvl_income", "pvl_income_planned"):
                date = next(field for field in db.execute(f"PRAGMA table_info({table})") if field[1] == "date")
                assert date[2:4] == ("INTEGER", 1)
            assert db.execute("SELECT count(*) FROM pvl_settings").fetchone() == (0,)
for version, blocked in [("0.5", False), ("0.6", False), ("0.6", True),
                         ("0.6.1", False), ("0.7", False), ("0.7", True), ("0.7.1", False), ("0.7.2", False),
                         ("0.7.3", False)]:
    with tempfile.TemporaryDirectory() as temporary:
        migration(Path(temporary), version, blocked)
