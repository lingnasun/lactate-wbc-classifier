// Mark displayed predictions stale immediately, including before an input loses focus.
document.addEventListener('input', function (event) {
  if (event.target.matches('.shiny-input-number, #allow_missing') && document.querySelector('.prediction-summary')) {
    document.body.classList.add('prediction-stale');
  }
});
document.addEventListener('click', function (event) {
  if (event.target.closest('#reset, #demo')) document.body.classList.remove('prediction-stale');
});
$(document).on('shiny:connected', function () {
  document.documentElement.lang = 'zh-CN';
  Shiny.addCustomMessageHandler('predictionReady', function (message) {
    document.body.classList.remove('prediction-stale');
  });
});
