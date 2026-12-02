-- One run: survive 5 minutes against the swarm.
local scene = require("src.core.scene")
local balance = require("data.balance")
local sprites = require("src.gfx.sprites")
local stats = require("src.game.stats")
local weapon_stats = require("src.game.weapon_stats")
local deal = require("src.game.deal")
local enemies = require("src.run.enemies")
local player = require("src.run.player")
local projectiles = require("src.run.projectiles")
local hud = require("src.run.hud")
local pause = require("src.run.pause")
local chips = require("src.run.chips")
local card_pick = require("src.run.card_pick")
local bullets = require("src.run.bullets")
local bus = require("src.audio.bus")
local levelup = require("src.run.levelup")
local particles = require("src.fx.particles")
local juice = require("src.ui.juice")
local colors = require("src.ui.colors")

local run = {}

local function debugFlags() return Game.debug or { god = false, timeScale = 1 } end

function run:recompute()
  self.stats = stats.compute(Game.save.upgrades, self.deal.passives)
  self.weapon = weapon_stats.deck(self.deal.weaponLevel, self.stats)
  local p = self.player
  if p then
    local gained = self.stats.maxHp - p.maxHp
    p.maxHp, p.speed = self.stats.maxHp, self.stats.speed
    p.hp = math.min(p.maxHp, p.hp + math.max(0, gained))
  end
end

function run:enter()
  self.rng = love.math.random
  self.t, self.length, self.kills, self.haul = 0, balance.runLength, 0, 0
  self.ended, self.paused = nil, false
  self.deal = deal.newState(Game.save.startLevels.deck)
  self.player = nil
  self:recompute()
  self.player = player.new(self.stats)
  self.enemies = enemies.newManager(self.rng)
  self.cards = projectiles.new()
  self.chips = chips.newManager(self.rng)
  self.bullets = bullets.new()
  self.owed, self.picking = 0, nil
  self.pauseMenu = pause.new(self)
  self.hitSoundT = 0
  self.levelup, self.fx, self.rings = levelup.new(), particles.new(400), {}
  self.flashT, self.levelTextT = 0, 0
  bus.music("run")
  require("src.ui.chip_counter").reset("haul", 0)
  require("src.ui.chip_counter").setSilent("haul", true)
  hud.reset()
  local stress = require("src.devshot").stress
  if stress then -- dev: fill the screen to check performance
    local kinds = {}
    for id in pairs(require("data.enemies").kinds) do kinds[#kinds + 1] = id end
    table.sort(kinds)
    for i = 1, stress do self.enemies:spawn(kinds[i % #kinds + 1], (self.rng() - 0.5) * 600, (self.rng() - 0.5) * 340, 1) end
  end
end

function run:finish(result)
  if self.ended then return end
  self.ended = result
  bus.play(result == "won" and "run_won" or "run_lost"); bus.duck(1.5)
  scene.switch("run_end", { won = result == "won", haul = self.haul, kills = self.kills, time = math.min(self.t, self.length),
    weaponLevel = self.deal.weaponLevel })
end

-- Closing the window mid-run counts as abandoning it (keeps the death share, records the run).
function run:quit() if not self.ended then self:finish("died") end end

function run:onKill(e)
  self.kills = self.kills + 1
  bus.play("enemy_die", { pitch = 0.9 + self.rng() * 0.2 })
  self.chips:drop(e.x, e.y, e.stats.chip, chips.dropCount(self.stats.chipMult, self.rng))
end

function run:onCollect(value, xp, color)
  self.haul = self.haul + value
  local owed = deal.addChips(self.deal, xp)
  self.owed = self.owed + owed
  local pitch = owed > 0 and 1.8 or chips.progressPitch(self.deal.meter, deal.needed(self.deal.picks))
  bus.play("chip_" .. (color or "grey"), { pitch = pitch })
  hud.pulse()
end

function run:openDeal()
  self.owed = self.owed - 1
  self.picking = card_pick.new(deal.draw(self.deal, self.rng), function(card)
    deal.apply(self.deal, card, self)
    hud.slotFlash()
    self:recompute()
    self.picking = nil
  end)
end

function run:onFallback(card)
  if card.hp then self.player.hp = math.min(self.player.maxHp, self.player.hp + card.hp) end
  if card.chips then self.haul = self.haul + card.chips end
end

-- Level-up effects run on real time so they keep moving during slow-mo and behind the card overlay.
function run:updateFx(dt)
  self.fx:update(dt)
  for i = #self.rings, 1, -1 do
    local r = self.rings[i]; r.t = r.t + dt
    if r.t > 0.45 then table.remove(self.rings, i) end
  end
  self.flashT = math.max(0, self.flashT - dt)
  self.levelTextT = math.max(0, self.levelTextT - dt)
end

function run:levelUpEvent(e)
  local p = self.player
  if e == "burst" then
    bus.play("level_up"); bus.duck(0.8)
    juice.freeze(0.06); juice.shake(3, 0.25)
    self.fx:burst(p.x, p.y, 40, { speedMin = 60, speedMax = 260, life = 0.8, drag = 2.5, colors = { "y", "y", "o", "w" }, size = 2 }, self.rng)
    self.fx:burst(p.x, p.y, 14, { speedMin = 30, speedMax = 120, life = 1.1, gravity = 160, colors = { "G", "w" }, size = 3 }, self.rng) -- chips
    self.rings[#self.rings + 1] = { x = p.x, y = p.y, t = 0 }
    hud.drainFlash()
  elseif e == "flash" then self.flashT = 0.12
  elseif e == "text" then self.levelTextT = 1.0
  elseif e == "open_deal" then self:openDeal() end
end

function run:update(dt)
  if self.paused then self.pauseMenu.list:update(dt) return end
  if self.ended then return end
  self:updateFx(dt)
  if self.picking then card_pick.update(self.picking, dt) return end
  if self.owed > 0 and not self.levelup.active then self.levelup:start() end
  local scale, events = self.levelup:update(dt)
  for _, e in ipairs(events) do
    self:levelUpEvent(e)
    if self.picking then return end
  end
  dt = dt * scale * (debugFlags().timeScale or 1)
  self.t = self.t + dt
  local p = self.player
  player.update(p, dt)
  self.hitSoundT = self.hitSoundT - dt
  self.enemies:update(dt, self.t, p, function(e)
    bus.play("elite_shot")
    local sh = e.stats.shoot
    local vx, vy = bullets.aim(e.x, e.y, p.x, p.y, sh.speed)
    self.bullets:fire(e.x, e.y, vx, vy, sh.damage)
  end)
  self.bullets:update(dt, p, debugFlags().god)
  self.cards:update(dt, p, self.weapon, self.enemies, function(e) self:onKill(e) end,
    function() if self.hitSoundT <= 0 then self.hitSoundT = 0.05; bus.play("enemy_hit", { pitch = 0.9 + self.rng() * 0.3 }) end end,
    function() bus.play("card_throw", { pitch = 0.95 + self.rng() * 0.1 }) end)
  self.chips:update(dt, p, self.stats.magnetRadius, balance.magnet.pullSpeed, function(v, xp, c) self:onCollect(v, xp, c) end)
  -- contact damage
  local cand = self.enemies:query(p.x, p.y, p.radius + 8)
  for i = 1, #cand do
    local e = cand[i]
    if not e._dead then
      local dx, dy, r = e.x - p.x, e.y - p.y, e.radius + p.radius
      if dx * dx + dy * dy <= r * r then player.hurt(p, e.stats.damage, debugFlags().god) end
    end
  end
  if p.hp <= 0 then self:finish("died") return end
  if self.t >= self.length then self:finish("won") return end
end

function run:action(a)
  if a == "back" or a == "pause" then
    self.paused = not self.paused
    bus.play(self.paused and "ui_press" or "ui_back")
    self.pauseMenu.list:cancel() -- a choice pressed just before closing the menu must not fire later
    return
  end
  if self.paused then self.pauseMenu.list:action(a) return end
  if self.picking then card_pick.action(self.picking, a) end
end

function run:mousemoved(x, y)
  if self.paused then self.pauseMenu.list:hover(x, y) elseif self.picking then card_pick.hover(self.picking, x, y) end
end
function run:mousepressed(x, y, b)
  if b ~= 1 then return end
  if self.paused then self.pauseMenu.list:click(x, y) elseif self.picking then card_pick.click(self.picking, x, y) end
end

-- "LEVEL UP!" slams in oversized and settles with a bounce.
function run:drawLevelText()
  local age = 1.0 - self.levelTextT
  local s
  if age < 0.12 then s = 3 - 2 * (age / 0.12) -- slam down from 3x
  else s = 1 + 0.12 * math.sin((age - 0.12) * 18) * math.exp(-(age - 0.12) * 6) end
  local alpha = math.min(1, self.levelTextT / 0.25)
  local font = Game.fonts.huge or Game.fonts.big
  love.graphics.setFont(font)
  local text = "LEVEL UP!"
  local w, h = font:getWidth(text), font:getHeight()
  local y = self.picking and 40 or 120
  colors.set("k", alpha); love.graphics.print(text, 323, y + 3, 0, s, s, w / 2, h / 2)
  colors.set("y", alpha); love.graphics.print(text, 320, y, 0, s, s, w / 2, h / 2)
  love.graphics.setColor(1, 1, 1, 1)
end

function run:draw()
  local p = self.player
  local camX, camY = math.floor(p.x - 320 + 0.5), math.floor(p.y - 180 + 0.5)
  love.graphics.push()
  love.graphics.translate(-camX, -camY)
  -- floor
  love.graphics.setColor(1, 1, 1, 1)
  local x0, y0 = math.floor(camX / 16) * 16, math.floor(camY / 16) * 16
  for x = x0, camX + 640, 16 do for y = y0, camY + 360, 16 do sprites.draw("floor", x + 8, y + 8) end end
  love.graphics.setColor(1, 1, 1, 1)
  self.chips:draw(sprites)
  for _, r in ipairs(self.rings) do
    local k = r.t / 0.45
    colors.set("y", 1 - k); love.graphics.setLineWidth(3 - 2 * k)
    love.graphics.circle("line", r.x, r.y, 8 + k * 120)
    love.graphics.setLineWidth(1)
  end
  love.graphics.setColor(1, 1, 1, 1)
  self.enemies:draw(sprites)
  player.draw(p, sprites)
  self.cards:draw(sprites)
  self.bullets:draw(sprites)
  self.fx:draw()
  love.graphics.pop()
  if self.flashT > 0 then colors.set("w", self.flashT / 0.12 * 0.55); love.graphics.rectangle("fill", 0, 0, 640, 360); love.graphics.setColor(1, 1, 1, 1) end
  -- candle-light vignette
  love.graphics.setColor(0, 0, 0, 0.35)
  love.graphics.rectangle("fill", 0, 0, 640, 20); love.graphics.rectangle("fill", 0, 340, 640, 20)
  love.graphics.setColor(1, 1, 1, 1)
  hud.draw(self)
  if self.picking then card_pick.draw(self.picking) end
  if self.levelTextT > 0 then self:drawLevelText() end
  if self.paused then pause.draw(self.pauseMenu) end
end

return run
