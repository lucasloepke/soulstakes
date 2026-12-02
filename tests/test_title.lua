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
    for i, r in ipairs(font.chip) do T.eq(#r, #font.chip[1], "chip row " .. i) end
  end,
  soulstakes_lays_out_with_the_chip_and_tail = function()
    local t = title.build("SOULSTAKES")
    -- S O U L S T A K E S: T and E are six wide, the rest seven, the chip's slot nine, a gap after each
    -- letter, then the tail (nine) right after the last S
    T.eq(t.w, 7 + 9 + 7 + 7 + 7 + 6 + 7 + 7 + 6 + 7 + 9 + 9)
    T.eq(t.h, font.height + 2) -- the red depth hangs 2 below
    T.eq(t.chip.glyph, 2); T.eq(t.chip.x, 8); T.eq(t.chip.w, #font.chip[1])
    T.eq(count(t.fill, function(c) return c.glyph == 2 end), 0, "the chip is drawn as one image, not cells")
    T.ok(count(t.fill, function(c) return c.tail and c.glyph == 10 end) > 0, "the tail rides the last S")
    T.eq(#t.boxes, 10)
    T.eq(t.boxes[1].x, 0); T.eq(t.boxes[1].w, 7); T.eq(t.boxes[2].x, 8); T.eq(t.boxes[3].x, 18)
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
  -- The chip's picture carries its outline and red depth, so the whole thing squeezes as one when it flips.
  chip_picture_has_outline_and_depth = function()
    local px = title.chipPixels(font.chip)
    T.eq(px.h, #font.chip + 3); T.eq(px.w, #font.chip[1] + 2) -- 1 outline each side, 2 depth below
    T.eq(px[1][1], nil) -- the corner stays clear
    T.eq(px[2][2 + 2], font.chip[1]:sub(3, 3)) -- the chip itself, shifted in by the outline
    T.eq(px[1][4], "k") -- outline above the rim
    local bottom = px[px.h]
    local any = false; for x = 1, px.w do if bottom[x] == "d" then any = true end end
    T.ok(any, "dark depth on the last row")
  end,
  hot_chip_is_white_inside_its_outline = function()
    local px = title.chipPixels(font.chip, true)
    T.eq(px[2][4], "w"); T.eq(px[1][4], "k")
  end,
}
