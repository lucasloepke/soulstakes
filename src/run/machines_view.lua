-- Draws the cursed slot machines, their glow, the "pull" prompt and what a pull paid.
local cursed = require("src.game.cursed_slots")
local sprites = require("src.gfx.sprites")
local colors = require("src.ui.colors")
local view = {}
local SCALE = 1.5

function view.draw(list, camX, camY, t)
  for _, m in ipairs(list) do
    if m.x > camX - 40 and m.x < camX + 680 and m.y > camY - 60 and m.y < camY + 400 then
      local h = sprites.get("arena_cursed_slot"):getHeight() * SCALE
      local shake = m.spinT > 0 and math.sin(t * 60) * 1 or 0
      love.graphics.setColor(0, 0, 0, 0.45); love.graphics.ellipse("fill", m.x, m.y, 16, 4)
      love.graphics.setColor(1, 1, 1, 1)
      sprites.draw("arena_cursed_slot", m.x + shake, m.y - h / 2 + 2, { sx = SCALE })
      if m.spinT > 0 then -- the reels blur while it spins
        for i = 0, 2 do
          colors.set(({ "V", "R", "y", "w" })[1 + math.floor(t * 20 + i * 1.7) % 4])
          love.graphics.rectangle("fill", m.x - 9 + i * 6 + shake, m.y - h + 9, 4, 3)
        end
        love.graphics.setColor(1, 1, 1, 1)
      end
    end
  end
end

-- Affordable machines glow green; the rest only faintly.
function view.lights(list, haul, t, out)
  for i, m in ipairs(list) do
    local can = haul >= cursed.cost(m.pulls)
    out[#out + 1] = { x = m.x, y = m.y - 16, r = (can and 70 or 45) + math.sin(t * 3 + i) * 3,
      glow = can and { 0.4, 1, 0.35, 0.12 } or nil }
  end
end

local function shadowPrint(text, x, y, c, a)
  local f = love.graphics.getFont()
  local w = f:getWidth(text)
  x = math.floor(x - w / 2)
  colors.set("k", a); love.graphics.print(text, x + 1, math.floor(y) + 1)
  colors.set(c, a); love.graphics.print(text, x, math.floor(y))
end

function view.drawText(list, near, haul, t)
  love.graphics.setFont(Game.fonts.small)
  for _, m in ipairs(list) do
    if m.textT > 0 and m.result then
      local k = 1 - m.textT / 2.5
      shadowPrint(m.result.short, m.x, m.y - 56 - k * 14, m.result.curse and "V" or "y", math.min(1, m.textT / 0.5))
    elseif m == near and m.spinT <= 0 then
      local cost = cursed.cost(m.pulls)
      if haul >= cost then shadowPrint("PULL  " .. cost .. " CHIPS", m.x, m.y - 52 + math.sin(t * 4), "V", 1)
      else shadowPrint("NEED " .. cost .. " CHIPS", m.x, m.y - 52, "G", 0.8) end
    end
  end
  love.graphics.setColor(1, 1, 1, 1)
end

return view
