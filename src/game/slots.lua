-- The slots table: spend a gold chip, win a weapon, relic, roulette wedge or chips. The result is
-- decided first and applied to the save; the reels are then arranged to show it. Pure.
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

-- Spins until the pity count says a weapon is due (0 = this spin is guaranteed one).
function slots.pityLeft(save) return math.max(0, cfg.pity - 1 - save.slots.sinceWeapon) end

-- Two of the pair symbol and one different symbol, the odd one in a random spot.
local function pairReels(sym, rng)
  local others = {}
  for _, f in ipairs(FILLERS) do if f ~= sym then others[#others + 1] = f end end
  local reels = { sym, sym, sym }
  reels[math.min(3, math.floor(rng() * 3) + 1)] = pick(others, rng)
  return reels
end

-- Spends a gold chip and applies the result to the save. Returns the result, or nil without a gold chip:
-- { kind = "weapon"|"relic"|"wedge"|"chips"|"jackpot", id?, amount?, reels = {3 sprite names}, title, desc }
function slots.spin(save, rng)
  if not slots.canSpin(save) then return nil end
  save.goldChips = save.goldChips - cfg.cost
  save.slots.spins = save.slots.spins + 1
  local locked = slots.lockedWeapons(save)
  local first = save.slots.spins == 1 -- a save's first spin always pays a weapon while one is locked
  local r
  if (first and #locked > 0) or rng() < cfg.weaponChance or (#locked > 0 and save.slots.sinceWeapon >= cfg.pity - 1) then
    if #locked > 0 then
      local id = pick(locked, rng)
      save.unlocked[id] = true
      local w = weapons[id]
      r = { kind = "weapon", id = id, reels = { w.icon, w.icon, w.icon }, title = "NEW WEAPON: " .. w.name:upper(), desc = w.desc }
    else
      save.chips = save.chips + cfg.jackpot
      r = { kind = "jackpot", amount = cfg.jackpot, reels = { "sym_chip", "sym_chip", "sym_chip" }, title = "JACKPOT!", desc = "+" .. cfg.jackpot .. " chips" }
    end
  end
  if r and r.kind == "weapon" then save.slots.sinceWeapon = 0 else save.slots.sinceWeapon = save.slots.sinceWeapon + 1 end
  if r then return r end
  local roll, openWedges = rng(), lockedWedges(save)
  if roll >= cfg.relic and roll < cfg.relic + cfg.wedge and #openWedges > 0 then
    local w = pick(openWedges, rng)
    save.wedges[w.id] = true
    return { kind = "wedge", id = w.id, reels = pairReels(PAIR.wedge, rng), title = "NEW ROULETTE WEDGE: " .. w.name:upper(), desc = w.desc }
  elseif roll >= cfg.relic + cfg.wedge then
    save.chips = save.chips + cfg.chipsPay
    return { kind = "chips", amount = cfg.chipsPay, reels = pairReels(PAIR.chips, rng), title = "+" .. cfg.chipsPay .. " CHIPS", desc = "Added to your chips." }
  end
  local rel = pick(relics, rng)
  save.relics[rel.id] = (save.relics[rel.id] or 0) + 1
  return { kind = "relic", id = rel.id, reels = pairReels(rel.icon, rng), title = "RELIC: " .. rel.name:upper(), desc = rel.desc .. ", for good" }
end

return slots
