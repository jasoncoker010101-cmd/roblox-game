(() => {
  "use strict";

  const screens = ["main-menu", "settings-screen", "credits-screen", "next-screen", "village-screen"];
  const byId = (id) => document.getElementById(id);

  function showScreen(id) {
    for (const screenId of screens) {
      const screen = byId(screenId);
      const isActive = screenId === id;
      screen.hidden = !isActive;
      screen.classList.toggle("active", isActive);
    }

    const heading = byId(id)?.querySelector("h1, h2");
    if (heading) {
      heading.setAttribute("tabindex", "-1");
      heading.focus({ preventScroll: true });
    }
  }

  byId("begin-button").addEventListener("click", () => {
    for (const screenId of screens) { byId(screenId).hidden = screenId !== "village-screen"; byId(screenId).classList.toggle("active", screenId === "village-screen"); }
  });

  byId("settings-button").addEventListener("click", () => {
    showScreen("settings-screen");
  });

  byId("credits-button").addEventListener("click", () => {
    showScreen("credits-screen");
  });

  document.querySelectorAll("[data-return]").forEach((button) => {
    button.addEventListener("click", () => showScreen("main-menu"));
  });

  const brightnessControl = byId("brightness-control");
  const brightnessValue = byId("brightness-value");

  function updateBrightness() {
    const value = Number(brightnessControl.value);
    document.documentElement.style.setProperty("--brightness", String(value / 100));
    brightnessValue.value = value + "%";
    brightnessValue.textContent = value + "%";
  }

  brightnessControl.addEventListener("input", updateBrightness);
  updateBrightness();

  const motionControl = byId("motion-control");
  motionControl.addEventListener("change", () => {
    document.body.classList.toggle("reduce-motion", motionControl.checked);
  });

  document.addEventListener("keydown", (event) => {
    if (event.key === "Escape") {
      const activeScreen = screens.find((id) => !byId(id).hidden);
      if (activeScreen && activeScreen !== "main-menu") {
        showScreen("main-menu");
      }
    }
  });

  document.querySelector(".wordmark").addEventListener("click", (event) => {
    event.preventDefault();
    showScreen("main-menu");
  });
})();
