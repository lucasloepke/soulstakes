-- The slots table: spend a gold chip, win a weapon, relic, roulette wedge or chips. The result is
-- decided first, then taken into the save (or, with the Nudge cheat, rerolled once); the reels show it. Pure.
local cfg = require("data.slots")
local weapons = require("data.weapons")
local relics = require("data.relics")
local wedges = require("data.roulette")
local slots = {}

local PAIR = { wedge = "sym_seven", chips = "sym_chip" } -- a relic shows a pair of its own icon
local FILLERS = { "sym_skull", "sym_seven", "sym_horseshoe", "sym_chip", "icon_deck", "icon_dice", "icon_coin", "icon_aura" }

function slots.canSpin(save) return (save.goldChips or 0) >= cfg.cost end

local function pick(list, rng) return list[math.min(#list, math.floor(rng() * #list) + 1)] end

function slots.lockedWeapons(save)
  local out = {}
  for _, id in ipairs(weapons.order) do if not save.unlocked[id] then out[#out + 1] = id end end
  return out
end

local function lockedWedges(save)
  local out = {}
  for _, w in ipairs(wedges) do if w.locked and not save.wedges[w.id] then out[#out + 1] = w end end
  return out
end

-- Spins until the pity count says a weapon is due (0 = this spin is guaranteed one). rig: cheats.rig(save, "slots").
function slots.pityLeft(save, rig) return math.max(0, ((rig and rig.pity) or cfg.pity) - 1 - save.slots.sinceWeapon) end

-- Two of the pair symbol and one different symbol, the odd one in a random spot.
local function pairReels(sym, rng)
  local others = {}
  for _, f in ipairs(FILLERS) do if f ~= sym then others[#others + 1] = f end end
  local reels = { sym, sym, sym }
  reels[math.min(3, math.floor(rng() * 3) + 1)] = pick(others, rng)
  return reels
end

-- Decides a result from the save as it stands, changing nothing. The rng calls are the same as before the
-- back room's cheats, so a spin without them lands where it always did.
local function decide(save, rng, rig)
  local locked = slots.lockedWeapons(save)
  local first = save.slots.spins == 1 -- a save's first spin always pays a weapon while one is locked
  local pity = (rig and rig.pity) or cfg.pity
  local r
  if (first and #locked > 0) or rng() < cfg.weaponChance or (#locked > 0 and save.slots.sinceWeapon >= pity - 1) then
    if #locked > 0 then
      local id = pick(locked, rng)
      local w = weapons[id]
      r = { kind = "weapon", id = id, reels = { w.icon, w.icon, w.icon }, title = "NEW WEAPON: " .. w.name:upper(), desc = w.desc }
    else
      r = { kind = "jackpot", amount = cfg.jackpot, reels = { "sym_chip", "sym_chip", "sym_chip" }, title = "JACKPOT!", desc = "+" .. cfg.jackpot .. " chips" }
    end
  end
  if not r then
    local roll, openWedges = rng(), lockedWedges(save)
    if roll >= cfg.relic and roll < cfg.relic + cfg.wedge and #openWedges > 0 then
      local w = pick(openWedges, rng)
      r = { kind = "wedge", id = w.id, reels = pairReels(PAIR.wedge, rng), title = "NEW ROULETTE WEDGE: " .. w.name:upper(), desc = w.desc }
    elseif roll >= cfg.relic + cfg.wedge then
      r = { kind = "chips", amount = cfg.chipsPay, reels = pairReels(PAIR.chips, rng), title = "+" .. cfg.chipsPay .. " CHIPS", desc = "Added to your chips." }
    else
      local rel = pick(relics, rng)
      r = { kind = "relic", id = rel.id, reels = pairReels(rel.icon, rng), title = "RELIC: " .. rel.name:upper(), desc = rel.desc .. ", for good" }
    end
  end
  if rig and rig.extra then r.reels[4], r.extra = "sym_chip", cfg.extraPay end -- Extra Reel: chips on top
  return r
end

-- Pays a decided result into the save (once; a result nudged away is never paid).
function slots.take(save, r)
  if r.taken or r.void then return end
  r.taken = true
  if r.kind == "weapon" then save.unlocked[r.id] = true
  elseif r.kind == "jackpot" or r.kind == "chips" then save.chips = save.chips + r.amount
  elseif r.kind == "wedge" then save.wedges[r.id] = true
  elseif r.kind == "relic" then save.relics[r.id] = (save.relics[r.id] or 0) + 1 end
  if r.kind == "weapon" then save.slots.sinceWeapon = 0 else save.slots.sinceWeapon = save.slots.sinceWeapon + 1 end
  if r.extra then save.chips = save.chips + r.extra end
end

-- Nudge (a cheat): a result that isn't a weapon or the jackpot can be rerolled once, before it's taken.
function slots.canNudge(r, rig)
  return (rig and rig.nudge and not r.taken and not r.void and not r.nudged and r.kind ~= "weapon" and r.kind ~= "jackpot") or false
end

-- Rerolls a nudgeable result: the new one is taken, the old one is never paid. No gold chip, not a new spin.
function slots.nudge(save, r, rng, rig)
  assert(slots.canNudge(r, rig), "can't nudge that")
  r.void = true
  local r2 = decide(save, rng, rig)
  r2.nudged = true
  slots.take(save, r2)
  return r2
end

-- Spends a gold chip and decides the result; takes it at once unless it can be nudged (then the scene takes it
-- or nudges it). Returns the result, or nil without a gold chip:
-- { kind = "weapon"|"relic"|"wedge"|"chips"|"jackpot", id?, amount?, reels = {3 or 4 sprite names}, title, desc,
--   extra?, taken?, nudged? }
function slots.spin(save, rng, rig)
  if not slots.canSpin(save) then return nil end
  save.goldChips = save.goldChips - cfg.cost
  save.slots.spins = save.slots.spins + 1
  local r = decide(save, rng, rig)
  if not slots.canNudge(r, rig) then slots.take(save, r) end
  return r
end

return slots
