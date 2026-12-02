-- Double or nothing, offered by the devil at 5:00: bet the run's haul on the boss fight.
-- onChoose(true) takes the bet, onChoose(false) keeps the chips safe. Pure except draw().
local menu_list = require("src.ui.menu_list")
local grace = require("src.ui.grace")
local colors = require("src.ui.colors")
local offer = {}
offer.__index = offer

function offer.new(haul, onChoose)
  local o = setmetatable({ haul = haul, t = 0, grace = grace.new(0.6) }, offer)
  o.list = menu_list.new({
    { label = "Take the bet", onConfirm = function() onChoose(true) end },
    { label = "Keep my chips", onConfirm = function() onChoose(false) end },
  }, { x = 240, y = 276, width = 160 })
  return o
end

function offer:update(dt) self.t = self.t + dt; self.grace:update(dt); self.list:update(dt) end
function offer:action(a) if self.grace:ready() then self.list:action(a) end end
function offer:hover(x, y) self.list:hover(x, y) end
function offer:click(x, y) if self.grace:ready() then self.list:click(x, y) end end

function offer:draw()
  local sprites = require("src.gfx.sprites")
  local devil = require("data.devil")
  local fade = math.min(1, self.t / 0.4)
  colors.set("k", 0.75 * fade); love.graphics.rectangle("fill", 0, 0, 640, 360)
  -- the devil leans in from the dark
  local s, x, y = 2, 320, 82 + (1 - fade) * 12
  love.graphics.setColor(0.9, 0.82, 0.82, fade)
  sprites.draw(devil.face.file, x, y, { sx = s, alpha = fade })
  for _, side in ipairs({ "left", "right" }) do
    local h = devil.hands[side]
    local bob = math.sin(self.t * 1.4 + (side == "right" and 1.3 or 0)) * 2
    sprites.draw(h.file, x + h.dx * s * 1.4, y + h.dy * s * 0.9 + bob, { sx = s, alpha = fade })
  end
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.setFont(Game.fonts.big)
  colors.set("k", fade); love.graphics.printf("DOUBLE OR NOTHING", 1, 175, 640, "center")
  colors.set("y", fade); love.graphics.printf("DOUBLE OR NOTHING", 0, 174, 640, "center")
  love.graphics.setFont(Game.fonts.normal)
  colors.set("w", fade)
  love.graphics.printf("Bet your " .. self.haul .. " chips on the boss fight.", 0, 210, 640, "center")
  colors.set("V", fade); love.graphics.printf("Win: " .. self.haul * 2, 200, 234, 110, "center")
  colors.set("R", fade); love.graphics.printf("Die: 0", 330, 234, 110, "center")
  love.graphics.setColor(1, 1, 1, 1)
  self.list:draw()
end

return offer
