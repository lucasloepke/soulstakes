-- Draws the lairs: bones and a ring of candles (lit while the lair is open or its guardian awake), the
-- guardian asleep in the middle, and a beaten guardian's chest. The dashed ring goes above the darkness.
local cfg = require("data.arena")
local guardians = require("data.lairs")
local enemyDefs = require("data.enemies")
local sprites = require("src.gfx.sprites")
local colors = require("src.ui.colors")
local L = cfg.lairs
local view = {}
local TAU = math.pi * 2

local function onScreen(l, camX, camY, pad)
  return l.x > camX - pad and l.x < camX + 640 + pad and l.y > camY - pad and l.y < camY + 360 + pad
end

local function lit(l) return l.state == "open" or l.state == "awake" end

-- A beaten guardian's chest lies where it died, often far from its lair, so it's culled on its own position.
function view.chestsOnScreen(st, camX, camY)
  local out = {}
  for _, l in ipairs(st.list) do
    if l.chest and onScreen(l.chest, camX, camY, 30) then out[#out + 1] = l.chest end
  end
  return out
end

-- World pass (under the darkness).
function view.draw(st, camX, camY, t)
  for _, l in ipairs(st.list) do
    if onScreen(l, camX, camY, L.radius + 30) then
      -- scattered bones, fixed per lair
      for k = 0, 4 do
        local a = l.i * 1.7 + k * 1.3
        local d = 22 + (k * 13) % 40
        sprites.draw(k % 2 == 0 and "arena_bones" or "arena_skull", l.x + math.cos(a) * d, l.y + math.sin(a) * d * 0.8)
      end
      local name = lit(l) and "arena_candle_lit" or "arena_candle_out"
      for k = 0, L.candles - 1 do
        local a = k / L.candles * TAU
        local cx, cy = l.x + math.cos(a) * (L.radius - 6), l.y + math.sin(a) * (L.radius - 6)
        love.graphics.setColor(0, 0, 0, 0.35); love.graphics.ellipse("fill", cx, cy + 7, 6, 2)
        love.graphics.setColor(1, 1, 1, 1)
        local flick = lit(l) and math.sin(t * 9 + k * 2.1) * 0.5 or 0
        sprites.draw(name, cx, cy + flick, { sx = 2 })
      end
      if l.state == "sealed" or l.state == "open" then -- the guardian sleeps
        local g = guardians[l.i]
        local sprite = g and enemyDefs.kinds[g.kind].sprite
        if sprite then
          local breathe = math.sin(t * 1.4 + l.i) * 0.8
          love.graphics.setColor(0, 0, 0, 0.45); love.graphics.ellipse("fill", l.x, l.y + 20, 16, 4)
          love.graphics.setColor(l.state == "open" and 0.75 or 0.45, l.state == "open" and 0.7 or 0.45, l.state == "open" and 0.8 or 0.5, 1)
          sprites.draw(sprite, l.x, l.y + breathe)
        end
      end
      love.graphics.setColor(1, 1, 1, 1)
    end
  end
  for _, c in ipairs(view.chestsOnScreen(st, camX, camY)) do
    love.graphics.setColor(0, 0, 0, 0.4); love.graphics.ellipse("fill", c.x, c.y + 11, 14, 3)
    love.graphics.setColor(1, 1, 1, 1)
    sprites.draw("arena_chest", c.x, c.y - 2 + math.sin(t * 2.5) * 1, { sx = 1.25 })
  end
  love.graphics.setColor(1, 1, 1, 1)
end

-- Above the darkness: a faint dashed ring on lairs you can walk into.
function view.drawRing(st, t)
  love.graphics.setLineWidth(1.5)
  for _, l in ipairs(st.list) do
    if l.state == "open" then
      colors.set("P", 0.3)
      local spin = t * 0.2
      for k = 0, 31 do
        local a = spin + k / 32 * TAU
        love.graphics.arc("line", "open", l.x, l.y, L.radius, a, a + TAU / 32 * 0.5, 2)
      end
    end
  end
  love.graphics.setLineWidth(1)
  love.graphics.setColor(1, 1, 1, 1)
end

function view.lights(st, t, out)
  for _, l in ipairs(st.list) do
    if lit(l) then out[#out + 1] = { x = l.x, y = l.y, r = L.radius + 40 + math.sin(t * 4 + l.i) * 4, glow = { 0.7, 0.4, 0.9, 0.1 } } end
    if l.chest then out[#out + 1] = { x = l.chest.x, y = l.chest.y, r = 55 + math.sin(t * 3) * 3, glow = { 1, 0.8, 0.3, 0.14 } } end
  end
end

return view
