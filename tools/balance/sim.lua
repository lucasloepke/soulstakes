-- Headless balance simulator: plays one level 1 run through the game's own modules (enemies, spawner,
-- weapons, chips, deal, chest, stats, bullets, boss patterns, vaults, breakables and their drops: potions,
-- the chip vacuum, power-ups) with a bot at the controls. Leaves out roulette mods, cursed machines and
-- guardian fights (the two chests open on timers). See docs/superpowers/specs/2026-12-03-balancing-design.md.
local sim = {}

sim.CHESTS = { 105, 195 }  -- the lairs open at 1:30 and 3:00; about 15 s a guardian
sim.BOSS_LIMIT = 240       -- a boss fight still going after this is a loss

-- Park-Miller rng: rng() -> [0,1), rng(n) -> 1..n, rng(a, b) -> a..b (the game's rng(n) contract).
function sim.rng(seed)
  local s = (seed or 1) % 2147483647
  if s <= 0 then s = s + 2147483646 end
  return function(a, b)
    s = (s * 16807) % 2147483647
    local f = (s - 1) / 2147483646
    if a and b then return a + math.floor(f * (b - a + 1)) end
    if a then return 1 + math.floor(f * a) end
    return f
  end
end

local balance = require("data.balance")
local edefs = require("data.enemies")
local arenaCfg = require("data.arena")
local weaponsData = require("data.weapons")
local bossDefs = require("data.boss")
local circles = require("src.game.circles")
local enemies = require("src.run.enemies")
local arena = require("src.game.arena")
local spawner = require("src.game.spawner")
local chips = require("src.run.chips")
local deal = require("src.game.deal")
local chest = require("src.game.chest")
local stats = require("src.game.stats")
local weapon_stats = require("src.game.weapon_stats")
local playerMod = require("src.run.player")
local bullets = require("src.run.bullets")
local boss_patterns = require("src.game.boss_patterns")
local vaultsMod = require("src.game.vaults")
local runtimes = require("src.run.weapons")
local run_mods = require("src.game.run_mods")
local bspawn = require("src.game.breakable_spawn")
local breakablesMod = require("src.run.breakables")
local pickupsMod = require("src.run.pickups")

local aceMod = require("src.game.ace")
local cheatDefs = require("data.cheats")
local BURST_ORDER = { "grey", "green", "blue", "red" }

local passiveDefs = require("data.passives")
-- Every slot full and maxed: each weapon slot holding a max-level weapon and balance.passiveSlots passives at
-- their max.
function sim.fullyBuilt(st)
  if #st.weapons < st.slots or not deal.allMaxed(st) then return false end
  local n = 0
  for id, lvl in pairs(st.passives) do
    if lvl < passiveDefs[id].maxLevel then return false end
    n = n + 1
  end
  return n >= balance.passiveSlots
end

local function defaultBot(weaponId, rng)
  local ok, bots = pcall(require, "tools.balance.bots")
  if ok then return bots.new("strong", weaponId, rng) end
  error("tools/balance/bots.lua is missing")
end

-- opt: weapon, seed, bot, circle (1-3), save = { upgrades, relics, startLevels, bossRelics }, maxTime (stop early: "cut"),
-- startAt (tests: skip the clock ahead), bossHp (tests: override the boss's health),
-- slots (weapon slots, from the back room's holsters) and pool ({ { id, level } }: the weapons a free slot takes),
-- ace (Ace in the Hole: one second life).
function sim.run(opt)
  local rng = sim.rng(opt.seed or 1)
  local wid = opt.weapon or "deck"
  local save = opt.save or {}
  local upgrades, relics = save.upgrades or {}, save.relics or {}
  local st = deal.newState((save.startLevels or {})[wid] or 1, wid, { slots = opt.slots or 1, pool = opt.pool or {} })
  local bot = opt.bot or defaultBot(wid, rng)
  local aceSt = { ready = opt.ace == true }
  local S, W, p
  local powers, vacuumT = { damage = 0, speed = 0 }, 0
  local arms = {} -- one per held weapon: { W, gun }; the first weapon's gun is made where it always was
  local function recompute()
    S = run_mods.stats(upgrades, st.passives, nil, relics, nil, powers)
    for i, w in ipairs(st.weapons) do
      arms[i] = arms[i] or {}
      arms[i].W = weapon_stats.compute(w.id, w.level, S, w.evolved)
      if i > 1 and not arms[i].gun then arms[i].gun = runtimes[w.id].new(rng) end
    end
    W = arms[1].W
    if p then
      local gained = S.maxHp - p.maxHp
      p.maxHp, p.speed, p.armor, p.regen = S.maxHp, S.speed, S.armor, S.regen
      p.hp = math.min(p.maxHp, p.hp + math.max(0, gained))
    end
  end
  recompute()
  p = playerMod.new(S)
  p.armor, p.regen = S.armor, S.regen
  p.x, p.y = arenaCfg.start.x, arenaCfg.start.y
  p.aimStyle = "auto"

  local T = { t = opt.startAt or 0, kills = 0, haul = 0, picks = 0, fallbackPicks = 0, peakAlive = 0,
    reachedBoss = false, result = nil, smashed = 0, pickups = 0 }
  -- the circle (step 8): its swarm and boss; the boss relics held change deals and chests
  local circle = circles.get(opt.circle or 1)
  local csp, bossDef = spawner.forCircle(circle), bossDefs[circle.boss]
  local held = save.bossRelics or {}
  local dealN, chestBonus = held.favor and 4 or 3, held.keyring and 1 or 0
  local mgr = enemies.newManager(rng, csp)
  mgr.place = arena.spawnPoint
  local vst = vaultsMod.new(rng)
  local vaultBorn = {}
  mgr.rate = function(t) return csp.rate(t) * vaultsMod.surge(vst) end
  arms[1].gun = runtimes[wid].new(rng)
  local floor = chips.newManager(rng)
  local shots = bullets.new()
  local owed, chestsLeft, phase = 0, { sim.CHESTS[1], sim.CHESTS[2] }, "fight"
  local boss, bossPat
  local crates, crateSt, onFloor = {}, bspawn.new(), {}
  do local cx, cy = arena.camera(p.x, p.y); bspawn.fill(crates, p.x, p.y, cx, cy, rng, {}) end
  local drops = arenaCfg.drops
  local function smash(b) -- as run:smash
    T.smashed = T.smashed + 1
    local kind = breakablesMod.rollDrop(rng)
    if kind == "chips" then
      for _, c in ipairs(drops.chips) do
        local n = c.min + math.floor(rng() * (c.max - c.min + 1))
        if n > 0 then floor:drop(b.x, b.y, c.color, n) end
      end
    else pickupsMod.add(onFloor, kind, b.x, b.y) end
  end
  local function onPickup(kind) -- as run:onPickup
    T.pickups = T.pickups + 1
    if kind == "potion" then p.hp = math.min(p.maxHp, p.hp + p.maxHp * drops.potionHeal)
    elseif kind == "vacuum" then vacuumT = drops.vacuumTime
    else local which, secs = run_mods.power(kind); powers[which] = secs; recompute() end
  end

  local function onKill(e)
    T.kills = T.kills + 1
    if e == boss then T.result = "won" return end
    floor:drop(e.x, e.y, e.stats.chip, chips.dropCount(S.chipMult, rng))
  end
  local function collect(v, xp)
    T.haul = T.haul + v
    owed = owed + deal.addChips(st, xp)
  end
  local function startBoss()
    phase, T.reachedBoss, T.bossTime = "boss", true, T.t
    mgr:clear(); shots:clear()
    mgr.rate = function() return bossDef.trickle * vaultsMod.surge(vst) end
    mgr.pick = function(_, r) return csp.trickleKind(r) end
    local bx, by = arena.clamp(p.x, p.y - 150, 40)
    if by > p.y - 60 then by = p.y + 150 end
    boss = mgr:spawn(bossDef.kind, bx, by, 1)
    if opt.bossHp then boss.hp = opt.bossHp end
    boss.maxHp = boss.hp
    bossPat = boss_patterns.new()
    bossPat.ringT, bossPat.fanT = 2.2, 3.0
  end
  if T.t >= balance.runLength then startBoss() end

  local dt = 1 / 30
  local world = { p = p, enemies = mgr.pool.live, bullets = shots.pool.live, chips = floor.pool.live,
    breakables = crates, pickups = onFloor }
  while not T.result do
    while owed > 0 do -- the game pauses for a pick
      owed = owed - 1
      local c = bot:choose(deal.draw(st, rng, dealN), p)
      if c.kind == "fallback" then
        T.fallbackPicks = T.fallbackPicks + 1
        if c.hp then p.hp = math.min(p.maxHp, p.hp + c.hp) end
        if c.chips then T.haul = T.haul + c.chips end
      else T.picks = T.picks + 1 end
      deal.apply(st, c)
      recompute()
      if not T.maxedAt and deal.maxed(st.weapons[1]) then T.maxedAt = T.t end
      if not T.builtAt and sim.fullyBuilt(st) then T.builtAt = T.t end
    end
    if phase == "fight" and chestsLeft[1] and T.t >= chestsLeft[1] then
      table.remove(chestsLeft, 1)
      local r = chest.open(st, rng, chestBonus)
      if r.evolution then T.evolvedAt = T.t end
      for _ = 1, r.fallback * arenaCfg.chest.fallback.n do
        local c = edefs.chips[arenaCfg.chest.fallback.color]; collect(c.value, c.xp)
      end
      recompute()
    end

    T.t = T.t + dt
    p.iframes = math.max(0, p.iframes - dt) -- (player.update reads the keyboard)
    playerMod.regen(p, dt)
    if run_mods.tick(powers, dt) then recompute() end
    vacuumT = math.max(0, vacuumT - dt)

    for _, ev in ipairs(vaultsMod.update(vst, dt, T.t, p.x, p.y, rng, phase == "fight")) do
      if ev.kind == "spawned" then vaultBorn[ev.vault] = T.t
      elseif ev.kind == "opened" then
        T.vaultsOpened = (T.vaultsOpened or 0) + 1
        for _, color in ipairs(BURST_ORDER) do -- fixed order: pairs() order differs between processes
          for _ = 1, arenaCfg.vaults.burst[color] or 0 do
            local a, d = rng() * math.pi * 2, 8 + rng() * 50
            floor:drop(ev.vault.x + math.cos(a) * d, ev.vault.y + math.sin(a) * d, color, 1)
          end
        end
      end
    end
    local v = vaultsMod.active(vst)
    world.vault = (v and bot:wantsVault(vaultBorn[v] or T.t)) and v or nil
    world.vaultR = arenaCfg.vaults.radius
    world.t, world.aura = T.t, wid == "aura"
    world.ringR = W.radius
    world.boss = boss
    local dx, dy = bot:steer(world, dt)
    local len = math.sqrt(dx * dx + dy * dy)
    if len > 1e-6 then p.x, p.y = p.x + dx / len * p.speed * dt, p.y + dy / len * p.speed * dt end
    p.x, p.y = arena.clampPlayer(p.x, p.y)
    do local cx, cy = arena.camera(p.x, p.y); bspawn.update(crateSt, crates, dt, p.x, p.y, cx, cy, rng, v and { v } or {}) end
    breakablesMod.update(crates, p.x, p.y, p.radius, smash)
    pickupsMod.update(onFloor, dt, p.x, p.y, p.radius, onPickup)

    mgr:update(dt, T.t, p, function(e)
      local sh = e.stats.shoot
      local vx, vy = bullets.aim(e.x, e.y, p.x, p.y, sh.speed)
      shots:fire(e.x, e.y, vx, vy, sh.damage)
    end)
    if boss and not boss._dead then
      boss_patterns.update(bossPat, bossDef, dt, boss.x, boss.y, p.x, p.y, boss.hp / boss.maxHp,
        function(x, y, vx, vy, dmg, o) shots:fire(x, y, vx, vy, dmg, o) end,
        function(kind, n, bx, by) mgr:summon(kind, n, bx, by, boss.radius + 18, mgr.sp.hpMult(T.t)) end)
    end
    shots:update(dt, p, false)
    for _, a in ipairs(arms) do a.gun:update(dt, p, a.W, mgr, onKill, nil, nil) end
    floor:update(dt, p, vacuumT > 0 and 4000 or S.magnetRadius, balance.magnet.pullSpeed, collect) -- (the vacuum, as the run)
    local cand = mgr:query(p.x, p.y, p.radius + 8)
    for i = 1, #cand do
      local e = cand[i]
      if not e._dead then
        local ex, ey, rr = e.x - p.x, e.y - p.y, e.radius + p.radius
        if ex * ex + ey * ey <= rr * rr then playerMod.hurt(p, e.stats.damage, false) end
      end
    end
    if phase == "fight" then T.peakAlive = math.max(T.peakAlive, #mgr.pool.live) end
    if opt.trace and T.t >= (T.nextTrace or 0) then
      T.nextTrace = (T.nextTrace or 0) + opt.trace
      print(string.format("%5.0f alive %3d hp %5.1f lvl %d picks %d vault %s surge %.1f", T.t, #mgr.pool.live, p.hp, st.weapons[1].level, T.picks,
        v and string.format("%.1f/%d in=%s", v.progress, arenaCfg.vaults.need, tostring(v.inside)) or "-", vaultsMod.surge(vst)))
    end
    if T.result then break end
    if p.hp <= 0 and aceMod.revive(aceSt, p) then
      aceMod.blast(mgr.pool.live, p.x, p.y, cheatDefs.aceRadius); shots:clear(); T.aceAt = T.t
    end
    if p.hp <= 0 then T.result = "died" break end
    if opt.maxTime and T.t >= opt.maxTime then T.result = "cut" break end
    if phase == "fight" and T.t >= balance.runLength then startBoss() end
    if phase == "boss" and T.t - T.bossTime >= sim.BOSS_LIMIT then T.result = "timeout" end
  end
  T.level, T.evolved, T.passives, T.weapons = st.weapons[1].level, st.weapons[1].evolved, #st.passiveOrder, #st.weapons
  T.bossHpLeft = boss and math.max(0, boss.hp) or nil
  return T
end

return sim
