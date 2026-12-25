// Removes the plain "Openote" placeholder on the app's first frame; says so if the app never starts.
window.addEventListener('flutter-first-frame', function () {
  var b = document.getElementById('boot');
  if (b) b.remove();
});
function bootFailed(detail) {
  var b = document.getElementById('boot');
  if (!b || b.dataset.failed) return;
  b.dataset.failed = '1';
  b.textContent = detail;
}
window.addEventListener('error', function (e) {
  bootFailed((e.error && e.error.toString()) || e.message || '');
});
window.addEventListener('unhandledrejection', function (e) {
  bootFailed((e.reason && e.reason.toString()) || '');
});
