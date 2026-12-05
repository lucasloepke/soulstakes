local breakables = require("src.run.breakables")
local run_mods = require("src.game.run_mods")
local stats = require("src.game.stats")
local cfg = require("data.arena")

return {
  drop_weights_cover_every_kind = function()
    local seen, rng = {}, seededRng(9)
    for _ = 1, 3000 do local k = breakables.rollDrop(rng); seen[k] = (seen[k] or 0) + 1 end
    for kind in pairs(cfg.drops.weights) do T.ok(seen[kind], "never dropped " .. kind) end
    for kind, n in pairs(seen) do T.ok(cfg.drops.weights[kind], "unknown drop " .. kind); T.ok(n <= seen.chips) end
  end,
  contact_smashes_once = function()
    local list = { { kind = "crate", x = 0, y = 0, r = cfg.breakables.radius.crate, alive = true } }
    local n = 0
    breakables.update(list, 100, 0, 8, function() n = n + 1 end)
    T.eq(n, 0)
    breakables.update(list, 10, 0, 8, function(b) n = n + 1; T.eq(b.kind, "crate") end)
    breakables.update(list, 10, 0, 8, function() n = n + 1 end)
    T.eq(n, 1); T.eq(list[1].alive, false)
  end,
  every_kind_has_a_size = function()
    for kind in pairs(cfg.breakables.kinds) do T.ok(cfg.breakables.radius[kind], kind) end
  end,
  run_mods_reapply_after_recompute = function()
    local mods = { { stat = "damageMult", mul = 1.2 }, { stat = "maxHp", add = 20 } }
    local powers = { damage = 5, speed = 0 }
    local base = stats.compute({}, {})
    local a = run_mods.stats({}, {}, nil, nil, mods, powers)
    T.near(a.damageMult, base.damageMult * 1.2 * cfg.drops.powerDamage); T.eq(a.maxHp, base.maxHp + 20)
    T.near(a.speed, base.speed)
    -- a level-up recomputes from scratch: the run's mods and powers are still there, not doubled
    local b = run_mods.stats({}, { sleight_of_hand = 1 }, nil, nil, mods, powers)
    T.near(b.damageMult, a.damageMult); T.eq(b.maxHp, a.maxHp); T.ok(b.cooldownMult < a.cooldownMult)
  end,
  speed_power_applies = function()
    local base = stats.compute({}, {})
    local s = run_mods.stats({}, {}, nil, nil, {}, { speed = 3 })
    T.near(s.speed, base.speed * cfg.drops.powerSpeed)
  end,
  haste_is_shorter_than_the_damage_power = function()
    local which, secs = run_mods.power("power_speed"); T.eq(which, "speed"); T.eq(secs, cfg.drops.speedTime)
    which, secs = run_mods.power("power_damage"); T.eq(which, "damage"); T.eq(secs, cfg.drops.powerTime)
    T.ok(cfg.drops.speedTime < cfg.drops.powerTime)
  end,
  power_expiry = function()
    local p = { damage = 1, speed = 0 }
    T.eq(run_mods.tick(p, 0.5), false); T.near(p.damage, 0.5)
    T.eq(run_mods.tick(p, 0.6), true); T.eq(p.damage, 0)
    T.eq(run_mods.tick(p, 1), false)
  end,
}
