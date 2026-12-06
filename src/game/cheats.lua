-- The cheat tree: what's bought (save.cheats: id -> level), what it costs, what it does. Pure.
local defs = require("data.cheats")
local balance = require("data.balance")
local cheats = {}

function cheats.level(save, id) return (save.cheats and save.cheats[id]) or 0 end
function cheats.has(save, id) return cheats.level(save, id) > 0 end

-- The back room opens once the slots have been spun (the first spin always pays a weapon).
function cheats.backRoomOpen(save) return (save.slots and save.slots.spins or 0) >= 1 end

-- The next level's price, or nil when maxed (or a stub).
function cheats.cost(save, id)
  local n = defs.byId[id]
  if not n or n.stub then return nil end
  return n.costs[cheats.level(save, id) + 1]
end

-- Circle n's boss has been beaten at least once.
local function wonCircle(save, n) return ((save.circle and save.circle.wins or {})[n] or 0) > 0 end

-- "max" (every level bought), "locked" (its requirement isn't bought, or its circle not won), "stub", else "open".
function cheats.status(save, id)
  local n = defs.byId[id]
  if n.stub then return "stub" end
  if not cheats.cost(save, id) then return "max" end
  if n.requires and not cheats.has(save, n.requires) then return "locked" end
  if n.requiresWin and not wonCircle(save, n.requiresWin) then return "locked" end
  return "open"
end

-- Why a node is locked, for the screen: nil when it isn't.
function cheats.lockText(save, id)
  if cheats.status(save, id) ~= "locked" then return nil end
  local n = defs.byId[id]
  if n.requires and not cheats.has(save, n.requires) then return "Buy " .. defs.byId[n.requires].name .. " first." end
  return "Beat " .. require("data.circles")[n.requiresWin].bossName .. " first."
end

-- How the tree screen shows a node: "full", "hidden" (a ? one step past what you own) or "none".
function cheats.shown(save, id)
  local n = defs.byId[id]
  if n.stub or not n.requires or cheats.has(save, n.requires) then return "full" end
  local before = defs.byId[n.requires]
  if not before.requires or cheats.has(save, before.requires) then return "hidden" end
  return "none"
end

-- Payment up front. Returns true, or false and why ("chips", "locked", "max", "stub").
function cheats.buy(save, id)
  local st = cheats.status(save, id)
  if st ~= "open" then return false, st end
  local price = cheats.cost(save, id)
  if save.chips < price then return false, "chips" end
  save.chips = save.chips - price
  save.cheats[id] = cheats.level(save, id) + 1
  return true
end

function cheats.anyAffordable(save)
  for _, n in ipairs(defs.nodes) do
    if cheats.status(save, n.id) == "open" and save.chips >= cheats.cost(save, n.id) then return true end
  end
  return false
end

function cheats.weaponSlots(save)
  return math.min(balance.weaponSlots.max, 1 + cheats.level(save, "sleeve_holster") + cheats.level(save, "hidden_holster"))
end

-- What a game needs to know about its cheats, as plain values (each game's pure module takes this table).
function cheats.rig(save, game)
  local has = function(id) return cheats.has(save, id) end
  if game == "plinko" then
    return { magnet = has("magnet"), bumpers = has("bumper_pegs"), gold = has("gold_buckets"), second = has("second_ball") }
  elseif game == "slots" then
    return { pity = has("held_reel") and 2 or 3, nudge = has("nudge"), extra = has("extra_reel") }
  elseif game == "roulette" then
    return { weight = cheats.level(save, "weighted_wheel"), respin = has("respin"), noCurses = has("rip_curses") }
  end
  error("no rig for " .. tostring(game))
end

-- Every cheat level bought, all branches (the devil's mood follows it).
function cheats.total(save)
  local n = 0
  for _, lvl in pairs(save.cheats or {}) do n = n + lvl end
  return n
end

function cheats.deathKeep(save) return balance.deathKeep + defs.deathKeepPerLevel * cheats.level(save, "lined_pockets") end

return cheats
