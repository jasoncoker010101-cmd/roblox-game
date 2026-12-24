/* THE LAST LIGHT - engine
 *
 * Deliberately framework-free and mirror-friendly: every system here has a
 * named counterpart in the Luau build (see Roblox/src/README.md). Rules that
 * matter for parity:
 *   - one fixed internal resolution (480x270), integer-scaled to the screen
 *   - sprites always drawn at 1:1 with image smoothing off
 *   - all positions rounded to whole pixels before drawing
 *   - animation is driven by seconds, not frames, so both engines agree
 */
(function () {
  "use strict";

  var VW = 480;
  var VH = 270;

  // ---------------------------------------------------------------- utils
  function clamp(v, lo, hi) {
    return v < lo ? lo : v > hi ? hi : v;
  }
  function lerp(a, b, t) {
    return a + (b - a) * t;
  }
  function approach(cur, target, rate, dt) {
    return lerp(cur, target, 1 - Math.pow(1 - rate, dt * 60));
  }
  function easeOutCubic(t) {
    return 1 - Math.pow(1 - t, 3);
  }
  function smoothstep(t) {
    t = clamp(t, 0, 1);
    return t * t * (3 - 2 * t);
  }
  // Deterministic PRNG so decoration and particle layout match every run
  // (and can be reproduced exactly in Luau with the same arithmetic).
  function mulberry32(seed) {
    var a = seed >>> 0;
    return function () {
      a = (a + 0x6d2b79f5) >>> 0;
      var t = a;
      t = Math.imul(t ^ (t >>> 15), t | 1);
      t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
      return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
    };
  }

  // ---------------------------------------------------------------- input
  var ACTIONS = {
    left: ["ArrowLeft", "KeyA"],
    right: ["ArrowRight", "KeyD"],
    up: ["ArrowUp", "KeyW"],
    down: ["ArrowDown", "KeyS"],
    interact: ["KeyF", "Space"],
    lantern: ["KeyE", "ShiftLeft"],
    confirm: ["Enter", "NumpadEnter"],
    back: ["Escape", "Backspace"]
  };

  var Input = {
    down: {},
    pressed: {},
    pointer: { x: 0, y: 0, down: false, pressed: false, touch: false },
    init: function (canvas) {
      var self = this;
      var keyToActions = {};
      Object.keys(ACTIONS).forEach(function (action) {
        ACTIONS[action].forEach(function (code) {
          keyToActions[code] = keyToActions[code] || [];
          keyToActions[code].push(action);
        });
      });

      window.addEventListener("keydown", function (e) {
        var actions = keyToActions[e.code];
        if (actions) {
          actions.forEach(function (a) {
            if (!self.down[a]) self.pressed[a] = true;
            self.down[a] = true;
          });
          e.preventDefault();
        }
        self.anyKey = true;
      });
      window.addEventListener("keyup", function (e) {
        var actions = keyToActions[e.code];
        if (actions) {
          actions.forEach(function (a) {
            self.down[a] = false;
          });
          e.preventDefault();
        }
      });
      window.addEventListener("blur", function () {
        self.down = {};
      });

      function toLocal(e) {
        var r = canvas.getBoundingClientRect();
        return {
          x: ((e.clientX - r.left) / r.width) * VW,
          y: ((e.clientY - r.top) / r.height) * VH
        };
      }
      function onDown(e) {
        var p = toLocal(e);
        self.pointer.x = p.x;
        self.pointer.y = p.y;
        self.pointer.down = true;
        self.pointer.pressed = true;
        self.pointer.touch = e.pointerType === "touch";
        canvas.setPointerCapture && canvas.setPointerCapture(e.pointerId);
      }
      function onMove(e) {
        var p = toLocal(e);
        self.pointer.x = p.x;
        self.pointer.y = p.y;
        self.pointer.touch = e.pointerType === "touch";
      }
      function onUp() {
        self.pointer.down = false;
      }
      canvas.addEventListener("pointerdown", onDown);
      canvas.addEventListener("pointermove", onMove);
      window.addEventListener("pointerup", onUp);
      canvas.addEventListener("contextmenu", function (e) {
        e.preventDefault();
      });
      this.coarse = window.matchMedia && window.matchMedia("(pointer: coarse)").matches;
    },
    isDown: function (action) {
      return !!this.down[action];
    },
    wasPressed: function (action) {
      return !!this.pressed[action];
    },
    endFrame: function () {
      this.pressed = {};
      this.pointer.pressed = false;
      this.anyKey = false;
    }
  };

  // ---------------------------------------------------------------- assets
  // Art lives in /Assets at the repository root; the manifest stores
  // repository-relative paths so the Roblox build can use the same table.
  var ASSET_BASE = "../Assets/";

  var Assets = {
    images: {},
    manifest: window.TLL_MANIFEST,
    ready: false,
    audio: {},
    load: function (onProgress) {
      var self = this;
      var paths = {};
      var m = this.manifest;
      Object.keys(m.sheets).forEach(function (k) {
        paths[k] = m.sheets[k].image;
      });
      Object.keys(m.env).forEach(function (k) {
        paths["env:" + k] = m.env[k];
      });

      var keys = Object.keys(paths);
      var loaded = 0;
      return new Promise(function (resolve) {
        if (!keys.length) resolve();
        keys.forEach(function (key) {
          var img = new Image();
          img.onload = function () {
            self.images[key] = img;
            loaded++;
            onProgress && onProgress(loaded / keys.length);
            if (loaded === keys.length) {
              self.ready = true;
              resolve();
            }
          };
          img.onerror = function () {
            console.error("failed to load", paths[key]);
            loaded++;
            if (loaded === keys.length) {
              self.ready = true;
              resolve();
            }
          };
          img.src = ASSET_BASE + paths[key];
        });
      });
    },
    img: function (key) {
      return this.images[key];
    },
    sheet: function (name) {
      return this.manifest.sheets[name];
    }
  };

  // ---------------------------------------------------------------- text
  // Silkscreen is a pixel font; it is only ever drawn at these sizes so the
  // glyph grid stays on whole pixels.
  var FONT_SIZES = [8, 16, 24, 32];
  var Text = {
    font: function (size, weight) {
      return (weight || 400) + " " + size + "px Silkscreen, monospace";
    },
    width: function (ctx, str, size, weight, spacing) {
      ctx.font = this.font(size, weight);
      var w = 0;
      for (var i = 0; i < str.length; i++) w += ctx.measureText(str[i]).width;
      return w + (spacing || 0) * Math.max(0, str.length - 1);
    },
    draw: function (ctx, str, x, y, opts) {
      opts = opts || {};
      var size = opts.size || 8;
      var weight = opts.weight || 400;
      var spacing = opts.spacing || 0;
      var align = opts.align || "left";
      ctx.font = this.font(size, weight);
      ctx.textBaseline = "top";
      var total = this.width(ctx, str, size, weight, spacing);
      var sx = align === "center" ? x - total / 2 : align === "right" ? x - total : x;
      sx = Math.round(sx);
      y = Math.round(y);
      if (opts.shadow) {
        ctx.fillStyle = opts.shadow;
        this._chars(ctx, str, sx + 1, y + 1, spacing, opts.alpha);
      }
      ctx.fillStyle = opts.color || "#f4ead6";
      this._chars(ctx, str, sx, y, spacing, opts.alpha);
      return total;
    },
    _chars: function (ctx, str, x, y, spacing, alpha) {
      var prevAlpha = ctx.globalAlpha;
      if (alpha !== undefined) ctx.globalAlpha = prevAlpha * alpha;
      var cx = x;
      for (var i = 0; i < str.length; i++) {
        ctx.fillText(str[i], cx, y);
        cx += ctx.measureText(str[i]).width + spacing;
      }
      ctx.globalAlpha = prevAlpha;
    }
  };

  // ---------------------------------------------------------------- draw
  var Draw = {
    sprite: function (ctx, img, frameW, frameH, frame, x, y, opts) {
      opts = opts || {};
      if (!img) return;
      var f = ((frame | 0) % Math.max(1, Math.floor(img.width / frameW))) | 0;
      var sx = f * frameW;
      var dx = Math.round(x);
      var dy = Math.round(y);
      var a = opts.alpha === undefined ? 1 : opts.alpha;
      if (a <= 0) return;
      var prev = ctx.globalAlpha;
      ctx.globalAlpha = prev * a;
      if (opts.flip) {
        ctx.save();
        ctx.translate(dx + frameW, dy);
        ctx.scale(-1, 1);
        ctx.drawImage(img, sx, 0, frameW, frameH, 0, 0, frameW, frameH);
        ctx.restore();
      } else {
        ctx.drawImage(img, sx, 0, frameW, frameH, dx, dy, frameW, frameH);
      }
      ctx.globalAlpha = prev;
    },
    image: function (ctx, img, x, y, opts) {
      opts = opts || {};
      if (!img) return;
      var prev = ctx.globalAlpha;
      ctx.globalAlpha = prev * (opts.alpha === undefined ? 1 : opts.alpha);
      ctx.drawImage(img, Math.round(x), Math.round(y));
      ctx.globalAlpha = prev;
    },
    // horizontally tiled layer (parallax skies in the source pack are built for
    // this); offset is pre-rounded so tiles never land on half pixels
    tileX: function (ctx, img, offsetX, y, width, opts) {
      opts = opts || {};
      if (!img) return;
      var w = img.width;
      var start = -(((offsetX % w) + w) % w);
      var prev = ctx.globalAlpha;
      ctx.globalAlpha = prev * (opts.alpha === undefined ? 1 : opts.alpha);
      for (var x = start; x < width; x += w) {
        ctx.drawImage(img, Math.round(x), Math.round(y));
      }
      ctx.globalAlpha = prev;
    },
    rect: function (ctx, x, y, w, h, color) {
      ctx.fillStyle = color;
      ctx.fillRect(Math.round(x), Math.round(y), Math.round(w), Math.round(h));
    },
    frameRect: function (ctx, x, y, w, h, fill, border) {
      this.rect(ctx, x, y, w, h, fill);
      if (border) {
        this.rect(ctx, x, y, w, 1, border);
        this.rect(ctx, x, y + h - 1, w, 1, border);
        this.rect(ctx, x, y, 1, h, border);
        this.rect(ctx, x + w - 1, y, 1, h, border);
      }
    },
    // stepped radial light: discrete rings instead of a smooth gradient, so the
    // lighting keeps the same pixel language as the art
    light: function (ctx, x, y, radius, color, steps, strength) {
      steps = steps || 5;
      strength = strength === undefined ? 1 : strength;
      var prev = ctx.globalCompositeOperation;
      ctx.globalCompositeOperation = "lighter";
      for (var i = steps; i >= 1; i--) {
        var r = (radius * i) / steps;
        ctx.globalAlpha = ((0.1 * (steps - i + 1)) / steps + 0.04) * strength;
        ctx.fillStyle = color;
        ctx.beginPath();
        ctx.arc(Math.round(x), Math.round(y), Math.round(r), 0, Math.PI * 2);
        ctx.fill();
      }
      ctx.globalAlpha = 1;
      ctx.globalCompositeOperation = prev;
    },
    vignette: function (ctx, strength) {
      var g = ctx.createRadialGradient(VW / 2, VH / 2, VH * 0.35, VW / 2, VH / 2, VH * 0.95);
      g.addColorStop(0, "rgba(0,0,0,0)");
      g.addColorStop(1, "rgba(0,0,0," + strength + ")");
      ctx.fillStyle = g;
      ctx.fillRect(0, 0, VW, VH);
    }
  };

  // ---------------------------------------------------------------- app
  var App = {
    init: function (canvas, ctx) {
      this.canvas = canvas;
      this.ctx = ctx;
      this.scene = null;
      this.time = 0;
      this.last = 0;
      this.running = false;
    },
    setScene: function (scene) {
      if (this.scene && this.scene.exit) this.scene.exit();
      this.scene = scene;
      if (scene.enter) scene.enter(this);
    },
    start: function () {
      var self = this;
      this.running = true;
      this.last = performance.now();
      function frame(now) {
        var dt = Math.min(0.05, (now - self.last) / 1000);
        self.last = now;
        self.time += dt;
        if (self.scene && self.scene.update) self.scene.update(dt, self);
        if (self.scene && self.scene.draw) self.scene.draw(self.ctx, self);
        Input.endFrame();
        requestAnimationFrame(frame);
      }
      requestAnimationFrame(frame);
    }
  };

  // ---------------------------------------------------------------- sound
  // One clip per cue, addressed by the key in the manifest's "sounds" table so
  // the Luau build can play the same cue off AssetIds.sounds[key]. Volume is
  // set per frame by whoever owns the cue (a fade, a squawk), which is exactly
  // what Sound.Volume does in Roblox.
  //
  // Browsers refuse to start audio before the player touches the page, so a
  // refused play is remembered and retried on the first key press or tap.
  var Sound = {
    paths: {},
    clips: {},
    blocked: false,
    init: function (manifest) {
      var self = this;
      var sounds = (manifest && manifest.sounds) || {};
      Object.keys(sounds).forEach(function (key) {
        self.paths[key] = sounds[key].file;
      });
      var retry = function () {
        if (!self.blocked) return;
        self.blocked = false;
        Object.keys(self.clips).forEach(function (key) {
          var clip = self.clips[key];
          if (clip.wanted && clip.paused) clip.play().catch(function () {});
        });
      };
      window.addEventListener("pointerdown", retry);
      window.addEventListener("keydown", retry);
    },
    clip: function (key) {
      if (!this.paths[key]) return null;
      if (!this.clips[key]) {
        var audio = new Audio(ASSET_BASE + this.paths[key]);
        audio.preload = "auto";
        this.clips[key] = audio;
      }
      return this.clips[key];
    },
    play: function (key, opts) {
      opts = opts || {};
      var clip = this.clip(key);
      if (!clip) return null;
      var self = this;
      clip.loop = !!opts.loop;
      clip.volume = opts.volume === undefined ? 1 : clamp(opts.volume, 0, 1);
      clip.wanted = true;
      try {
        clip.currentTime = 0;
      } catch (e) {}
      var p = clip.play();
      if (p && p.catch) {
        p.catch(function () {
          self.blocked = true;
        });
      }
      return clip;
    },
    setVolume: function (key, volume) {
      var clip = this.clips[key];
      if (clip) clip.volume = clamp(volume, 0, 1);
    },
    stop: function (key) {
      var clip = this.clips[key];
      if (!clip) return;
      clip.wanted = false;
      clip.pause();
    },
    isPlaying: function (key) {
      var clip = this.clips[key];
      return !!(clip && !clip.paused);
    }
  };

  Sound.init(window.TLL_MANIFEST);

  window.TLL = {
    VW: VW,
    VH: VH,
    clamp: clamp,
    lerp: lerp,
    approach: approach,
    easeOutCubic: easeOutCubic,
    smoothstep: smoothstep,
    mulberry32: mulberry32,
    Input: Input,
    Assets: Assets,
    Sound: Sound,
    Text: Text,
    Draw: Draw,
    App: App,
    FONT_SIZES: FONT_SIZES
  };
})();
