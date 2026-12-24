/* THE LAST LIGHT - opening lighthouse menu
 *
 * The menu is the game world, not a page: a pixel scene of a ridge above the
 * Hollow Village, a lighthouse beyond it, and two children running through the
 * grass. The lighthouse light fails, the world darkens, the children are gone,
 * the title arrives, and the menu becomes available.
 *
 * The timeline below is mirrored exactly in
 * Roblox/src/StarterPlayerScripts/LastLight/MenuController.lua. If you change a
 * number here, change it there.
 */
(function () {
  "use strict";

  var T = window.TLL;
  var VW = T.VW;
  var VH = T.VH;

  // --- timeline (seconds) -------------------------------------------------
  var TL = {
    calmEnd: 6.0, // steady light, children running
    flickerEnd: 8.2, // beam stutters
    // the dark arrives all at once, the way a room does when the switch goes, then
    // keeps seeping until the scene is properly night
    darkPlungeEnd: 8.9,
    darkPlungeTo: 0.78,
    darkEnd: 10.9, // world fades to night
    childSlowFrom: 7.4,
    childStopAt: 7.9, // they are standing still before the light goes
    childVanishAt: 9.0, // and then they are simply not there
    titleAt: 10.3,
    menuAt: 11.3,
    interactiveAt: 11.8
  };

  // The children enter from off the left edge and halt in the open meadow, with
  // both of them well inside the frame. Ringing the speed off the stopping point
  // means the pair lands where the shot is composed no matter how the timeline is
  // retimed, instead of drifting off the right edge where only one is visible.
  var CHILD_START_X = -34;
  var CHILD_STOP_X = 300;
  // integral of the ease-out below is half of the slow-down window, so the
  // distance covered is speed * (childSlowFrom + half the window)
  var CHILD_RUN_SPEED =
    (CHILD_STOP_X - CHILD_START_X) /
    (TL.childSlowFrom + (TL.childStopAt - TL.childSlowFrom) * 0.5);

  // --- layout -------------------------------------------------------------
  var RIDGE_Y = 214; // top of the foreground ridge
  var LIGHTHOUSE = { x: 366, baseY: 212 };

  var COLORS = {
    parchment: "#f4ead6",
    parchmentDim: "#9c8f7d",
    amber: "#ffc16b",
    amberDeep: "#e2892f",
    ink: "#0a0812",
    panel: "rgba(10, 8, 18, 0.96)",
    panelEdge: "#3b3350"
  };

  var MENU_ITEMS = [
    { id: "begin", label: "BEGIN JOURNEY" },
    { id: "continue", label: "CONTINUE", disabled: true, note: "NO SAVE" },
    { id: "settings", label: "SETTINGS" },
    { id: "credits", label: "CREDITS" }
  ];

  var CREDIT_LINES = [
    "THE LAST LIGHT",
    "A pixel-art mystery adventure",
    "",
    "ARTWORK",
    "Gothicvania Town - ansimuz (CC0)",
    "  pixelgameart.org / patreon.com/ansimuz",
    "Country Side Platform - ansimuz (CC0)",
    "Forest Boy - patvanmackelberg (CC0)",
    "OpenGameArt.org",
    "",
    "MUSIC",
    "Pascal Belisle (thetoadz)",
    "  rpg_village02 - attribution required",
    "",
    "TYPE",
    "Silkscreen - Jason Kottke (SIL OFL 1.1)",
    "",
    "BUILT WITH",
    "Luau + Roblox for the shipping build",
    "This browser build is the test harness",
    "",
    "No AI-generated artwork is used.",
    "Every sprite is artist-made and licensed."
  ];

  function MenuScene(game) {
    this.game = game;
    this.t = 0;
    this.state = "intro"; // intro | main | settings | credits
    this.selected = 0;
    this.screenFade = 0;
    this.settings = game.settings;
    this.rows = [];
    this.settingsRows = [];
    this.settingIndex = 0;
    this.creditsScroll = 0;
    this.hoverItem = -1;
  }

  MenuScene.prototype.enter = function () {
    this.t = 0;
    this.childX = CHILD_START_X;
  };

  // ------------------------------------------------------------ update
  MenuScene.prototype.update = function (dt, app) {
    var i = T.Input;
    this.t += dt;
    this.childX += this.childSpeed() * dt;

    if (this.state === "intro") {
      // The opening is not skippable while the light still burns: it is the
      // whole point of the scene. Once the world has gone dark it can be cut.
      if (this.t > TL.flickerEnd && (i.wasPressed("confirm") || i.pointer.pressed)) {
        this.t = Math.max(this.t, TL.interactiveAt);
        this.state = "main";
      }
      if (this.t >= TL.interactiveAt) this.state = "main";
      return;
    }

    if (this.state === "main") {
      if (i.wasPressed("down")) {
        this.selected = (this.selected + 1) % MENU_ITEMS.length;
      }
      if (i.wasPressed("up")) {
        this.selected = (this.selected + MENU_ITEMS.length - 1) % MENU_ITEMS.length;
      }
      // pointer hover + click
      var hovered = this.itemAt(i.pointer.x, i.pointer.y);
      this.hoverItem = hovered;
      if (hovered >= 0 && !i.pointer.touch) this.selected = hovered;
      if (i.pointer.pressed && hovered >= 0) {
        this.selected = hovered;
        this.activate();
      }
      if (i.wasPressed("confirm")) this.activate();
      return;
    }

    if (this.state === "credits") {
      if (i.wasPressed("back") || i.pointer.pressed) {
        this.state = "main";
        return;
      }
      if (i.isDown("down")) this.creditsScroll += 70 * dt;
      if (i.isDown("up")) this.creditsScroll = Math.max(0, this.creditsScroll - 70 * dt);
      return;
    }

    if (this.state === "settings") {
      if (i.wasPressed("back")) {
        this.state = "main";
        return;
      }
      // keyboard parity with the Roblox build: arrows choose a row, Enter flips it
      if (i.wasPressed("down") || i.wasPressed("up")) {
        this.settingIndex = (this.settingIndex + 1) % 2;
      }
      if (i.wasPressed("confirm")) this.toggleSetting(this.settingIndex);
      if (i.pointer.pressed) {
        var hit = this.rowAt(i.pointer.x, i.pointer.y);
        if (hit >= 0) {
          this.settingIndex = hit;
          this.toggleSetting(hit);
        } else this.state = "main";
      }
      return;
    }
  };

  MenuScene.prototype.activate = function () {
    var item = MENU_ITEMS[this.selected];
    if (!item || item.disabled) {
      this.flashNote = item && item.note ? "YOUR STORY WILL APPEAR HERE" : "";
      this.noteTime = 2.2;
      return;
    }
    if (item.id === "begin") {
      this.game.beginJourney();
    } else if (item.id === "settings") {
      this.state = "settings";
      this.settingIndex = 0;
    } else if (item.id === "credits") {
      this.state = "credits";
      this.creditsScroll = 0;
    }
  };

  MenuScene.prototype.toggleSetting = function (row) {
    if (row === 0) this.settings.reducedMotion = !this.settings.reducedMotion;
    if (row === 1) this.settings.music = !this.settings.music;
  };

  MenuScene.prototype.itemAt = function (px, py) {
    if (this.state !== "main") return -1;
    for (var k = 0; k < this.rows.length; k++) {
      var r = this.rows[k];
      if (px >= r.x && px <= r.x + r.w && py >= r.y && py <= r.y + r.h) return k;
    }
    return -1;
  };

  MenuScene.prototype.rowAt = function (px, py) {
    if (this.state !== "settings") return -1;
    for (var k = 0; k < this.settingsRows.length; k++) {
      var r = this.settingsRows[k];
      if (px >= r.x && px <= r.x + r.w && py >= r.y && py <= r.y + r.h) return k;
    }
    return -1;
  };

  // ------------------------------------------------------------ scene state
  MenuScene.prototype.lightLevel = function () {
    // 1 = fully lit, 0 = dead
    var t = this.t;
    if (t < TL.calmEnd) return 1;
    if (t < TL.flickerEnd) {
      var p = (t - TL.calmEnd) / (TL.flickerEnd - TL.calmEnd);
      // irregular stutter, never fully random-looking
      var f = Math.sin(t * 41.0) * 0.5 + Math.sin(t * 17.3 + 1.1) * 0.35 + Math.sin(t * 6.1) * 0.15;
      return T.clamp(1 - p * 0.55 + f * (0.25 + p * 0.55), 0.05, 1);
    }
    return 0;
  };

  MenuScene.prototype.darkness = function () {
    var t = this.t;
    if (t < TL.flickerEnd) return 0;
    // two stages, because they say different things: the first is the light being
    // taken away (fast and steep), the second is the world settling into night
    if (t < TL.darkPlungeEnd) {
      return TL.darkPlungeTo * T.smoothstep((t - TL.flickerEnd) / (TL.darkPlungeEnd - TL.flickerEnd));
    }
    var k = T.clamp((t - TL.darkPlungeEnd) / (TL.darkEnd - TL.darkPlungeEnd), 0, 1);
    return TL.darkPlungeTo + (1 - TL.darkPlungeTo) * T.smoothstep(k);
  };

  // ------------------------------------------------------------ draw
  MenuScene.prototype.draw = function (ctx, app) {
    var A = T.Assets;
    var D = T.Draw;
    var t = this.t;
    var light = this.lightLevel();
    var dark = this.darkness();

    ctx.imageSmoothingEnabled = false;

    // --- sky and distant city -------------------------------------------
    var drift = this.settings.reducedMotion ? 0 : t * 2.0;
    D.tileX(ctx, A.img("env:sky"), drift, 0, VW);
    // The far town is a single baked layer: hazed toward the sky at the top and
    // dissolved on its right edge, so it settles into the left of the frame and
    // leaves open dusk sky for the lighthouse instead of tiling a visible
    // repeat across the screen.
    D.image(ctx, A.img("env:cityFar"), 0, 0);

    // --- the lighthouse --------------------------------------------------
    var lh = A.sheet("lighthouse");
    var li = A.img("lighthouse");
    // the filament sits at (13, 13) inside the lighthouse sprite; the beam has to
    // leave from exactly there or it visibly detaches from the tower
    var lampX = LIGHTHOUSE.x + 13;
    var lampY = LIGHTHOUSE.baseY - lh.frameHeight + 13;
    this.lampX = lampX;
    this.lampY = lampY;

    // beam first, so the tower silhouette sits over its origin
    if (light > 0.02) this.drawBeam(ctx, lampX, lampY, light);

    D.sprite(ctx, li, lh.frameWidth, lh.frameHeight, 0, LIGHTHOUSE.x, LIGHTHOUSE.baseY - lh.frameHeight);

    // lamp glow (stepped, additive) grows with the beam
    if (light > 0.02) {
      D.light(ctx, lampX, lampY, 20 + light * 6, "#ffb85c", 4);
      ctx.globalAlpha = light;
      D.light(ctx, lampX, lampY, 7, "#fff3d2", 3);
      ctx.globalAlpha = 1;
    }

    // the lamp is dead, but a coal still ticks inside it: one warm pixel keeps
    // the eye on the tower through the dark part of the opening
    if (dark > 0.45) {
      var ember = 0.10 + 0.05 * Math.sin(t * 2.3);
      ctx.save();
      ctx.globalCompositeOperation = "lighter";
      D.rect(ctx, lampX - 2, lampY - 2, 4, 4, "rgba(214,120,60," + (ember * 0.5) + ")");
      D.rect(ctx, lampX - 1, lampY - 1, 2, 2, "rgba(255,184,110," + ember + ")");
      ctx.restore();
    }

    // --- foreground ridge ------------------------------------------------
    // dusk mist where the town meets the ridge, so the two layers read as
    // distance instead of colliding as flat shapes
    for (var m = 5; m >= 1; m--) {
      D.rect(ctx, 0, RIDGE_Y - m * 6, VW, 6, "rgba(122,74,98," + (0.035 * (6 - m)) + ")");
    }
    D.rect(ctx, 0, RIDGE_Y, VW, VH - RIDGE_Y, "#170f20");
    D.rect(ctx, 0, RIDGE_Y, VW, 1, "#221531");

    var gOff = this.settings.reducedMotion ? 0 : Math.sin(t * 1.4) * 1.5;
    var grass = A.img("env:grass");
    if (grass) {
      // the meadow the children run through, behind them
      D.tileX(ctx, grass, gOff, RIDGE_Y - grass.height + 2, VW, { alpha: 0.95 });
    }

    this.drawChildren(ctx);

    // a low fringe in front of their feet so they run through the grass
    if (grass) {
      D.tileX(ctx, grass, gOff + 26, RIDGE_Y - 4, VW, { alpha: 0.9 });
    }


    // --- the world going dark -------------------------------------------
    if (dark > 0.001) {
      ctx.save();
      ctx.globalCompositeOperation = "multiply";
      ctx.fillStyle = "rgba(26,20,52," + (0.72 * dark) + ")";
      ctx.fillRect(0, 0, VW, VH);
      ctx.restore();
      // a last wash of cold night air
      D.rect(ctx, 0, 0, VW, VH, "rgba(10,6,22," + 0.2 * dark + ")");
    }
    D.vignette(ctx, 0.5);

    // --- interface -------------------------------------------------------
    // a sub screen replaces the menu entirely: drawing the title and the rows
    // underneath it made the two layers collide through the pane
    var onSubScreen = this.state === "settings" || this.state === "credits";
    if (this.t > TL.titleAt && !onSubScreen) this.drawTitle(ctx);
    if (this.t > TL.menuAt && !onSubScreen) this.drawMenu(ctx);
    if (this.state === "settings") this.drawSettings(ctx);
    if (this.state === "credits") this.drawCredits(ctx);
    if (this.noteTime > 0) {
      this.noteTime -= 1 / 60;
      T.Text.draw(ctx, this.flashNote || "", VW / 2, 244, {
        size: 8,
        align: "center",
        color: COLORS.parchmentDim,
        alpha: T.clamp(this.noteTime, 0, 1)
      });
    }

    // small honest build stamp so nobody mistakes this for the finished game
    T.Text.draw(ctx, "PROTOTYPE 0.3.0", VW - 6, VH - 12, {
      size: 8,
      align: "right",
      color: "rgba(244,234,214,0.28)"
    });
  };

  // One description of the beam, used both to draw it and to work out whether it
  // is falling on a child. Two copies of this maths would drift apart and the
  // light would visibly miss the figure it is meant to be lighting.
  MenuScene.prototype.beamGeometry = function (x, y) {
    // The tower stands at the right edge with the whole scene to its left, so the
    // beam sweeps down and up across that side only. A sweep that also swung out
    // to the right would spend half its time off the frame, and the point of the
    // motion is that the light keeps raking back over the ridge.
    var sweep = Math.sin(this.t * 1.3) * 0.38 + 0.42; // 0.04 to 0.80 radians down
    return {
      x: x,
      y: y,
      // no vertical squash: the beam is aimed, so its angle has to be the real
      // angle on screen or the light lands somewhere other than where it is aimed
      dx: -Math.cos(sweep),
      dy: Math.sin(sweep),
      len: 272,
      spread: 0.125 + 0.04 * Math.abs(sweep)
    };
  };

  // 0..1 - how squarely the beam is falling on a point. Soft at the edge of the
  // cone, fading toward the end of its reach, and gone when the lamp is dead.
  MenuScene.prototype.beamHit = function (b, px, py) {
    var vx = px - b.x;
    var vy = py - b.y;
    var d = Math.sqrt(vx * vx + vy * vy);
    if (d < 4 || d > b.len) return 0;
    var axis = Math.sqrt(b.dx * b.dx + b.dy * b.dy);
    var cos = (vx * b.dx + vy * b.dy) / (d * axis);
    if (cos <= 0) return 0;
    var ang = Math.acos(Math.min(1, cos));
    // The drawn beam is three stacked wedges and its outer edge is nearly
    // invisible, so the light has to be measured against the bright core. Using
    // the full cone made children glow while no visible light touched them.
    var half = Math.atan(b.spread * 0.6);
    var across = T.clamp(1 - (ang - half * 0.3) / (half * 0.7), 0, 1);
    var reach = T.clamp(1 - (d - b.len * 0.45) / (b.len * 0.55), 0, 1);
    return T.smoothstep(across) * reach * this.lightLevel();
  };

  MenuScene.prototype.drawBeam = function (ctx, x, y, light) {
    var b = this.beamGeometry(x, y);
    var len = b.len;
    var spread = b.spread;
    var tipX = b.x + b.dx * len;
    var tipY = b.y + b.dy * len;

    ctx.save();
    ctx.globalCompositeOperation = "lighter";
    var layers = [
      { w: 1.0, a: 0.13 },
      { w: 0.62, a: 0.18 },
      { w: 0.28, a: 0.24 }
    ];
    for (var i = 0; i < layers.length; i++) {
      var L = layers[i];
      ctx.globalAlpha = L.a * light;
      var g = ctx.createLinearGradient(x, y, tipX, tipY);
      g.addColorStop(0, "rgba(255,236,190,1)");
      g.addColorStop(0.55, "rgba(255,196,110,0.5)");
      g.addColorStop(1, "rgba(255,170,80,0)");
      ctx.fillStyle = g;
      ctx.beginPath();
      ctx.moveTo(x, y);
      ctx.lineTo(tipX, tipY - spread * len * L.w);
      ctx.lineTo(tipX, tipY + spread * len * L.w);
      ctx.closePath();
      ctx.fill();
    }
    ctx.restore();
  };

  MenuScene.prototype.childSpeed = function () {
    var t = this.t;
    if (t < TL.childSlowFrom) return CHILD_RUN_SPEED;
    var k = T.clamp((t - TL.childSlowFrom) / (TL.childStopAt - TL.childSlowFrom), 0, 1);
    return CHILD_RUN_SPEED * (1 - T.smoothstep(k));
  };

  MenuScene.prototype.drawChildren = function (ctx) {
    // Snuffed out with the light. No walking off the edge, no long dissolve:
    // they are standing there, and then they are not, which is the beat the
    // whole opening is built on.
    if (this.t >= TL.childVanishAt) return;

    var A = T.Assets;
    var D = T.Draw;
    var sheet = A.sheet("childWalkDusk");
    var img = A.img("childWalkDusk");
    if (!img) return;
    // the same frames graded as if standing in the beam, crossfaded over the top
    var litSheet = A.sheet("childWalkLit");
    var litImg = A.img("childWalkLit");

    var t = this.t;
    var moving = this.childSpeed() > 2;
    var i1 = moving ? Math.floor(t * 10) % sheet.frames : 0;
    var i2 = moving ? Math.floor(t * 10 + 3) % sheet.frames : 0;
    var bob = moving && Math.sin(t * 10) > 0 ? 0 : 1;

    var c1x = this.childX;
    var c1y = RIDGE_Y - sheet.frameHeight + 7 - bob;
    var c2x = this.childX + 34;
    var c2y = RIDGE_Y - sheet.frameHeight + 9 + (bob ? 0 : 1);

    var b = this.lampX !== undefined ? this.beamGeometry(this.lampX, this.lampY) : null;
    var pairs = [[c1x, c1y, i1], [c2x, c2y, i2]];
    for (var p = 0; p < pairs.length; p++) {
      var cx = pairs[p][0];
      var cy = pairs[p][1];
      var frame = pairs[p][2];
      D.sprite(ctx, img, sheet.frameWidth, sheet.frameHeight, frame, cx, cy, { alpha: 1 });
      if (b && litImg) {
        // torso height, so the beam lights them where the light actually lands
        var hit = this.beamHit(b, cx + sheet.frameWidth / 2, cy + 8);
        if (hit > 0.01) {
          D.sprite(ctx, litImg, litSheet.frameWidth, litSheet.frameHeight, frame, cx, cy, { alpha: hit });
        }
      }
    }
  };


  MenuScene.prototype.drawTitle = function (ctx) {
    var age = this.t - TL.titleAt;
    var a = T.clamp(age / 1.1, 0, 1);
    var rise = (1 - T.easeOutCubic(a)) * 5;
    var line1 = "THE LAST";
    var line2 = "LIGHT";
    T.Text.draw(ctx, line1, VW / 2, 52 - rise, {
      size: 32,
      weight: 700,
      align: "center",
      spacing: 2,
      color: COLORS.parchment,
      alpha: a,
      shadow: "rgba(0,0,0,0.55)"
    });
    T.Text.draw(ctx, line2, VW / 2, 88 - rise, {
      size: 32,
      weight: 700,
      align: "center",
      spacing: 2,
      color: COLORS.amber,
      alpha: a,
      shadow: "rgba(0,0,0,0.55)"
    });
    T.Text.draw(ctx, "SOME THINGS DISAPPEAR. OTHERS ARE FORGOTTEN.", VW / 2, 128, {
      size: 8,
      align: "center",
      color: COLORS.parchmentDim,
      alpha: a * 0.9
    });
  };

  MenuScene.prototype.drawMenu = function (ctx) {
    var age = this.t - TL.menuAt;
    var a = T.clamp(age / 0.8, 0, 1);
    this.rows = [];
    var x = VW / 2;
    var y0 = 158;
    var gap = 19;

    for (var i = 0; i < MENU_ITEMS.length; i++) {
      var item = MENU_ITEMS[i];
      var y = y0 + i * gap;
      var sel = i === this.selected;
      var textW = T.Text.width(ctx, item.label, 16, 400, 1);
      var rowW = textW + 44;
      this.rows.push({ x: x - rowW / 2, y: y - 4, w: rowW, h: 15 });

      if (sel) {
        // selection is a warm pool of lantern light, not a highlight bar
        ctx.save();
        ctx.globalCompositeOperation = "lighter";
        // squashed circle = a wide pool of light rather than a light box, so the
        // highlight never shows a rectangular edge
        ctx.translate(x, y + 6);
        ctx.scale(1, 0.3);
        var g = ctx.createRadialGradient(0, 0, 2, 0, 0, rowW * 0.72);
        g.addColorStop(0, "rgba(255,180,90,0.26)");
        g.addColorStop(1, "rgba(255,180,90,0)");
        ctx.fillStyle = g;
        ctx.fillRect(-rowW * 0.72, -rowW * 0.72, rowW * 1.44, rowW * 1.44);
        ctx.restore();
      }

      var color = item.disabled ? "#5c5346" : sel ? COLORS.amber : COLORS.parchment;
      T.Text.draw(ctx, item.label, x, y, {
        size: 16,
        align: "center",
        spacing: 1,
        color: color,
        alpha: a,
        shadow: "rgba(0,0,0,0.6)"
      });
      if (sel) {
        T.Text.draw(ctx, ">", x - rowW / 2 + 2, y, {
          size: 16,
          color: COLORS.amber,
          alpha: a,
          shadow: "rgba(0,0,0,0.6)"
        });
        T.Text.draw(ctx, "<", x + rowW / 2 - 10, y, {
          size: 16,
          color: COLORS.amber,
          alpha: a,
          shadow: "rgba(0,0,0,0.6)"
        });
      }
      if (item.disabled) {
        T.Text.draw(ctx, item.note, x + textW / 2 + 12, y + 4, {
          size: 8,
          color: "#4a4338",
          alpha: a
        });
      }
    }

    // The "your story will appear here" note uses this same footer line, so the
    // hint stands down while the note is up rather than drawing through it.
    if (!(this.noteTime > 0)) {
      T.Text.draw(ctx, "ARROWS MOVE   ENTER SELECT", VW / 2, VH - 24, {
        size: 8,
        align: "center",
        color: "rgba(244,234,214,0.45)",
        alpha: a
      });
    }
  };

  MenuScene.prototype.drawPanel = function (ctx, x, y, w, h) {
    T.Draw.rect(ctx, x, y, w, h, COLORS.panel);
    T.Draw.rect(ctx, x, y, w, 1, COLORS.panelEdge);
    T.Draw.rect(ctx, x, y + h - 1, w, 1, COLORS.panelEdge);
    T.Draw.rect(ctx, x, y, 1, h, COLORS.panelEdge);
    T.Draw.rect(ctx, x + w - 1, y, 1, h, COLORS.panelEdge);
    // corner ticks
    T.Draw.rect(ctx, x + 3, y + 3, 2, 1, COLORS.amberDeep);
    T.Draw.rect(ctx, x + w - 5, y + h - 4, 2, 1, COLORS.amberDeep);
  };

  MenuScene.prototype.drawSettings = function (ctx) {
    var x = 70;
    var y = 44;
    var w = VW - 140;
    var h = 178;
    this.drawPanel(ctx, x, y, w, h);
    T.Text.draw(ctx, "SETTINGS", VW / 2, y + 12, {
      size: 16,
      weight: 700,
      align: "center",
      color: COLORS.parchment
    });
    T.Text.draw(ctx, "A FEW WAYS TO SHAPE THE EXPERIENCE", VW / 2, y + 32, {
      size: 8,
      align: "center",
      color: COLORS.parchmentDim
    });

    this.settingsRows = [];
    var rows = [
      { label: "REDUCED MOTION", value: this.settings.reducedMotion ? "ON" : "OFF" },
      { label: "MUSIC", value: this.settings.music ? "ON" : "OFF" }
    ];
    for (var i = 0; i < rows.length; i++) {
      var ry = y + 56 + i * 22;
      this.settingsRows.push({ x: x + 12, y: ry - 4, w: w - 24, h: 16 });
      if (i === this.settingIndex) {
        ctx.fillStyle = "rgba(255,193,107,0.14)";
        ctx.fillRect(x + 10, ry - 4, w - 20, 15);
      }
      T.Text.draw(ctx, rows[i].label, x + 16, ry, { size: 8, color: COLORS.parchment });
      T.Text.draw(ctx, "[ " + rows[i].value + " ]", x + w - 16, ry, {
        size: 8,
        align: "right",
        color: COLORS.amber
      });
    }
    T.Text.draw(ctx, "GAMEPLAY AND AUDIO OPTIONS ARRIVE WITH THEIR SYSTEMS.", x + 16, y + 112, {
      size: 8,
      color: COLORS.parchmentDim
    });
    T.Text.draw(ctx, "ESC / TAP TO RETURN", VW / 2, y + h - 22, {
      size: 8,
      align: "center",
      color: "rgba(244,234,214,0.5)"
    });
  };

  MenuScene.prototype.drawCredits = function (ctx) {
    var x = 52;
    var y = 32;
    var w = VW - 104;
    var h = 202;
    this.drawPanel(ctx, x, y, w, h);
    T.Text.draw(ctx, "CREDITS", VW / 2, y + 10, {
      size: 16,
      weight: 700,
      align: "center",
      color: COLORS.parchment
    });
    ctx.save();
    ctx.beginPath();
    ctx.rect(x + 2, y + 30, w - 4, h - 52);
    ctx.clip();
    var lineH = 10;
    for (var i = 0; i < CREDIT_LINES.length; i++) {
      // lines start on the clip edge and step by exactly one line, so a line is
      // either fully visible or not drawn at all
      var ly = y + 30 + i * lineH - this.creditsScroll;
      if (ly < y + 26 || ly > y + h - 20) continue;
      var line = CREDIT_LINES[i];
      var isHead = line === line.toUpperCase() && line.length > 2 && line.indexOf("(") < 0;
      T.Text.draw(ctx, line, x + 14, ly, {
        size: 8,
        color: isHead ? COLORS.amber : COLORS.parchmentDim
      });
    }
    ctx.restore();
    // feathered edges: a scrolling list clips mid-glyph, which reads as a bug
    // unless the cut is softened. Three stepped bands, on the pixel grid.
    var top = y + 30;
    var bottom = y + h - 22;
    for (var b = 0; b < 3; b++) {
      var a = [0.85, 0.55, 0.25][b];
      T.Draw.rect(ctx, x + 2, top + b * 2, w - 4, 2, "rgba(10,8,18," + a + ")");
      T.Draw.rect(ctx, x + 2, bottom - b * 2 - 2, w - 4, 2, "rgba(10,8,18," + a + ")");
    }
    T.Text.draw(ctx, "ESC / TAP TO RETURN", VW / 2, y + h - 14, {
      size: 8,
      align: "center",
      color: "rgba(244,234,214,0.5)"
    });
  };

  // Credits and settings need a pointer-only exit on touch devices.
  MenuScene.prototype.handlePointerExit = function (px, py) {
    if (this.state === "main") return false;
    return true;
  };

  T.MenuScene = MenuScene;
  T.MENU_TIMELINE = TL;
})();
