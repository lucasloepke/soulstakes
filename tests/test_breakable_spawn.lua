local bspawn = require("src.game.breakable_spawn")
local arena = require("src.game.arena")
local cfg = require("data.arena")
local B = cfg.breakables
local W, H = cfg.halfW, cfg.halfH

local function dist(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
local function near(list, px, py)
  local n = 0
  for _, b in ipairs(list) do if b.alive and (b.x - px) ^ 2 + (b.y - py) ^ 2 <= B.near * B.near then n = n + 1 end end
  return n
end
local function ids(list) local s = {}; for _, b in ipairs(list) do s[b] = true end; return s end

-- A wandering player: returns a step function moving (px, py) and the camera.
local function walker(rng)
  local p = { x = 0, y = 70, vx = 0, vy = 0 }
  return p, function(dt)
    if rng() < 0.02 then local a = rng() * math.pi * 2; p.vx, p.vy = math.cos(a) * 160, math.sin(a) * 160 end
    p.x, p.y = arena.clampPlayer(p.x + p.vx * dt, p.y + p.vy * dt)
  end
end

return {
  never_appears_on_screen = function()
    local rng = seededRng(31)
    local p, move = walker(rng)
    local st, list = bspawn.new(), {}
    local camX, camY = arena.camera(p.x, p.y)
    bspawn.fill(list, p.x, p.y, camX, camY, rng, {})
    for _, b in ipairs(list) do T.ok(bspawn.offScreen(b.x, b.y, camX, camY), "initial on screen") end
    for _ = 1, 6000 do
      move(1 / 30)
      camX, camY = arena.camera(p.x, p.y)
      local before = ids(list)
      bspawn.update(st, list, 1 / 30, p.x, p.y, camX, camY, rng, {})
      for _, b in ipairs(list) do
        if not before[b] then T.ok(bspawn.offScreen(b.x, b.y, camX, camY), ("spawned on screen %.0f,%.0f"):format(b.x, b.y)) end
      end
    end
  end,
  never_vanishes_on_screen = function()
    local rng = seededRng(32)
    local p, move = walker(rng)
    local st, list = bspawn.new(), {}
    local camX, camY = arena.camera(p.x, p.y)
    bspawn.fill(list, p.x, p.y, camX, camY, rng, {})
    for _ = 1, 6000 do
      move(1 / 30)
      camX, camY = arena.camera(p.x, p.y)
      local before = {}
      for _, b in ipairs(list) do before[#before + 1] = b end
      bspawn.update(st, list, 1 / 30, p.x, p.y, camX, camY, rng, {})
      local now = ids(list)
      for _, b in ipairs(before) do
        if not now[b] and b.alive then T.ok(bspawn.offScreen(b.x, b.y, camX, camY), "despawned on screen") end
      end
    end
  end,
  keeps_some_near_the_player = function()
    for _, spot in ipairs({ { 0, 70 }, { W - 20, H - 30 }, { -W + 20, 0 } }) do
      local rng, st, list = seededRng(33), bspawn.new(), {}
      local camX, camY = arena.camera(spot[1], spot[2])
      for _ = 1, 300 do bspawn.update(st, list, 0.1, spot[1], spot[2], camX, camY, rng, {}) end
      T.ok(near(list, spot[1], spot[2]) >= B.target - 2, "near count " .. near(list, spot[1], spot[2]))
      T.ok(#list <= B.target + 4)
    end
  end,
  far_ones_go = function()
    local rng, st = seededRng(34), bspawn.new()
    local list = { { kind = "crate", x = 1000, y = 0, r = 9, alive = true } }
    local camX, camY = arena.camera(-1000, 0)
    bspawn.update(st, list, 0.01, -1000, 0, camX, camY, rng, {})
    for _, b in ipairs(list) do T.ok(b.x ~= 1000, "far crate kept") end
  end,
  smashed_ones_are_replaced = function()
    local rng, st, list = seededRng(35), bspawn.new(), {}
    local camX, camY = arena.camera(0, 70)
    bspawn.fill(list, 0, 70, camX, camY, rng, {})
    local n = #list
    list[1].alive = false
    for _ = 1, 40 do bspawn.update(st, list, 0.1, 0, 70, camX, camY, rng, {}) end
    T.eq(#list, n)
    for _, b in ipairs(list) do T.ok(b.alive) end
  end,
  spots_inside_and_spaced = function()
    local rng = seededRng(36)
    local avoid = { { x = 300, y = 300 } }
    for _ = 1, 30 do
      local px, py = (rng() * 2 - 1) * (W - 30), (rng() * 2 - 1) * (H - 30)
      local list, camX, camY = {}, nil, nil
      camX, camY = arena.camera(px, py)
      bspawn.fill(list, px, py, camX, camY, rng, avoid)
      for i, b in ipairs(list) do
        T.ok(arena.inside(b.x, b.y, B.wallMargin))
        T.ok(B.kinds[b.kind] and b.r == B.radius[b.kind])
        T.ok(dist(b, avoid[1]) >= B.gap)
        for _, lm in ipairs(cfg.landmarks) do T.ok(dist(b, lm) >= lm.r + B.landmarkGap) end
        for j = i + 1, #list do T.ok(dist(b, list[j]) >= B.gap) end
      end
    end
  end,
  never_inside_a_lair = function()
    local rng = seededRng(41)
    for _ = 1, 40 do
      local px, py = (rng() * 2 - 1) * (W - 200), (rng() * 2 - 1) * (H - 200)
      local avoid = { { x = px + 450, y = py, r = cfg.lairs.radius }, { x = px - 420, y = py + 100, r = cfg.lairs.radius } }
      local list = {}
      local camX, camY = arena.camera(px, py)
      bspawn.fill(list, px, py, camX, camY, rng, avoid)
      for _, b in ipairs(list) do
        for _, a in ipairs(avoid) do T.ok(dist(b, a) >= a.r + B.pad, "breakable in a lair") end
      end
    end
  end,
}
