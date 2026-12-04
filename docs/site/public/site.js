// Телефон: сайт как приложение — четыре вечные вкладки внизу и боковое меню.
// Вкладки не зависят от состава сайта: Главная, Язык, Скачать, Меню. Меню
// собирается из .site-nav шапки — список страниц живёт в одном месте.
// Видно только на узком экране (site.css, max-width 720px).
(function () {
  const nav = document.querySelector(".site-nav");
  if (!nav) return;
  const here = location.pathname.split("/").pop() || "LANDING.html";
  const icon = (d) => `<svg viewBox="0 0 24 24" aria-hidden="true"><path d="${d}"/></svg>`;
  const TABS = [
    ["LANDING.html", "Главная", "M4 11 12 4l8 7v8a1 1 0 0 1-1 1h-4v-6H9v6H5a1 1 0 0 1-1-1z"],
    ["SYNTAX.html", "Язык", "M9 7 4 12l5 5M15 7l5 5-5 5"],
    ["DOWNLOAD.html", "Скачать", "M12 4v11m-5-5 5 5 5-5M5 20h14"],
  ];

  const bar = document.createElement("nav");
  bar.className = "app-tabs";
  bar.setAttribute("aria-label", "Вкладки");
  bar.innerHTML = TABS.map(([href, name, d]) =>
    `<a href="${href}"${href === here ? ' aria-current="page"' : ""}>${icon(d)}<span>${name}</span></a>`
  ).join("") + `<button type="button" aria-expanded="false">${icon("M4 7h16M4 12h16M4 17h16")}<span>Меню</span></button>`;

  const side = document.createElement("div");
  side.className = "app-side";
  side.hidden = true;
  const logo = document.querySelector(".site-logo");
  side.innerHTML = `<div class="app-scrim"></div><aside aria-label="Меню"><div class="app-side-head">${logo ? logo.outerHTML : ""}</div><nav>${nav.innerHTML}</nav></aside>`;

  const button = bar.querySelector("button");
  const open = (yes) => {
    button.setAttribute("aria-expanded", String(yes));
    document.documentElement.classList.toggle("app-locked", yes);
    if (yes) { side.hidden = false; requestAnimationFrame(() => side.classList.add("open")); }
    else { side.classList.remove("open"); setTimeout(() => { side.hidden = true; }, 250); }
  };
  button.addEventListener("click", () => open(button.getAttribute("aria-expanded") !== "true"));
  side.querySelector(".app-scrim").addEventListener("click", () => open(false));
  document.addEventListener("keydown", (e) => { if (e.key === "Escape") open(false); });

  document.body.append(bar, side);
})();
