-- Draws the active vault: a rotating ring of gold on the floor, the progress arc, and a safe in the middle whose dial
-- turns as you crack it (step 9; it used to be a chest).
local cfg = require("data.arena")
local sprites = require("src.gfx.sprites")
local colors = require("src.ui.colors")
local V = cfg.vaults
local view = {}

function view.draw(v, t) -- the ring, above the darkness
  local left = V.life - v.age
  local fade = left < 10 and (0.55 + 0.45 * math.abs(math.sin(t * (left < 4 and 10 or 5)))) or 1
  local r = V.radius
  colors.set("y", 0.07 * fade); love.graphics.circle("fill", v.x, v.y, r)
  -- dashed rune ring, faster while you stand in it
  local spin = t * (v.inside and 1.6 or 0.4)
  love.graphics.setLineWidth(2)
  colors.set(v.inside and "y" or "o", 0.75 * fade)
  for i = 0, 23 do
    local a = spin + i / 24 * math.pi * 2
    love.graphics.arc("line", "open", v.x, v.y, r, a, a + math.pi * 2 / 24 * 0.55, 3)
  end
  -- progress
  if v.progress > 0 then
    colors.set("y", fade); love.graphics.setLineWidth(3)
    love.graphics.arc("line", "open", v.x, v.y, r - 5, -math.pi / 2, -math.pi / 2 + v.progress / V.need * math.pi * 2, 32)
  end
  love.graphics.setLineWidth(1)
  love.graphics.setColor(1, 1, 1, 1)
end

-- The dial cracks the combination in three turns: right, back left, right again, one third of the opening each.
local TURNS = { 1.25, -1.0, 0.75 }
function view.dialAngle(progress)
  local k = math.max(0, math.min(1, progress / V.need)) * 3
  local a = 0
  for i = 1, 3 do
    local part = math.max(0, math.min(1, k - (i - 1)))
    a = a + TURNS[i] * part * math.pi * 2
  end
  return a
end
-- How many of the dial's 24 clicks have passed.
function view.notch(progress) return math.floor(math.max(0, math.min(1, progress / V.need)) * 24 + 1e-9) end
-- A cracked safe stays open a moment, then fades.
local LINGER, GONE = 1.2, 1.8
function view.openedAlpha(t) return math.max(0, math.min(1, (GONE - t) / (GONE - LINGER))) end

local S = 2 -- the safe draws at 2x: it's the thing to find and stand by
local function shadow(x, y) love.graphics.setColor(0, 0, 0, 0.4); love.graphics.ellipse("fill", x - 1, y + 21, 28, 5) end

-- The safe sits in the world (under the darkness, lit by the vault's light) so the player can stand in front.
function view.drawSafe(v, t)
  local left = V.life - v.age
  local fade = left < 10 and (0.55 + 0.45 * math.abs(math.sin(t * (left < 4 and 10 or 5)))) or 1
  local k = v.progress / V.need -- it shudders harder as it nears opening
  local shake = v.inside and math.sin(t * 50) * k * 1.5 or 0
  shadow(v.x, v.y)
  love.graphics.setColor(1, 1, 1, fade)
  sprites.draw("arena_safe", v.x + shake, v.y - 8, { sx = S })
  love.graphics.setColor(1, 1, 1, fade)
  sprites.draw("arena_safe_dial", v.x - 1.5 * S + shake, v.y - 8 - 1.5 * S, { sx = S, r = view.dialAngle(v.progress) })
  love.graphics.setColor(1, 1, 1, 1)
end

-- A cracked safe, door swung open, chips inside: o = { x, y, t } (t: seconds since it opened).
function view.drawOpened(o)
  local a = view.openedAlpha(o.t)
  if a <= 0 then return end
  love.graphics.setColor(1, 1, 1, a)
  shadow(o.x, o.y)
  love.graphics.setColor(1, 1, 1, a)
  sprites.draw("arena_safe_open", o.x, o.y - 8, { sx = S })
  love.graphics.setColor(1, 1, 1, a)
  sprites.draw("arena_safe_door", o.x - 18 * S, o.y - 8 - S, { sx = S })
  love.graphics.setColor(1, 1, 1, 1)
end

function view.light(v, t, out)
  out[#out + 1] = { x = v.x, y = v.y, r = V.radius + 50 + math.sin(t * 3) * 4, glow = { 1, 0.8, 0.3, 0.14 } }
end

return view
