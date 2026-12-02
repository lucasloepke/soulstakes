-- Loadout slots: weapon then passive slots, each an icon with its level; empty slots are dim frames.
local sprites = require("src.gfx.sprites")
local colors = require("src.ui.colors")
local weapons = require("data.weapons")
local passiveDefs = require("data.passives")
local balance = require("data.balance")
local loadout = {}

local SLOT, GAP = 22, 4

local function slot(x, y, icon, level)
  colors.set("k", 0.75); love.graphics.rectangle("fill", x, y, SLOT, SLOT)
  colors.set(icon and "y" or "d"); love.graphics.rectangle("line", x + 0.5, y + 0.5, SLOT - 1, SLOT - 1)
  if not icon then return end
  love.graphics.setColor(1, 1, 1, 1)
  sprites.draw(icon, x + SLOT / 2, y + SLOT / 2)
  love.graphics.setFont(Game.fonts.small)
  local t = tostring(level)
  local w = Game.fonts.small:getWidth(t)
  colors.set("k"); love.graphics.rectangle("fill", x + SLOT - w - 3, y + SLOT - 9, w + 3, 9)
  colors.set("w"); love.graphics.print(t, x + SLOT - w - 1, y + SLOT - 10)
end

-- Items in display order: { {icon, level, name}... } for the weapon and each passive slot (nil = empty).
function loadout.items(deal)
  local wd = weapons[deal.weaponId or "deck"]
  local list = { { icon = wd.icon, level = deal.weaponLevel, name = wd.name } }
  local ids = {}
  for id in pairs(deal.passives) do ids[#ids + 1] = id end
  table.sort(ids)
  for i = 1, balance.passiveSlots do
    local id = ids[i]
    list[#list + 1] = id and { icon = passiveDefs[id].icon, level = deal.passives[id], name = passiveDefs[id].name } or false
  end
  return list
end

-- Draws the slots in a row starting at (x, y); returns the row's width.
function loadout.draw(x, y, deal)
  local items = loadout.items(deal)
  for i, it in ipairs(items) do
    local sx = x + (i - 1) * (SLOT + GAP) + (i > 1 and 6 or 0) -- small gap between weapon and passives
    slot(sx, y, it and it.icon, it and it.level)
  end
  love.graphics.setColor(1, 1, 1, 1)
  return #items * (SLOT + GAP) + 6
end

loadout.SLOT = SLOT
return loadout
