local enemies = require("src.run.enemies")

local function count(m) local n = 0; m.pool:each(function() n = n + 1 end); return n end

return {
  leashed_enemy_stays_home = function()
    local m = enemies.newManager(seededRng(3))
    m.rate = function() return 0 end
    local placed = 0
    m.place = function(px, py) placed = placed + 1; return px, py end
    local e = m:spawn("croupier", 100, 100, 1)
    e.home = { x = 100, y = 100, r = 60 }
    local player = { x = 900, y = 100 }
    for _ = 1, 600 do
      m:update(1 / 60, 0, player)
      e.kbx, e.kby = 5, 0 -- knockback every frame
      T.ok(math.sqrt((e.x - 100) ^ 2 + (e.y - 100) ^ 2) <= 60 + 1e-6, "left home")
    end
    T.eq(placed, 0)
  end,
  clear_spares_kept = function()
    local m = enemies.newManager(seededRng(4))
    local g = m:spawn("croupier", 0, 0, 1); g.lair = {}
    local other = m:spawn("collector", 50, 0, 1); other.lair = {}
    for i = 1, 5 do m:spawn("imp", i * 10, 0, 1) end
    local seen = 0
    m:clear(function(e) return e.lair ~= nil end, function() seen = seen + 1 end)
    T.eq(count(m), 2); T.eq(seen, 5)
    m:clear(g)
    T.eq(count(m), 1)
  end,
  remove_releases_one = function()
    local m = enemies.newManager(seededRng(5))
    local a = m:spawn("imp", 0, 0, 1)
    m:spawn("imp", 10, 0, 1)
    m:remove(a)
    T.eq(count(m), 1)
  end,
  reused_slot_forgets_its_lair = function()
    local m = enemies.newManager(seededRng(6))
    local g = m:spawn("croupier", 0, 0, 1)
    g.home, g.lair, g.maxHp, g.pat = { x = 0, y = 0, r = 60 }, {}, 600, {}
    m:remove(g)
    local e = m:spawn("imp", 0, 0, 1)
    T.eq(e.home, nil); T.eq(e.lair, nil); T.eq(e.maxHp, nil); T.eq(e.pat, nil)
  end,
}
