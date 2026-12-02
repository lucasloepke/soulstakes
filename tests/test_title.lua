local title = require("src.ui.title")
local font = require("data.title_font")

local function count(list, pred) local n = 0; for _, c in ipairs(list) do if pred(c) then n = n + 1 end end return n end

return {
  every_glyph_is_rectangular_and_full_height = function()
    for ch, rows in pairs(font.glyphs) do
      T.eq(#rows, font.height, ch .. " height")
      for i, r in ipairs(rows) do T.eq(#r, #rows[1], ch .. " row " .. i) end
    end
    T.eq(#font.chip, font.height)
  end,
  soulstakes_lays_out_with_the_chip_and_tail = function()
    local t = title.build("SOULSTAKES")
    -- 9 seven-wide letters but T and E are six, the chip is nine, a gap after each, then the tail
    T.eq(t.w, 7 + 9 + 7 + 7 + 7 + 6 + 7 + 7 + 6 + 7 + 9 + 9)
    T.eq(t.h, font.height + 2) -- the red depth hangs 2 below
    T.ok(count(t.fill, function(c) return c.glyph == 2 and c.chip end) > 0, "the O is a chip")
    T.ok(count(t.fill, function(c) return c.chip and c.glyph ~= 2 end) == 0)
    T.ok(count(t.fill, function(c) return c.tail and c.glyph == 10 end) > 0, "the tail rides the last S")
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
}
