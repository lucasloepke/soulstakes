-- Weapons break crates, urns and coffins (2026-12-06: "weapons should be able to break the crates and coffins and
-- stuff so that they drop things like magnets or health boosts"). Walking into one still smashes it too.
local enemies = require("src.run.enemies")

local function crate(x, y) return { x = x, y = y, r = 8, kind = "crate", alive = true } end

return {
  weapon_targets_include_live_crates_in_reach = function()
    local m = enemies.newManager(seededRng(1))
    local near, far, broken = crate(10, 0), crate(300, 0), crate(5, 5)
    broken.alive = false
    m.props = { near, far, broken }
    local seen = {}
    for _, e in ipairs(m:targets(0, 0, 20)) do seen[e] = true end
    T.ok(seen[near], "the crate in reach"); T.ok(not seen[far], "not the far crate")
    T.ok(not seen[broken], "not a broken one")
    T.eq(near.radius, 8); T.eq(near._dead, false)
  end,
  a_hit_smashes_a_crate_once_and_is_not_a_kill = function()
    local m = enemies.newManager(seededRng(1))
    local c = crate(0, 0)
    m.props = { c }
    local smashed = 0
    m.onProp = function(b) T.eq(b, c); smashed = smashed + 1 end
    T.eq(m:targets(0, 0, 20)[1], c) -- a weapon finds it first
    T.eq(m:hit(c, 50, 10, 0), false, "no kill credit")
    T.eq(m:hit(c, 50, 10, 0), false)
    T.eq(smashed, 1); T.eq(c.alive, false); T.eq(c._dead, true)
    T.eq(#m:targets(0, 0, 20), 0, "gone from the targets")
  end,
  contact_damage_never_sees_crates = function()
    local m = enemies.newManager(seededRng(1))
    m.props = { crate(0, 0) }
    T.eq(#m:query(0, 0, 30), 0)
  end,
  auto_aim_never_picks_a_crate = function()
    local m = enemies.newManager(seededRng(1))
    m.props = { crate(0, 0) }
    local n = 0
    m.pool:each(function() n = n + 1 end)
    T.eq(n, 0)
  end,
}
