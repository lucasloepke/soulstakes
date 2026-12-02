-- Small arrows at the screen edge pointing to important things off screen: vaults, cursed slot
-- machines you can afford, the boss.
local colors = require("src.ui.colors")
local arrows = { MARGIN = 12, TOP = 22 } -- TOP keeps them below the luck bar

-- Screen position and angle for an arrow toward world point (tx, ty), or nil if it's on screen.
function arrows.place(camX, camY, tx, ty)
  local sx, sy = tx - camX, ty - camY
  if sx >= 0 and sx <= 640 and sy >= 0 and sy <= 360 then return nil end
  local M, top = arrows.MARGIN, arrows.TOP
  local cy = (top + 360 - M) / 2 -- centre of the area arrows may sit in
  local hw, hh = 320 - M, (360 - M - top) / 2
  local dx, dy = sx - 320, sy - cy
  local k = math.min(dx ~= 0 and hw / math.abs(dx) or math.huge, dy ~= 0 and hh / math.abs(dy) or math.huge)
  local x, y = 320 + dx * k, cy + dy * k
  return x, y, math.atan2(sy - y, sx - x)
end

-- color: palette key; alpha; size: tip length in pixels.
function arrows.draw(camX, camY, tx, ty, color, alpha, size)
  local x, y, a = arrows.place(camX, camY, tx, ty)
  if not x then return end
  size = size or 7
  local c, s = math.cos(a), math.sin(a)
  local function pt(fx, fy) return x + c * fx - s * fy, y + s * fx + c * fy end
  local ax, ay = pt(size, 0)
  local bx, by = pt(-size * 0.6, size * 0.7)
  local cx, cy = pt(-size * 0.6, -size * 0.7)
  colors.set("k", alpha * 0.8)
  love.graphics.setLineWidth(3); love.graphics.polygon("line", ax, ay, bx, by, cx, cy); love.graphics.setLineWidth(1)
  colors.set(color, alpha)
  love.graphics.polygon("fill", ax, ay, bx, by, cx, cy)
  love.graphics.setColor(1, 1, 1, 1)
end

return arrows
