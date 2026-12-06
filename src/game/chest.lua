-- A guardian's chest: 1, 3 or 5 free level-ups, each a random weapon or passive level that is still open
-- (the deal's candidates, re-checked after every one). Levels nothing can take come back as fallback chips. Pure.
local cfg = require("data.arena").chest
local deal = require("src.game.deal")
local weapons = require("data.weapons")
local chest = {}

function chest.roll(rng)
  local total = 0
  for _, o in ipairs(cfg.odds) do total = total + o[2] end
  local x = rng() * total
  for _, o in ipairs(cfg.odds) do
    if x < o[2] then return o[1] end
    x = x - o[2]
  end
  return cfg.odds[#cfg.odds][1]
end

-- Rolls and applies the level-ups to the deal state.
-- Returns { roll, bonus, count = roll + bonus, lines = { {title, icon, level} }, fallback = levels that became
-- chips, evolution? }. When the run's weapon can evolve, the chest evolves it first (out.evolution = { from, to,
-- icon }), and that takes one of the count (2026-12-06: it used to come on top).
-- bonus: extra level-ups on top of the roll (the Pit Boss's Keyring).
function chest.open(state, rng, bonus)
  local roll = chest.roll(rng)
  local count = roll + (bonus or 0)
  local out = { roll = roll, bonus = bonus or 0, count = count, lines = {}, fallback = 0 }
  local w = deal.evolvable(state)
  if w then
    local wd = weapons[w.id]
    w.evolved = true
    out.evolution = { from = wd.name, to = wd.evolution.name, icon = wd.evolution.icon }
  end
  for _ = 1, count - (out.evolution and 1 or 0) do
    local card = deal.levelUp(state, rng)
    if card then out.lines[#out.lines + 1] = { title = card.title, icon = card.icon, level = card.level }
    else out.fallback = out.fallback + 1 end
  end
  return out
end

return chest
