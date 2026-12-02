-- The casino floor: pick a table. The devil watches from the high-roller window.
local scene = require("src.core.scene")
local bus = require("src.audio.bus")
local sprites = require("src.gfx.sprites")
local menu_list = require("src.ui.menu_list")
local chip_counter = require("src.ui.chip_counter")
local colors = require("src.ui.colors")
local grace = require("src.ui.grace")

local casino = {}

casino.hotspots = {
  { id = "plinko", x = 168, y = 178, w = 44, h = 60, scene = "plinko", title = "PLINKO",
    desc = "Drop balls for permanent stat upgrades.", stand = { 190, 276 }, cx = 190, cy = 208, sprite = "plinko_cabinet" },
  { id = "slots", x = 300, y = 178, w = 40, h = 56, scene = "slots", title = "SLOTS",
    desc = "Spend gold chips from the boss on weapons, relics and roulette wedges.", stand = { 320, 280 }, cx = 320, cy = 206, sprite = "slots_cabinet" },
  { id = "blackjack", x = 416, y = 214, w = 68, h = 36, scene = "blackjack", title = "BLACKJACK",
    desc = "Bet chips to make a weapon start runs at a higher level.", stand = { 450, 284 }, cx = 450, cy = 232, sprite = "bj_table" },
}

local WALL_BOTTOM = 150
local TWEEN = 0.25

function casino:enter()
  bus.music("casino")
  self.t = 0
  self.grace = grace.new(0.2)
  self.sel = self.sel or 1
  local s = casino.hotspots[self.sel].stand
  self.gx, self.gy = s[1], s[2]
  self.from, self.tweenT = { self.gx, self.gy }, TWEEN
  self.facing = 1
  self.back = menu_list.new({ { label = "Back", onConfirm = function() scene.switch("menu") end } },
    { x = 12, y = 334, width = 70 })
  self.back.selected = 0 -- not highlighted until hovered
end

function casino:select(i)
  if i == self.sel then return end
  local old = casino.hotspots[self.sel].stand
  self.sel = i
  local new = casino.hotspots[i].stand
  self.from, self.tweenT = { self.gx, self.gy }, 0
  bus.play("ui_hover")
  self.facing = new[1] < old[1] and -1 or 1
end

function casino:enterTable() bus.play("ui_press"); scene.switch(casino.hotspots[self.sel].scene) end

function casino:update(dt)
  self.t = self.t + dt
  self.grace:update(dt)
  self.back:update(dt)
  if self.tweenT < TWEEN then
    self.tweenT = math.min(TWEEN, self.tweenT + dt)
    local k = 1 - (1 - self.tweenT / TWEEN) ^ 3 -- ease out
    local to = casino.hotspots[self.sel].stand
    self.gx = self.from[1] + (to[1] - self.from[1]) * k
    self.gy = self.from[2] + (to[2] - self.from[2]) * k
  end
end

function casino:action(a)
  local n = #casino.hotspots
  if a == "back" then bus.play("ui_back"); scene.switch("menu")
  elseif a == "left" or a == "up" then self:select((self.sel - 2) % n + 1)
  elseif a == "right" or a == "down" then self:select(self.sel % n + 1)
  elseif a == "confirm" and self.grace:ready() then self:enterTable() end
end

local function hit(h, x, y) return x >= h.x and x <= h.x + h.w and y >= h.y and y <= h.y + h.h end

function casino:mousemoved(x, y)
  for i, h in ipairs(casino.hotspots) do if hit(h, x, y) then self:select(i) end end
  self.back.selected = self.back:indexAt(x, y) and 1 or 0
end

function casino:mousepressed(x, y, b)
  if b ~= 1 or not self.grace:ready() then return end
  for i, h in ipairs(casino.hotspots) do if hit(h, x, y) then self:select(i); self:enterTable() return end end
  self.back:click(x, y)
end

local function candle(x, y, t, seed)
  local flick = math.sin(t * 13 + seed) * 0.5 + math.sin(t * 7.3 + seed * 2) * 0.5
  love.graphics.setColor(0.95, 0.55, 0.2, 0.12 + flick * 0.04)
  love.graphics.circle("fill", x, y - 6, 14 + flick * 2)
  love.graphics.setColor(1, 1, 1, 1)
  sprites.draw("candle", x, y, { sy = 1 + flick * 0.06 })
end

function casino:draw()
  local t = self.t
  -- carpet
  for x = 0, 640, 16 do for y = WALL_BOTTOM, 360, 16 do sprites.draw("carpet", x + 8, y + 8) end end
  -- back wall
  colors.set("d"); love.graphics.rectangle("fill", 0, 0, 640, WALL_BOTTOM)
  colors.set("r", 0.25)
  for x = 0, 640, 32 do love.graphics.rectangle("fill", x, 0, 2, WALL_BOTTOM - 14) end -- wallpaper stripes
  colors.set("n"); love.graphics.rectangle("fill", 0, WALL_BOTTOM - 14, 640, 14)
  colors.set("y"); love.graphics.rectangle("fill", 0, WALL_BOTTOM - 15, 640, 1)
  colors.set("k", 0.5); love.graphics.rectangle("fill", 0, WALL_BOTTOM, 640, 4)
  -- high-roller window with the devil
  local wx, wy, ww, wh = 280, 14, 80, 74
  colors.set("y"); love.graphics.rectangle("fill", wx - 3, wy - 3, ww + 6, wh + 6)
  colors.set("p"); love.graphics.rectangle("fill", wx, wy, ww, wh)
  love.graphics.setColor(0.82, 0.23, 0.16, 0.18 + 0.06 * math.sin(t * 2))
  love.graphics.circle("fill", wx + ww / 2, wy + wh / 2 + 4, 30)
  love.graphics.setColor(1, 1, 1, 1)
  local bob = math.floor(math.sin(t * 1.5) * 2 + 0.5)
  sprites.draw("devil_small", wx + ww / 2, wy + wh - 22 + bob)
  colors.set("k"); love.graphics.rectangle("fill", wx, wy + wh - 6, ww, 6) -- sill
  love.graphics.setFont(Game.fonts.small)
  colors.set("y", 0.8); love.graphics.printf("HIGH ROLLERS", wx - 20, wy + wh + 6, ww + 40, "center")
  -- sconces
  candle(120, 70, t, 1); candle(200, 70, t, 2.4); candle(440, 70, t, 3.1); candle(520, 70, t, 4.7)
  -- tables, gambler sorted by depth
  local items = {}
  for i, h in ipairs(casino.hotspots) do items[#items + 1] = { y = h.cy + 20, i = i } end
  items[#items + 1] = { y = self.gy, gambler = true }
  table.sort(items, function(a, b) return a.y < b.y end)
  for _, it in ipairs(items) do
    if it.gambler then
      love.graphics.setColor(0, 0, 0, 0.4)
      local hero = require("src.run.player")
      love.graphics.ellipse("fill", math.floor(self.gx + 0.5), math.floor(self.gy + 0.5) + hero.FEET * hero.SHOW_SCALE, 11, 3)
      love.graphics.setColor(1, 1, 1, 1)
      local walking = self.tweenT < TWEEN
      local hop = walking and -math.abs(math.sin(self.tweenT * 40)) * 2 or 0
      hero.drawSprite(sprites, self.gx, self.gy + hop, self.facing, hero.SHOW_SCALE)
    else
      local h = casino.hotspots[it.i]
      local sel = it.i == self.sel
      love.graphics.setColor(0, 0, 0, 0.35)
      love.graphics.ellipse("fill", h.cx, h.y + h.h + 2, h.w / 2 + 4, 5)
      love.graphics.setColor(1, 1, 1, 1)
      sprites.draw(h.sprite, h.cx, h.cy)
      love.graphics.setFont(Game.fonts.small)
      if sel then
        local pulse = 0.55 + 0.45 * math.sin(t * 6)
        colors.set("y", pulse); love.graphics.setLineWidth(2)
        love.graphics.rectangle("line", h.x - 4, h.y - 4, h.w + 8, h.h + 8, 3, 3)
        love.graphics.setLineWidth(1)
      end
      colors.set(sel and "y" or "G"); love.graphics.printf(h.title, h.cx - 60, h.y - 16, 120, "center")
      love.graphics.setColor(1, 1, 1, 1)
    end
  end
  -- info panel
  local h = casino.hotspots[self.sel]
  colors.set("k", 0.75); love.graphics.rectangle("fill", 120, 318, 400, 36)
  colors.set("y"); love.graphics.rectangle("line", 120.5, 318.5, 399, 35)
  love.graphics.setFont(Game.fonts.normal)
  colors.set("y"); love.graphics.printf(h.title, 120, 321, 400, "center")
  love.graphics.setFont(Game.fonts.small)
  colors.set("w"); love.graphics.printf(h.desc .. "   [ENTER]", 120, 339, 400, "center")
  love.graphics.setColor(1, 1, 1, 1)
  self.back:draw()
  -- embers
  for i = 1, 18 do
    local px = (i * 97 + t * (6 + i % 5)) % 660 - 10
    local py = 360 - ((i * 53 + t * (10 + i % 7)) % 380)
    love.graphics.setColor(0.88, 0.48, 0.18, 0.3 + 0.3 * math.sin(t * 2 + i))
    love.graphics.rectangle("fill", math.floor(px), math.floor(py), 1, 1)
  end
  love.graphics.setColor(1, 1, 1, 1)
  chip_counter.draw(632, 8, Game.save.chips)
end

return casino
