-- The arena's darkness: a dark layer over the world with soft holes cut by each light, plus a faint warm glow.
-- lights: list of { x, y, r } in world coordinates; (camX, camY) is the view's top-left.
local darkness = {}
local S = 128
local canvas, holeImg, glowImg

local function radial(fn)
  local d = love.image.newImageData(S, S)
  d:mapPixel(function(x, y)
    local dx, dy = (x + 0.5) / S * 2 - 1, (y + 0.5) / S * 2 - 1
    local k = math.max(0, 1 - math.sqrt(dx * dx + dy * dy))
    k = k * k * (3 - 2 * k)
    return fn(k)
  end)
  local img = love.graphics.newImage(d)
  img:setFilter("linear", "linear")
  return img
end

local function init()
  canvas = love.graphics.newCanvas(640, 360)
  holeImg = radial(function(k) local v = 1 - k; return v, v, v, v end) -- multiplied into the dark layer
  glowImg = radial(function(k) return 1, 1, 1, k end)
end

-- amount: 0..1 darkness away from any light; tint: the colour of the dark.
function darkness.draw(camX, camY, lights, amount, tint)
  if not canvas then init() end
  tint = tint or { 0.05, 0.01, 0.06 }
  love.graphics.push("all")
  love.graphics.setCanvas(canvas)
  love.graphics.origin()
  love.graphics.clear(tint[1] * amount, tint[2] * amount, tint[3] * amount, amount)
  love.graphics.setBlendMode("multiply", "premultiplied")
  love.graphics.setColor(1, 1, 1, 1)
  for _, l in ipairs(lights) do
    local s = l.r * 2 / S
    love.graphics.draw(holeImg, l.x - camX, l.y - camY, 0, s, s, S / 2, S / 2)
  end
  love.graphics.pop()
  love.graphics.push("all")
  love.graphics.origin()
  love.graphics.setBlendMode("alpha", "premultiplied")
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(canvas, 0, 0)
  -- warm candle glow on top
  love.graphics.setBlendMode("add")
  for _, l in ipairs(lights) do
    local c = l.glow
    if c then
      love.graphics.setColor(c[1], c[2], c[3], c[4] or 0.12)
      local s = l.r * 1.6 / S
      love.graphics.draw(glowImg, l.x - camX, l.y - camY, 0, s, s, S / 2, S / 2)
    end
  end
  love.graphics.pop()
end

return darkness
