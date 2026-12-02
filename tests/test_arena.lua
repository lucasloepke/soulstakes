local arena = require("src.game.arena")
local cfg = require("data.arena")
local enemies = require("src.run.enemies")

local W, H = cfg.halfW, cfg.halfH
local function dist(a, b, x, y) return math.sqrt((a - x) ^ 2 + (b - y) ^ 2) end

return {
  clamp_keeps_margin = function()
    local x, y = arena.clamp(5000, -5000, 10)
    T.eq(x, W - 10); T.eq(y, -H + 10)
    x, y = arena.clamp(12, -34, 10); T.eq(x, 12); T.eq(y, -34)
  end,
  player_clamp_keeps_the_sprite_on_the_floor = function()
    local m = cfg.playerMargin
    local x, y = arena.clampPlayer(-9999, -9999); T.eq(x, -W + m.left); T.eq(y, -H + m.top)
    x, y = arena.clampPlayer(9999, 9999); T.eq(x, W - m.right); T.eq(y, H - m.bottom)
  end,
  inside_respects_margin = function()
    T.ok(arena.inside(0, 0, 0)); T.ok(arena.inside(W - 5, 0, 4)); T.ok(not arena.inside(W - 5, 0, 6))
    T.ok(not arena.inside(0, H + 1, 0))
  end,
  spawn_point_always_inside = function()
    local rng = seededRng(3)
    local spots = { { 0, 0 }, { W - 10, H - 10 }, { -W + 10, H - 10 }, { W - 10, -H + 10 }, { -W + 10, -H + 10 }, { W - 10, 0 }, { 0, -H + 10 } }
    for _, s in ipairs(spots) do
      for _ = 1, 500 do
        local x, y = arena.spawnPoint(s[1], s[2], rng)
        T.ok(arena.inside(x, y, cfg.spawnMargin), ("spawn %.0f,%.0f from %d,%d"):format(x, y, s[1], s[2]))
      end
    end
  end,
  spawn_point_is_off_screen_from_the_centre = function()
    local rng = seededRng(4)
    for _ = 1, 200 do
      local x, y = arena.spawnPoint(0, 0, rng)
      T.ok(dist(x, y, 0, 0) >= 330)
    end
  end,
  spawn_point_from_a_corner_prefers_the_open_side = function()
    local rng = seededRng(5)
    local far = 0
    for _ = 1, 200 do
      local x, y = arena.spawnPoint(W - 10, H - 10, rng)
      if dist(x, y, W - 10, H - 10) >= 300 then far = far + 1 end
    end
    T.ok(far >= 190, "most corner spawns should still come from off screen, got " .. far)
  end,
  camera_clamped = function()
    for px = -W - 300, W + 300, 37 do
      for py = -H - 300, H + 300, 41 do
        local cx, cy = arena.camera(px, py)
        T.ok(cx >= -W - cfg.edge and cx + 640 <= W + cfg.edge, "camX " .. cx)
        T.ok(cy >= -H - cfg.edge and cy + 360 <= H + cfg.edge, "camY " .. cy)
        T.eq(cx, math.floor(cx)); T.eq(cy, math.floor(cy))
      end
    end
    local cx, cy = arena.camera(0, 0); T.eq(cx, -320); T.eq(cy, -180)
  end,
  layout_places_the_slot_machines = function()
    for seed = 1, 20 do
      local l = arena.layout(seededRng(seed))
      T.eq(#l.slots, cfg.slots.count)
      for i, s in ipairs(l.slots) do
        T.ok(arena.inside(s.x, s.y, cfg.slots.wallMargin))
        T.ok(dist(s.x, s.y, cfg.start.x, cfg.start.y) >= cfg.slots.startClear)
        for j = i + 1, #l.slots do T.ok(dist(s.x, s.y, l.slots[j].x, l.slots[j].y) >= cfg.slots.gap) end
        for _, lm in ipairs(cfg.landmarks) do T.ok(dist(s.x, s.y, lm.x, lm.y) >= lm.r + cfg.breakables.landmarkGap) end
      end
    end
  end,
  landmarks_sit_inside = function()
    for _, lm in ipairs(cfg.landmarks) do T.ok(arena.inside(lm.x, lm.y, lm.r), lm.kind) end
  end,
  manager_uses_place_for_teleports = function()
    local m = enemies.newManager(constRng(0.5))
    m.rate = function() return 0 end
    local placed = 0
    m.place = function(px, py) placed = placed + 1; return px + 10, py + 20 end
    local e = m:spawn("imp", 900, 0, 1)
    m:update(0.01, 0, { x = 0, y = 0 })
    T.eq(placed, 1); T.near(e.x, 10, 1); T.near(e.y, 20, 1)
  end,
  manager_spawns_through_place = function()
    local m = enemies.newManager(constRng(0.5))
    m.rate = function() return 100 end
    m.place = function() return 7, 9 end
    m:update(0.011, 0, { x = 0, y = 0 })
    local n = 0
    m.pool:each(function(e) n = n + 1 end)
    T.ok(n >= 1)
  end,
  layout_places_two_lairs = function()
    local L, rng = cfg.lairs, seededRng(11)
    for _ = 1, 200 do
      local lay = arena.layout(rng)
      T.eq(#lay.lairs, 2)
      for i, l in ipairs(lay.lairs) do
        T.ok(arena.inside(l.x, l.y, L.wallMargin), "lair inside")
        T.ok(dist(l.x, l.y, cfg.start.x, cfg.start.y) >= L.startClear, "clear of start")
        for _, s in ipairs(lay.slots) do T.ok(dist(l.x, l.y, s.x, s.y) >= L.slotGap, "clear of slots") end
        for j, o in ipairs(lay.lairs) do if j ~= i then T.ok(dist(l.x, l.y, o.x, o.y) >= L.gap, "lairs apart") end end
        for _, lm in ipairs(cfg.landmarks) do T.ok(dist(l.x, l.y, lm.x, lm.y) >= lm.r + L.radius, "clear of landmarks") end
      end
    end
  end,
}
