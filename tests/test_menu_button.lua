local mb = require("src.ui.menu_button")
local font = require("data.ui_font")

return {
  every_letter_is_rectangular_and_seven_tall = function()
    for ch, rows in pairs(font.glyphs) do
      T.eq(#rows, font.height, ch)
      for i, r in ipairs(rows) do T.eq(#r, #rows[1], ch .. " row " .. i) end
    end
    for c in ("ABCDEFGHIJKLMNOPQRSTUVWXYZ"):gmatch(".") do T.ok(font.glyphs[c], "missing " .. c) end
  end,
  -- Bold letters are one pixel wider than drawn, with a one-pixel gap between: PLAY is 6+6+6+6 + 3 gaps.
  text_width_counts_bold_and_gaps = function()
    T.eq(mb.textWidth("PLAY", 1), 27)
    T.eq(mb.textWidth("PLAY", 2), 54)
    T.eq(mb.textWidth("A A", 1), 6 + 1 + font.space + 1 + 6)
  end,
  -- The marquee bulbs run all the way round the border, evenly, clockwise from the top left.
  bulbs_ring_the_border = function()
    local b = mb.bulbs(160, 28, 8)
    T.ok(#b >= 40, "plenty of bulbs: " .. #b)
    local top, bottom, left, right = 0, 0, 0, 0
    for _, p in ipairs(b) do
      if p.y == 1 then top = top + 1 end
      if p.y == 28 - 3 then bottom = bottom + 1 end
      if p.x == 1 then left = left + 1 end
      if p.x == 160 - 3 then right = right + 1 end
    end
    T.eq(top, bottom); T.eq(left, right); T.ok(top > left)
    T.ok(b[2].x > b[1].x and b[2].y == b[1].y, "clockwise: along the top first")
  end,
  chase_runs_round = function()
    local lit0, lit1 = {}, {}
    for i = 1, 12 do lit0[i] = mb.chaseLit(i, 0); lit1[i] = mb.chaseLit(i, 1 / mb.CHASE_SPEED) end
    T.ok(lit0[1] and not lit0[2], "every few bulbs lit")
    T.ok(lit1[2] and not lit1[1], "a step later the light has moved on")
  end,
}
