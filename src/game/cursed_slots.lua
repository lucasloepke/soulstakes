-- Cursed slot machines: each pull costs chips from this run's haul (doubling per pull of that machine)
-- and pays a run-long buff, or sometimes a curse. Pure.
local cfg = require("data.arena").cursed
local cursed = {}

function cursed.cost(pulls) return cfg.cost * 2 ^ pulls end

-- machine: { pulls = n }. Returns nil (and changes nothing) when the haul can't cover the cost.
-- weaponMaxed: the run's weapon is at its top level, so "+1 weapon level" can't be paid.
function cursed.pull(machine, haul, rng, weaponMaxed)
  local cost = cursed.cost(machine.pulls)
  if haul < cost then return nil end
  machine.pulls = machine.pulls + 1
  local isCurse = rng() >= cfg.buffChance
  local pool = isCurse and cfg.curses or cfg.buffs
  local options = {}
  for _, o in ipairs(pool) do if not (o.weapon and weaponMaxed) then options[#options + 1] = o end end
  local o = options[1 + math.floor(rng() * #options)]
  return { cost = cost, curse = isCurse, mod = o.mod, weapon = o.weapon, title = o.title, short = o.short }
end

return cursed
