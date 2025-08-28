const app = document.getElementById('app');
const vehiclesEl = document.getElementById('vehicles');
const startBtn = document.getElementById('start');
const stopBtn = document.getElementById('stop');
const paycheckBtn = document.getElementById('paycheck');
const returnBtn = document.getElementById('return');
const closeBtn = document.getElementById('close');

const sPlate = document.getElementById('s-plate');
const sProgress = document.getElementById('s-progress');
const sNext = document.getElementById('s-next');
const sNextCnt = document.getElementById('s-nextcnt');

let lastVehicles = {};

window.addEventListener('message', (e) => {
  const data = e.data || {};
  if (data.action === 'show') {
    app.classList.remove('hidden');
  }
  if (data.action === 'hide') {
    app.classList.add('hidden');
  }
  if (data.action === 'state') {
    // Vehicles render once if changed
    if (JSON.stringify(lastVehicles) !== JSON.stringify(data.vehicles || {})) {
      lastVehicles = data.vehicles || {};
      vehiclesEl.innerHTML = '';
      Object.keys(lastVehicles).forEach((modelHash) => {
        const name = lastVehicles[modelHash];
        const btn = document.createElement('button');
        btn.textContent = name;
        btn.addEventListener('click', () => nui('nuiRent', { model: Number(modelHash) }));
        vehiclesEl.appendChild(btn);
      });
    }

    sPlate.textContent = data.plate || '—';
    sProgress.textContent = `${data.completed || 0}/${data.total || 0}`;
    sNext.textContent = data.nextLabel || '—';
    sNextCnt.textContent = data.remainingHere != null && data.totalHere != null ? `(${data.totalHere - (data.remainingHere || 0)}/${data.totalHere})` : '';

    // Button states
    const hasVehicle = !!data.plate;
    startBtn.disabled = !hasVehicle || !!data.jobStarted === true;
    stopBtn.disabled = !hasVehicle;
    returnBtn.disabled = !hasVehicle;

    // Paycheck always enabled; server will validate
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
stopBtn.addEventListener('click', () => nui('nuiStop'));
paycheckBtn.addEventListener('click', () => nui('nuiPaycheck'));
returnBtn.addEventListener('click', () => nui('nuiReturn'));
closeBtn.addEventListener('click', () => nui('nuiClose'));

window.addEventListener('keydown', (e) => {
  if (e.key === 'Escape') nui('nuiClose');
});