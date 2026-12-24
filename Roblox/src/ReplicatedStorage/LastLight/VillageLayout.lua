--!strict
--[[
	THE LAST LIGHT - Hollow Village layout.

	Single source of truth for world geometry, mirrored line for line from
	LAYOUT in BrowserPrototype/js/village.js. x is the left edge of the sprite,
	y is its baseline (the bottom of the art, where it meets the ground).

	Nothing here is generated at runtime: the layout is data, so both engines and
	any future editor tool read the same table.
]]

local Layout = {}

Layout.groundY = 214
Layout.worldWidth = 1480

Layout.houses = {
	{ art = "house-a", x = 120, y = 218, reality = "both" },
	{ art = "house-b", x = 372, y = 220, reality = "both" },
	{ art = "house-c", x = 700, y = 218, reality = "both" },
	{ art = "house-a", x = 1240, y = 218, reality = "both" },
	-- only stands in The Remembered, so the restored street shows a house that
	-- is simply not there in The Forgotten
	{ art = "house-c", x = 1010, y = 218, reality = "remembered" },
}

Layout.props = {
	{ art = "sign", x = 268, y = 220, solid = false },
	{ art = "street-lamp", x = 306, y = 220, solid = false, recharge = true, id = "lamp" },
	{ art = "barrel", x = 560, y = 218, solid = true },
	{ art = "crate", x = 588, y = 218, solid = true },
	{ art = "well", x = 880, y = 220, solid = true },
	{ art = "wagon", x = 1120, y = 220, solid = true },
}

-- The first memory: a child's chalk drawing still on the wall. The art is
-- 44x32 in Assets/sprites/props/drawing-remembered.png and ...-forgotten.png,
-- so these numbers are the image size, not a guess.
Layout.drawing = { x = 466, y = 178, width = 44, height = 32 }

Layout.text = {
	forgotten = {
		title = "THE DRAWING",
		lines = {
			"THE WALL IS COLD.",
			"",
			"SOMEONE HAS DRAWN ON IT IN CHALK.",
			"A HOUSE. A LIGHTHOUSE. THREE FIGURES.",
			"",
			"ONE OF THEM IS SCRATCHED OUT.",
		},
	},
	remembered = {
		title = "THE DRAWING",
		lines = {
			"THE CHALK IS WARM, AS IF JUST DRAWN.",
			"",
			"A HOUSE. A LIGHTHOUSE. THREE FIGURES.",
			"TWO SMALL. ONE TALL, STANDING BEHIND.",
			"",
			"IT WAS NEVER SCRATCHED OUT.",
			"IT WAS NEVER FINISHED.",
		},
	},
}

return Layout
