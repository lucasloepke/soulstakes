-- A guardian's chest: 1, 3 or 5 free level-ups, each a random weapon or passive level that is still open
-- (the deal's candidates, re-checked after every one). Levels nothing can take come back as fallback chips. Pure.
local cfg = require("data.arena").chest
local deal = require("src.game.deal")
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
-- Returns { count, lines = { {title, icon, level} }, fallback = levels that became chips }.
function chest.open(state, rng)
  local count = chest.roll(rng)
  local out = { count = count, lines = {}, fallback = 0 }
  for _ = 1, count do
    local card = deal.levelUp(state, rng)
    if card then out.lines[#out.lines + 1] = { title = card.title, icon = card.icon, level = card.level }
    else out.fallback = out.fallback + 1 end
  end
  return out
end

return chest
