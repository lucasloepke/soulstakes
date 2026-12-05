-- Loadout: two rows of slots. Weapons on top (gold frames; slots past the open ones are locked with a padlock),
-- passives below (purple frames, in the order taken; empty slots are dim frames). An evolved weapon shows its
-- evolution's icon on a slow gold glow, with "EVO" for its level. layout() and slotFor() are pure.
local sprites = require("src.gfx.sprites")
local colors = require("src.ui.colors")
local weapons = require("data.weapons")
local passiveDefs = require("data.passives")
local balance = require("data.balance")
local loadout = {}

local SLOT, GAP, ROW_GAP = 22, 4, 4
loadout.SLOT = SLOT

local function weaponItem(w)
  local wd = weapons[w.id]
  if w.evolved and wd.evolution then
    return { icon = wd.evolution.icon, level = "EVO", name = wd.evolution.name, evolved = true }
  end
  return { icon = wd.icon, level = w.level, name = wd.name }
end

-- Slot positions (top-left corners) and what each holds. bottomY is the passive row's bottom edge.
function loadout.layout(deal, x, bottomY)
  local py = bottomY - SLOT
  local wy = py - ROW_GAP - SLOT
  local out = { weapons = {}, passives = {} }
  local ws = balance.weaponSlots
  local held = deal.weapons or {}
  for i = 1, ws.max do
    local s = { x = x + (i - 1) * (SLOT + GAP), y = wy, locked = i > (deal.slots or ws.open) } -- the back room opens more
    if held[i] then s.item = weaponItem(held[i]) end
    out.weapons[i] = s
  end
  local order = deal.passiveOrder or {}
  for i = 1, balance.passiveSlots do
    local id = order[i]
    out.passives[i] = { x = x + (i - 1) * (SLOT + GAP), y = py,
      item = id and { icon = passiveDefs[id].icon, level = deal.passives[id], name = passiveDefs[id].name } or nil }
  end
  return out
end

loadout.HUD_X, loadout.HUD_BOTTOM = 8, 352

-- The centre of the HUD slot a picked card lands in: the weapon slot for the weapon, the passive's own slot if
-- owned, else the next free passive slot. Fallback cards have no slot (nil).
function loadout.slotFor(deal, card, x, bottomY)
  local L = loadout.layout(deal, x or loadout.HUD_X, bottomY or loadout.HUD_BOTTOM)
  local s
  if card.kind == "weapon" then
    local held = deal.weapons or {}
    for i, w in ipairs(held) do if w.id == card.id then s = L.weapons[i] end end
    if not s then s = card.id and L.weapons[math.min(#held + 1, #L.weapons)] or L.weapons[1] end -- a new weapon: the next slot
  elseif card.kind == "passive" then
    local order = deal.passiveOrder or {}
    for i, id in ipairs(order) do if id == card.id then s = L.passives[i] end end
    s = s or L.passives[math.min(#order + 1, #L.passives)]
  end
  if not s then return nil end
  return s.x + SLOT / 2, s.y + SLOT / 2
end

local function frame(x, y, color, a)
  colors.set("k", 0.75); love.graphics.rectangle("fill", x, y, SLOT, SLOT)
  colors.set(color, a or 1); love.graphics.rectangle("line", x + 0.5, y + 0.5, SLOT - 1, SLOT - 1)
end

local function slot(s, color)
  local it = s.item
  if s.locked then
    frame(s.x, s.y, "d")
    love.graphics.setColor(1, 1, 1, 0.55); sprites.draw("icon_lock", s.x + SLOT / 2, s.y + SLOT / 2, { alpha = 0.55 })
    return
  end
  if not it then frame(s.x, s.y, color, 0.3) return end
  frame(s.x, s.y, color)
  if it.evolved then -- a slow gold glow behind the evolved weapon
    local k = 0.5 + 0.5 * math.sin(love.timer.getTime() * 2.2)
    colors.set("y", 0.18 + 0.22 * k); love.graphics.circle("fill", s.x + SLOT / 2, s.y + SLOT / 2, 9 + k * 2)
  end
  love.graphics.setColor(1, 1, 1, 1)
  sprites.draw(it.icon, s.x + SLOT / 2, s.y + SLOT / 2)
  love.graphics.setFont(Game.fonts.small)
  local t = tostring(it.level)
  local w = Game.fonts.small:getWidth(t)
  colors.set("k"); love.graphics.rectangle("fill", s.x + SLOT - w - 3, s.y + SLOT - 9, w + 3, 9)
  colors.set(it.evolved and "y" or "w"); love.graphics.print(t, s.x + SLOT - w - 1, s.y + SLOT - 10)
end

-- Draws both rows with the passive row's bottom at bottomY; returns the block's width and height.
function loadout.draw(x, bottomY, deal)
  local L = loadout.layout(deal, x, bottomY)
  for _, s in ipairs(L.weapons) do slot(s, "y") end
  for _, s in ipairs(L.passives) do slot(s, "P") end
  love.graphics.setColor(1, 1, 1, 1)
  local n = math.max(#L.weapons, #L.passives)
  return n * (SLOT + GAP) - GAP, 2 * SLOT + ROW_GAP
end

return loadout
