-- The back room (step 7a): the fixer behind his desk on the left, his cheat tree pinned up on the right.
-- The first visit opens with his introduction; after that he greets you, and talks when you buy or can't.
-- Payment is up front: a cheat is bought the moment you confirm it, if you have the chips.
local scene = require("src.core.scene")
local bus = require("src.audio.bus")
local transition = require("src.ui.transition")
local sprites = require("src.gfx.sprites")
local menu_list = require("src.ui.menu_list")
local chip_counter = require("src.ui.chip_counter")
local colors = require("src.ui.colors")
local grace = require("src.ui.grace")
local juice = require("src.ui.juice")
local particles = require("src.fx.particles")
local cheats = require("src.game.cheats")
local defs = require("data.cheats")
local bubble = require("src.ui.bubble")
local dialogue = require("src.ui.dialogue")
local lines = require("data.dialogue")

local backroom = {}
backroom.HUB = { x = 430, y = 150 }
local NODE = 26                                   -- a node's frame
local FIXER = { x = 104, y = 196 }                -- his feet, behind the desk
local STUB_ICON = { plinko = "ball", slots = "sym_seven", roulette = "icon_wheel" }
local BRANCH_LABEL = { you = { "YOU", 26, 18 }, blackjack = { "BLACKJACK", -70, -40 }, plinko = { "PLINKO", -64, -60 },
  slots = { "SLOTS", 98, -46 }, roulette = { "ROULETTE", 66, 38 } }

local function pick(list) return list[love.math.random(#list)] end

-- The nodes drawn: bought and buyable ones, a "?" one step past, and part 2's stubs. Pure.
function backroom.visible(save)
  local out = {}
  for _, n in ipairs(defs.nodes) do
    if cheats.shown(save, n.id) ~= "none" then out[#out + 1] = n end
  end
  return out
end

-- From point i, the nearest point in direction dir ("left", "right", "up", "down"); i itself if none. Pure.
function backroom.step(pts, i, dir)
  local dx, dy = ({ left = -1, right = 1, up = 0, down = 0 })[dir], ({ left = 0, right = 0, up = -1, down = 1 })[dir]
  local from, best, bestScore = pts[i], i, math.huge
  for j, p in ipairs(pts) do
    if j ~= i then
      local vx, vy = p.x - from.x, p.y - from.y
      local along = vx * dx + vy * dy
      if along > 0 then
        local across = math.abs(vx * dy - vy * dx)
        local score = along + across * 2 -- prefer straight ahead
        if score < bestScore then best, bestScore = j, score end
      end
    end
  end
  return best
end

local function pos(n) return backroom.HUB.x + n.x, backroom.HUB.y + n.y end

function backroom:enter()
  bus.music("backroom") -- not the lounge tune: something you shouldn't be hearing
  self.t, self.grace = 0, grace.new(0.3)
  self.talk = bubble.queue()
  self.fx = particles.new(120)
  self.bought = false
  self.nodes = backroom.visible(Game.save)
  self.sel = 1
  for i, n in ipairs(self.nodes) do if n.id == "sleeve_holster" then self.sel = i end end
  self.back = menu_list.new({ { label = "Back", onConfirm = function() self:leaveRoom() end } }, { x = 12, y = 334, width = 70 })
  self.back.selected = 0
  self.chat = nil
  if not Game.save.backRoom.met then
    self.chat = dialogue.new(lines.intro, function()
      Game.save.backRoom.met = true; Game.saveNow()
      self.chat = nil
    end, "fixer")
  else
    self:say(pick(lines.greet))
  end
end

function backroom:leaveRoom()
  transition.go("casino", { fromBackRoom = true, bought = self.bought }, { sfx = "backroom_out", hush = true })
end

function backroom:say(text)
  self.talk.items = {} -- he doesn't queue up; the newest thing he says is what you hear
  bubble.push(self.talk, text, { who = "fixer", hold = 2.2 })
end

function backroom:points()
  local pts = {}
  for i, n in ipairs(self.nodes) do local x, y = pos(n); pts[i] = { x = x, y = y } end
  return pts
end

function backroom:buy()
  local n = self.nodes[self.sel]
  if not n then return end
  local ok, why = cheats.buy(Game.save, n.id)
  if ok then
    Game.saveNow()
    self.bought = true
    bus.play("cheat_buy"); juice.shake(2, 0.2)
    local x, y = pos(n)
    self.fx:burst(x, y, 30, { speedMin = 40, speedMax = 180, life = 0.7, drag = 2.5, colors = { "y", "o", "w" }, size = 2 }, love.math.random)
    self.flashNode = { id = n.id, t = 0.4 }
    local branch = lines.boughtBranch[defs.byId[n.id].branch]
    self:say(pick(branch and love.math.random() < 0.5 and branch or lines.bought))
    local keep = n.id
    self.nodes = backroom.visible(Game.save) -- what it opens shows up
    for i, m in ipairs(self.nodes) do if m.id == keep then self.sel = i end end
  else
    bus.play("ui_disabled")
    self:say(pick(({ chips = lines.broke, locked = lines.locked, max = lines.maxed })[why] or lines.broke))
  end
end

function backroom:update(dt)
  self.t = self.t + dt
  self.grace:update(dt)
  self.back:update(dt)
  self.fx:update(dt)
  if self.flashNode then self.flashNode.t = self.flashNode.t - dt; if self.flashNode.t <= 0 then self.flashNode = nil end end
  if self.chat and dialogue.update(self.chat, dt) then
    local name, pitch = dialogue.voice(dialogue.line(self.chat).who, love.math.random)
    bus.play(name, { pitch = pitch })
  end
  local who = bubble.updateQueue(self.talk, dt)
  if who then local name, pitch = dialogue.voice(who, love.math.random); bus.play(name, { pitch = pitch }) end
end

function backroom:action(a)
  if self.chat then
    if (a == "confirm" or a == "back") and self.grace:ready() then dialogue.advance(self.chat) end
    return
  end
  if a == "back" then self:leaveRoom() return end
  if a == "left" or a == "right" or a == "up" or a == "down" then
    local j = backroom.step(self:points(), self.sel, a)
    if j ~= self.sel then self.sel = j; bus.play("ui_hover") end
  elseif a == "confirm" and self.grace:ready() then self:buy() end
end

local function nodeAt(self, x, y)
  for i, n in ipairs(self.nodes) do
    local nx, ny = pos(n)
    if math.abs(x - nx) <= NODE / 2 and math.abs(y - ny) <= NODE / 2 then return i end
  end
end

function backroom:mousemoved(x, y)
  if self.chat then return end
  local i = nodeAt(self, x, y)
  if i and i ~= self.sel then self.sel = i; bus.play("ui_hover") end
  self.back.selected = self.back:indexAt(x, y) and 1 or 0
end

function backroom:mousepressed(x, y, b)
  if b ~= 1 or not self.grace:ready() then return end
  if self.chat then dialogue.advance(self.chat) return end
  local i = nodeAt(self, x, y)
  if i then self.sel = i; self:buy() return end
  self.back:click(x, y)
end

-- ---------- drawing ----------

local function room(t)
  -- a cramped dark room: wallpaper gone black, a plank floor, and one lamp over the desk
  for x = 0, 639, 32 do
    for y = 0, 180, 32 do love.graphics.setColor(0.35, 0.3, 0.32, 1); love.graphics.draw(sprites.get("casino_wallpaper"), x, y) end
  end
  colors.set("k", 0.55); love.graphics.rectangle("fill", 0, 0, 640, 360)
  colors.set("n"); love.graphics.rectangle("fill", 0, 212, 640, 148)
  colors.set("k", 0.6)
  for y = 220, 360, 12 do love.graphics.rectangle("fill", 0, y, 640, 1) end
  colors.set("k", 0.5); love.graphics.rectangle("fill", 0, 212, 640, 360)
  -- lamp light
  local flick = 0.9 + 0.1 * math.sin(t * 9) * math.sin(t * 3.7)
  love.graphics.setBlendMode("add")
  for i = 1, 10 do -- soft rings, brightest under the lamp
    love.graphics.setColor(0.95, 0.55, 0.2, 0.022 * flick); love.graphics.circle("fill", FIXER.x, 140, 150 - i * 12)
  end
  love.graphics.setBlendMode("alpha")
  colors.set("k"); love.graphics.rectangle("fill", FIXER.x - 1, 0, 2, 70)
  colors.set("n"); love.graphics.polygon("fill", FIXER.x - 14, 82, FIXER.x + 14, 82, FIXER.x + 7, 70, FIXER.x - 7, 70)
  colors.set("y", flick); love.graphics.rectangle("fill", FIXER.x - 4, 82, 8, 3)
  love.graphics.setColor(1, 1, 1, 1)
end

local function desk()
  colors.set("k"); love.graphics.rectangle("fill", 30, 186, 150, 62)
  colors.set("n"); love.graphics.rectangle("fill", 32, 188, 146, 58)
  colors.set("N"); love.graphics.rectangle("fill", 32, 188, 146, 4)
  colors.set("d"); love.graphics.rectangle("fill", 44, 200, 50, 40); love.graphics.rectangle("fill", 116, 200, 50, 40)
  -- an ashtray, a stack of chips and a ledger on the desk
  colors.set("g"); love.graphics.ellipse("fill", 52, 186, 8, 3)
  colors.set("o"); love.graphics.rectangle("fill", 50, 184, 2, 1)
  for i = 0, 3 do colors.set(i % 2 == 0 and "y" or "o"); love.graphics.rectangle("fill", 150, 182 - i * 2, 10, 2) end
  colors.set("w"); love.graphics.rectangle("fill", 112, 182, 22, 5); colors.set("r"); love.graphics.rectangle("fill", 112, 182, 22, 1)
  love.graphics.setColor(1, 1, 1, 1)
end

function backroom:drawTree()
  local hub, t, save = backroom.HUB, self.t, Game.save
  -- strings between pins
  love.graphics.setLineWidth(2)
  for _, n in ipairs(self.nodes) do
    local x, y = pos(n)
    local fx, fy = hub.x, hub.y
    if n.requires then fx, fy = pos(defs.byId[n.requires]) end
    local lit = cheats.has(save, n.id)
    if n.stub then colors.set("d") elseif lit then colors.set("y", 0.8) else colors.set("G", 0.25) end
    love.graphics.line(fx, fy, x, y)
  end
  love.graphics.setLineWidth(1)
  -- the hub: the fixer's mark
  colors.set("k"); love.graphics.circle("fill", hub.x, hub.y, 15)
  colors.set("y"); love.graphics.circle("line", hub.x, hub.y, 15)
  love.graphics.setColor(1, 1, 1, 1); sprites.draw("chip_gold", hub.x, hub.y, { sx = 1.5 })
  love.graphics.setFont(Game.fonts.small)
  for b, l in pairs(BRANCH_LABEL) do colors.set("G", 0.7); love.graphics.printf(l[1], hub.x + l[2] - 40, hub.y + l[3], 80, "center") end
  for i, n in ipairs(self.nodes) do
    local x, y = pos(n)
    local shown, st = cheats.shown(save, n.id), cheats.status(save, n.id)
    local sel = i == self.sel and not self.chat
    local x0, y0 = x - NODE / 2, y - NODE / 2
    colors.set("k"); love.graphics.rectangle("fill", x0 - 1, y0 - 1, NODE + 2, NODE + 2, 3, 3)
    colors.set(st == "max" and "d" or "d"); love.graphics.rectangle("fill", x0, y0, NODE, NODE, 3, 3)
    local frame, a = "G", 0.5
    if st == "max" then frame, a = "y", 1
    elseif st == "open" and shown == "full" then
      local cost = cheats.cost(save, n.id)
      if save.chips >= cost then frame, a = "w", 0.6 + 0.4 * math.sin(t * 4) else frame, a = "g", 1 end
    elseif n.stub or shown == "hidden" then frame, a = "g", 0.5 end
    if st == "max" or cheats.has(save, n.id) then -- bought: a warm glow behind it
      colors.set("y", 0.18); love.graphics.circle("fill", x, y, 17)
    end
    colors.set(frame, a); love.graphics.rectangle("line", x0 + 0.5, y0 + 0.5, NODE - 1, NODE - 1, 3, 3)
    love.graphics.setColor(1, 1, 1, 1)
    if n.stub then
      sprites.draw(STUB_ICON[n.branch], x, y, { alpha = 0.25 })
      love.graphics.setFont(Game.fonts.small); colors.set("g"); love.graphics.printf("SOON", x - 30, y + 15, 60, "center")
    elseif shown == "hidden" then
      love.graphics.setFont(Game.fonts.normal); colors.set("g"); love.graphics.printf("?", x - 10, y - 7, 20, "center")
    else
      local owned = cheats.has(save, n.id)
      sprites.draw(n.icon, x, y, { alpha = (owned or st == "open") and 1 or 0.4 })
      love.graphics.setFont(Game.fonts.small)
      if #n.costs > 1 then -- levels: pips under it
        for k = 1, #n.costs do
          colors.set(k <= cheats.level(save, n.id) and "y" or "g")
          love.graphics.rectangle("fill", x - (#n.costs * 4) / 2 + (k - 1) * 4, y + 9, 3, 2)
        end
      end
      local cost = cheats.cost(save, n.id)
      if cost then
        colors.set(save.chips >= cost and st == "open" and "y" or "g")
        love.graphics.printf(tostring(cost), x - 30, y + 15, 60, "center")
      end
    end
    if self.flashNode and self.flashNode.id == n.id then
      colors.set("w", self.flashNode.t / 0.4); love.graphics.rectangle("fill", x0, y0, NODE, NODE, 3, 3)
    end
    if sel then
      colors.set("y", 0.6 + 0.4 * math.sin(t * 6)); love.graphics.setLineWidth(2)
      love.graphics.rectangle("line", x0 - 3, y0 - 3, NODE + 6, NODE + 6, 4, 4); love.graphics.setLineWidth(1)
    end
    love.graphics.setColor(1, 1, 1, 1)
  end
end

function backroom:drawInfo()
  local n = self.nodes[self.sel]
  if not n then return end
  local save = Game.save
  colors.set("k", 0.8); love.graphics.rectangle("fill", 120, 296, 400, 58)
  colors.set("y"); love.graphics.rectangle("line", 120.5, 296.5, 399, 57)
  local title, desc, foot, footColor
  local shown, st = cheats.shown(save, n.id), cheats.status(save, n.id)
  if n.stub then
    title, desc, foot, footColor = n.name:upper() .. " TRICKS", "The fixer is still working on these.", "COMING LATER", "g"
  elseif shown == "hidden" then
    title, desc, foot, footColor = "???", "Buy " .. defs.byId[n.requires].name .. " first.", "LOCKED", "g"
  else
    title, desc = n.name:upper(), n.desc
    local lvl, max = cheats.level(save, n.id), #n.costs
    if max > 1 then title = title .. "  " .. lvl .. "/" .. max end
    if st == "max" then foot, footColor = "OWNED", "y"
    elseif st == "locked" then foot, footColor = cheats.lockText(save, n.id), "g" -- e.g. waiting on a boss
    else
      local cost = cheats.cost(save, n.id)
      if save.chips >= cost then foot, footColor = cost .. " chips   [ENTER] buy", "y"
      else foot, footColor = cost .. " chips   (you have " .. save.chips .. ")", "R" end
    end
  end
  love.graphics.setFont(Game.fonts.normal)
  colors.set("y"); love.graphics.printf(title, 120, 299, 400, "center")
  love.graphics.setFont(Game.fonts.small)
  colors.set("w"); love.graphics.printf(desc, 130, 317, 380, "center")
  colors.set(footColor); love.graphics.printf(foot, 120, 340, 400, "center")
  love.graphics.setColor(1, 1, 1, 1)
end

function backroom:draw()
  local t = self.t
  room(t)
  -- the fixer, behind his desk
  local talking = (bubble.busy(self.talk) and bubble.text(bubble.current(self.talk)) ~= bubble.current(self.talk).text)
    or (self.chat and dialogue.typing(self.chat))
  local bob = talking and math.floor(math.sin(t * 20) + 0.5) or math.floor(math.sin(t * 1.3) * 0.6 + 0.5)
  love.graphics.setColor(0, 0, 0, 0.4); love.graphics.ellipse("fill", FIXER.x, FIXER.y - 2, 26, 5)
  love.graphics.setColor(1, 1, 1, 1)
  sprites.draw("fixer", FIXER.x, FIXER.y - 42 + bob, { sx = 3 })
  -- his cigarette smoke
  for i = 0, 4 do
    local k = (t * 0.35 + i / 5) % 1
    love.graphics.setColor(0.7, 0.68, 0.72, 0.35 * (1 - k))
    love.graphics.rectangle("fill", math.floor(FIXER.x - 26 + math.sin(t * 2 + i) * 3), math.floor(FIXER.y - 74 - k * 50), 2, 2)
  end
  love.graphics.setColor(1, 1, 1, 1)
  desk()
  love.graphics.setFont(Game.fonts.big)
  colors.set("k"); love.graphics.printf("THE BACK ROOM", 201, 15, 460, "center")
  colors.set("y"); love.graphics.printf("THE BACK ROOM", 200, 14, 460, "center")
  self:drawTree()
  self.fx:draw()
  if self.chat then dialogue.draw(self.chat)
  else
    self:drawInfo()
    self.back:draw()
  end
  bubble.drawQueue(self.talk, FIXER.x - 4, FIXER.y - 92)
  chip_counter.draw(632, 8, Game.save.chips)
end

return backroom
