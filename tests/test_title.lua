local title = require("src.ui.title")
local font = require("data.title_font")

local function count(list, pred) local n = 0; for _, c in ipairs(list) do if pred(c) then n = n + 1 end end return n end

return {
  every_glyph_is_rectangular_and_full_height = function()
    for ch, rows in pairs(font.glyphs) do
      T.eq(#rows, font.height, ch .. " height")
      for i, r in ipairs(rows) do T.eq(#r, #rows[1], ch .. " row " .. i) end
    end
  end,
  soulstakes_lays_out_with_the_chip_and_tail = function()
    local t = title.build("SOULSTAKES")
    -- S O U L S T A K E S: T and E are six wide, the rest seven, the chip's slot twelve, a gap after
    -- each letter, then the tail (nine) right after the last S
    T.eq(t.w, 7 + 12 + 7 + 7 + 7 + 6 + 7 + 7 + 6 + 7 + 9 + 9)
    T.eq(t.h, font.height + 2) -- the red depth hangs 2 below
    T.eq(t.chip.glyph, 2); T.eq(t.chip.x, 8); T.eq(t.chip.w, font.chipSlot)
    T.eq(count(t.fill, function(c) return c.glyph == 2 end), 0, "the chip is drawn as one image, not cells")
    T.ok(count(t.fill, function(c) return c.tail and c.glyph == 10 end) > 0, "the tail rides the last S")
    T.eq(t.lw, 7 + 12 + 7 + 7 + 7 + 6 + 7 + 7 + 6 + 7 + 9, "the letters alone, without the tail")
    T.eq(#t.boxes, 10)
    T.eq(t.boxes[1].x, 0); T.eq(t.boxes[1].w, 7); T.eq(t.boxes[2].x, 8); T.eq(t.boxes[3].x, 21)
  end,
  outline_surrounds_each_letter_but_never_covers_it = function()
    local t = title.build("SOULSTAKES")
    local filled = {}
    for _, c in ipairs(t.fill) do filled[c.glyph .. ":" .. c.x .. "," .. c.y] = true end
    for _, c in ipairs(t.outline) do T.ok(not filled[c.glyph .. ":" .. c.x .. "," .. c.y], "outline over its own letter") end
    T.ok(#t.outline > 0 and #t.depth > 0)
  end,
  glint_sweeps_then_rests = function()
    T.ok(title.glintAt(title.GLINT_EVERY - title.GLINT_TIME / 2, 91) ~= nil, "mid-sweep")
    T.eq(title.glintAt(1, 91), nil)
  end,
  chip_flips_now_and_then = function()
    T.near(title.chipScale(0.1), 1, 1e-9)
    T.ok(math.abs(title.chipScale(title.FLIP_EVERY - title.FLIP_TIME / 4)) < 0.1, "edge-on mid-flip")
  end,
  -- The chip picture (assets/sprites/title_chip.png) gets the letters' red depth two rows under it, so
  -- the whole thing squeezes as one image when it flips; hot (falling in the intro) whitens all but the outline.
  chip_composite_adds_depth_under_the_picture = function()
    local px = { -- a 3x2 picture: a black outline pixel, a red one, a gap
      { { 0, 0, 0, 1 }, { 0.5, 0, 0, 1 }, nil },
      { nil, { 0.5, 0, 0, 1 }, nil },
    }
    local src = { w = 3, h = 2, get = function(x, y) return px[y][x] end }
    local g = title.chipComposite(src)
    T.eq(g.w, 3); T.eq(g.h, 4)
    T.eq(g[1][2][1], 0.5) -- the picture itself
    T.eq(g[2][1], "r") -- under the outline pixel: the near depth
    T.eq(g[3][2], "r"); T.eq(g[4][2], "d") -- under the bottom pixel: near then far
    T.eq(g[1][3], nil)
    local hot = title.chipComposite(src, true)
    T.eq(hot[1][1][1], 0); T.eq(hot[1][2], "w")
  end,
  -- Centring ignores the tail: the letters sit centred and the tail hangs off to the right.
  centred_on_the_letters = function()
    local t = title.build("SOULSTAKES")
    local first = title.letterCenter(1, 320) - t.boxes[1].w / 2 * title.P
    local last = title.letterCenter(10, 320) + t.boxes[10].w / 2 * title.P
    T.eq(first + last, 640)
  end,
}
