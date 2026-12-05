// Loaded on every admin page.

(function () {
  var zone = window.Intl && Intl.DateTimeFormat().resolvedOptions().timeZone;
  if (zone) {
    document.cookie = "time_zone=" + encodeURIComponent(zone) + "; path=/admin; max-age=31536000; SameSite=Lax";
  }
})();

// trestle-simplemde sets up the markdown editor on full page loads only. Saving a post swaps the form in with a
// Turbo stream, so set up any editor the stream brings in.
(function () {
  function enhanceEditors() {
    if (!window.SimpleMDE) return;
    document.querySelectorAll("textarea.simplemde").forEach(function (textarea) {
      if (textarea.parentNode.querySelector(".CodeMirror")) return;
      new SimpleMDE(Object.assign({ element: textarea }, window.Trestle && Trestle.SimpleMDE));
    });
  }

  document.addEventListener("turbo:before-stream-render", function (event) {
    var render = event.detail.render;
    event.detail.render = function (stream) {
      return Promise.resolve(render(stream)).then(enhanceEditors);
    };
  });
})();
