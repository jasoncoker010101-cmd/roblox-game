/* THE LAST LIGHT - boot
 * Loads the pixel font and the artist-made art, then hands control to the
 * opening scene. No frameworks, no build step: open index.html or serve the
 * folder with any static server.
 */
(function () {
  "use strict";

  var T = window.TLL;
  var VW = T.VW;
  var VH = T.VH;

  var SETTINGS_KEY = "tll.settings.v1";

  function loadSettings() {
    var defaults = { reducedMotion: false, music: true };
    try {
      var raw = localStorage.getItem(SETTINGS_KEY);
      if (raw) {
        var parsed = JSON.parse(raw);
        defaults.reducedMotion = !!parsed.reducedMotion;
        defaults.music = parsed.music !== false;
      }
    } catch (e) {
      /* storage can be unavailable; defaults are fine */
    }
    return defaults;
  }

  function saveSettings(s) {
    try {
      localStorage.setItem(SETTINGS_KEY, JSON.stringify(s));
    } catch (e) {
      /* ignore */
    }
  }

  function boot() {
    var canvas = document.getElementById("game");
    canvas.width = VW;
    canvas.height = VH;
    var ctx = canvas.getContext("2d", { alpha: false });
    ctx.imageSmoothingEnabled = false;

    T.Input.init(canvas);
    T.App.init(canvas, ctx);

    var status = document.getElementById("status");
    var loaderBar = document.getElementById("loader-fill");

    var game = {
      settings: loadSettings(),
      canvas: canvas,
      ctx: ctx,
      music: null,
      audioUnlocked: false,
      beginJourney: function () {
        this.setScene(new T.VillageScene(this));
      },
      setScene: function (scene) {
        T.App.setScene(scene);
      },
      syncMusic: function () {
        if (!this.music) return;
        var want = this.settings.music && this.audioUnlocked;
        if (want && this.music.paused) {
          this.music.volume = 0.32;
          this.music.play().catch(function () {});
        } else if (!want && !this.music.paused) {
          this.music.pause();
        }
      }
    };
    T.game = game;

    // Music: the artist asks for credit, which the credits screen provides.
    game.music = new Audio("../Assets/audio/rpg_village02_loop.mp3");
    game.music.loop = true;
    game.music.volume = 0.32;

    function unlockAudio() {
      if (game.audioUnlocked) return;
      game.audioUnlocked = true;
      game.syncMusic();
    }
    window.addEventListener("pointerdown", unlockAudio, { once: true });
    window.addEventListener("keydown", unlockAudio, { once: true });

    // settings changes should take effect and persist immediately
    var settingsProxy = game.settings;
    setInterval(function () {
      saveSettings(settingsProxy);
      game.syncMusic();
    }, 800);

    function resize() {
      var scale = Math.max(
        1,
        Math.floor(Math.min(window.innerWidth / VW, window.innerHeight / VH))
      );
      canvas.style.width = VW * scale + "px";
      canvas.style.height = VH * scale + "px";
    }
    window.addEventListener("resize", resize);
    resize();

    var fontsReady = Promise.resolve();
    if (document.fonts && document.fonts.load) {
      fontsReady = Promise.all([
        document.fonts.load("16px Silkscreen"),
        document.fonts.load("700 32px Silkscreen"),
        document.fonts.load("8px Silkscreen")
      ]).catch(function () {});
    }

    fontsReady
      .then(function () {
        return T.Assets.load(function (p) {
          if (loaderBar) loaderBar.style.width = Math.round(p * 100) + "%";
          if (status) status.textContent = "GATHERING LIGHT " + Math.round(p * 100) + "%";
        });
      })
      .then(function () {
        var intro = document.getElementById("boot");
        if (intro) intro.classList.add("boot--done");
        T.App.start();
        game.setScene(new T.MenuScene(game));
        setTimeout(function () {
          if (intro && intro.parentNode) intro.parentNode.removeChild(intro);
        }, 700);
      })
      .catch(function (err) {
        console.error(err);
        if (status) status.textContent = "SOMETHING WENT DARK. CHECK THE CONSOLE.";
      });
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", boot);
  } else {
    boot();
  }
})();
