-- Ace in the Hole (the back room): once a run, a killing blow leaves you at half HP instead, and nearby
-- enemies are blasted back. Pure.
local cheats = require("src.game.cheats")
local defs = require("data.cheats")
local ace = {}

function ace.new(save) return { ready = cheats.has(save, "ace_in_the_hole") } end

-- Call after damage: if p is dead and the ace is ready, brings p back and returns true.
function ace.revive(state, p)
  if p.hp > 0 or not state.ready then return false end
  state.ready = false
  p.hp = math.floor(p.maxHp * defs.aceHeal + 0.5)
  p.iframes = defs.aceIframes
  return true
end

-- Pushes every enemy within r of (x, y) out to r. Bosses and guardians stand their ground.
function ace.blast(list, x, y, r)
  for _, e in ipairs(list) do
    local big = e.stats and (e.stats.boss or e.stats.guardian)
    local dx, dy = e.x - x, e.y - y
    local d = math.sqrt(dx * dx + dy * dy)
    if not big and not e._dead and d < r then
      if d < 1e-6 then dx, dy, d = 1, 0, 1 end
      e.x, e.y = x + dx / d * r, y + dy / d * r
    end
  end
end

return ace
