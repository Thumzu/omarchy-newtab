// Clock and date only. Uses no chrome.* or browser.* APIs so it runs unchanged
// in any browser.
(() => {
  const timeEl = document.getElementById("time");
  const dateEl = document.getElementById("date");

  // undefined = the browser's locale.
  const timeFormat = new Intl.DateTimeFormat(undefined, {
    hour: "numeric",
    minute: "2-digit",
  });
  const dateFormat = new Intl.DateTimeFormat(undefined, {
    weekday: "long",
    day: "numeric",
    month: "long",
  });

  let timer;

  function render() {
    const now = new Date();
    // The hour/minute separator is drawn in the accent color.
    timeEl.replaceChildren(
      ...timeFormat.formatToParts(now).map(({ type, value }) => {
        if (type !== "literal" || !value.trim()) return value;
        const sep = document.createElement("span");
        sep.className = "sep";
        sep.textContent = value;
        return sep;
      }),
    );
    dateEl.textContent = dateFormat.format(now);
  }

  // Re-render at the start of each minute rather than on a fixed interval, so
  // the display tracks the real minute change (and the date at midnight).
  function tick() {
    render();
    clearTimeout(timer);
    timer = setTimeout(tick, 60000 - (Date.now() % 60000));
  }

  // Timers are throttled in background tabs and paused during sleep, so catch
  // up as soon as the tab is visible again.
  document.addEventListener("visibilitychange", () => {
    if (document.visibilityState === "visible") tick();
  });

  tick();
})();
