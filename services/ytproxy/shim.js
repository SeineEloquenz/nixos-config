(function () {
  var ua = "@userAgent@";
  Object.defineProperty(navigator, "userAgent", { get: function () { return ua; } });

  var style = document.createElement("style");
  style.textContent = "yt-debug-watermark { display: none !important; }";
  document.documentElement.appendChild(style);

  // googlevideo only answers CORS for youtube.com, so streams go through the proxy too
  var googlevideo = /^https?:\/\/([a-z0-9.-]+\.googlevideo\.com)\//;
  function rewrite(url) {
    return typeof url === "string" && googlevideo.test(url) ? url.replace(googlevideo, "/__gv/$1/") : url;
  }

  var fetch = window.fetch;
  window.fetch = function (input, init) {
    if (typeof input === "string") input = rewrite(input);
    else if (input instanceof URL) input = rewrite(input.href);
    else if (input && googlevideo.test(input.url)) input = new Request(rewrite(input.url), input);
    return fetch.call(this, input, init);
  };

  var open = XMLHttpRequest.prototype.open;
  XMLHttpRequest.prototype.open = function (method, url) {
    arguments[1] = rewrite(url instanceof URL ? url.href : url);
    return open.apply(this, arguments);
  };
})();
