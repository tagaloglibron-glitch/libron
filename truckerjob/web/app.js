const app = document.getElementById('app');
const closeBtn = document.getElementById('closeBtn');
const rentBtn = document.getElementById('rentBtn');
const returnBtn = document.getElementById('returnBtn');
const paycheckBtn = document.getElementById('paycheckBtn');
const startBtn = document.getElementById('startBtn');
const stopBtn = document.getElementById('stopBtn');
const jobDot = document.getElementById('jobDot');
const jobStatus = document.getElementById('jobStatus');
const deliveryInfo = document.getElementById('deliveryInfo');

let resource = null;

function setVisible(visible) {
  if (visible) {
    app.classList.add('show');
  } else {
    app.classList.remove('show');
  }
}

function updateState(state) {
  if (state?.jobActive) {
    jobDot.classList.add('active');
    jobStatus.textContent = 'On Duty';
  } else {
    jobDot.classList.remove('active');
    jobStatus.textContent = 'Idle';
  }
  const completed = state?.completedDeliveries ?? 0;
  const total = state?.totalDeliveries ?? 0;
  deliveryInfo.textContent = `${completed} / ${total} deliveries`;
}

window.addEventListener('message', (e) => {
  const data = e.data || {};
  if (data.action === 'open') {
    resource = data.resource || resource;
    setVisible(true);
    updateState(data.state || {});
  } else if (data.action === 'close') {
    setVisible(false);
    fetch(`https://${resource}/nuiClosed`, { method: 'POST', body: '{}' });
  } else if (data.action === 'update') {
    updateState(data.state || {});
  }
});

function post(event, payload = {}) {
  if (!resource) return;
  fetch(`https://${resource}/${event}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(payload)
  });
}

closeBtn.addEventListener('click', () => {
  setVisible(false);
  post('nuiClosed');
});

rentBtn.addEventListener('click', () => post('rentVehicle'));
returnBtn.addEventListener('click', () => post('returnVehicle'));
paycheckBtn.addEventListener('click', () => post('getPaycheck'));
startBtn.addEventListener('click', () => post('startJob'));
stopBtn.addEventListener('click', () => post('stopJob'));

window.addEventListener('keydown', (e) => {
  if (e.key === 'Escape') {
    setVisible(false);
    post('nuiClosed');
  }
});