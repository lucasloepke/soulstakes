-- The deal overlay: three cards side by side; pick one.
local colors = require("src.ui.colors")
local grace = require("src.ui.grace")
local bus = require("src.audio.bus")
local card_pick = {}
local CW, CH, GAP = 120, 150, 20
local PRESS = 0.12

function card_pick.new(cards, onPick)
  return { cards = cards, selected = 1, onPick = onPick, pressT = nil, t = 0, grace = grace.new(0.25) }
end

local function cardX(i) return 320 - (3 * CW + 2 * GAP) / 2 + (i - 1) * (CW + GAP) end
local CY = 110

function card_pick.action(cp, a)
  if cp.pressT then return end
  if a == "left" or a == "up" then cp.selected = (cp.selected - 2) % #cp.cards + 1; bus.play("ui_hover")
  elseif a == "right" or a == "down" then cp.selected = cp.selected % #cp.cards + 1; bus.play("ui_hover")
  elseif a == "confirm" and cp.grace:ready() then cp.pressT = PRESS end
end

function card_pick.indexAt(cp, x, y)
  for i = 1, #cp.cards do
    local cx = cardX(i)
    if x >= cx and x <= cx + CW and y >= CY and y <= CY + CH then return i end
  end
end

function card_pick.hover(cp, x, y)
  if cp.pressT then return end
  local i = card_pick.indexAt(cp, x, y)
  if i and i ~= cp.selected then cp.selected = i; bus.play("ui_hover") end
end
function card_pick.click(cp, x, y)
  local i = card_pick.indexAt(cp, x, y)
  if i and not cp.pressT and cp.grace:ready() then cp.selected = i; cp.pressT = PRESS end
end

function card_pick.update(cp, dt)
  cp.t = cp.t + dt
  cp.grace:update(dt)
  if cp.pressT then
    cp.pressT = cp.pressT - dt
    if cp.pressT <= 0 then cp.pressT = nil; bus.play("card_pick"); cp.onPick(cp.cards[cp.selected]) end
  end
end

function card_pick.draw(cp)
  love.graphics.setColor(0, 0, 0, 0.65); love.graphics.rectangle("fill", 0, 0, 640, 360)
  love.graphics.setFont(Game.fonts.big)
  colors.set("y"); love.graphics.printf("THE DEAL", 0, 60, 640, "center")
  for i, c in ipairs(cp.cards) do
    local sel = i == cp.selected
    local x = cardX(i)
    local y = CY + (sel and -4 or 0) + (sel and cp.pressT and 3 or 0)
    colors.set("k"); love.graphics.rectangle("fill", x + 3, CY + 3, CW, CH)
    colors.set("w"); love.graphics.rectangle("fill", x, y, CW, CH)
    colors.set(c.kind == "weapon" and "r" or (c.kind == "passive" and "p" or "g"))
    love.graphics.rectangle("fill", x + 4, y + 4, CW - 8, 22)
    colors.set(sel and "y" or "k"); love.graphics.setLineWidth(sel and 2 or 1)
    love.graphics.rectangle("line", x + 0.5, y + 0.5, CW - 1, CH - 1)
    love.graphics.setLineWidth(1)
    love.graphics.setFont(Game.fonts.normal)
    colors.set("w"); love.graphics.printf(c.title, x + 4, y + 8, CW - 8, "center")
    if c.icon then
      love.graphics.setColor(1, 1, 1, 1)
      require("src.gfx.sprites").draw(c.icon, x + CW / 2, y + 54, { sx = c.icon == "chip_grey" and 3 or 2 })
    end
    colors.set(c.level == "NEW" and "R" or "d"); love.graphics.printf(c.level or "", x + 4, y + 78, CW - 8, "center")
    colors.set("k"); love.graphics.printf(c.desc or "", x + 8, y + 98, CW - 16, "center")
  end
  love.graphics.setFont(Game.fonts.small)
  colors.set("G"); love.graphics.printf("LEFT / RIGHT TO CHOOSE   ENTER OR CLICK TO TAKE", 0, 290, 640, "center")
  love.graphics.setColor(1, 1, 1, 1)
end

return card_pick
