const ratePrecision = 10000;

function calculate(amount, months, annualRate) {
  const principal = BigInt(Math.round(amount * 100));
  const rate = BigInt(Math.round(annualRate * ratePrecision));
  const monthlyDivisor = 1200n * BigInt(ratePrecision);
  const interestOn = balance => (balance * rate + monthlyDivisor / 2n) / monthlyDivisor;

  const repay = (payment, schedule) => {
    let balance = principal;
    for (let month = 1; month <= months && balance > 0n; ++month) {
      const interest = interestOn(balance);
      if (payment <= interest) return false;
      const paidPrincipal = payment - interest < balance ? payment - interest : balance;
      balance -= paidPrincipal;
      schedule?.push({month, payment: paidPrincipal + interest, principal: paidPrincipal, interest, balance});
    }
    return balance === 0n;
  };

  // Search in cents for the smallest regular payment that clears the loan in time.
  let minimum = 1n;
  let maximum = principal + interestOn(principal);
  while (minimum < maximum) {
    const payment = (minimum + maximum) / 2n;
    if (repay(payment)) maximum = payment;
    else minimum = payment + 1n;
  }
  const schedule = [];
  repay(minimum, schedule);
  return {minimum, schedule, overpayment: schedule.reduce((sum, row) => sum + row.interest, 0n)};
}

export function loanCalculator({root, node, tr, table, route, locale}) {
  const form = node("form");
  form.className = "form-panel";
  const inputs = {};
  for (const [name, min, max, step] of [
    ["loan_amount", "0.01", "1000000000", "0.01"],
    ["loan_term", "1", "600", "1"],
    ["loan_annual_interest", "0", "1000", "0.0001"]
  ]) {
    const label = node("label", tr(name));
    const input = Object.assign(node("input"), {name, type: "number", min, max, step, required: true});
    inputs[name] = input;
    label.append(input);
    form.append(label);
  }
  form.append(Object.assign(node("button", tr("calculate")), {type: "submit"}));
  const results = node("section");
  results.hidden = true;
  root.append(form, results);

  const money = new Intl.NumberFormat(locale, {minimumFractionDigits: 2, maximumFractionDigits: 2});
  const format = cents => money.format(Number(cents) / 100);
  form.addEventListener("input", () => { results.hidden = true; });
  form.addEventListener("submit", event => {
    event.preventDefault();
    const {minimum, schedule, overpayment} = calculate(inputs.loan_amount.valueAsNumber,
      inputs.loan_term.valueAsNumber, inputs.loan_annual_interest.valueAsNumber);
    const summary = node("dl");
    summary.append(node("dt", tr("loan_minimum_payment")), node("dd", format(minimum)),
      node("dt", tr("loan_overpayment")), node("dd", format(overpayment)));
    const rows = schedule.map(row => ({loan_month: row.month, loan_payment: format(row.payment),
      loan_principal: format(row.principal), loan_interest: format(row.interest), loan_balance: format(row.balance)}));
    results.replaceChildren(summary, node("h2", tr("loan_schedule")),
      table(rows, ["loan_month", "loan_payment", "loan_principal", "loan_interest", "loan_balance"], route));
    results.hidden = false;
  });
}
