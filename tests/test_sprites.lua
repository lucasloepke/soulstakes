local sprites = require("data.sprites")
local palette = require("data.palette")
local expected = { imp = 16, imp_b = 16, card = 8, chip_grey = 8, floor = 16, peg = 6, ball = 10, icon_deck = 16, icon_sleight = 16, icon_pockets = 16, hellhound = 20, ghost = 20, skeleton = 24, wraith = 24, demon = 32, chip_green = 8, chip_blue = 8, chip_red = 8, bullet = 6, suit_h = 5, suit_d = 5, suit_s = 5, suit_c = 5, devil = 32, devil_blink = 32, carpet = 16, devil_face = 64, devil_eyes = 64, devil_small = 32, devil_small_blink = 32 }
return {
  all_expected_sprites_exist_with_right_size = function()
    for name, size in pairs(expected) do
      local s = sprites[name]; T.ok(s, "missing sprite " .. name)
      T.eq(#s.rows * (s.scale or 1), size, name .. " height")
      T.eq(#s.rows[1] * (s.scale or 1), size, name .. " width")
    end
  end,
  player_is_20x24_at_2x = function() local p = sprites.player; T.eq(p.scale, 2); T.eq(#p.rows, 24); T.eq(#p.rows[1], 20) end,
  player_is_lean = function()
    local function filled(row) local n = 0; for c in row:gmatch("[^.]") do n = n + 1 end; return n end
    local widest = 0
    for _, r in ipairs(sprites.player.rows) do widest = math.max(widest, filled(r)) end
    T.ok(widest <= 14, "widest row " .. widest)
    for i = 15, 17 do T.ok(filled(sprites.player.rows[i]) <= 10, "waist row " .. i .. " is " .. filled(sprites.player.rows[i])) end
  end,
  floor_is_brighter_but_still_dark = function()
    local sum, n = 0, 0
    for _, row in ipairs(sprites.floor.rows) do for c in row:gmatch(".") do
      local col = palette[c]; if col then sum = sum + 0.2126 * col[1] + 0.7152 * col[2] + 0.0722 * col[3]; n = n + 1 end
    end end
    local lum = sum / n; T.ok(lum >= 0.09 and lum <= 0.2, "floor luminance " .. lum)
  end,
  devil_eyes_sit_in_the_sockets = function()
    local face, eyes, n = sprites.devil_face.rows, sprites.devil_eyes.rows, 0
    for y = 1, #eyes do for x = 1, #eyes[y] do
      if eyes[y]:sub(x, x) ~= "." then n = n + 1; T.eq(face[y]:sub(x, x), "k", "eye pixel at " .. x .. "," .. y .. " must sit on a dark socket") end
    end end
    T.ok(n >= 20, "eyes layer has " .. n .. " pixels")
  end,
  casino_props_sizes = function()
    local c, b, cd = sprites.plinko_cabinet, sprites.bj_table, sprites.candle
    T.eq(#c.rows[1] * c.scale, 40); T.eq(#c.rows * c.scale, 56)
    T.eq(#b.rows[1] * b.scale, 64); T.eq(#b.rows * b.scale, 32)
    T.eq(#cd.rows[1], 4); T.eq(#cd.rows, 10)
  end,
  every_loadout_item_has_an_icon_sprite = function()
    T.ok(sprites[require("data.weapons").deck.icon], "deck icon")
    for id, def in pairs(require("data.passives")) do T.ok(def.icon and sprites[def.icon], id .. " icon") end
  end,
  rows_rectangular_and_on_palette = function()
    for name, s in pairs(sprites) do
      for i, row in ipairs(s.rows) do
        T.eq(#row, #s.rows[1], name .. " row " .. i)
        for c in row:gmatch(".") do T.ok(c == "." or palette[c], name .. " uses off-palette char " .. c) end
      end
    end
  end,
}
