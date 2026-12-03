-- The deal: chips fill a luck meter; each fill owes one 3-card pick. Pure.
local balance = require("data.balance")
local weapons = require("data.weapons")
local passiveDefs = require("data.passives")
local deal = {}

-- weaponId: the run's one weapon (default the deck); weaponLevel: the level it starts at.
function deal.newState(weaponLevel, weaponId)
  return { meter = 0, picks = 0, owed = 0, weaponLevel = weaponLevel or 1, weaponId = weaponId or "deck", passives = {},
    passiveOrder = {}, evolved = false }
end

function deal.needed(picks) return balance.luck.base + balance.luck.perLevel * picks end

-- Adds chip value to the meter; returns how many new picks are owed. Counts toward picks immediately.
function deal.addChips(state, value)
  state.meter = state.meter + value
  local owed = 0
  while state.meter >= deal.needed(state.picks + owed) do
    state.meter = state.meter - deal.needed(state.picks + owed)
    owed = owed + 1
  end
  state.picks = state.picks + owed
  return owed
end

local function passiveCount(state) local n = 0; for _ in pairs(state.passives) do n = n + 1 end; return n end

function deal.candidates(state)
  local list = {}
  local wd = weapons[state.weaponId]
  if state.weaponLevel < wd.maxLevel then
    local nextL = state.weaponLevel + 1
    list[#list + 1] = { kind = "weapon", id = state.weaponId, title = wd.name, icon = wd.icon,
      level = "Lv " .. state.weaponLevel .. " > " .. nextL, desc = wd.pathText[nextL] }
  end
  local ids = {}
  for id in pairs(passiveDefs) do ids[#ids + 1] = id end
  table.sort(ids)
  local slotFree = passiveCount(state) < balance.passiveSlots
  local partnerId = wd.evolution and wd.evolution.passive
  for _, id in ipairs(ids) do
    local def, lvl = passiveDefs[id], state.passives[id]
    local partner = id == partnerId and wd.icon or nil -- this passive evolves the run's weapon
    if lvl and lvl < def.maxLevel then
      list[#list + 1] = { kind = "passive", id = id, title = def.name, icon = def.icon, level = "Lv " .. lvl .. " > " .. (lvl + 1), desc = def.desc, partner = partner }
    elseif not lvl and slotFree then
      list[#list + 1] = { kind = "passive", id = id, title = def.name, icon = def.icon, level = "NEW", desc = def.desc, partner = partner }
    end
  end
  return list
end

local function fallbacks()
  local fb = balance.fallbacks
  return {
    { kind = "fallback", id = fb[1].id, chips = fb[1].chips, title = "Small Fortune", icon = "chip_grey", level = "", desc = "+" .. fb[1].chips .. " chips" },
    { kind = "fallback", id = fb[2].id, hp = fb[2].hp, title = "Stiff Drink", level = "", desc = "Heal " .. fb[2].hp .. " HP" },
    { kind = "fallback", id = "big_fortune", chips = fb[1].chips * 2, title = "Big Fortune", icon = "chip_grey", level = "", desc = "+" .. (fb[1].chips * 2) .. " chips" },
  }
end

-- Three cards: the weapon card always, while the weapon can level, at a random spot; the rest random passives;
-- fallbacks only when fewer than three can be offered.
function deal.draw(state, rng)
  local list, weapon = {}, nil
  for _, c in ipairs(deal.candidates(state)) do
    if c.kind == "weapon" then weapon = c else list[#list + 1] = c end
  end
  for i = #list, 2, -1 do local j = rng(i); list[i], list[j] = list[j], list[i] end
  local out = {}
  for i = 1, math.min(weapon and 2 or 3, #list) do out[i] = list[i] end
  if weapon then table.insert(out, rng(#out + 1), weapon) end
  for _, f in ipairs(fallbacks()) do
    if #out >= 3 then break end
    out[#out + 1] = f
  end
  return out
end

function deal.apply(state, card, run)
  if card.kind == "weapon" then
    state.weaponLevel = math.min(weapons[state.weaponId].maxLevel, state.weaponLevel + 1)
  elseif card.kind == "passive" then
    if not state.passives[card.id] then
      state.passiveOrder = state.passiveOrder or {}
      table.insert(state.passiveOrder, card.id)
    end
    state.passives[card.id] = (state.passives[card.id] or 0) + 1
  elseif run and run.onFallback then
    run:onFallback(card)
  end
end

-- The run's weapon can evolve at the next chest: maxed, its partner passive owned, not evolved yet.
function deal.canEvolve(state)
  local wd = weapons[state.weaponId]
  local partner = wd.evolution and wd.evolution.passive
  return not state.evolved and state.weaponLevel >= wd.maxLevel and partner ~= nil and (state.passives[partner] or 0) >= 1
end

-- One free level-up (a chest): a random candidate, applied. nil when nothing can level.
function deal.levelUp(state, rng)
  local list = deal.candidates(state)
  if #list == 0 then return nil end
  local card = list[rng(#list)]
  deal.apply(state, card)
  return card
end

return deal
