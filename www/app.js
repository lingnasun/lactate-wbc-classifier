const dictionary = JSON.parse(document.querySelector('#dictionary').textContent);
const words = Object.fromEntries(dictionary.map(row => [row.key, row]));
const form = document.querySelector('.form-card');
const panel = document.querySelector('.output-card');
let language = 'en';

function translate() {
  document.documentElement.lang = language === 'en' ? 'en' : 'zh-CN';
  document.title = words.title[language];
  document.querySelectorAll('[data-key]').forEach(el => {
    el.textContent = words[el.dataset.key][language];
  });
  panel.querySelectorAll('svg text').forEach(el => {
    const source = el.dataset.source ??= el.textContent;
    const label = dictionary.find(row => source === row.en ||
      source.startsWith(row.en + ' = ') || source.startsWith(row.en + ' (T'));
    if (label) el.textContent = label[language] + source.slice(label.en.length);
  });
}

function select(button) {
  for (const item of button.parentElement.children)
    item.setAttribute('aria-pressed', item === button);
}
document.querySelector('.language').onclick = event => {
  const button = event.target.closest('button');
  if (!button) return;
  select(button);
  language = button.id;
  translate();
};
panel.onclick = event => {
  const button = event.target.closest('[data-class]');
  if (!button) return;
  select(button);
  panel.querySelectorAll('.chart').forEach(chart =>
    chart.classList.toggle('active', chart.dataset.plot === button.dataset.class));
};

form.oninput = () => panel.dataset.state = 'stale';
document.querySelector('#predict').onclick = () => panel.dataset.state = 'busy';
function reset(demo) {
  form.querySelectorAll('input[type=number]').forEach(el => {
    el.value = demo ? el.defaultValue : '';
    el.dispatchEvent(new Event('change', {bubbles: true}));
  });
  $('#allow_missing').prop('checked', false).trigger('change');
  panel.dataset.state = 'stale';
  if (demo) document.querySelector('#predict').click();
}
document.querySelector('#demo').onclick = () => reset(true);
document.querySelector('#reset').onclick = () => reset(false);
new MutationObserver(() => {
  if (panel.dataset.state === 'busy') delete panel.dataset.state;
  translate();
}).observe(document.querySelector('#result'), {childList: true});
translate();
