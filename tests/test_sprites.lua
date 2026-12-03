local sprites = require("data.sprites")
local palette = require("data.palette")
local expected = { imp = 16, imp_b = 16, card = 8, chip_grey = 8, floor = 16, peg = 6, ball = 10, icon_deck = 16, icon_sleight = 16, icon_pockets = 16, icon_felt = 16, icon_streak = 16, icon_drinks = 16, icon_edge = 16, icon_vest = 16, icon_shoes = 16, icon_stacked_deck = 16, icon_snake_eyes = 16, icon_double_eagle = 16, icon_wheel = 16, icon_lock = 16, hellhound = 20, ghost = 20, skeleton = 24, wraith = 24, demon = 32, chip_green = 8, chip_blue = 8, chip_red = 8, bullet = 6, suit_h = 5, suit_d = 5, suit_s = 5, suit_c = 5 }
return {
  all_expected_sprites_exist_with_right_size = function()
    for name, size in pairs(expected) do
      local s = sprites[name]; T.ok(s, "missing sprite " .. name)
      T.eq(#s.rows * (s.scale or 1), size, name .. " height")
      T.eq(#s.rows[1] * (s.scale or 1), size, name .. " width")
    end
  end,
  player_is_drawn_art_not_a_map = function()
    T.eq(sprites.player, nil)
    local f = io.open("assets/sprites/player.png", "rb"); T.ok(f, "assets/sprites/player.png missing")
    if f then f:close() end
  end,
  floor_is_brighter_but_still_dark = function()
    local sum, n = 0, 0
    for _, row in ipairs(sprites.floor.rows) do for c in row:gmatch(".") do
      local col = palette[c]; if col then sum = sum + 0.2126 * col[1] + 0.7152 * col[2] + 0.0722 * col[3]; n = n + 1 end
    end end
    local lum = sum / n; T.ok(lum >= 0.09 and lum <= 0.2, "floor luminance " .. lum)
  end,
  every_loadout_item_has_an_icon_sprite = function()
    T.ok(sprites[require("data.weapons").deck.icon], "deck icon")
    for id, def in pairs(require("data.passives")) do T.ok(def.icon and sprites[def.icon], id .. " icon") end
    for id, def in pairs(require("data.weapons")) do
      if type(def) == "table" and def.evolution then T.ok(sprites[def.evolution.icon], id .. " evolution icon") end
    end
    T.ok(sprites.icon_lock, "padlock")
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
