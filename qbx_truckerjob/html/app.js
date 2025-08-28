const app = document.getElementById('app');
const closeBtn = document.getElementById('close');

closeBtn.addEventListener('click', () => {
  fetch(`https://${GetParentResourceName()}/close`, { method: 'POST', body: '{}' });
});

window.addEventListener('message', (e) => {
  const data = e.data || {};
  if (data.action === 'open') {
    app.classList.remove('hidden');
  } else if (data.action === 'close') {
    app.classList.add('hidden');
  }
});

