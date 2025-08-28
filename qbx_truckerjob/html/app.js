const app = document.getElementById('app');
const vehiclesEl = document.getElementById('vehicles');
const startBtn = document.getElementById('start');
const paycheckBtn = document.getElementById('paycheck');
const returnBtn = document.getElementById('return');
const closeBtn = document.getElementById('close');

window.addEventListener('message', (e) => {
  const data = e.data || {};
  if (data.action === 'show') {
    vehiclesEl.innerHTML = '';
    const vehicles = data.vehicles || {};
    Object.keys(vehicles).forEach((modelHash) => {
      const name = vehicles[modelHash];
      const btn = document.createElement('button');
      btn.textContent = name;
      btn.addEventListener('click', () => nui('nuiRent', { model: Number(modelHash) }));
      vehiclesEl.appendChild(btn);
    });
    app.classList.remove('hidden');
  }
  if (data.action === 'hide') {
    app.classList.add('hidden');
  }
});

function nui(name, data) {
  fetch(`https://qbx_truckerjob/${name}` , {
    method: 'POST',
    headers: { 'Content-Type': 'application/json; charset=UTF-8' },
    body: JSON.stringify(data || {})
  });
}

startBtn.addEventListener('click', () => nui('nuiStart'));
paycheckBtn.addEventListener('click', () => nui('nuiPaycheck'));
returnBtn.addEventListener('click', () => nui('nuiReturn'));
closeBtn.addEventListener('click', () => nui('nuiClose'));

// Escape to close
window.addEventListener('keydown', (e) => {
  if (e.key === 'Escape') nui('nuiClose');
});