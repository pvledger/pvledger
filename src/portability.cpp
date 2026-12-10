#include "portability.hpp"
#include <algorithm>
#include <charconv>
#include <cmath>
#include <cstdio>
#include <ctime>
#include <set>

namespace pvl {
std::string labelFor(const std::string& table, const std::string& alias) {
    const auto col = alias + ".";
    if (table == "pvl_users")
        return "COALESCE(NULLIF(trim(" + col + "displayname),''),NULLIF(trim(" + col +
               "username),''),'User #'||" + col + "id)";
    if (table == "pvl_countries" || table == "pvl_currencies")
        return "COALESCE(NULLIF(" + col + "name,'')," + col + "iso,'#'||" + col +
               "id)||CASE WHEN " + col + "iso IS NULL OR " + col + "name IS NULL THEN '' ELSE ' ('||" +
               col + "iso||')' END";
    return col + "name";
}

namespace {
constexpr unsigned batchLimit = 500;
constexpr int resultLimit = 5000;

void require(bool condition, const char* key = "invalid_input") {
    if (!condition) throw Error(422, key);
}
const Resource& resourceFor(const std::string& route) {
    for (const auto& resource : resources)
        if (route == resource.route) return resource;
    throw Error(404, "not_found");
}
struct Dataset {
    std::string table, parent, account, currency;
    bool dates = false, statuses = false;
};

Dataset datasetFor(const std::string& name) {
    if (name == "history/current" || name == "history/savings") {
        const auto kind = name.substr(8);
        return {"pvl_account_history_" + kind, "pvl_accounts_" + kind, "e.id_account", "a.id_currency", true};
    }
    const auto& resource = resourceFor(name);
    if (name == "users" || name == "roles") throw Error(403, "forbidden");
    Dataset dataset{resource.table, "", "", ""};
    const std::string owner = resource.owner;
    if (owner == "id_user") {
        dataset.account = "e.id";
        dataset.currency = "e.id_currency";
    } else if (owner == "id_account") {
        dataset.parent = "pvl_accounts_current";
        dataset.account = "e.id_account";
        dataset.dates = true;
        dataset.currency = name == "expenses" || name == "planned-expenses" ? "e.id_currency" : "a.id_currency";
        dataset.statuses = name == "planned-income" || name == "planned-expenses";
    }
    return dataset;
}
struct Selection {
    std::string from, condition;
    std::vector<Value> args;
    void filter(const std::string& expression, const Value& value) {
        condition += (condition.empty() ? " WHERE " : " AND ") + expression;
        args.push_back(value);
    }
};
Selection selectData(const Dataset& dataset, const Params& params, int role, Json::Int64 user) {
    Selection query{" FROM " + dataset.table + " e", "", {}};
    if (!dataset.parent.empty()) query.from += " JOIN " + dataset.parent + " a ON a.id=e.id_account";
    if (role != 1 && !dataset.account.empty())
        query.filter(dataset.parent.empty() ? "e.id_user=?" : "a.id_user=?", user);
    for (const auto& [key, text] : params) {
        const Json::Int64 value = integer(text);
        if (key == "from" || key == "to") {
            require(dataset.dates && value >= -62135596800LL && value <= 253402300799LL);
            query.filter(key == "from" ? "e.date>=?" : "e.date<=?", value);
        } else if (key == "status" && dataset.statuses) query.filter("e.status=?", value);
        else if (key == "id_account" && !dataset.account.empty() && value > 0) query.filter(dataset.account + "=?", value);
        else if (key == "id_currency" && !dataset.currency.empty() && value > 0) query.filter(dataset.currency + "=?", value);
        else throw Error(422, "invalid_input");
    }
    if (params.count("from") && params.count("to")) require(integer(params.at("from")) <= integer(params.at("to")));
    return query;
}
Value limitedQuery(Repository& db, const std::string& sql, const std::vector<Value>& args) {
    auto rows = db.query(sql + " LIMIT " + std::to_string(resultLimit + 1), args);
    require(rows.size() <= resultLimit, "narrow_filters");
    return rows;
}
std::string csvCell(const Value& value) {
    if (value.isNull()) return "";
    if (!value.isString()) return json(value);
    std::string text = value.asString();
    const auto first = text.find_first_not_of(" \t\r\n");
    if ((!text.empty() && (text[0] == '\t' || text[0] == '\r' || text[0] == '\n')) ||
        (first != std::string::npos && std::string("=+-@").find(text[first]) != std::string::npos))
        text.insert(0, "'");
    std::string out = "\"";
    for (char c : text) {
        if (c == '"') out += '"';
        out += c;
    }
    return out + '"';
}

std::string exportDate(const Value& value, const char* format) {
    const auto seconds = static_cast<std::time_t>(value.asInt64());
    std::tm utc{};
    char date[32];
#ifdef _WIN32
    // The Windows CRT only accepts a subset of the supported years. Shift by
    // Gregorian 400-year cycles and expand the year before calling strftime.
    require(seconds >= -62135596800LL && seconds <= 253402300799LL);
    constexpr std::time_t cycle = 146097LL * 86400;
    constexpr std::time_t year2000 = 946684800;
    const auto offset = seconds - year2000;
    const auto cycles = offset / cycle - (offset % cycle < 0 ? 1 : 0);
    const auto normalized = seconds - cycles * cycle;
    require(gmtime_s(&utc, &normalized) == 0);
    char year[5];
    std::snprintf(year, sizeof(year), "%04d", utc.tm_year + 1900 + static_cast<int>(cycles) * 400);
    std::string expanded(format);
    expanded.replace(expanded.find("%04Y"), 4, year);
    require(std::strftime(date, sizeof(date), expanded.c_str(), &utc));
#else
    require(gmtime_r(&seconds, &utc) && std::strftime(date, sizeof(date), format, &utc));
#endif
    return date;
}

std::string exportAmount(double value) {
    char buffer[400];
    const auto output = std::to_chars(buffer, buffer + sizeof(buffer), value, std::chars_format::fixed);
    require(output.ec == std::errc{});
    return {buffer, output.ptr};
}

std::string exportText(const Value& value, std::size_t limit = std::string::npos) {
    std::string out;
    for (const unsigned char ch : value.asString()) {
        if ((ch & 0xc0) != 0x80) {
            if (!limit) break;
            --limit;
        }
        out += ch < 32 ? ' ' : static_cast<char>(ch);
    }
    return out;
}

Response transactionExport(Repository& db, const std::string& name, const Dataset& source,
                           const Selection& query, const std::string& format, bool download) {
    const auto clauses = query.from + " JOIN pvl_currencies c ON c.id=" + source.currency + query.condition;
    const auto summary = db.query("SELECT COUNT(*) AS n,COUNT(DISTINCT a.id) AS accounts,"
        "COUNT(DISTINCT c.id) AS currencies,MIN(c.iso) AS iso,MIN(e.date) AS first,MAX(e.date) AS last,"
        "MIN(a.id) AS account,MIN(a.amount) AS balance,MIN(a.id_currency) AS account_currency,"
        "MIN(c.id) AS currency,COUNT(CASE WHEN typeof(e.date)='integer' AND e.date BETWEEN -62135596800 AND 253402300799"
        " AND abs(e.amount)<=1.7976931348623157e308 THEN 1 END) AS valid" + clauses, query.args)[0];
    const auto count = summary["n"].asInt64();
    require(count > 0, "export_no_transactions");
    require(summary["accounts"].asInt() == 1 && summary["currencies"].asInt() == 1, "export_single_scope");
    require(summary["valid"].asInt64() == count, "export_incomplete_transactions");
    const bool qif = format == "qif";
    const auto iso = summary["iso"].asString();
    require(qif || (iso.size() == 3 && iso.find_first_not_of("ABCDEFGHIJKLMNOPQRSTUVWXYZ") == std::string::npos),
            "currency_missing");
    const auto select = "SELECT e.id,e.date,e.name,e.description,e.amount,c.iso AS currency" +
        clauses + " ORDER BY e.date,e.id";
    if (!download) {
        Value output;
        for (const auto key : {"date", "name", "description", "amount", "currency"}) output["columns"].append(key);
        output["total"] = count;
        output["limit"] = resultLimit;
        output["items"] = db.query(select + " LIMIT 10", query.args);
        if (name == "expenses")
            for (auto& row : output["items"]) row["amount"] = -row["amount"].asDouble();
        return {200, "application/json; charset=utf-8", json(output)};
    }
    require(count <= resultLimit, "narrow_filters");
    std::string body = "!Type:Bank\r\n";
    constexpr const char* ofxDate = "%04Y%m%d%H%M%S";
    const Value now = Json::Int64(std::time(nullptr));
    constexpr const char* ok = "<STATUS><CODE>0</CODE><SEVERITY>INFO</SEVERITY></STATUS>";
    if (!qif) {
        body = "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\r\n"
               "<?OFX OFXHEADER=\"200\" VERSION=\"220\" SECURITY=\"NONE\" OLDFILEUID=\"NONE\" NEWFILEUID=\"NONE\"?>\r\n"
               "<OFX><SIGNONMSGSRSV1><SONRS>";
        body += std::string(ok) + "<DTSERVER>" + exportDate(now, ofxDate) + "</DTSERVER>"
                "<LANGUAGE>ENG</LANGUAGE></SONRS></SIGNONMSGSRSV1>\r\n"
                "<BANKMSGSRSV1><STMTTRNRS><TRNUID>0</TRNUID>" + ok + "<STMTRS><CURDEF>" + iso +
                "</CURDEF><BANKACCTFROM><BANKID>PVLedger</BANKID><ACCTID>P" + summary["account"].asString() +
                "</ACCTID><ACCTTYPE>CHECKING</ACCTTYPE></BANKACCTFROM><BANKTRANLIST><DTSTART>" +
                exportDate(summary["first"], ofxDate) + "</DTSTART><DTEND>" +
                exportDate(summary["last"], ofxDate) + "</DTEND>\r\n";
    }
    for (const auto& row : limitedQuery(db, select, query.args)) {
        const double amount = row["amount"].asDouble() * (name == "expenses" ? -1 : 1);
        const auto payee = exportText(row["name"], qif ? std::string::npos : 32);
        const auto memo = exportText(row["description"], qif ? std::string::npos : 255);
        if (qif) {
            body += "D" + exportDate(row["date"], "%m/%d/%04Y") + "\r\nT" + exportAmount(amount) +
                    "\r\nP" + payee + "\r\n";
            if (!memo.empty()) body += "M" + memo + "\r\n";
            body += "^\r\n";
        } else {
            body += std::string("<STMTTRN><TRNTYPE>") + (amount < 0 ? "DEBIT" : "CREDIT") +
                    "</TRNTYPE><DTPOSTED>" + exportDate(row["date"], ofxDate) + "</DTPOSTED><TRNAMT>" +
                    exportAmount(amount) + "</TRNAMT><FITID>pvledger-" + name + "-" +
                    row["id"].asString() + "</FITID><NAME>" + escape(payee) + "</NAME>";
            const auto extendedName = exportText(row["name"], 100);
            if (extendedName != payee) body += "<EXTDNAME>" + escape(extendedName) + "</EXTDNAME>";
            if (!memo.empty()) body += "<MEMO>" + escape(memo) + "</MEMO>";
            body += "</STMTTRN>\r\n";
        }
        require(body.size() <= 8 * 1024 * 1024, "narrow_filters");
    }
    if (!qif) {
        body += "</BANKTRANLIST>";
        if (summary["currency"] == summary["account_currency"] && summary["balance"].isNumeric() &&
            std::isfinite(summary["balance"].asDouble()))
            body += "<LEDGERBAL><BALAMT>" + exportAmount(summary["balance"].asDouble()) +
                    "</BALAMT><DTASOF>" + exportDate(now, ofxDate) + "</DTASOF></LEDGERBAL>";
        body += "</STMTRS></STMTTRNRS></BANKMSGSRSV1></OFX>\r\n";
    }
    const auto type = qif ? "application/qif" : format == "qfx" ? "application/vnd.intu.qfx" : "application/x-ofx";
    Response result(200, type, std::move(body));
    result.filename = "pvledger-" + name + "." + format;
    return result;
}
Json::Int64 positiveId(const Value& value) {
    require(value.isIntegral() && value.isInt64() && value.asInt64() > 0);
    return value.asInt64();
}
Value validateMapping(Repository& db, const Value& mapping, int role, Json::Int64 user) {
    auto account = positiveId(mapping["id_account"]);
    auto currency = positiveId(mapping["id_currency"]);
    const auto accounts = db.query("SELECT id_currency,amount FROM pvl_accounts_current WHERE id=? AND (?=1 OR id_user=?)",
                                   {account, role, user});
    require(!accounts.empty(), "invalid_reference");
    require(accounts[0]["id_currency"].asInt64() == currency, "posting_currency_mismatch");
    require(!accounts[0]["amount"].isNull(), "opening_balance_required");
    const auto currencies = db.query("SELECT iso FROM pvl_currencies WHERE id=?", {currency});
    require(!currencies.empty(), "invalid_reference");
    return currencies[0]["iso"];
}
void validateCategory(Repository& db, const Value& category) {
    require(!db.query("SELECT id FROM pvl_expenses_categories WHERE id=?", {positiveId(category)}).empty(),
            "invalid_reference");
}
bool duplicateExpense(Repository& db, const Value& mapping, const Value& row) {
    return !db.query("SELECT id FROM pvl_expenses WHERE id_account=? AND id_currency=? AND date=? AND amount=? AND name=? LIMIT 1",
                     {mapping["id_account"], mapping["id_currency"], row["date"], row["amount"], row["name"]}).empty();
}
bool validText(const Value& value, unsigned limit, bool required) {
    if (value.isNull()) return !required;
    if (!value.isString()) return false;
    const auto text = value.asString();
    return text.size() <= limit && text.find('\0') == std::string::npos &&
           (!required || text.find_first_not_of(" \n\r\t") != std::string::npos);
}
}

Value lookup(Repository& db, const std::string& route, int role, Json::Int64 user, int page) {
    const auto& target = resourceFor(route);
    static const std::set<std::string> allowed{"accounts/current", "accounts/savings", "accounts/credit", "banks",
                                        "countries", "currencies", "expense-categories", "income-categories", "users", "roles"};
    if (!allowed.count(route)) throw Error(404, "not_found");
    if (route == "roles" && role != 1) throw Error(403, "forbidden");
    Selection query{" FROM " + std::string(target.table) + " e", "", {}};
    if (role != 1 && route == "users") query.filter("e.id=?", user);
    if (role != 1 && std::string(target.owner) == "id_user") query.filter("e.id_user=?", user);
    query.args.emplace_back((page - 1) * 100);
    return db.query("SELECT e.id," + labelFor(target.table, "e") + " AS label" + query.from + query.condition +
                    " ORDER BY label COLLATE NOCASE,e.id LIMIT 100 OFFSET ?", query.args);
}

static constexpr char reportClock[] = R"sql(WITH RECURSIVE
    today(day) AS (SELECT CAST(strftime('%s','now','start of day') AS INTEGER)))sql";

static std::string recurringSchedule(const std::string& source) {
    // Both reports supply scoped recurring rows and dated entries for the same window.
    return ", recurring_source AS (" + source + R"sql(),
        recurrence_start(day,through) AS (
            SELECT MAX(day+86400,COALESCE(?,day+86400)),? FROM today
        ),
        recurrence_window(first_day,last_day) AS (
            SELECT start.day,COALESCE(start.through,MAX(
                COALESCE(CAST(strftime('%s',start.day,'unixepoch','+1 year','-1 second') AS INTEGER),253402300799),
                COALESCE((SELECT MAX(date) FROM dated_entries WHERE date BETWEEN start.day AND 253402300799),start.day)
            )) FROM recurrence_start start
        ),
        window_months AS (
            SELECT strftime('%Y',first_day,'unixepoch')*12 + strftime('%m',first_day,'unixepoch')-1 AS first_month,
                   strftime('%Y',last_day,'unixepoch')*12 + strftime('%m',last_day,'unixepoch')-1 AS last_month
            FROM recurrence_window
            WHERE first_day<=last_day
        ),
        recurring_expenses AS (
            SELECT id_account,id_currency,amount,period_months,
                   CAST(strftime('%d',date,'unixepoch') AS INTEGER) AS anchor_day,
                   strftime('%Y',date,'unixepoch')*12 + strftime('%m',date,'unixepoch')-1 AS start_month
            FROM recurring_source
            WHERE typeof(date)='integer' AND date BETWEEN -62135596800 AND 253402300799
                  AND typeof(amount) IN ('integer','real') AND abs(amount)<=1.7976931348623157e308
                  AND period_months IN (1,3,6,12)
        ),
        recurring_months(id_account,id_currency,amount,period_months,anchor_day,month,last_month) AS (
            SELECT id_account,id_currency,amount,period_months,anchor_day,
                   start_month + MAX(0,(first_month-start_month)/period_months)*period_months,last_month
            FROM recurring_expenses CROSS JOIN window_months WHERE start_month<=last_month
            UNION ALL
            SELECT id_account,id_currency,amount,period_months,anchor_day,month+period_months,last_month
            FROM recurring_months WHERE month+period_months<=last_month
        ),
        month_dates AS (
            SELECT *,printf('%04d-%02d-01',month/12,month%12+1) AS month_start FROM recurring_months
        ),
        month_lengths AS (
            SELECT *,COALESCE(CAST(strftime('%d',month_start,'+1 month','-1 day') AS INTEGER),31) AS days
            FROM month_dates
        ),
        recurring_dates AS (
            SELECT id_account,id_currency,amount,
                   CAST(strftime('%s',month_start) AS INTEGER)+(MIN(anchor_day,days)-1)*86400 AS date
            FROM month_lengths
            WHERE period_months<>12 OR anchor_day<=days
        ),
        occurrences AS (
            SELECT e.id_account,e.id_currency,e.amount,e.date
            FROM recurring_dates e CROSS JOIN recurrence_window
            WHERE e.date BETWEEN first_day AND last_day
        ))sql";
}

static constexpr Json::Int64 secondsPerDay = 86400;

static Json::Int64 currentUtcDay() {
    return std::time(nullptr) / secondsPerDay * secondsPerDay;
}

static Value estimates(Repository& db, const Params& filters, int role, Json::Int64 user, Json::Int64 today,
                       bool limitResults = true) {
    std::string entries;
    std::vector<Value> args{today};
    for (const std::string name : {"income", "expenses", "planned-income", "planned-expenses"}) {
        const bool planned = name.rfind("planned-", 0) == 0;
        const bool income = name == "income" || name == "planned-income";
        auto source = datasetFor(name);
        source.statuses = false;
        auto query = selectData(source, filters, role, user);
        if (!entries.empty()) entries += " UNION ALL ";
        entries += "SELECT " + source.currency + " AS id_currency,e.date," +
                   (planned ? "'planned'" : "'actual'") + " AS basis," +
                   (income ? "e.amount AS income,0 AS expenses" : "0 AS income,e.amount AS expenses") +
                   query.from + query.condition + (query.condition.empty() ? " WHERE " : " AND ") +
                   "e.amount IS NOT NULL AND e.date" + (planned ? ">=" : "<") + "(SELECT day+86400 FROM today)";
        if (planned) entries += " AND (e.status=0 OR e.status IS NULL)";
        args.insert(args.end(), query.args.begin(), query.args.end());
    }
    Params scope = filters;
    const auto from = scope.extract("from");
    const auto to = scope.extract("to");
    const auto recurring = selectData(datasetFor("recurring-expenses"), scope, role, user);
    args.insert(args.end(), recurring.args.begin(), recurring.args.end());
    args.push_back(from.empty() ? Value() : Value(Json::Int64(integer(from.mapped()))));
    args.push_back(to.empty() ? Value() : Value(Json::Int64(integer(to.mapped()))));

    const auto sql =
        "WITH RECURSIVE today(day) AS (VALUES (?)), dated_entries AS (" + entries + ")" +
        recurringSchedule("SELECT e.id_account,a.id_currency,e.amount,e.date,e.period_months" +
                          recurring.from + recurring.condition) +
        ", entries AS (SELECT * FROM dated_entries UNION ALL SELECT id_currency,date,'planned',0,amount FROM occurrences)"
        " SELECT c.id AS id_currency,COALESCE(NULLIF(c.iso,''),c.name) AS currency,"
        "CAST(strftime('%s',e.date,'unixepoch','start of day') AS INTEGER) AS day,e.basis,"
        "SUM(e.income) AS income,SUM(e.expenses) AS expenses,SUM(e.income)-SUM(e.expenses) AS net"
        " FROM entries e JOIN pvl_currencies c ON c.id=e.id_currency GROUP BY c.id,day,e.basis"
        " HAVING day IS NOT NULL ORDER BY c.id,day";
    Value result;
    result["items"] = limitResults ? limitedQuery(db, sql, args) : db.query(sql, args);
    return result;
}

Value weeklyEstimates(Repository& db, int role, Json::Int64 user) {
    const auto today = currentUtcDay();
    // The Unix epoch is a Thursday, weekday 4 when Sunday is 0.
    const auto weekday = (today / secondsPerDay + 4) % 7;
    const auto daysUntilSunday = (7 - weekday) % 7;
    const auto through = today + (daysUntilSunday + 1) * secondsPerDay - 1;
    auto result = estimates(db, {{"from", std::to_string(today)}, {"to", std::to_string(through)}}, role, user, today,
                            false);
    result["from"] = today;
    result["to"] = through;
    return result;
}

static Value balancesReport(Repository& db, const Params& filters, int role, Json::Int64 user, bool projection) {
    Params scope = filters;
    const auto through = scope.extract("to");
    require(through.empty() || projection);
    require(scope.empty() || (scope.size() == 1 && scope.count("id_currency")));
    std::string accounts;
    std::vector<Value> args;
    for (const std::string kind : {"current", "savings"}) {
        const auto query = selectData(datasetFor("accounts/" + kind), scope, role, user);
        if (!accounts.empty()) accounts += " UNION ALL ";
        accounts += "SELECT '" + kind + "' AS account_type,e.id AS id_account,e.name AS account,e.id_currency,e.amount" +
                    query.from + query.condition + (query.condition.empty() ? " WHERE " : " AND ") +
                    "typeof(e.amount) IN ('integer','real') AND abs(e.amount)<=1.7976931348623157e308";
        args.insert(args.end(), query.args.begin(), query.args.end());
    }
    std::string sql;
    if (projection) {
        const auto end = through.empty() ? Value() : Value(Json::Int64(integer(through.mapped())));
        require(end.isNull() || (end.asInt64() >= -62135596800LL && end.asInt64() <= 253402300799LL));
        args.emplace_back();
        args.push_back(end);

        sql = std::string(reportClock) + ", accounts AS (" + accounts + ")";
        sql += R"sql(,
            dated_entries AS (
                SELECT a.id_account,a.id_currency,e.date,e.amount AS delta
                FROM accounts a JOIN pvl_income_planned e ON e.id_account=a.id_account
                WHERE a.account_type='current' AND e.status=0 AND typeof(e.date)='integer'
                      AND typeof(e.amount) IN ('integer','real') AND abs(e.amount)<=1.7976931348623157e308
                UNION ALL
                SELECT a.id_account,a.id_currency,e.date,-e.amount
                FROM accounts a JOIN pvl_expenses_planned e ON e.id_account=a.id_account
                WHERE a.account_type='current' AND a.id_currency=e.id_currency AND (e.status=0 OR e.status IS NULL)
                      AND typeof(e.date)='integer' AND typeof(e.amount) IN ('integer','real')
                      AND abs(e.amount)<=1.7976931348623157e308
            ))sql";
        sql += recurringSchedule("SELECT e.id_account,a.id_currency,e.amount,e.date,e.period_months FROM accounts a"
                                 " JOIN pvl_expenses_recurring e ON e.id_account=a.id_account WHERE a.account_type='current'");
        sql += R"sql(,
            plans AS (
                SELECT * FROM dated_entries
                UNION ALL
                SELECT id_account,id_currency,date,-amount FROM occurrences
            ),
            changes AS (
                SELECT account_type,id_account,id_currency,day,amount AS movement,0 AS delta FROM accounts CROSS JOIN today
                UNION ALL
                SELECT 'current',id_account,id_currency,
                       CAST(strftime('%s',date,'unixepoch','start of day') AS INTEGER),
                       SUM(delta),SUM(delta)
                FROM plans CROSS JOIN recurrence_window
                WHERE date BETWEEN first_day AND last_day
                GROUP BY id_account,id_currency,date/86400
            ),
            series AS (
                SELECT * FROM changes
                UNION ALL
                SELECT NULL,NULL,id_currency,day,SUM(movement),SUM(delta) FROM changes GROUP BY id_currency,day
            )
            SELECT s.account_type,s.id_account,a.account,s.id_currency,COALESCE(NULLIF(c.iso,''),c.name) AS currency,
                   s.day,s.delta,SUM(s.movement) OVER (
                       PARTITION BY s.id_currency,s.account_type,s.id_account ORDER BY s.day
                   ) AS amount
            FROM series s JOIN pvl_currencies c ON c.id=s.id_currency
            LEFT JOIN accounts a ON a.account_type=s.account_type AND a.id_account=s.id_account
            ORDER BY s.id_currency,s.account_type,s.id_account,s.day)sql";
    } else {
        sql = "WITH accounts AS (" + accounts + ")"
               " SELECT a.*,COALESCE(NULLIF(c.iso,''),c.name) AS currency"
               " FROM accounts a JOIN pvl_currencies c ON c.id=a.id_currency"
               " ORDER BY c.id,a.amount DESC,a.account_type,a.id_account";
    }
    Value result;
    result["items"] = limitedQuery(db, sql, args);
    return result;
}

static Value expenseComparison(Repository& db, const Params& filters, int role, Json::Int64 user) {
    require(filters.count("from") && filters.count("to") && !filters.count("status"));
    const auto actual = selectData(datasetFor("expenses"), filters, role, user);
    const auto planned = selectData(datasetFor("planned-expenses"), filters, role, user);
    auto args = actual.args;
    args.insert(args.end(), planned.args.begin(), planned.args.end());
    const auto sql = "WITH entries AS ("
        "SELECT e.id_currency,e.id_category,e.amount AS actual,0 AS planned" + actual.from + actual.condition +
        " AND e.amount IS NOT NULL UNION ALL "
        "SELECT e.id_currency,e.id_category,0,e.amount" + planned.from + planned.condition +
        " AND e.amount IS NOT NULL)" + R"sql(,
        by_category AS (
            SELECT id_currency,id_category,SUM(planned) AS planned,SUM(actual) AS actual
            FROM entries GROUP BY id_currency,id_category
        ),
        totals AS (
            SELECT id_currency,NULL AS id_category,SUM(planned) AS planned,SUM(actual) AS actual
            FROM by_category GROUP BY id_currency
            UNION ALL SELECT * FROM by_category
        )
        SELECT c.id AS id_currency,COALESCE(NULLIF(c.iso,''),c.name) AS currency,t.id_category,
               category.name AS category,t.planned,t.actual,t.actual-t.planned AS variance
        FROM totals t JOIN pvl_currencies c ON c.id=t.id_currency
        LEFT JOIN pvl_expenses_categories category ON category.id=t.id_category
        ORDER BY c.id,t.id_category IS NOT NULL,category.name COLLATE NOCASE,t.id_category)sql";
    Value result;
    result["items"] = limitedQuery(db, sql, args);
    return result;
}

Value report(Repository& db, const std::string& name, const Params& filters, int role, Json::Int64 user) {
    if (name == "estimates") return estimates(db, filters, role, user, currentUtcDay());
    if (name == "planned-vs-actual") return expenseComparison(db, filters, role, user);
    if (name == "balance-projection" || name == "fund-distribution")
        return balancesReport(db, filters, role, user, name == "balance-projection");
    Params params = filters;
    const bool balances = name == "balances";
    const bool spending = name == "spending";
    if (!balances && !spending && name != "expense-categories") throw Error(404, "not_found");
    std::string dataset = "expenses";
    if (balances) {
        const auto kind = params.extract("account_type");
        dataset = "history/" + (kind.empty() ? "current" : kind.mapped());
        require(dataset == "history/current" || dataset == "history/savings");
    }
    const auto source = datasetFor(dataset);
    const auto query = selectData(source, params, role, user);
    std::string sql = "SELECT c.id AS id_currency,COALESCE(NULLIF(c.iso,''),c.name) AS currency,";
    const auto from = query.from + " JOIN pvl_currencies c ON c.id=" + source.currency;
    if (balances) {
        sql += "e.id,e.date,e.amount,a.id AS id_account,a.name AS account" + from + query.condition +
               " ORDER BY c.id,a.id,e.date,e.id";
    } else if (spending) {
        sql += "CAST(strftime('%s',e.date,'unixepoch','start of day') AS INTEGER) AS day,SUM(e.amount) AS amount" +
               from + query.condition + " GROUP BY c.id,day HAVING day IS NOT NULL AND COUNT(e.amount)>0 ORDER BY c.id,day";
    } else {
        sql += "category.id AS id_category,category.name AS category,SUM(e.amount) AS amount" + from +
               " JOIN pvl_expenses_categories category ON category.id=e.id_category" + query.condition +
               " GROUP BY c.id,category.id HAVING COUNT(e.amount)>0 ORDER BY c.id,amount DESC,category.id";
    }
    Value result;
    result["items"] = limitedQuery(db, sql, query.args);
    return result;
}

Response exportData(Repository& db, const Value& input, bool download, int role, Json::Int64 user) {
    require(input["dataset"].isString());
    require(!input.isMember("format") || input["format"].isString());
    const auto format = input.get("format", "csv").asString();
    const bool workbook = format == "ods" || format == "xlsx";
    require(workbook || format == "csv" || format == "qif" || format == "ofx" || format == "qfx", "export_format");
    auto name = input["dataset"].asString();
    const auto source = datasetFor(name);
    Params params;
    require(!input.isMember("filters") || input["filters"].isObject());
    for (const auto& key : input["filters"].getMemberNames()) {
        const auto& value = input["filters"][key];
        require(value.isIntegral() || value.isString());
        params[key] = value.asString();
    }
    auto query = selectData(source, params, role, user);
    if (!workbook && format != "csv") {
        require(name == "expenses" || name == "income", "export_transaction_dataset");
        require(!input.isMember("columns"), "export_fixed_columns");
        return transactionExport(db, name, source, query, format, download);
    }
    std::map<std::string, std::string> expressions;
    Value columns(Json::arrayValue);
    auto add = [&](const std::string& key, const std::string& expression) {
        columns.append(key);
        expressions[key] = expression;
    };
    for (const auto& field : db.query("PRAGMA table_info(" + source.table + ")")) {
        const auto key = field["name"].asString();
        add(key, "e." + key);
    }
    for (const auto& fk : db.query("PRAGMA foreign_key_list(" + source.table + ")")) {
        const auto key = fk["from"].asString(), table = fk["table"].asString(), alias = "ref_" + key;
        query.from += " LEFT JOIN " + table + " " + alias + " ON " + alias + ".id=e." + key;
        if (role != 1 && table == "pvl_accounts_current") {
            query.from += " AND " + alias + ".id_user=" + std::to_string(user);
        }
        add(key + "_label", labelFor(table, alias));
    }
    if (!source.currency.empty() && !expressions.count("id_currency")) {
        query.from += " JOIN pvl_currencies currency ON currency.id=" + source.currency;
        add("id_currency", "currency.id");
        add("id_currency_label", labelFor("pvl_currencies", "currency"));
    }
    const Value& selected = input.isMember("columns") ? input["columns"] : columns;
    require(selected.isArray() && !selected.empty() && selected.size() <= columns.size());
    std::set<std::string> seen;
    std::string sql;
    for (const auto& field : selected) {
        require(field.isString());
        const auto key = field.asString();
        require(expressions.count(key) && seen.insert(key).second);
        if (!sql.empty()) sql += ",";
        sql += expressions.at(key) + " AS " + key;
    }
    const auto clauses = query.from + query.condition;
    const auto count = db.query("SELECT COUNT(*) AS n" + clauses, query.args)[0]["n"];
    const auto select = "SELECT " + sql + clauses + " ORDER BY e.id";
    if (!download) {
        Value output;
        output["columns"] = columns;
        output["total"] = count;
        output["limit"] = resultLimit;
        output["items"] = db.query(select + " LIMIT 10", query.args);
        return {200, "application/json; charset=utf-8", json(output)};
    }
    require(count.asInt64() <= resultLimit, "narrow_filters");
    std::replace(name.begin(), name.end(), '/', '-');
    auto rows = limitedQuery(db, select, query.args);
    if (workbook) return spreadsheet(format, name, selected, rows);
    std::string csv;
    const auto append = [&](const Value& row, bool header) {
        bool first = true;
        for (const auto& field : selected) {
            if (!first) csv += ',';
            csv += csvCell(header ? field : row[field.asString()]);
            first = false;
        }
        csv += "\r\n";
        require(csv.size() <= 8 * 1024 * 1024, "narrow_filters");
    };
    append({}, true);
    for (const auto& row : rows) append(row, false);
    Response result(200, "text/csv; charset=utf-8", std::move(csv));
    result.filename = "pvledger-" + name + ".csv";
    return result;
}

Value previewExpenses(Repository& db, const Value& input, int role, Json::Int64 user) {
    require(input["dataset"] == "expenses", "expense_target");
    const auto iso = validateMapping(db, input, role, user);
    if (!input["id_category"].isNull()) validateCategory(db, input["id_category"]);
    const auto& rows = input["rows"];
    require(rows.isArray() && !rows.empty() && rows.size() <= batchLimit, "import_limit");
    Value output;
    for (auto key : {"id_account", "id_currency", "id_category"}) output[key] = input[key];
    output["rows"] = Value(Json::arrayValue);
    std::set<std::string> signatures, identifiers;
    for (const auto& source : rows) {
        require(source.isObject());
        Value row;
        for (auto key : {"name", "description", "date", "amount", "source_id", "currency", "error"}) row[key] = source[key];
        if (validText(source["category"], 4096, true)) {
            const auto name = source["category"].asString();
            const auto start = name.find_first_not_of(" \n\r\t");
            row["category"] = name.substr(start, name.find_last_not_of(" \n\r\t") - start + 1);
        }
        if (!validText(row["error"], 256, false)) row["error"] = "invalid_input";
        if (row["error"].asString().empty()) {
            if (!validText(row["name"], 4096, true) || !validText(row["description"], 4096, false) ||
                !validText(row["source_id"], 256, false) || !row["date"].isInt64() || !row["date"].isIntegral() ||
                row["date"].asInt64() < -62135596800LL || row["date"].asInt64() > 253402300799LL ||
                !row["amount"].isNumeric() || !std::isfinite(row["amount"].asDouble()) || row["amount"].asDouble() <= 0)
                row["error"] = "invalid_expense";
            else if (!row["currency"].isNull() && row["currency"] != iso) row["error"] = "currency_mismatch";
        }
        if (row["error"].asString().empty()) {
            Value signature(Json::arrayValue);
            signature.append(row["name"]);
            signature.append(row["date"]);
            signature.append(row["amount"].asDouble());
            bool repeated = !signatures.insert(json(signature)).second;
            const auto ref = row["source_id"].asString();
            if (!ref.empty() && !identifiers.insert(ref).second) repeated = true;
            row["duplicate"] = repeated || duplicateExpense(db, output, row);
        }
        output["rows"].append(std::move(row));
    }
    return output;
}

Value commitExpenses(Repository& db, const Value& preview, const Value& selection, int role, Json::Int64 user) {
    require(selection.isArray() && !selection.empty() && selection.size() <= preview["rows"].size());
    Transaction transaction(db);
    const auto iso = validateMapping(db, preview, role, user);
    std::map<unsigned, Value> categories;
    for (const auto& choice : selection) {
        const auto& index = choice.isObject() ? choice["index"] : choice;
        require(index.isUInt() && index.isIntegral() && index.asUInt() < preview["rows"].size());
        const auto& row = preview["rows"][index.asUInt()];
        require(row["error"].asString().empty(), "invalid_expense");
        if (!row["currency"].isNull() && row["currency"] != iso) throw Error(409, "preview_needed");
        if (!row["duplicate"].asBool() && duplicateExpense(db, preview, row)) throw Error(409, "preview_needed");
        Value category = preview["id_category"];
        if (choice.isObject()) {
            require(choice.size() == 2);
            if (choice.isMember("id_category")) {
                category = positiveId(choice["id_category"]);
            } else {
                require(choice["use_source_category"].isBool() && choice["use_source_category"].asBool());
                category = row["category"];
                require(!category.isNull(), "choose_category");
            }
        }
        require(!category.isNull(), "choose_category");
        if (!category.isString()) validateCategory(db, category);
        require(categories.emplace(index.asUInt(), std::move(category)).second);
    }
    // Validate all selections before inserting categories or posting expenses in source order.
    for (const auto& [index, category] : categories) {
        const auto& row = preview["rows"][index];
        auto id = category;
        if (category.isString()) {
            const auto matches = db.query("SELECT id FROM pvl_expenses_categories WHERE name=? ORDER BY id LIMIT 1", {category});
            id = matches.empty() ? Value(Json::Int64(db.execute("INSERT INTO pvl_expenses_categories(name) VALUES(?)", {category})))
                                 : matches[0]["id"];
        }
        db.execute("INSERT INTO pvl_expenses(id_account,id_currency,id_category,name,date,amount,description) "
                   "VALUES(?,?,?,?,?,?,?)", {preview["id_account"], preview["id_currency"], id,
                   row["name"], row["date"], row["amount"], row["description"]});
    }
    transaction.commit();
    Value result;
    result["imported"] = selection.size();
    result["skipped"] = preview["rows"].size() - selection.size();
    result["failed"] = 0;
    return result;
}
}
