local spawner = require("src.game.spawner")
return {
  minute0_only_grey = function() local r = seededRng(1); for i = 1, 200 do T.eq(spawner.kindStats(spawner.pickKind(30, r)).tier, "grey") end end,
  minute3_has_every_tier = function() local r, seen = seededRng(2), {}; for i = 1, 2000 do seen[spawner.kindStats(spawner.pickKind(200, r)).tier] = true end; T.ok(seen.red and seen.blue and seen.green and seen.grey) end,
  mix_shares_roughly_match = function() local r, n = seededRng(3), 0; for i = 1, 5000 do if spawner.kindStats(spawner.pickKind(250, r)).tier == "red" then n = n + 1 end end; T.ok(n > 350 and n < 650, "red " .. n) end,
  after_5_minutes_uses_minute4_mix = function() local r = seededRng(4); T.ok(spawner.kindStats(spawner.pickKind(400, r)).tier) end,
  kind_stats_merge = function() local s = spawner.kindStats("ghost"); T.eq(s.hp, 30); T.eq(s.radius, 10); T.eq(s.sway.amp, 14); T.eq(s.chip, "green"); T.eq(s.tier, "green") end,
  test_weighted_kinds = function()
    local r, sway = seededRng(9), 0
    for i = 1, 5000 do if spawner.kindStats(spawner.pickKind(30, r)).sway then sway = sway + 1 end end
    T.ok(sway > 250 and sway < 750, "swayers " .. sway)
    local r2 = seededRng(10)
    for i = 1, 3000 do local k = spawner.pickKind(250, r2); if spawner.kindStats(k).tier == "red" then T.eq(k, "demon") end end
  end,
  red_shoots = function() T.eq(spawner.kindStats("demon").shoot.every, 2.5) end,
  every_mix_row_sums_to_100 = function() for m, row in pairs(require("data.enemies").mix) do local s = 0; for _, v in pairs(row) do s = s + v end; T.eq(s, 100, "minute " .. m) end end,
  every_kind_has_a_sprite = function() local sp = require("data.sprites"); for id, k in pairs(require("data.enemies").kinds) do T.ok(sp[k.sprite], id) end end,
}
