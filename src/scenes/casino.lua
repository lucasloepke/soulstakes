-- The casino floor: pick a table. The devil watches from the high-roller window.
local scene = require("src.core.scene")
local bus = require("src.audio.bus")
local transition = require("src.ui.transition")
local sprites = require("src.gfx.sprites")
local menu_list = require("src.ui.menu_list")
local chip_counter = require("src.ui.chip_counter")
local colors = require("src.ui.colors")
local grace = require("src.ui.grace")
local high_roller = require("src.fx.high_roller")
local customers = require("src.fx.customers")
local cheats = require("src.game.cheats")
local devil_mood = require("src.game.devil_mood")
local bubble = require("src.ui.bubble")
local dialogue = require("src.ui.dialogue")
local lines = require("data.dialogue")

local casino = {}

casino.hotspots = {
  { id = "plinko", x = 163, y = 170, w = 54, h = 84, scene = "plinko", title = "PLINKO",
    desc = "Drop balls for permanent stat upgrades.", stand = { 190, 272 }, cx = 190, sprite = "casino_plinko" },
  { id = "slots", x = 294, y = 170, w = 52, h = 84, scene = "slots", title = "SLOTS",
    desc = "Spend gold chips from the boss on weapons, relics and roulette wedges.", stand = { 320, 272 }, cx = 320, sprite = "casino_slots" },
  { id = "blackjack", x = 384, y = 180, w = 134, h = 74, scene = "blackjack", title = "BLACKJACK",
    desc = "Bet chips to make a weapon start runs at a higher level.", stand = { 451, 272 }, cx = 451, sprite = "casino_blackjack" },
}

-- The back room's door, in the back wall right of the sconces (step 7a). Always there; a stop once the room
-- is open (after the first slots spin).
casino.door = { id = "backroom", x = 568, y = 86, w = 36, h = 64, scene = "backroom", title = "THE BACK ROOM",
  desc = "The fixer sells cheats. Cash up front.", stand = { 586, 196 }, cx = 586, door = true }

-- Where the gambler can go: the tables, then the door once it's open.
function casino.stops(save)
  local out = {}
  for i, h in ipairs(casino.hotspots) do out[i] = h end
  if cheats.backRoomOpen(save) then out[#out + 1] = casino.door end
  return out
end

local WALL_BOTTOM = 150
local TWEEN = 0.25
local REVEAL = { creak = 0.5, lean = 1.0, talk = 1.5, done = 2.0 } -- the door's first opening, in seconds

local function pick(list) return list[love.math.random(#list)] end

function casino:enter(params)
  params = params or {}
  bus.music("casino")
  self.t = 0
  self.grace = grace.new(0.2)
  self.stopList = casino.stops(Game.save)
  if params.fromBackRoom then self.sel = #self.stopList end
  self.sel = math.min(self.sel or 1, #self.stopList)
  self.fixerTalk, self.devilTalk = bubble.queue(), bubble.queue()
  self.psstT = 4 + love.math.random() * 4
  self.reveal = nil
  if cheats.backRoomOpen(Game.save) and not Game.save.backRoom.revealed then
    self.reveal = { t = 0 } -- the door creaks open and the fixer leans out, once
    Game.save.backRoom.revealed = true; Game.saveNow()
  end
  self.devilBarkT = params.bought and 0.7 or nil -- you bought a cheat: he noticed
  local s = self.stopList[self.sel].stand
  self.gx, self.gy = s[1], s[2]
  self.from, self.tweenT = { self.gx, self.gy }, TWEEN
  self.facing = 1
  self.devil = high_roller.new()
  self.crowd = customers.new(nil, 4, casino.hotspots)
  self.back = menu_list.new({ { label = "Back", onConfirm = function() scene.switch("menu") end } },
    { x = 12, y = 334, width = 70 })
  self.back.selected = 0 -- not highlighted until hovered
end

function casino:select(i)
  if i == self.sel then return end
  local old = self.stopList[self.sel].stand
  self.sel = i
  local new = self.stopList[i].stand
  self.from, self.tweenT = { self.gx, self.gy }, 0
  bus.play("ui_hover")
  self.facing = new[1] < old[1] and -1 or 1
end

function casino:enterTable()
  local to = self.stopList[self.sel].scene
  transition.go(to, nil, to == "backroom" and { sfx = "backroom_in", hush = true } or { sfx = "door_in" })
end

-- The door is open (drawn ajar, the fixer in it) once the reveal has creaked it open.
function casino:doorOpen()
  if not cheats.backRoomOpen(Game.save) then return false end
  return not self.reveal or self.reveal.t >= REVEAL.creak
end

-- How far the fixer has leaned out of the doorway, 0..1.
function casino:fixerLean()
  if not self:doorOpen() then return 0 end
  if not self.reveal then return 1 end
  return math.max(0, math.min(1, (self.reveal.t - REVEAL.lean) / 0.35))
end

local function voice(who)
  local name, pitch = dialogue.voice(who, love.math.random)
  bus.play(name, { pitch = pitch })
end

function casino:updateTalk(dt)
  local r = self.reveal
  if r then
    local before = r.t
    r.t = r.t + dt
    if before < REVEAL.creak and r.t >= REVEAL.creak then bus.play("door_creak") end
    if before < REVEAL.talk and r.t >= REVEAL.talk then
      for _, l in ipairs(lines.reveal) do bubble.push(self.fixerTalk, l, { who = "fixer" }) end
    end
    if r.t >= REVEAL.done and not bubble.busy(self.fixerTalk) then self.reveal = nil end
  elseif cheats.backRoomOpen(Game.save) and not bubble.busy(self.fixerTalk) then
    -- now and then: he calls you over (until you've met him), or tells you you can afford something
    self.psstT = self.psstT - dt
    if self.psstT <= 0 then
      local met = Game.save.backRoom.met
      if not met or cheats.anyAffordable(Game.save) then bubble.push(self.fixerTalk, pick(lines.psst), { who = "fixer" }) end
      self.psstT = met and 20 + love.math.random() * 15 or 9 + love.math.random() * 5
    end
  end
  if self.devilBarkT then
    self.devilBarkT = self.devilBarkT - dt
    if self.devilBarkT <= 0 then
      self.devilBarkT = nil
      local barks = devil_mood.barks(devil_mood.of(cheats.total(Game.save)))
      if #barks > 0 then
        local l = pick(barks)
        bubble.push(self.devilTalk, l.text, { who = l.who })
        self.devil.mode, self.devil.lookT = "look", 0 -- he turns to glare at you
      end
    end
  elseif devil_mood.mutters(devil_mood.of(cheats.total(Game.save))) and not self.reveal
    and not bubble.busy(self.devilTalk) and not bubble.busy(self.fixerTalk) then
    self.mutterT = (self.mutterT or 25 + love.math.random() * 15) - dt -- once he's annoyed: now and then
    if self.mutterT <= 0 then
      self.mutterT = 25 + love.math.random() * 15
      local l = pick(lines.devilMutter)
      bubble.push(self.devilTalk, l.text, { who = l.who })
    end
  end
  local who = bubble.updateQueue(self.fixerTalk, dt); if who then voice(who) end
  who = bubble.updateQueue(self.devilTalk, dt); if who then voice(who) end
end

function casino:update(dt)
  self.t = self.t + dt
  self.grace:update(dt)
  self.back:update(dt)
  high_roller.update(self.devil, dt)
  customers.update(self.crowd, dt)
  self:updateTalk(dt)
  if self.tweenT < TWEEN then
    self.tweenT = math.min(TWEEN, self.tweenT + dt)
    local k = 1 - (1 - self.tweenT / TWEEN) ^ 3 -- ease out
    local to = self.stopList[self.sel].stand
    self.gx = self.from[1] + (to[1] - self.from[1]) * k
    self.gy = self.from[2] + (to[2] - self.from[2]) * k
  end
end

function casino:action(a)
  local n = #self.stopList
  if a == "back" then bus.play("ui_back"); scene.switch("menu")
  elseif a == "left" or a == "up" then self:select((self.sel - 2) % n + 1)
  elseif a == "right" or a == "down" then self:select(self.sel % n + 1)
  elseif a == "confirm" and self.grace:ready() then self:enterTable() end
end

local function hit(h, x, y) return x >= h.x and x <= h.x + h.w and y >= h.y and y <= h.y + h.h end

function casino:mousemoved(x, y)
  for i, h in ipairs(self.stopList) do if hit(h, x, y) then self:select(i) end end
  self.back.selected = self.back:indexAt(x, y) and 1 or 0
end

function casino:mousepressed(x, y, b)
  if b ~= 1 or not self.grace:ready() then return end
  for i, h in ipairs(self.stopList) do if hit(h, x, y) then self:select(i); self:enterTable() return end end
  self.back:click(x, y)
end

-- Art drawn by its top-left corner, on whole pixels (tools/gen_casino_art.py).
local function art(name, x, y, sy)
  love.graphics.draw(sprites.get(name), math.floor(x + 0.5), math.floor(y + 0.5), 0, 1, sy or 1)
end

local function sconce(x, y, t, seed)
  local flick = math.sin(t * 13 + seed) * 0.5 + math.sin(t * 7.3 + seed * 2) * 0.5
  love.graphics.setColor(0.95, 0.55, 0.2, 0.10 + flick * 0.03)
  love.graphics.circle("fill", x, y + 2, 20 + flick * 2)
  love.graphics.setColor(0.95, 0.55, 0.2, 0.10 + flick * 0.03)
  love.graphics.circle("fill", x, y + 2, 10 + flick)
  love.graphics.setColor(1, 1, 1, 1)
  art("casino_sconce", x - 5, y)
end

local FRAME = { x = 252, y = 6, w = 136, h = 104 }
local POSTS = { 262, 378 }

-- The run's enemies as customers, their tier ring blackened (src/fx/customers.lua), built once.
local CUSTOMER_SCALE = 2
local customerImgs = {}
local function customerImage(kind)
  if customerImgs[kind] then return customerImgs[kind] end
  local def = require("data.sprites")[kind]
  local rows, k = customers.unglow(def.rows, customers.RING[kind], customers.LINEWORK[kind]), def.scale or 1
  local data = love.image.newImageData(#rows[1] * k, #rows * k)
  for y, row in ipairs(rows) do
    for x = 1, #row do
      local c = colors[row:sub(x, x)]
      if c then
        for dy = 0, k - 1 do for dx = 0, k - 1 do data:setPixel((x - 1) * k + dx, (y - 1) * k + dy, c[1], c[2], c[3], 1) end end
      end
    end
  end
  local img = love.graphics.newImage(data)
  img:setFilter("nearest", "nearest")
  customerImgs[kind] = { img = img, pad = customers.footPad(def.rows) * k }
  return customerImgs[kind]
end

local function drawCustomer(c)
  local art = customerImage(c.kind)
  local img = art.img
  local w, h = img:getWidth(), img:getHeight() - art.pad -- down to the feet, past the empty rows
  local x, y = math.floor(c.x + 0.5), math.floor(c.y + 0.5)
  love.graphics.setColor(0, 0, 0, 0.35)
  love.graphics.ellipse("fill", x, y, w * CUSTOMER_SCALE * 0.32, 3)
  love.graphics.setColor(1, 1, 1, 1)
  -- feet a pixel into the shadow, so they stand on it (ghosts and wraiths hover over it)
  love.graphics.draw(img, x, y + 1 - h * CUSTOMER_SCALE - customers.lift(c), 0, CUSTOMER_SCALE * c.facing, CUSTOMER_SCALE, w / 2, 0)
end

-- Where devil_eyes' two slits sit on devil_face, for the halo.
local EYES = { { 18, 36 }, { 33, 36 } }

local function highRollers(t, devil)
  local f = FRAME
  local cx, base = f.x + f.w / 2 + math.floor(devil.x + 0.5), f.y + f.h - 3 + high_roller.float(devil) -- his bottom edge, behind the sill
  local glow = high_roller.glow(devil)
  colors.set("p"); love.graphics.rectangle("fill", f.x + 7, f.y + 7, f.w - 14, f.h - 14)
  love.graphics.setColor(0.82, 0.23, 0.16, 0.20 + 0.07 * math.sin(t * 2) + 0.12 * glow)
  love.graphics.circle("fill", cx, f.y + f.h / 2 + 10, 40)
  love.graphics.setColor(1, 1, 1, 1)
  if high_roller.pose(devil) == "face" then
    local img = sprites.get("devil_face")
    local x, y = math.floor(cx - img:getWidth() / 2), base - img:getHeight() + 1
    love.graphics.draw(img, x, y)
    -- the sockets are see-through in the face art, so they are always filled: black first,
    -- then the full glow over it as it ignites
    local eyes = sprites.get("devil_eyes")
    love.graphics.setColor(0, 0, 0, 1); love.graphics.draw(eyes, x, y)
    if glow > 0 then
      love.graphics.setColor(1, 1, 1, glow)
      love.graphics.draw(eyes, x, y)
      love.graphics.setBlendMode("add")
      local flick = 0.85 + 0.15 * math.sin(t * 23)
      for _, e in ipairs(EYES) do
        love.graphics.setColor(0.88, 0.48, 0.18, 0.22 * glow * flick); love.graphics.circle("fill", x + e[1] + 0.5, y + e[2] + 0.5, 7)
        love.graphics.setColor(0.95, 0.76, 0.31, 0.35 * glow * flick); love.graphics.circle("fill", x + e[1] + 0.5, y + e[2] + 0.5, 3.5)
      end
      love.graphics.setBlendMode("alpha")
    end
    love.graphics.setColor(1, 1, 1, 1) -- the frame is drawn next: never in the eyes' black
  else
    local name = sprites.faced("devil_pace", devil.facing)
    local img = sprites.get(name)
    love.graphics.draw(img, math.floor(cx - img:getWidth() / 2), base - img:getHeight())
  end
  art("casino_frame", f.x, f.y)
  love.graphics.setFont(Game.fonts.small)
  colors.set("k"); love.graphics.printf("HIGH ROLLERS", f.x, f.y + f.h + 4, f.w, "center")
  colors.set("y"); love.graphics.printf("HIGH ROLLERS", f.x, f.y + f.h + 3, f.w, "center")
end

-- the velvet rope across the front of the high rollers' window
local function rope()
  local y0 = WALL_BOTTOM - 10
  for dy = -1, 2 do
    local key = dy == -1 and "k" or dy == 2 and "k" or dy == 0 and "R" or "r"
    colors.set(key)
    for i = 0, 96 do
      local k = i / 96
      local x = POSTS[1] + 3 + (POSTS[2] - POSTS[1]) * k
      love.graphics.rectangle("fill", math.floor(x), math.floor(y0 + dy + math.sin(k * math.pi) * 6 + 0.5), 1, 1)
    end
  end
  love.graphics.setColor(1, 1, 1, 1)
  for _, x in ipairs(POSTS) do art("casino_post", x, y0 - 3) end
end

-- The back room's door, shut or ajar with the fixer leaning out of it; its frame glows when selected.
function casino:drawDoor(t)
  local d = casino.door
  local open = self:doorOpen()
  art(open and "casino_door_open" or "casino_door", d.x, d.y)
  local lean = self:fixerLean()
  if lean > 0 then
    love.graphics.setScissor(d.x + 4, d.y + 5, d.w - 8, d.h - 5) -- he's inside the frame
    local hop = math.floor(math.sin(t * 1.3) * 0.6 + 0.5)            -- shifting his weight
    sprites.draw("fixer", d.cx + 2 + math.floor((1 - lean) * 18), d.y + d.h - 28 + hop, { sx = 2 })
    love.graphics.setScissor()
  end
  if open then
    local sel = self.stopList[self.sel] == d
    love.graphics.setFont(Game.fonts.small)
    if sel then
      colors.set("y", 0.55 + 0.45 * math.sin(t * 6)); love.graphics.setLineWidth(2)
      love.graphics.rectangle("line", d.x - 3, d.y - 3, d.w + 6, d.h + 3, 3, 3)
      love.graphics.setLineWidth(1)
    end
    colors.set("k"); love.graphics.printf("BACK ROOM", d.cx - 40, d.y - 13, 80, "center")
    colors.set(sel and "y" or "G"); love.graphics.printf("BACK ROOM", d.cx - 40, d.y - 14, 80, "center")
    love.graphics.setColor(1, 1, 1, 1)
  end
end

function casino:draw()
  local t = self.t
  -- carpet, wallpaper and wainscot
  for x = 0, 639, 32 do
    for y = WALL_BOTTOM, 359, 32 do art("casino_carpet", x, y) end
    for y = 0, WALL_BOTTOM - 24, 32 do art("casino_wallpaper", x, y) end
    art("casino_wainscot", x, WALL_BOTTOM - 24)
  end
  colors.set("k", 0.5); love.graphics.rectangle("fill", 0, WALL_BOTTOM, 640, 3)
  love.graphics.setColor(1, 1, 1, 1)
  highRollers(t, self.devil)
  sconce(120, 44, t, 1); sconce(200, 44, t, 2.4); sconce(440, 44, t, 3.1); sconce(520, 44, t, 4.7)
  rope()
  self:drawDoor(t)
  -- tables, gambler sorted by depth
  local items = {}
  for i, h in ipairs(casino.hotspots) do items[#items + 1] = { y = h.y + h.h, i = i } end
  local hero = require("src.run.player")
  items[#items + 1] = { y = self.gy + hero.feet(hero.SHOW_SCALE), gambler = true }
  for _, c in ipairs(self.crowd) do items[#items + 1] = { y = c.y, customer = c } end
  table.sort(items, function(a, b) return a.y < b.y end)
  for _, it in ipairs(items) do
    if it.customer then drawCustomer(it.customer)
    elseif it.gambler then
      love.graphics.setColor(0, 0, 0, 0.4)
      love.graphics.ellipse("fill", math.floor(self.gx + 0.5), math.floor(self.gy + 0.5) + hero.feet(hero.SHOW_SCALE), 11, 3)
      love.graphics.setColor(1, 1, 1, 1)
      local walking = self.tweenT < TWEEN
      local hop = walking and -math.abs(math.sin(self.tweenT * 40)) * 2 or 0
      hero.drawSprite(sprites, self.gx, self.gy + hop, self.facing, hero.SHOW_SCALE)
    else
      local h = casino.hotspots[it.i]
      local sel = it.i == self.sel
      love.graphics.setColor(0, 0, 0, 0.35)
      love.graphics.ellipse("fill", h.cx, h.y + h.h - 1, h.w / 2 + 2, 4)
      love.graphics.setColor(1, 1, 1, 1)
      art(h.sprite, h.x, h.y)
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
  -- who's talking
  local d = casino.door
  bubble.drawQueue(self.fixerTalk, d.cx - 4, d.y + d.h - 58)
  bubble.drawQueue(self.devilTalk, FRAME.x + FRAME.w / 2 + math.floor(self.devil.x + 0.5), FRAME.y + 26)
  -- info panel
  local h = self.stopList[self.sel]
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
