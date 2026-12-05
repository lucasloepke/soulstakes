-- The deal: chips fill a luck meter; each fill owes one 3-card pick. Pure.
local balance = require("data.balance")
local weapons = require("data.weapons")
local passiveDefs = require("data.passives")
local deal = {}

-- weaponId: the weapon the run starts with (default the deck); weaponLevel: the level it starts at.
-- opts.slots: weapon slots (1 until the back room's holsters); opts.pool: the other unlocked weapons a free
-- slot can take, { { id, level = its start level } }.
-- state.weapons: { { id, level, evolved } } in the order taken; the first is the one the run started with.
function deal.newState(weaponLevel, weaponId, opts)
  opts = opts or {}
  return { meter = 0, picks = 0, owed = 0, passives = {}, passiveOrder = {},
    weapons = { { id = weaponId or "deck", level = weaponLevel or 1, evolved = false } },
    slots = opts.slots or 1, pool = opts.pool or {} }
end

-- The held weapon with this id, or nil.
function deal.weapon(state, id)
  for _, w in ipairs(state.weapons) do if w.id == id then return w end end
end

function deal.maxed(w) return w.level >= weapons[w.id].maxLevel end

-- Every held weapon is at its max level.
function deal.allMaxed(state)
  for _, w in ipairs(state.weapons) do if not deal.maxed(w) then return false end end
  return true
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
  local partners = {} -- passive id -> the icon of the held weapon it evolves
  for _, w in ipairs(state.weapons) do -- one level card: it raises every weapon you hold (see deal.levelAll)
    local wd = weapons[w.id]
    if w.level < wd.maxLevel and not list[1] then
      local nextL = w.level + 1
      list[1] = { kind = "weapon", id = w.id, title = wd.name, icon = wd.icon,
        level = "Lv " .. w.level .. " > " .. nextL, desc = wd.pathText[nextL] }
      if #state.weapons > 1 then list[1].title, list[1].desc = "Every Weapon", "+1 level to every weapon" end
    end
    if wd.evolution then partners[wd.evolution.passive] = partners[wd.evolution.passive] or wd.icon end
  end
  if #state.weapons < state.slots then -- a free slot: your other weapons, new
    for _, p in ipairs(state.pool) do
      if not deal.weapon(state, p.id) then
        local wd = weapons[p.id]
        list[#list + 1] = { kind = "weapon", new = true, id = p.id, title = wd.name, icon = wd.icon, level = "NEW",
          desc = wd.short .. (p.level > 1 and (", Lv " .. p.level) or ""), startLevel = p.level }
      end
    end
  end
  local ids = {}
  for id in pairs(passiveDefs) do ids[#ids + 1] = id end
  table.sort(ids)
  local slotFree = passiveCount(state) < balance.passiveSlots
  for _, id in ipairs(ids) do
    local def, lvl = passiveDefs[id], state.passives[id]
    local partner = partners[id] -- this passive evolves one of the run's weapons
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

-- Three cards: the weapon level always, while one can level, at a random spot; the rest random: passives and
-- new weapons; fallbacks only when fewer than three can be offered. A free slot with every held weapon maxed
-- promises a new weapon.
-- n: how many cards (4 with Lady Luck's Favor); 3 when omitted.
function deal.draw(state, rng, n)
  n = n or 3
  local list, levels, news, weapon = {}, {}, {}, nil
  for _, c in ipairs(deal.candidates(state)) do
    if c.kind ~= "weapon" then list[#list + 1] = c elseif c.new then news[#news + 1] = c else levels[#levels + 1] = c end
  end
  local promised = #levels > 0 and levels or news
  if #promised == 1 then weapon = table.remove(promised, 1)
  elseif #promised > 1 then weapon = table.remove(promised, rng(#promised)) end
  for _, c in ipairs(levels) do list[#list + 1] = c end
  for _, c in ipairs(news) do list[#list + 1] = c end
  for i = #list, 2, -1 do local j = rng(i); list[i], list[j] = list[j], list[i] end
  local out = {}
  for i = 1, math.min(weapon and n - 1 or n, #list) do out[i] = list[i] end
  if weapon then table.insert(out, rng(#out + 1), weapon) end
  for _, f in ipairs(fallbacks()) do
    if #out >= n then break end
    out[#out + 1] = f
  end
  return out
end

-- A level for every held weapon that isn't maxed: weapons level together, so a second one never splits the
-- levels the first would have had. Returns the first weapon raised, or nil.
function deal.levelAll(state)
  local first
  for _, w in ipairs(state.weapons) do
    if not deal.maxed(w) then w.level = w.level + 1; first = first or w end
  end
  return first
end

function deal.apply(state, card, run)
  if card.kind == "weapon" then
    if card.new then state.weapons[#state.weapons + 1] = { id = card.id, level = card.startLevel or 1, evolved = false }
    else deal.levelAll(state) end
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

-- The first held weapon that can evolve at the next chest: maxed, its partner passive owned, not evolved yet.
function deal.evolvable(state)
  for _, w in ipairs(state.weapons) do
    local wd = weapons[w.id]
    local partner = wd.evolution and wd.evolution.passive
    if not w.evolved and w.level >= wd.maxLevel and partner ~= nil and (state.passives[partner] or 0) >= 1 then return w end
  end
end

function deal.canEvolve(state) return deal.evolvable(state) ~= nil end

-- One free level-up (a chest): a random candidate, applied. nil when nothing can level.
function deal.levelUp(state, rng)
  local list = deal.candidates(state)
  if #list == 0 then return nil end
  local card = list[rng(#list)]
  deal.apply(state, card)
  return card
end

return deal
