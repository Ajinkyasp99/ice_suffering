// Goes into the head of the web page (tools/web/fresh.mjs puts it there), before the engine starts.
// Measures how many pictures a second the screen shows, and lets the game draw on every second one,
// because an even rhythm looks smoother than a rate that jumps up and down.
(() => {
  const real = window.requestAnimationFrame.bind(window);
  const gaps = [];
  let every = 1, turn = 0, last = 0, best = 0;
  const watch = (now) => {
    if (last) { gaps.push(now - last); if (gaps.length > 300) gaps.shift(); }
    last = now;
    real(watch);
  };
  real(watch);
  window.pacer = {
    // The shortest common gap is the screen's own rhythm. Slow drawing only adds longer ones.
    rate() {
      if (gaps.length > 40) {
        const sorted = [...gaps].sort((a, b) => a - b);
        best = Math.max(best, Math.min(165, Math.round(1000 / sorted[Math.floor(sorted.length * 0.04)])));
      }
      return best || 60;
    },
    every(count) { every = count; },
  };
  // Everything that runs for one picture gets the same time, so pictures are counted, not calls.
  let shown = 0;
  window.requestAnimationFrame = (call) => {
    const step = (now) => {
      if (now !== shown) { shown = now; turn++; }
      if (turn % every === 0) call(now); else real(step);
    };
    return real(step);
  };
})();
