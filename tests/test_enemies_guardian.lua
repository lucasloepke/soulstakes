local enemies = require("src.run.enemies")

local function count(m) local n = 0; m.pool:each(function() n = n + 1 end); return n end

return {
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
  reused_slot_forgets_its_lair = function()
    local m = enemies.newManager(seededRng(6))
    local g = m:spawn("croupier", 0, 0, 1)
    g.lair, g.maxHp, g.pat = {}, 600, {}
    m:clear(nil)
    local e = m:spawn("imp", 0, 0, 1)
    T.eq(e.lair, nil); T.eq(e.maxHp, nil); T.eq(e.pat, nil)
  end,
  guardian_is_brought_back_near_you = function()
    local m = enemies.newManager(seededRng(7))
    m.rate = function() return 0 end
    local placed = 0
    m.place = function(px, py) placed = placed + 1; return px + 300, py end
    local g = m:spawn("croupier", 0, 0, 1); g.lair = {}
    m:update(0.01, 0, { x = 900, y = 0 })
    T.eq(placed, 1); T.near(g.x, 1200, 1)
  end,
}
