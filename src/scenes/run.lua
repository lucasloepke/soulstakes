-- One run: the roulette spin, 5 minutes against the swarm, double or nothing, then the boss.
-- phase: "spin" -> "fight" -> "offer" -> "boss" -> "victory".
local scene = require("src.core.scene")
local balance = require("data.balance")
local sprites = require("src.gfx.sprites")
local stats = require("src.game.stats")
local weapon_stats = require("src.game.weapon_stats")
local deal = require("src.game.deal")
local enemies = require("src.run.enemies")
local player = require("src.run.player")
local weaponRuntimes = require("src.run.weapons")
local weaponDefs = require("data.weapons")
local hud = require("src.run.hud")
local loadout = require("src.ui.loadout")
local pause = require("src.run.pause")
local chips = require("src.run.chips")
local card_pick = require("src.run.card_pick")
local bullets = require("src.run.bullets")
local bus = require("src.audio.bus")
local levelup = require("src.run.levelup")
local particles = require("src.fx.particles")
local juice = require("src.ui.juice")
local colors = require("src.ui.colors")
local roulette_spin = require("src.run.roulette_spin")
local bet_offer = require("src.run.bet_offer")
local boss_patterns = require("src.game.boss_patterns")
local spawner = require("src.game.spawner")
local wedges = require("data.roulette")
local bossDefs = require("data.boss")
local circles = require("src.game.circles")
local arena = require("src.game.arena")
local arenaCfg = require("data.arena")
local arena_view = require("src.run.arena_view")
local darkness = require("src.fx.darkness")
local ambient = require("src.fx.ambient")
local breakables = require("src.run.breakables")
local bspawn = require("src.game.breakable_spawn")
local pickups = require("src.run.pickups")
local run_mods = require("src.game.run_mods")
local vaults = require("src.game.vaults")
local vault_view = require("src.run.vault_view")
local cursed = require("src.game.cursed_slots")
local machines_view = require("src.run.machines_view")
local arrows = require("src.run.arrows")
local lairs = require("src.game.lairs")
local lair_view = require("src.run.lair_view")
local guardianDefs = require("data.lairs")
local aim = require("src.game.aim")
local chest = require("src.game.chest")
local chest_screen = require("src.run.chest_screen")
local cheats = require("src.game.cheats")
local ace = require("src.game.ace")
local cheatDefs = require("data.cheats")

local run = {}

local function debugFlags() return Game.debug or { god = false, timeScale = 1 } end

function run:recompute()
  self.stats = run_mods.stats(Game.save.upgrades, self.deal.passives, self.mod, Game.save.relics, self.runMods, self.powers)
  -- one arm per held weapon: its stats and its runtime (made when the weapon joins the run)
  self.arms = self.arms or {}
  for i, w in ipairs(self.deal.weapons) do
    local arm = self.arms[i] or { id = w.id }
    arm.w = weapon_stats.compute(w.id, w.level, self.stats, w.evolved)
    arm.rt = arm.rt or weaponRuntimes[w.id].new(self.rng)
    self.arms[i] = arm
  end
  self.weapon = self.arms[1].w -- the weapon the run started with (the pause screen's stats)
  local p = self.player
  if p then
    local gained = self.stats.maxHp - p.maxHp
    p.maxHp, p.speed = self.stats.maxHp, self.stats.speed
    p.armor, p.regen = self.stats.armor, self.stats.regen
    p.hp = math.min(p.maxHp, p.hp + math.max(0, gained))
  end
end

function run:enter()
  self.rng = love.math.random
  self.t, self.length, self.kills, self.haul = 0, balance.runLength, 0, 0
  self.ended, self.paused = nil, false
  local wid = Game.save.startWeapon
  if not (weaponDefs[wid] and Game.save.unlocked[wid]) then wid = "deck" end
  -- the back room's holsters open more weapon slots; a free one can take any other unlocked weapon
  local pool = {}
  for _, id in ipairs(weaponDefs.order) do
    if id ~= wid and Game.save.unlocked[id] then pool[#pool + 1] = { id = id, level = Game.save.startLevels[id] or 1 } end
  end
  self.deal = deal.newState(Game.save.startLevels[wid] or 1, wid, { slots = cheats.weaponSlots(Game.save), pool = pool })
  self.arms = nil
  self.runMods, self.powers, self.vacuumT = {}, { damage = 0, speed = 0 }, 0 -- cursed slot results, power-ups
  local layout = arena.layout(self.rng)
  self.breakables, self.breakSpawn, self.pickups, self.machines = {}, bspawn.new(), {}, layout.slots
  for _, m in ipairs(self.machines) do m.pulls, m.spinT, m.textT = 0, 0, 0 end
  self.cursedLog, self.nearMachine = {}, nil
  self.lairs, self.guardianBannerT, self.guardianName = lairs.new(layout.lairs), 0, nil
  self.player = nil
  self:recompute()
  self.player = player.new(self.stats)
  self.player.armor, self.player.regen = self.stats.armor, self.stats.regen
  self.player.x, self.player.y = arenaCfg.start.x, arenaCfg.start.y
  -- the circle this night is in: its swarm, its boss, its music (data/circles.lua)
  self.circle = circles.get(require("src.devshot").circle or circles.current(Game.save))
  self.sp = spawner.forCircle(self.circle)
  self.bossDef = bossDefs[self.circle.boss]
  arena_view.setLook(self.circle.look)
  self.air = ambient.new(self.circle.look.art and self.circle.look.art.ambient, 7) -- petals, steam, flies (step 9)
  self.airCam = nil
  self.enemies = enemies.newManager(self.rng, self.sp)
  self.enemies.place = arena.spawnPoint
  self.enemies.props = self.breakables -- weapons smash crates, urns and coffins too (step 9)
  self.enemies.onProp = function(b) self:smash(b) end
  self.vaults = vaults.new(self.rng)
  self.enemies.rate = function(t) return self.sp.rate(t) * vaults.surge(self.vaults) end -- vaults bring a surge
  self.chips = chips.newManager(self.rng)
  self.bullets = bullets.new()
  self.owed, self.picking, self.chestScreen, self.chestAt = 0, nil, nil, nil
  self.pauseMenu = pause.new(self)
  self.hitSoundT = 0
  self.levelup, self.fx, self.rings = levelup.new(), particles.new(400), {}
  self.flashT, self.levelTextT = 0, 0
  self.ace, self.aceT = ace.new(Game.save), 0 -- Ace in the Hole: one second life a run
  self.phase, self.mod, self.bet, self.gold = "spin", nil, false, 0
  self.musicT = nil
  self.boss, self.bossPat, self.bannerT, self.victoryT, self.bossShotT = nil, nil, 0, nil, 0
  do -- the run-start wheel, rigged by the back room's roulette cheats
    local roulette, rig = require("src.game.roulette"), cheats.rig(Game.save, "roulette")
    local wheel = roulette.wheel(wedges, Game.save.wedges, rig)
    self.spin = roulette_spin.new(wheel, self.rng, debugFlags().wedge or require("src.devshot").wedge,
      { weights = roulette.weights(wheel, rig.weight), respin = rig.respin })
  end
  do -- the first breakables, already out of view
    local camX, camY = arena.camera(self.player.x, self.player.y)
    bspawn.fill(self.breakables, self.player.x, self.player.y, camX, camY, self.rng, self:breakableAvoid())
  end
  local ds = require("src.devshot") -- dev: start somewhere else in the arena, with chips
  if ds.at and ds.at.x then self.player.x, self.player.y = ds.at.x, ds.at.y end
  if ds.at and ds.at.place == "slot" then self.player.x, self.player.y = self.machines[1].x, self.machines[1].y + 20 end
  if ds.at and ds.at.place == "vault" then self.vaults.schedule[1] = 1 end
  if ds.at and (ds.at.place == "lair" or ds.at.place == "lairfight" or ds.at.place == "lairchest") then
    -- next to lair 1 (or in it) and open at 0:01, or on its chest (already beaten)
    local l = self.lairs.list[1]
    l.opensAt = 1
    if ds.at.place == "lairchest" then lairs.beat(self.lairs, l, l.x, l.y) end
    local dy = ({ lair = arenaCfg.lairs.radius + 40, lairfight = 50, lairchest = 4 })[ds.at.place]
    self.player.x, self.player.y = l.x, l.y + dy
  end
  if ds.haul then self.haul = ds.haul end
  if ds.give and #self.deal.weapons < self.deal.slots then
    deal.apply(self.deal, { kind = "weapon", id = ds.give, new = true, startLevel = 3 }, self); self:recompute()
  end
  bus.music("spin") -- the wheel's jingle; the run music starts once you take the result
  require("src.ui.chip_counter").reset("haul", 0)
  require("src.ui.chip_counter").setSilent("haul", true)
  hud.reset()
  local stress = require("src.devshot").stress
  if stress then -- dev: fill the screen to check performance
    local kinds = {}
    for id, k in pairs(require("data.enemies").kinds) do if not k.boss and not k.guardian then kinds[#kinds + 1] = id end end
    table.sort(kinds)
    for i = 1, stress do self.enemies:spawn(kinds[i % #kinds + 1], arenaCfg.start.x + (self.rng() - 0.5) * 600, arenaCfg.start.y + (self.rng() - 0.5) * 340, 1) end
  end
end

function run:finish(result)
  if self.ended then return end
  self.ended = result
  bus.play(result == "won" and "run_won" or "run_lost"); bus.duck(1.5)
  scene.switch("run_end", { won = result == "won", haul = self.haul, kills = self.kills, time = self.t,
    circle = self.circle.n, weaponLevel = self.deal.weapons[1].level, bet = self.bet, gold = result == "won" and self.gold or 0,
    modifier = self.mod and self.mod.name })
end

-- Closing the window mid-run counts as abandoning it (keeps the death share, records the run).
-- Ace in the Hole: you're back at half HP, the crowd is thrown off you and the air is cleared of bullets.
function run:aceFired()
  local p = self.player
  ace.blast(self.enemies.pool.live, p.x, p.y, cheatDefs.aceRadius)
  self.bullets:clear()
  bus.play("ace_revive"); bus.duck(1.2); juice.freeze(0.12); juice.shake(6, 0.5)
  self.flashT, self.aceT = 0.12, 1.8
  self.rings[#self.rings + 1] = { x = p.x, y = p.y, t = 0 }
  self.fx:burst(p.x, p.y, 50, { speedMin = 80, speedMax = 280, life = 0.8, drag = 2.5, colors = { "y", "w", "o" }, size = 2 }, self.rng)
end

function run:quit() if not self.ended then self:finish("died") end end

function run:onKill(e)
  self.kills = self.kills + 1
  if e == self.boss then self:bossDown(e) return end
  if e.lair then self:guardianDown(e) return end
  bus.play("enemy_die", { pitch = 0.9 + self.rng() * 0.2 })
  self.chips:drop(e.x, e.y, e.stats.chip, chips.dropCount(self.stats.chipMult, self.rng))
end

function run:onCollect(value, xp, color)
  if color == "gold" then
    self.gold = self.gold + 1
    self.victoryT = 1.6
    bus.play("chip_gold"); juice.shake(2, 0.2)
    return
  end
  self.haul = self.haul + value
  local owed = deal.addChips(self.deal, xp)
  self.owed = self.owed + owed
  local pitch = owed > 0 and 1.8 or chips.progressPitch(self.deal.meter, deal.needed(self.deal.picks))
  bus.play("chip_" .. (color or "grey"), { pitch = pitch })
  hud.pulse()
end

function run:openDeal()
  self.owed = self.owed - 1
  self.picking = card_pick.new(deal.draw(self.deal, self.rng, circles.dealSize(Game.save)), function(card)
    deal.apply(self.deal, card, self)
    local sx, sy = loadout.slotFor(self.deal, card)
    if sx then hud.slotFlash(sx, sy) end
    self:recompute()
    self.picking = nil
  end, function(card) return loadout.slotFor(self.deal, card) end)
end

function run:onFallback(card)
  if card.hp then self.player.hp = math.min(self.player.maxHp, self.player.hp + card.hp) end
  if card.chips then self.haul = self.haul + card.chips end
end

-- Spots new breakables keep clear of: the cursed slot machines and the vault.
function run:breakableAvoid()
  local list = self.avoidList or {}
  for i = #list, 1, -1 do list[i] = nil end
  for _, m in ipairs(self.machines) do list[#list + 1] = m end
  local v = self.vaults and vaults.active(self.vaults)
  if v then list[#list + 1] = v end
  if self.lairs then for _, a in ipairs(lairs.avoid(self.lairs)) do list[#list + 1] = a end end
  self.avoidList = list
  return list
end

local SPLINTERS = { crate = { "N", "n", "o" }, urn = { "o", "N", "y" }, coffin = { "n", "N", "G" } }

function run:smash(b)
  bus.play("smash", { pitch = 0.9 + self.rng() * 0.2 }); juice.shake(1.5, 0.12)
  self.fx:burst(b.x, b.y, 16, { speedMin = 40, speedMax = 160, life = 0.5, drag = 3, gravity = 200, colors = SPLINTERS[b.kind], size = 2 }, self.rng)
  local kind = breakables.rollDrop(self.rng)
  if kind == "chips" then
    for _, c in ipairs(arenaCfg.drops.chips) do
      local n = c.min + math.floor(self.rng() * (c.max - c.min + 1))
      if n > 0 then self.chips:drop(b.x, b.y, c.color, n) end
    end
  else
    pickups.add(self.pickups, kind, b.x, b.y)
  end
end

function run:onPickup(kind)
  local p, d = self.player, arenaCfg.drops
  if kind == "potion" then
    p.hp = math.min(p.maxHp, p.hp + p.maxHp * d.potionHeal)
    bus.play("pickup_heal")
    self.fx:burst(p.x, p.y, 14, { speedMin = 20, speedMax = 80, life = 0.6, drag = 2, gravity = -60, colors = { "R", "w" }, size = 2 }, self.rng)
  elseif kind == "vacuum" then
    self.vacuumT = d.vacuumTime
    bus.play("vacuum")
  else
    local which, secs = run_mods.power(kind)
    self.powers[which] = secs
    self:recompute()
    bus.play("pickup_power"); juice.shake(2, 0.15)
    self.rings[#self.rings + 1] = { x = p.x, y = p.y, t = 0 }
  end
end

function run:vaultEvent(kind, v)
  if kind == "spawned" then
    bus.play("vault_appear")
    local ds = require("src.devshot") -- dev: walk straight into it for a screenshot
    if ds.at and ds.at.place == "vault" then self.player.x, self.player.y = v.x + 4, v.y + 30 end
  elseif kind == "expired" then
    bus.play("vault_gone")
    self.fx:burst(v.x, v.y, 20, { speedMin = 10, speedMax = 60, life = 0.8, drag = 2, gravity = -40, colors = { "p", "g" }, size = 2 }, self.rng)
  elseif kind == "opened" then
    bus.play("vault_open"); bus.duck(0.8); juice.shake(4, 0.35); juice.freeze(0.05)
    self.fx:burst(v.x, v.y, 50, { speedMin = 60, speedMax = 260, life = 0.9, drag = 2.5, colors = { "y", "y", "o", "w" }, size = 2 }, self.rng)
    self.rings[#self.rings + 1] = { x = v.x, y = v.y, t = 0 }
    self.safeOpen = { x = v.x, y = v.y, t = 0 } -- its door swings open, then it fades
    for color, n in pairs(arenaCfg.vaults.burst) do
      for _ = 1, n do
        local a, d = self.rng() * math.pi * 2, 8 + self.rng() * 50
        self.chips:drop(v.x + math.cos(a) * d, v.y + math.sin(a) * d, color, 1)
      end
    end
  end
end

-- Lairs: an opened lair lights up; walking in wakes its guardian, who hunts you from then on.
function run:lairEvent(kind, l)
  if kind == "opened" then
    bus.play("vault_appear", { pitch = 0.8 })
  elseif kind == "woke" then
    local g = guardianDefs[l.i]
    local e = self.enemies:spawn(g.kind, l.x, l.y, 1)
    e.maxHp, e.lair = e.hp, l
    e.pat = boss_patterns.new()
    e.pat.ringT, e.pat.fanT = 1.5, 2.0 -- a moment to see it stand up
    l.guardian = e
    self.guardianBannerT, self.guardianName = 1.8, g.name
    bus.play("boss_roar", { pitch = 1.3 }); juice.shake(3, 0.4)
  end
end

function run:updateGuardians(dt)
  local p = self.player
  for _, l in ipairs(self.lairs.list) do
    local e = l.guardian
    if e and not e._dead then
      local shot = false
      boss_patterns.update(e.pat, guardianDefs[l.i], dt, e.x, e.y, p.x, p.y, e.hp / e.maxHp, function(x, y, vx, vy, dmg)
        self.bullets:fire(x, y, vx, vy, dmg); shot = true
      end)
      self.bossShotT = self.bossShotT - dt
      if shot and self.bossShotT <= 0 then bus.play("boss_shot", { pitch = 1.2 }); self.bossShotT = 0.3 end
    end
  end
end

-- The awake guardian whose bar shows (none while the Pit Boss is up).
function run:shownGuardian()
  if self.boss and not self.boss._dead then return nil end
  for _, l in ipairs(self.lairs.list) do
    local e = l.guardian
    if e and not e._dead then return e end
  end
end

function run:guardianDown(e)
  local l = e.lair
  l.guardian = nil
  lairs.beat(self.lairs, l, e.x, e.y)
  bus.play("boss_down", { pitch = 1.25 }); juice.shake(5, 0.5); juice.freeze(0.08)
  self.fx:burst(e.x, e.y, 45, { speedMin = 50, speedMax = 240, life = 0.9, drag = 2, colors = { "P", "y", "w", "o" }, size = 2 }, self.rng)
  self.rings[#self.rings + 1] = { x = e.x, y = e.y, t = 0 }
  for color, n in pairs(guardianDefs[l.i].drop) do
    for _ = 1, n do
      local a, d = self.rng() * math.pi * 2, 16 + self.rng() * 40
      self.chips:drop(e.x + math.cos(a) * d, e.y + math.sin(a) * d, color, 1)
    end
  end
end

-- A guardian's chest: the level-ups are rolled and applied now; the screen reveals them.
function run:openChest(l)
  local c = l.chestTaken
  self.chestAt = { x = c.x, y = c.y }
  self.chestScreen = chest_screen.new(chest.open(self.deal, self.rng, circles.chestBonus(Game.save)))
  bus.play("slot_pull"); juice.shake(2, 0.2)
end

-- Sounds and shakes for the chest's slot-machine show.
function run:chestEvent(ev)
  local cs = self.chestScreen
  if not ev then return end
  if ev == "rattle" then bus.play("roulette_tick", { pitch = 0.5 + cs.t })
  elseif ev == "open" then bus.play("vault_open", { pitch = 1.2 }); juice.shake(2, 0.2)
  elseif ev == "tick" then bus.play("roulette_tick", { pitch = 1.35 - 0.5 * chest_screen.spinProgress(cs) })
  elseif ev == "land" then
    local c = cs.result.count
    bus.play("slot_stop")
    if c == 5 then bus.play("plinko_jackpot"); bus.duck(1.4); juice.freeze(0.1); juice.shake(6, 0.6); self.flashT = 0.12
    elseif c == 3 then bus.play("slot_win"); bus.duck(0.6); juice.shake(3, 0.3)
    else bus.play("slot_win", { pitch = 0.8 }) end
  elseif ev == "evolve" then bus.play("evolve"); bus.duck(1.6); juice.freeze(0.12); juice.shake(7, 0.7); self.flashT = 0.15
  elseif ev == "line" then bus.play("slot_stop", { pitch = 1 + chest_screen.shown(cs) * 0.08 }) end
end

function run:closeChest()
  local r = self.chestScreen.result
  self.chestScreen = nil
  self:recompute(); hud.slotFlash()
  local fb, at = arenaCfg.chest.fallback, self.chestAt
  for _ = 1, r.fallback * fb.n do
    local a, d = self.rng() * math.pi * 2, 8 + self.rng() * 24
    self.chips:drop(at.x + math.cos(a) * d, at.y + math.sin(a) * d, fb.color, 1)
  end
  self.fx:burst(at.x, at.y, 24, { speedMin = 40, speedMax = 160, life = 0.7, drag = 2.5, colors = { "y", "P", "w" }, size = 2 }, self.rng)
end

-- Cursed slot machines: walk up, press confirm, pay from the haul.
function run:updateMachines(dt)
  local p, reach = self.player, arenaCfg.cursed.reach
  self.nearMachine = nil
  for _, m in ipairs(self.machines) do
    m.textT = math.max(0, m.textT - dt)
    if m.spinT > 0 then
      m.spinT = m.spinT - dt
      if m.spinT <= 0 then self:machinePays(m) end
    end
    local dx, dy = m.x - p.x, m.y - p.y
    if dx * dx + dy * dy <= reach * reach then self.nearMachine = m end
  end
end

function run:weaponMaxed() return deal.allMaxed(self.deal) end

function run:pullMachine(m)
  if m.spinT > 0 then return end
  local r = cursed.pull(m, self.haul, self.rng, self:weaponMaxed())
  if not r then bus.play("ui_disabled") return end
  self.haul = self.haul - r.cost
  m.spinT, m.pending, m.result = arenaCfg.cursed.spinTime, r, nil
  bus.play("cursed_pull")
end

function run:machinePays(m)
  local r = m.pending
  m.pending, m.result, m.textT = nil, r, 2.5
  if r.weapon then
    if self:weaponMaxed() then r = { short = "+50 CHIPS", curse = false }; self.haul = self.haul + 50; m.result = r -- maxed meanwhile
    else -- a level, for every weapon that can still take one
      local w = deal.levelAll(self.deal)
      hud.slotFlash(loadout.slotFor(self.deal, { kind = "weapon", id = w.id }))
    end
  else
    self.runMods[#self.runMods + 1] = r.mod
  end
  self:recompute()
  self.cursedLog[#self.cursedLog + 1] = { short = r.short, curse = r.curse }
  if #self.cursedLog > 5 then table.remove(self.cursedLog, 1) end
  if r.curse then
    bus.play("cursed_curse"); juice.shake(3, 0.25)
    self.fx:burst(m.x, m.y - 20, 24, { speedMin = 20, speedMax = 100, life = 0.8, drag = 2, gravity = -50, colors = { "v", "V", "p" }, size = 2 }, self.rng)
  else
    bus.play("cursed_buff")
    self.fx:burst(m.x, m.y - 20, 24, { speedMin = 40, speedMax = 160, life = 0.7, drag = 2.5, colors = { "y", "o", "w" }, size = 2 }, self.rng)
  end
end

-- The wheel has landed: its wedge is this run's modifier.
function run:startFight()
  self.mod = roulette_spin.wedge(self.spin)
  self.spin = nil
  self:recompute()
  self.player.hp = self.player.maxHp
  self.phase = "fight"
  self.t = require("src.devshot").start or self.t -- dev screenshots: jump ahead (to the boss)
  bus.music(nil) -- the jingle fades out; the run music comes in after a breath
  self.musicT = 1.6
end

-- 5:00: the world stops and the devil offers double or nothing.
function run:openOffer()
  self.phase = "offer"
  bus.play("devil_offer"); bus.duck(1.0)
  self.offer = bet_offer.new(self.haul, function(take)
    self.bet = take
    self.offer = nil
    if take then bus.play("bet_taken") end
    self:startBoss()
  end)
end

-- The swarm vanishes in a puff, a trickle keeps coming, and the boss walks in.
function run:startBoss()
  local p = self.player
  self.enemies:clear(function(e) return e.lair ~= nil end, function(e) -- an awake guardian stays
    self.fx:burst(e.x, e.y, 4, { speedMin = 20, speedMax = 70, life = 0.5, drag = 3, colors = { "p", "g" }, size = 2 }, self.rng)
  end)
  self.bullets:clear()
  self.enemies.rate = function() return self.bossDef.trickle * vaults.surge(self.vaults) end
  self.enemies.pick = function(_, rng) return self.sp.trickleKind(rng) end
  local bx, by = arena.clamp(p.x, p.y - 150, 40)
  if by > p.y - 60 then by = p.y + 150 end -- against the top wall he walks in from below
  local e = self.enemies:spawn(self.bossDef.kind, bx, by, 1)
  e.maxHp = e.hp
  self.boss, self.bossPat = e, boss_patterns.new()
  self.bossPat.ringT, self.bossPat.fanT = 2.2, 3.0 -- a moment to see him before the first volley
  self.phase, self.bannerT = "boss", 2.2
  bus.play("boss_roar", self.bossDef.roar); juice.shake(5, 0.6) -- each boss's own sting
end

function run:bossDown(e)
  self.boss = nil
  self.phase = "victory"
  bus.play("boss_down"); bus.duck(1.5)
  juice.freeze(0.2); juice.shake(7, 0.8)
  self.fx:burst(e.x, e.y, 70, { speedMin = 60, speedMax = 320, life = 1.0, drag = 2, colors = { "R", "o", "y", "w" }, size = 3 }, self.rng)
  self.rings[#self.rings + 1] = { x = e.x, y = e.y, t = 0 }
  self.enemies:clear(nil, function(o)
    if o.lair then o.lair.guardian = nil end
    self.fx:burst(o.x, o.y, 5, { speedMin = 20, speedMax = 80, life = 0.5, drag = 3, colors = { "p", "g" }, size = 2 }, self.rng)
  end)
  self.bullets:clear()
  self.enemies.rate = function() return 0 end
  for color, n in pairs(self.bossDef.drop) do self.chips:drop(e.x, e.y, color, n) end
  self.chips:drop(e.x, e.y, "gold", 1)
  self.flashT = 0.12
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
  self.aceT = math.max(0, self.aceT - dt)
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
  if self.musicT then
    self.musicT = self.musicT - dt
    if self.musicT <= 0 then self.musicT = nil; bus.music(self.circle.music) end
  end
  if self.phase == "spin" then
    roulette_spin.update(self.spin, dt)
    if self.spin.done then self:startFight() end
    return
  end
  if self.phase == "offer" then self.offer:update(dt) return end
  if self.picking then card_pick.update(self.picking, dt) return end
  if self.chestScreen then -- the game waits, owed deals too
    self:chestEvent(chest_screen.update(self.chestScreen, dt))
    return
  end
  if self.owed > 0 and not self.levelup.active and self.phase ~= "victory" then self.levelup:start() end
  local scale, events = self.levelup:update(dt)
  for _, e in ipairs(events) do
    self:levelUpEvent(e)
    if self.picking then return end
  end
  dt = dt * scale * (debugFlags().timeScale or 1)
  self.t = self.t + dt
  local p = self.player
  p.aimStyle = require("src.devshot").aim or Game.save.settings.aim -- each frame: it can change from the pause menu
  player.update(p, dt)
  player.regen(p, dt)
  p.x, p.y = arena.clampPlayer(p.x, p.y)
  if p.aimStyle == "mouse" and self.mouseX then -- toward the cursor, wherever the camera is now
    local cx, cy = arena.camera(p.x, p.y)
    p.aimX, p.aimY = aim.toward(p.aimX, p.aimY, p.x, p.y, cx + self.mouseX, cy + self.mouseY)
  end
  breakables.update(self.breakables, p.x, p.y, p.radius, function(b) self:smash(b) end)
  local camX, camY = arena.camera(p.x, p.y)
  local last = self.airCam or { camX, camY }
  ambient.update(self.air, dt, camX - last[1], camY - last[2])
  self.airCam = { camX, camY }
  bspawn.update(self.breakSpawn, self.breakables, dt, p.x, p.y, camX, camY, self.rng, self:breakableAvoid())
  pickups.update(self.pickups, dt, p.x, p.y, p.radius, function(kind) self:onPickup(kind) end)
  do
    local lair = lairs.takeChest(self.lairs, p.x, p.y)
    if lair then self:openChest(lair) return end
  end
  if run_mods.tick(self.powers, dt) then self:recompute(); bus.play("power_end") end
  self.vacuumT = math.max(0, self.vacuumT - dt)
  self:updateMachines(dt)
  if self.safeOpen then self.safeOpen.t = self.safeOpen.t + dt end
  if self.phase == "fight" or self.phase == "boss" then -- a vault up at 5:00 stays through the boss fight
    for _, ev in ipairs(vaults.update(self.vaults, dt, self.t, p.x, p.y, self.rng, self.phase == "fight", lairs.avoid(self.lairs))) do self:vaultEvent(ev.kind, ev.vault) end
    local safe = vaults.active(self.vaults) -- the dial clicks as it turns
    if safe then
      local n = vault_view.notch(safe.progress)
      if n > (safe.clicks or 0) then safe.clicks = n; bus.play("safe_click", { pitch = 0.9 + 0.3 * n / 24 }) end
    end
    for _, ev in ipairs(lairs.update(self.lairs, dt, self.t, p.x, p.y)) do self:lairEvent(ev.kind, ev.lair) end
  end
  self.hitSoundT = self.hitSoundT - dt
  self.enemies:update(dt, self.t, p, function(e)
    bus.play("elite_shot")
    local sh = e.stats.shoot
    local vx, vy = bullets.aim(e.x, e.y, p.x, p.y, sh.speed)
    self.bullets:fire(e.x, e.y, vx, vy, sh.damage)
  end)
  local b = self.boss
  if b and not b._dead then
    local shot = false
    local ev = boss_patterns.update(self.bossPat, self.bossDef, dt, b.x, b.y, p.x, p.y, b.hp / b.maxHp, function(x, y, vx, vy, dmg, opts)
      self.bullets:fire(x, y, vx, vy, dmg, opts); shot = true
    end, function(kind, n, bx, by) -- the Whale spits up the swarm
      if self.enemies:summon(kind, n, bx, by, b.radius + 18, self.enemies.sp.hpMult(self.t)) > 0 then bus.play("boss_roar", { pitch = 1.5, volume = 0.6 }) end
    end)
    self.bossShotT = self.bossShotT - dt
    if shot and self.bossShotT <= 0 then bus.play("boss_shot"); self.bossShotT = 0.3 end -- the spiral fires ~7x a second
    if ev == "phase2" then bus.play("boss_roar"); juice.shake(4, 0.4); self.flashT = 0.12 end
  end
  self:updateGuardians(dt)
  self.bannerT = math.max(0, self.bannerT - dt)
  self.guardianBannerT = math.max(0, self.guardianBannerT - dt)
  self.aimToastT = math.max(0, (self.aimToastT or 0) - dt)
  self.bullets:update(dt, p, debugFlags().god)
  for _, arm in ipairs(self.arms) do
    arm.rt:update(dt, p, arm.w, self.enemies, function(e) self:onKill(e) end,
      function() if self.hitSoundT <= 0 then self.hitSoundT = 0.05; bus.play("enemy_hit", { pitch = 0.9 + self.rng() * 0.3 }) end end,
      function() bus.play("card_throw", { pitch = 0.95 + self.rng() * 0.1 }) end)
  end
  local magnet = (self.phase == "victory" or self.vacuumT > 0) and 4000 or self.stats.magnetRadius -- the winnings fly to you
  self.chips:update(dt, p, magnet, balance.magnet.pullSpeed, function(v, xp, c) self:onCollect(v, xp, c) end)
  -- contact damage
  local cand = self.enemies:query(p.x, p.y, p.radius + 8)
  for i = 1, #cand do
    local e = cand[i]
    if not e._dead then
      local dx, dy, r = e.x - p.x, e.y - p.y, e.radius + p.radius
      if dx * dx + dy * dy <= r * r then player.hurt(p, e.stats.damage, debugFlags().god) end
    end
  end
  if p.hp <= 0 and ace.revive(self.ace, p) then self:aceFired() end
  if p.hp <= 0 then self:finish("died") return end
  if self.phase == "fight" and self.t >= self.length then self:openOffer() return end
  if self.victoryT then
    self.victoryT = self.victoryT - dt
    if self.victoryT <= 0 then self:finish("won") return end
  end
end

function run:action(a)
  if self.paused and self.pauseMenu.options then -- Esc in the options goes back to the pause screen
    self.pauseMenu.options:action(a == "pause" and "back" or a)
    return
  end
  if a == "back" or a == "pause" then
    self.paused = not self.paused
    bus.play(self.paused and "ui_press" or "ui_back")
    self.pauseMenu.list:cancel() -- a choice pressed just before closing the menu must not fire later
    return
  end
  if self.paused then self.pauseMenu.list:action(a) return end
  if a == "aim" then -- R: the next aim style, saved, with a short label over the player
    local s = Game.save.settings
    s.aim = aim.cycle(s.aim, 1); Game.saveNow()
    self.aimToastT = 1.2
    bus.play("ui_press")
    return
  end
  if self.phase == "spin" then roulette_spin.action(self.spin, a) return end
  if self.phase == "offer" then self.offer:action(a) return end
  if self.picking then card_pick.action(self.picking, a) return end
  if self.chestScreen then
    if chest_screen.action(self.chestScreen, a) == "closed" then bus.play("ui_press"); self:closeChest() end
    return
  end
  if a == "confirm" and self.nearMachine and (self.phase == "fight" or self.phase == "boss") then self:pullMachine(self.nearMachine) end
end

function run:leave() love.mouse.setVisible(true) end

-- With the mouse aim style the cursor becomes a crosshair while you play (menus and overlays keep the pointer).
function run:crosshairUp()
  return self.player.aimStyle == "mouse" and self.mouseX ~= nil and not self.paused and not self.ended
    and not self.picking and not self.chestScreen and not self.offer and self.phase ~= "spin"
end

function run:mousemoved(x, y)
  self.mouseX, self.mouseY = x, y
  if self.paused and self.pauseMenu.options then self.pauseMenu.options:mousemoved(x, y)
  elseif self.paused then self.pauseMenu.list:hover(x, y) elseif self.offer then self.offer:hover(x, y) elseif self.picking then card_pick.hover(self.picking, x, y) end
end
function run:mousepressed(x, y, b)
  if b ~= 1 then return end
  if self.paused and self.pauseMenu.options then self.pauseMenu.options:mousepressed(x, y, b)
  elseif self.paused then self.pauseMenu.list:click(x, y)
  elseif self.phase == "spin" then roulette_spin.action(self.spin, "confirm")
  elseif self.offer then self.offer:click(x, y)
  elseif self.picking then card_pick.click(self.picking, x, y)
  elseif self.chestScreen then self:action("confirm") end
end

-- Light sources this frame (world coordinates).
function run:lights()
  local p, l = self.player, self.lightList or {}
  for i = #l, 1, -1 do l[i] = nil end
  l[1] = { x = p.x, y = p.y, r = 230 + math.sin(self.t * 7) * 3, glow = { 1, 0.6, 0.25, 0.1 } }
  arena_view.lights(self.t, l)
  pickups.lights(self.pickups, l)
  machines_view.lights(self.machines, self.haul, self.t, l)
  local v = vaults.active(self.vaults)
  if v then vault_view.light(v, self.t, l) end
  lair_view.lights(self.lairs, self.t, l)
  for _, lr in ipairs(self.lairs.list) do
    local g = lr.guardian
    if g and not g._dead then l[#l + 1] = { x = g.x, y = g.y, r = 80, glow = { 0.7, 0.3, 0.9, 0.1 } } end
  end
  local b = self.boss
  if b and not b._dead then l[#l + 1] = { x = b.x, y = b.y, r = 110, glow = { 1, 0.2, 0.1, 0.12 } } end
  self.lightList = l
  return l
end

function run:draw()
  local p = self.player
  local camX, camY = arena.camera(p.x, p.y)
  love.graphics.push()
  love.graphics.translate(-camX, -camY)
  arena_view.drawFloor(camX, camY)
  arena_view.drawLandmarks(camX, camY, self.t, p.y, "back")
  breakables.draw(self.breakables, camX, camY)
  machines_view.draw(self.machines, camX, camY, self.t)
  lair_view.draw(self.lairs, camX, camY, self.t)
  local safe = vaults.active(self.vaults)
  if safe then vault_view.drawSafe(safe, self.t) end
  if self.safeOpen then vault_view.drawOpened(self.safeOpen) end
  love.graphics.setColor(1, 1, 1, 1)
  self.enemies:draw(sprites)
  player.draw(p, sprites)
  arena_view.drawLandmarks(camX, camY, self.t, p.y, "front")
  love.graphics.pop()
  local art = self.circle.look.art -- the circle's own darkness tint (step 9)
  darkness.draw(camX, camY, self:lights(), 0.72, art and art.dark)
  ambient.draw(self.air) -- the circle's drifting air, under the loot and shots
  -- above the darkness: the lava, loot, shots and effects stay readable
  love.graphics.push()
  love.graphics.translate(-camX, -camY)
  arena_view.drawEdge(camX, camY, self.t)
  love.graphics.setColor(1, 1, 1, 1)
  local vault = vaults.active(self.vaults)
  if vault then vault_view.draw(vault, self.t) end
  lair_view.drawRing(self.lairs, self.t)
  self.chips:draw(sprites)
  pickups.draw(self.pickups)
  for _, r in ipairs(self.rings) do
    local k = r.t / 0.45
    colors.set("y", 1 - k); love.graphics.setLineWidth(3 - 2 * k)
    love.graphics.circle("line", r.x, r.y, 8 + k * 120)
    love.graphics.setLineWidth(1)
  end
  love.graphics.setColor(1, 1, 1, 1)
  player.drawAim(p, self.t)
  hud.playerHealth(p)
  for _, arm in ipairs(self.arms) do arm.rt:draw(sprites) end
  self.bullets:draw(sprites)
  self.fx:draw()
  machines_view.drawText(self.machines, self.nearMachine, self.haul, self.t)
  love.graphics.pop()
  -- arrows to what matters off screen
  for _, m in ipairs(self.machines) do
    if self.haul >= cursed.cost(m.pulls) then arrows.draw(camX, camY, m.x, m.y - 16, "V", 0.45, 5) end
  end
  local vlt = vaults.active(self.vaults)
  if vlt then arrows.draw(camX, camY, vlt.x, vlt.y, "y", 1, 9 + 1.5 * math.sin(self.t * 6)) end
  for _, lr in ipairs(self.lairs.list) do
    local g = lr.guardian
    if lr.chest then arrows.draw(camX, camY, lr.chest.x, lr.chest.y, "P", 1, 8 + 1.5 * math.sin(self.t * 6))
    elseif g and not g._dead then arrows.draw(camX, camY, g.x, g.y, "P", 0.95, 8)
    elseif lr.state == "open" then arrows.draw(camX, camY, lr.x, lr.y, "P", 0.9, 8) end
  end
  if self.boss and not self.boss._dead then arrows.draw(camX, camY, self.boss.x, self.boss.y, "R", 0.95, 8) end
  if self.flashT > 0 then colors.set("w", self.flashT / 0.12 * 0.55); love.graphics.rectangle("fill", 0, 0, 640, 360); love.graphics.setColor(1, 1, 1, 1) end
  local guardian = self:shownGuardian()
  self.barUp = guardian ~= nil or (self.boss ~= nil and not self.boss._dead)
  hud.draw(self)
  if self.boss and not self.boss._dead then hud.bossBar(self.boss, self.bossDef.name, self.bannerT) end
  if guardian then hud.bossBar(guardian, guardianDefs[guardian.lair.i].name, self.guardianBannerT, "P") end
  if self.spin then roulette_spin.draw(self.spin) end
  if self.offer then self.offer:draw() end
  if self.picking then card_pick.draw(self.picking) end
  if self.chestScreen then chest_screen.draw(self.chestScreen) end
  if self.levelTextT > 0 then require("src.run.level_text").draw(self.levelTextT) end
  if self.aceT > 0 then -- the second life's banner
    local a = math.min(1, self.aceT / 0.4)
    love.graphics.setFont(Game.fonts.big)
    colors.set("k", a); love.graphics.printf("ACE IN THE HOLE", 1, 121, 640, "center")
    colors.set("y", a); love.graphics.printf("ACE IN THE HOLE", 0, 120, 640, "center")
    love.graphics.setColor(1, 1, 1, 1)
  end
  if (self.aimToastT or 0) > 0 and not self.paused then -- "AIM  MOUSE" over the player after R
    local a = math.min(1, self.aimToastT / 0.3)
    local style = require("src.devshot").aim or Game.save.settings.aim
    local text = "AIM  " .. (aim.LABELS[style] or style):upper()
    love.graphics.setFont(Game.fonts.small)
    local ax, ay = player.anchor(p)
    local x, y = ax - camX - 60, ay - camY - 40
    colors.set("k", a); love.graphics.printf(text, x + 1, y + 1, 120, "center")
    colors.set("y", a); love.graphics.printf(text, x, y, 120, "center")
    love.graphics.setColor(1, 1, 1, 1)
  end
  local cross = self:crosshairUp()
  love.mouse.setVisible(not cross)
  if cross then
    local mx, my = self.mouseX + 0.5, self.mouseY + 0.5
    colors.set("k", 0.6); love.graphics.setLineWidth(3)
    love.graphics.circle("line", mx, my, 5); love.graphics.line(mx - 9, my, mx - 4, my); love.graphics.line(mx + 4, my, mx + 9, my)
    love.graphics.line(mx, my - 9, mx, my - 4); love.graphics.line(mx, my + 4, mx, my + 9)
    colors.set("y", 0.9); love.graphics.setLineWidth(1)
    love.graphics.circle("line", mx, my, 5); love.graphics.line(mx - 9, my, mx - 4, my); love.graphics.line(mx + 4, my, mx + 9, my)
    love.graphics.line(mx, my - 9, mx, my - 4); love.graphics.line(mx, my + 4, mx, my + 9)
    love.graphics.setColor(1, 1, 1, 1)
  end
  if self.paused then pause.draw(self.pauseMenu) end
end

return run
