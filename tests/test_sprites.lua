local sprites = require("data.sprites")
local palette = require("data.palette")
local expected = { player = 32, imp = 16, imp_b = 16, card = 8, chip_grey = 8, floor = 16, peg = 6, ball = 10 }
return {
  all_expected_sprites_exist_with_right_size = function()
    for name, size in pairs(expected) do
      local s = sprites[name]; T.ok(s, "missing sprite " .. name)
      T.eq(#s.rows * (s.scale or 1), size, name .. " height")
      T.eq(#s.rows[1] * (s.scale or 1), size, name .. " width")
    end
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
