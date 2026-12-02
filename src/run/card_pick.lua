-- The deal overlay: three cards fly in, flip face-up and land; the pick flies to its loadout slot.
-- Pure except draw(): timing and input are unit-tested.
local colors = require("src.ui.colors")
local bus = require("src.audio.bus")
local particles = require("src.fx.particles")
local card_pick = {}

local CW, CH, GAP, CY = 120, 150, 20, 110
local APPEAR, STAGGER = 0.38, 0.09   -- each card's fly-in, and the gap between cards
local FLY = 0.35                     -- picked card flying to the loadout slot
local SLOT_X, SLOT_Y = 19, 341       -- weapon slot in the HUD (bottom-left)

local function cardX(i) return 320 - (3 * CW + 2 * GAP) / 2 + (i - 1) * (CW + GAP) end

function card_pick.new(cards, onPick)
  return { cards = cards, selected = 1, onPick = onPick, t = 0, flipped = {}, pickT = nil, done = false,
    fx = particles.new(80), sparkT = 0 }
end

local function progress(cp, i) return math.max(0, math.min(1, (cp.t - (i - 1) * STAGGER) / APPEAR)) end
local function faceUp(p) return p * 1.6 >= 0.5 or p >= 1 end -- the flip finishes before the card lands

-- Where the picked card is while flying to the loadout slot (k: 0..1), and its scale.
local function flyPos(cp, k)
  local cx, cy = cardX(cp.selected) + CW / 2, CY + CH / 2
  local e = k * k
  return cx + (SLOT_X - cx) * e, cy + (SLOT_Y - cy) * e, 1 - 0.8 * e
end
function card_pick.landed(cp, i) return progress(cp, i) >= 1 end
function card_pick.ready(cp)
  for i = 1, #cp.cards do if not card_pick.landed(cp, i) then return false end end
  return true
end
local function accepting(cp) return card_pick.ready(cp) and not cp.pickT end

local function pick(cp, i)
  cp.selected, cp.pickT = i, 0
  bus.play("card_pick")
end

function card_pick.action(cp, a)
  if not accepting(cp) then return end
  if a == "left" or a == "up" then cp.selected = (cp.selected - 2) % #cp.cards + 1; bus.play("ui_hover")
  elseif a == "right" or a == "down" then cp.selected = cp.selected % #cp.cards + 1; bus.play("ui_hover")
  elseif a == "confirm" then pick(cp, cp.selected) end
end

function card_pick.indexAt(cp, x, y)
  for i = 1, #cp.cards do
    local cx = cardX(i)
    if x >= cx and x <= cx + CW and y >= CY and y <= CY + CH then return i end
  end
end

function card_pick.hover(cp, x, y)
  if not accepting(cp) then return end
  local i = card_pick.indexAt(cp, x, y)
  if i and i ~= cp.selected then cp.selected = i; bus.play("ui_hover") end
end

function card_pick.click(cp, x, y)
  if not accepting(cp) then return end
  local i = card_pick.indexAt(cp, x, y)
  if i then pick(cp, i) end
end

function card_pick.update(cp, dt)
  cp.t = cp.t + dt
  for i = 1, #cp.cards do
    if not cp.flipped[i] and faceUp(progress(cp, i)) then
      cp.flipped[i] = true
      bus.play("card_flip", { pitch = 0.9 + i * 0.08 })
    end
  end
  -- sparkles around the selected card once they've landed
  cp.sparkT = cp.sparkT - dt
  if accepting(cp) and cp.sparkT <= 0 then
    cp.sparkT = 0.05
    local x, side = cardX(cp.selected), math.random(4)
    local px = side <= 2 and x + math.random() * CW or (side == 3 and x or x + CW)
    local py = side == 1 and CY or (side == 2 and CY + CH or CY + math.random() * CH)
    cp.fx:burst(px, py, 1, { speedMin = 10, speedMax = 40, life = 0.5, colors = { "y", "w" }, size = 1 }, math.random)
  end
  cp.fx:update(dt)
  if cp.pickT and not cp.done then
    cp.pickT = cp.pickT + dt
    local x, y = flyPos(cp, math.min(1, cp.pickT / FLY))
    cp.fx:burst(x, y, 2, { speedMin = 5, speedMax = 30, life = 0.35, colors = { "y", "o" }, size = 2, trail = true }, math.random)
    if cp.pickT >= FLY then cp.done = true; cp.onPick(cp.cards[cp.selected]) end
  end
end

local function easeOutBack(p) local c = 1.7; return 1 + (c + 1) * (p - 1) ^ 3 + c * (p - 1) ^ 2 end

local function drawFace(c, sel, a)
  local function cs(name) colors.set(name, a) end
  local x, y = -CW / 2, -CH / 2
  cs("w"); love.graphics.rectangle("fill", x, y, CW, CH, 4, 4)
  cs(c.kind == "weapon" and "r" or (c.kind == "passive" and "p" or "g"))
  love.graphics.rectangle("fill", x + 4, y + 4, CW - 8, 22)
  cs(sel and "y" or "k"); love.graphics.setLineWidth(sel and 2 or 1)
  love.graphics.rectangle("line", x + 0.5, y + 0.5, CW - 1, CH - 1, 4, 4)
  love.graphics.setLineWidth(1)
  love.graphics.setFont(Game.fonts.normal)
  cs("w"); love.graphics.printf(c.title, x + 4, y + 8, CW - 8, "center")
  if c.icon then
    love.graphics.setColor(1, 1, 1, a)
    require("src.gfx.sprites").draw(c.icon, 0, y + 54, { sx = c.icon == "chip_grey" and 3 or 2, alpha = a })
  end
  cs(c.level == "NEW" and "R" or "d"); love.graphics.printf(c.level or "", x + 4, y + 78, CW - 8, "center")
  cs("k"); love.graphics.printf(c.desc or "", x + 8, y + 98, CW - 16, "center")
end

local function drawBack(a)
  local function cs(name) colors.set(name, a) end
  local x, y = -CW / 2, -CH / 2
  cs("r"); love.graphics.rectangle("fill", x, y, CW, CH, 4, 4)
  cs("y")
  for i = 0, 4 do love.graphics.rectangle("line", x + 6.5 + i * 6, y + 6.5 + i * 6, CW - 13 - i * 12, CH - 13 - i * 12) end
  cs("k"); love.graphics.rectangle("line", x + 0.5, y + 0.5, CW - 1, CH - 1, 4, 4)
end

function card_pick.draw(cp)
  local fade = cp.pickT and math.max(0, 1 - cp.pickT / FLY) or 1
  love.graphics.setColor(0, 0, 0, 0.65 * fade); love.graphics.rectangle("fill", 0, 0, 640, 360)
  love.graphics.setFont(Game.fonts.big)
  colors.set("y", fade); love.graphics.printf("THE DEAL", 0, 76, 640, "center")
  for i, c in ipairs(cp.cards) do
    local sel = i == cp.selected
    local p = progress(cp, i)
    local cx, cy = cardX(i) + CW / 2, CY + CH / 2
    local sx, sy, alpha = 1, 1, 1
    if p < 1 then -- fly in from below with a bounce, flipping face-up halfway
      cy = cy + (1 - easeOutBack(p)) * 230
      local f = math.min(1, p * 1.6) -- the flip finishes before the card lands
      sx = math.max(0.05, math.abs(1 - 2 * f))
    end
    local showFace = faceUp(p)
    if cp.pickT then
      local k = math.min(1, cp.pickT / FLY)
      if sel then
        local s
        cx, cy, s = flyPos(cp, k)
        sx, sy = s, s
      else
        alpha = 1 - k
      end
    elseif sel and p >= 1 then
      cy = cy - 4 - math.sin(cp.t * 6) * 1.5
    end
    if alpha > 0 then
      love.graphics.push()
      love.graphics.translate(math.floor(cx + 0.5), math.floor(cy + 0.5))
      love.graphics.setColor(0, 0, 0, 0.5 * alpha); love.graphics.rectangle("fill", -CW / 2 * sx + 3, -CH / 2 * sy + 3, CW * sx, CH * sy, 4, 4)
      love.graphics.scale(sx, sy)
      if showFace then drawFace(c, sel and not cp.pickT, alpha) else drawBack(alpha) end
      love.graphics.pop()
    end
  end
  cp.fx:draw()
  if not cp.pickT then
    love.graphics.setFont(Game.fonts.small)
    colors.set("G", card_pick.ready(cp) and 1 or 0.3)
    love.graphics.printf("LEFT / RIGHT TO CHOOSE   ENTER OR CLICK TO TAKE", 0, 290, 640, "center")
  end
  love.graphics.setColor(1, 1, 1, 1)
end

return card_pick
