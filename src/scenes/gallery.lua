-- Dev scene: shows every sprite at 1x and 3x. Start with `love . --scene gallery`.
local sprites = require("src.gfx.sprites")
local maps = require("data.sprites")
local gallery = {}

function gallery:draw()
  local names = {}
  for n in pairs(maps) do names[#names + 1] = n end
  table.sort(names)
  for x = 0, 640, 16 do for y = 200, 360, 16 do sprites.draw("floor", x + 8, y + 8) end end
  love.graphics.setFont(Game.fonts.small)
  for i, n in ipairs(names) do
    local x = 40 + (i - 1) * 72
    sprites.draw(n, x, 40)
    sprites.draw(n, x, 110, { sx = 3 })
    love.graphics.print(n, x - 20, 160)
  end
  sprites.draw("imp", 100, 260, { flash = true })
  sprites.draw("player", 160, 260, { sx = -1 })
end

return gallery
