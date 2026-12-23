const byId = (id) => document.getElementById(id);
const rupees = (paise) => `₹${(paise / 100).toFixed(2)}`;

async function api(url, options) {
  const response = await fetch(url, options);
  if (!response.ok) {
    const body = await response.json().catch(() => ({}));
    throw new Error(body.error || 'Something went wrong');
  }
  return response.status === 204 ? null : response.json();
}

async function run(action) {
  byId('error').textContent = '';
  try {
    await action();
  } catch (error) {
    byId('error').textContent = error.message;
  }
}

async function refresh() {
  const { expenses, total_paise: total } = await api('api/expenses');
  const items = expenses.map((expense) => {
    const item = document.createElement('li');
    const label = document.createElement('span');
    // textContent keeps typed text from being run as HTML.
    label.textContent = `${expense.description} (${expense.category}): ${rupees(expense.paise)}`;
    const button = document.createElement('button');
    button.textContent = 'Delete';
    button.addEventListener('click', () => run(async () => {
      await api(`api/expenses/${expense.id}`, { method: 'DELETE' });
      await refresh();
    }));
    item.append(label, button);
    return item;
  });
  byId('expense-list').replaceChildren(...items);
  byId('total').textContent = rupees(total);
}

byId('expense-form').addEventListener('submit', (event) => {
  event.preventDefault();
  run(async () => {
    await api('api/expenses', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        description: byId('description').value,
        amount: byId('amount').value,
        category: byId('category').value,
      }),
    });
    event.target.reset();
    await refresh();
  });
});

run(async () => {
  byId('version').textContent = (await api('health')).version;
  await refresh();
});
