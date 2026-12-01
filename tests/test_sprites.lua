local sprites = require("data.sprites")
local palette = require("data.palette")
local expected = { player = 32, imp = 16, imp_b = 16, card = 8, chip_grey = 8, floor = 16, peg = 6, ball = 10, icon_deck = 16, icon_sleight = 16, icon_pockets = 16 }
return {
  all_expected_sprites_exist_with_right_size = function()
    for name, size in pairs(expected) do
      local s = sprites[name]; T.ok(s, "missing sprite " .. name)
      T.eq(#s.rows * (s.scale or 1), size, name .. " height")
      T.eq(#s.rows[1] * (s.scale or 1), size, name .. " width")
    end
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
