/* THE LAST LIGHT - The Hollow Village (first playable area)
 *
 * Scope is deliberately small: one street, one memory, one working lantern.
 * The layout table below is the single source of truth for world geometry and
 * is mirrored in Roblox/src/ReplicatedStorage/LastLight/VillageLayout.lua.
 */
(function () {
  "use strict";

  var T = window.TLL;
  var VW = T.VW;
  var VH = T.VH;

  var GROUND_Y = 214; // y of the player's feet
  var WORLD_W = 1480;

  var COLORS = {
    parchment: "#f4ead6",
    parchmentDim: "#9c8f7d",
    amber: "#ffc16b",
    ink: "#0a0812",
    panel: "rgba(9, 7, 16, 0.9)",
    panelEdge: "#3b3350"
  };

  // World layout. x = left edge, y = baseline (bottom of the sprite).
  var LAYOUT = {
    groundY: GROUND_Y,
    worldWidth: WORLD_W,
    houses: [
      { art: "house-a", x: 120, y: GROUND_Y + 4, reality: "both" },
      { art: "house-b", x: 372, y: GROUND_Y + 6, reality: "both" },
      { art: "house-c", x: 700, y: GROUND_Y + 4, reality: "both" },
      { art: "house-a", x: 1240, y: GROUND_Y + 4, reality: "both" },
      // only stands in The Remembered
      { art: "house-c", x: 1010, y: GROUND_Y + 4, reality: "remembered", ghostly: true }
    ],
    props: [
      { art: "sign", x: 268, y: GROUND_Y + 6, solid: false },
      { art: "street-lamp", x: 306, y: GROUND_Y + 6, solid: false, recharge: true },
      { art: "barrel", x: 560, y: GROUND_Y + 4, solid: true },
      { art: "crate", x: 588, y: GROUND_Y + 4, solid: true },
      { art: "well", x: 880, y: GROUND_Y + 6, solid: true },
      { art: "wagon", x: 1120, y: GROUND_Y + 6, solid: true }
    ],
    // The first memory: a child's chalk drawing, still on the wall after
    // everything. 44x32 matches Assets/sprites/props/drawing-*.png.
    drawing: { x: 466, y: GROUND_Y - 36, width: 44, height: 32 }
  };

  var FORGOTTEN_TEXT = [
    "THE WALL IS COLD.",
    "",
    "SOMEONE HAS DRAWN ON IT IN CHALK.",
    "A HOUSE. A LIGHTHOUSE. THREE FIGURES.",
    "",
    "ONE OF THEM IS SCRATCHED OUT."
  ];

  var REMEMBERED_TEXT = [
    "THE CHALK IS WARM, AS IF JUST DRAWN.",
    "",
    "A HOUSE. A LIGHTHOUSE. THREE FIGURES.",
    "TWO SMALL. ONE TALL, STANDING BEHIND.",
    "",
    "IT WAS NEVER SCRATCHED OUT.",
    "IT WAS NEVER FINISHED."
  ];

  function VillageScene(game) {
    this.game = game;
    this.t = 0;
    this.camX = 0;
    this.player = {
      x: 96,
      y: GROUND_Y,
      vx: 0,
      facing: 1,
      anim: 0,
      moving: false
    };
    this.reality = "forgotten";
    this.energy = 100;
    this.transition = 0; // 0..1 flash when switching realities
    this.transitionTarget = null;
    this.dialog = null;
    this.toast = null;
    this.toastTime = 0;
    this.nearItem = null;
    this.motes = [];
    var rnd = T.mulberry32(20260101);
    for (var i = 0; i < 26; i++) {
      this.motes.push({
        x: rnd() * WORLD_W,
        y: 60 + rnd() * 130,
        phase: rnd() * Math.PI * 2,
        speed: 3 + rnd() * 7,
        size: 1 + Math.floor(rnd() * 2)
      });
    }
  }

  VillageScene.prototype.enter = function () {
    this.toast = "THE HOLLOW VILLAGE";
    this.toastTime = 3.2;
  };

  // ------------------------------------------------------------ helpers
  VillageScene.prototype.solidBoxes = function () {
    var A = T.Assets;
    var out = [];
    for (var i = 0; i < LAYOUT.props.length; i++) {
      var p = LAYOUT.props[i];
      if (!p.solid) continue;
      var img = A.img("env:" + p.art);
      if (!img) continue;
      out.push({ x: p.x + 4, w: img.width - 8 });
    }
    return out;
  };

  VillageScene.prototype.visible = function (obj) {
    if (obj.reality === "both") return true;
    if (obj.reality === "remembered") return this.reality === "remembered";
    return this.reality === "forgotten";
  };

  // ------------------------------------------------------------ update
  VillageScene.prototype.update = function (dt, app) {
    var i = T.Input;
    this.t += dt;
    var p = this.player;

    if (this.toastTime > 0) this.toastTime -= dt;
    this.pollTouch();

    // ---- dialog takes over input
    if (this.dialog) {
      if (i.wasPressed("interact") || i.wasPressed("back") || i.wasPressed("confirm") || i.pointer.pressed) {
        this.dialog = null;
      }
      return;
    }

    // ---- movement
    var speed = 58;
    var dir = 0;
    if (i.isDown("left")) dir -= 1;
    if (i.isDown("right")) dir += 1;
    if (this.touchDir) dir = this.touchDir;

    p.vx = T.approach(p.vx, dir * speed, 0.22, dt);
    if (Math.abs(p.vx) < 0.6) p.vx = 0;
    p.x += p.vx * dt;
    if (dir !== 0) p.facing = dir > 0 ? 1 : -1;
    p.moving = Math.abs(p.vx) > 4;

    // ---- collision: world bounds, then solid props
    p.x = T.clamp(p.x, 18, WORLD_W - 18);
    var boxes = this.solidBoxes();
    for (var b = 0; b < boxes.length; b++) {
      var box = boxes[b];
      if (p.x > box.x - 8 && p.x < box.x + box.w + 8) {
        // push out to the side the player came from
        if (p.vx > 0) p.x = box.x - 8;
        else if (p.vx < 0) p.x = box.x + box.w + 8;
        p.vx = 0;
      }
    }

    // ---- animation clock
    var sheet = T.Assets.sheet("playerWalk");
    if (p.moving) {
      p.anim += dt * sheet.fps;
    } else {
      p.anim = 0;
    }

    // ---- camera
    var targetCam = T.clamp(p.x - VW * 0.45, 0, WORLD_W - VW);
    this.camX = T.approach(this.camX, targetCam, 0.12, dt);

    // ---- lantern
    if (this.transition > 0) {
      this.transition = Math.max(0, this.transition - dt * 2.4);
      if (this.transition === 0 && this.transitionTarget) {
        this.reality = this.transitionTarget;
        this.transitionTarget = null;
      }
    }
    if (i.wasPressed("lantern") || this.touchLantern) {
      this.touchLantern = false;
      this.toggleLantern();
    }
    if (this.reality === "remembered" && this.transition === 0) {
      this.energy = Math.max(0, this.energy - 7.5 * dt);
      if (this.energy === 0) {
        this.reality = "forgotten";
        this.transition = 1;
        this.showToast("THE LANTERN FADES");
      }
    }

    // ---- proximity
    this.nearItem = null;
    var dx = Math.abs(p.x - (LAYOUT.drawing.x + LAYOUT.drawing.width / 2));
    if (dx < 26) this.nearItem = "drawing";
    var lamp = LAYOUT.props[1];
    if (Math.abs(p.x - (lamp.x + 16)) < 24) this.nearItem = "lamp";

    // ---- interactions
    var interactPressed = i.wasPressed("interact") || this.touchInteract;
    this.touchInteract = false;
    if (this.nearItem === "drawing" && interactPressed) {
      this.dialog = {
        lines: this.reality === "remembered" ? REMEMBERED_TEXT : FORGOTTEN_TEXT,
        title: "THE DRAWING"
      };
    }
    if (this.nearItem === "lamp") {
      if (i.isDown("interact") && this.energy < 100) {
        this.energy = Math.min(100, this.energy + 45 * dt);
      }
      if (interactPressed && this.energy < 100) {
        this.energy = Math.min(100, this.energy + 40);
        this.showToast("THE LANTERN DRINKS THE LIGHT");
      }
    }
  };

  VillageScene.prototype.toggleLantern = function () {
    if (this.transition > 0 && this.transitionTarget) return;
    if (this.reality === "forgotten") {
      if (this.energy <= 4) {
        this.showToast("THE LANTERN IS DARK. FIND A LIGHT.");
        return;
      }
      this.transitionTarget = "remembered";
      this.transition = 1;
    } else {
      this.transitionTarget = "forgotten";
      this.transition = 1;
    }
  };

  VillageScene.prototype.showToast = function (msg) {
    this.toast = msg;
    this.toastTime = 2.4;
  };

  // ------------------------------------------------------------ draw
  VillageScene.prototype.draw = function (ctx, app) {
    var A = T.Assets;
    var D = T.Draw;
    ctx.imageSmoothingEnabled = false;
    var cam = Math.round(this.camX);

    // --- sky + distant city
    D.tileX(ctx, A.img("env:sky"), cam * 0.12, 0, VW);
    // city-tile is the mirrored, seam-free strip: the raw city layer does not
    // repeat cleanly and used to show a hard vertical seam when scrolling
    D.tileX(ctx, A.img("env:cityTile"), cam * 0.34, 0, VW);

    // --- buildings and props behind the player
    this.drawWorldLayer(ctx, cam, false);

    // --- ground
    var ground = A.img("env:ground");
    if (ground) {
      D.tileX(ctx, ground, -cam, GROUND_Y, VW);
      D.rect(ctx, 0, GROUND_Y + ground.height, VW, VH - GROUND_Y - ground.height, "#150f1f");
    }

    // --- drawing on the wall (draws after ground so it sits on the house)
    this.drawDrawing(ctx, cam);

    // --- player
    this.drawPlayer(ctx, cam);

    // --- props in front (none yet) and remembered-only atmosphere
    if (this.reality === "remembered") this.drawMotes(ctx, cam);

    // --- lighting grade ------------------------------------------------
    this.drawGrade(ctx, cam);

    // --- interface -----------------------------------------------------
    this.drawHud(ctx);
    if (this.dialog) this.drawDialog(ctx);
    if (this.toastTime > 0) {
      T.Text.draw(ctx, this.toast, VW / 2, 40, {
        size: 8,
        align: "center",
        color: COLORS.parchment,
        alpha: T.clamp(this.toastTime, 0, 1),
        shadow: "rgba(0,0,0,0.8)"
      });
    }
    this.drawTouchControls(ctx);
  };

  VillageScene.prototype.drawWorldLayer = function (ctx, cam, front) {
    var A = T.Assets;
    var D = T.Draw;
    var items = [];
    for (var i = 0; i < LAYOUT.houses.length; i++) items.push(LAYOUT.houses[i]);
    for (var j = 0; j < LAYOUT.props.length; j++) items.push(LAYOUT.props[j]);
    for (var k = 0; k < items.length; k++) {
      var it = items[k];
      if (!this.visible(it)) continue;
      var img = A.img("env:" + it.art);
      if (!img) continue;
      var x = it.x - cam;
      if (x > VW + 40 || x + img.width < -40) continue;
      var alpha = it.ghostly ? 0.82 : 1;
      D.image(ctx, img, x, it.y - img.height, { alpha: alpha });
      if (it.recharge) {
        // a small warm halo so the eye finds the working lamp
        D.light(ctx, x + img.width / 2, it.y - img.height + 14, 16, "#ffb85c", 4);
      }
    }
  };

  VillageScene.prototype.drawDrawing = function (ctx, cam) {
    var d = LAYOUT.drawing;
    var x = d.x - cam;
    if (x < -80 || x > VW + 80) return;
    // Two colourways of the same chalk art: in The Forgotten one figure is
    // scratched out, in The Remembered it never was. Drawn as the real sprite.
    var key =
      this.reality === "remembered" ? "env:drawing-remembered" : "env:drawing-forgotten";
    var img = T.Assets.img(key);
    if (img) {
      T.Draw.image(ctx, img, x, d.y, { alpha: this.reality === "remembered" ? 1 : 0.92 });
    }
    if (this.nearItem === "drawing") {
      T.Text.draw(ctx, "F  EXAMINE", x + d.width / 2, d.y - 12, {
        size: 8,
        align: "center",
        color: COLORS.amber,
        shadow: "rgba(0,0,0,0.9)"
      });
    }
  };

  VillageScene.prototype.drawPlayer = function (ctx, cam) {
    var A = T.Assets;
    var p = this.player;
    var sheet = p.moving ? A.sheet("playerWalk") : A.sheet("playerIdle");
    var img = A.img(p.moving ? "playerWalk" : "playerIdle");
    if (!img) return;
    var frame = p.moving ? Math.floor(p.anim) % sheet.frames : Math.floor(this.t * 6) % sheet.frames;
    var x = p.x - cam - sheet.frameWidth / 2;
    var y = p.y - sheet.frameHeight + 2;
    T.Draw.sprite(ctx, img, sheet.frameWidth, sheet.frameHeight, frame, x, y, {
      flip: p.facing < 0
    });
  };

  VillageScene.prototype.drawMotes = function (ctx, cam) {
    var t = this.t;
    ctx.save();
    ctx.globalCompositeOperation = "lighter";
    for (var i = 0; i < this.motes.length; i++) {
      var m = this.motes[i];
      var y = m.y + Math.sin(t * 0.6 + m.phase) * 6;
      var x = m.x - cam * 1.02 + ((t * m.speed) % 40) - 20;
      if (x < -10 || x > VW + 10) continue;
      ctx.globalAlpha = 0.25 + 0.25 * Math.sin(t * 1.7 + m.phase);
      ctx.fillStyle = "#ffce8a";
      ctx.fillRect(Math.round(x), Math.round(y), m.size, m.size);
    }
    ctx.restore();
  };

  VillageScene.prototype.drawGrade = function (ctx, cam) {
    var p = this.player;
    var px = p.x - cam;
    var py = p.y - 30;
    var remembered = this.reality === "remembered";

    ctx.save();
    ctx.globalCompositeOperation = "multiply";
    ctx.fillStyle = remembered ? "rgba(74,52,74,0.42)" : "rgba(26,20,52,0.72)";
    ctx.fillRect(0, 0, VW, VH);
    ctx.restore();

    if (remembered) {
      // a warm breath over the restored world
      ctx.save();
      ctx.globalCompositeOperation = "lighter";
      ctx.fillStyle = "rgba(120, 74, 40, 0.10)";
      ctx.fillRect(0, 0, VW, VH);
      ctx.restore();
      // lit windows: light, not new art
      for (var i = 0; i < LAYOUT.houses.length; i++) {
        var h = LAYOUT.houses[i];
        if (!this.visible(h)) continue;
        var himg = T.Assets.img("env:" + h.art);
        if (!himg) continue;
        var hx = h.x - cam;
        var hy = h.y - himg.height;
        T.Draw.light(ctx, hx + himg.width * 0.34, hy + himg.height * 0.42, 13, "#ffb668", 3);
        T.Draw.light(ctx, hx + himg.width * 0.68, hy + himg.height * 0.44, 13, "#ffb668", 3);
      }
    }

    // the lantern you carry
    // many fine bands instead of five coarse rings: the falloff stays stepped -
    // it is still drawn light, not a blurred photo glow - but the bands are too
    // close in value to read as circles
    T.Draw.light(ctx, px, py, remembered ? 62 : 54, "#ffb055", 9, 0.30);
    T.Draw.light(ctx, px, py, 14, "#fff0cf", 5, 0.16);

    T.Draw.vignette(ctx, remembered ? 0.42 : 0.62);

    if (this.transition > 0) {
      // a single expanding band of light on each switch
      var a = this.transition;
      ctx.save();
      ctx.globalCompositeOperation = "lighter";
      ctx.globalAlpha = a * 0.5;
      var r = (1 - a) * 220 + 20;
      ctx.strokeStyle = "rgba(255,214,150,0.8)";
      ctx.lineWidth = 2;
      ctx.beginPath();
      ctx.arc(Math.round(px), Math.round(py), Math.round(r), 0, Math.PI * 2);
      ctx.stroke();
      ctx.restore();
    }
  };

  VillageScene.prototype.drawHud = function (ctx) {
    var remembered = this.reality === "remembered";
    var label = remembered ? "THE REMEMBERED" : "THE FORGOTTEN";
    T.Text.draw(ctx, label, VW / 2, 10, {
      size: 8,
      align: "center",
      color: remembered ? COLORS.amber : "rgba(244,234,214,0.65)",
      shadow: "rgba(0,0,0,0.9)",
      spacing: 1
    });

    // lantern meter, bottom left
    var x = 12;
    var y = VH - 22;
    var w = 58;
    var h = 5;
    T.Draw.frameRect(ctx, x, y, w + 2, h + 2, "rgba(10,8,16,0.75)", "rgba(120,106,146,0.7)");
    var fill = Math.round((w * T.clamp(this.energy, 0, 100)) / 100);
    if (fill > 0) {
      T.Draw.rect(ctx, x + 1, y + 1, fill, h, remembered ? "#ffc16b" : "#8d7fb0");
    }
    T.Text.draw(ctx, "LANTERN", x, y - 10, {
      size: 8,
      color: "rgba(244,234,214,0.6)",
      shadow: "rgba(0,0,0,0.9)"
    });

    T.Text.draw(ctx, "E  LANTERN     F  EXAMINE", VW - 12, VH - 20, {
      size: 8,
      align: "right",
      color: "rgba(244,234,214,0.42)",
      shadow: "rgba(0,0,0,0.9)"
    });
  };

  VillageScene.prototype.drawDialog = function (ctx) {
    var d = this.dialog;
    var w = VW - 72;
    var h = 96;
    var x = 36;
    var y = VH - h - 26;
    T.Draw.rect(ctx, 0, 0, VW, VH, "rgba(4,3,8,0.55)");
    T.Draw.rect(ctx, x, y, w, h, COLORS.panel);
    T.Draw.rect(ctx, x, y, w, 1, COLORS.panelEdge);
    T.Draw.rect(ctx, x, y + h - 1, w, 1, COLORS.panelEdge);
    T.Draw.rect(ctx, x, y, 1, h, COLORS.panelEdge);
    T.Draw.rect(ctx, x + w - 1, y, 1, h, COLORS.panelEdge);
    T.Text.draw(ctx, d.title, x + 12, y + 10, { size: 8, color: COLORS.amber, spacing: 1 });
    for (var i = 0; i < d.lines.length; i++) {
      T.Text.draw(ctx, d.lines[i], x + 12, y + 26 + i * 9, {
        size: 8,
        color: COLORS.parchment
      });
    }
    T.Text.draw(ctx, "F / TAP TO CLOSE", x + w - 12, y + h - 14, {
      size: 8,
      align: "right",
      color: "rgba(244,234,214,0.5)"
    });
  };

  // ------------------------------------------------------------ touch
  VillageScene.prototype.drawTouchControls = function (ctx) {
    if (!T.Input.coarse) return;
    var t = this.t;
    this.touchButtons = [
      { id: "left", x: 14, y: VH - 52, w: 28, h: 28, glyph: "<" },
      { id: "right", x: 48, y: VH - 52, w: 28, h: 28, glyph: ">" },
      { id: "lantern", x: VW - 42, y: VH - 52, w: 28, h: 28, glyph: "E" },
      { id: "interact", x: VW - 76, y: VH - 52, w: 28, h: 28, glyph: "F" }
    ];
    for (var i = 0; i < this.touchButtons.length; i++) {
      var b = this.touchButtons[i];
      T.Draw.frameRect(ctx, b.x, b.y, b.w, b.h, "rgba(10,8,16,0.55)", "rgba(150,132,178,0.35)");
      T.Text.draw(ctx, b.glyph, b.x + b.w / 2, b.y + 9, {
        size: 8,
        align: "center",
        color: "rgba(244,234,214,0.7)"
      });
    }
  };

  // Touch controls are sampled every frame while a finger is down, so holding
  // left/right keeps walking and sliding onto another button switches action.
  VillageScene.prototype.pollTouch = function () {
    var i = T.Input;
    this.touchDir = 0;
    if (!T.Input.coarse || !i.pointer.down) return;
    var bx = i.pointer.x;
    var by = i.pointer.y;
    var hit = null;
    for (var k = 0; k < (this.touchButtons || []).length; k++) {
      var b = this.touchButtons[k];
      if (bx >= b.x && bx <= b.x + b.w && by >= b.y && by <= b.y + b.h) hit = b.id;
    }
    if (hit === "left") this.touchDir = -1;
    if (hit === "right") this.touchDir = 1;
    if (hit === "lantern" && i.pointer.pressed) this.touchLantern = true;
    if (hit === "interact" && i.pointer.pressed) this.touchInteract = true;
  };

  T.VillageScene = VillageScene;
  T.VILLAGE_LAYOUT = LAYOUT;
})();
