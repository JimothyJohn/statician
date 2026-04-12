document.addEventListener("DOMContentLoaded", () => {
  const hero = document.querySelector(".hero p");
  if (!hero) return;

  const start = Date.now();
  const uptime = () => {
    const s = Math.floor((Date.now() - start) / 1000);
    const m = Math.floor(s / 60);
    const h = Math.floor(m / 60);
    if (h > 0) return `${h}h ${m % 60}m ${s % 60}s`;
    if (m > 0) return `${m}m ${s % 60}s`;
    return `${s}s`;
  };

  hero.textContent = "Your site is live.";

  const status = document.createElement("p");
  status.className = "uptime";
  status.style.cssText = "font-size:0.85rem;color:#999;margin-top:0.5rem;font-variant-numeric:tabular-nums";
  hero.after(status);

  const tick = () => { status.textContent = `Session uptime: ${uptime()}`; };
  tick();
  setInterval(tick, 1000);
});
