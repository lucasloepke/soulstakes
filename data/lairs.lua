-- The lair guardians, by lair number (lair 1 opens first). Health, speed and contact damage live in
-- data/enemies.lua under the same kind. Patterns run through src/game/boss_patterns.lua: rings and aimed fans,
-- no spiral (phase2 = -1 never triggers it).
local noSpiral = { every = 1, arms = 0, turn = 0, speed = 0, damage = 0 }
return {
  { kind = "croupier", name = "THE CROUPIER",
    ring = { every = 3.5, count = 10, speed = 70, damage = 10 },
    fan  = { every = 2.4, count = 3, spread = 30, speed = 120, damage = 10 },
    spiral = noSpiral, phase2 = -1,
    drop = { red = 2, blue = 4 } },
  { kind = "collector", name = "THE COLLECTOR",
    ring = { every = 3.0, count = 12, speed = 80, damage = 12 },
    fan  = { every = 2.0, count = 4, spread = 36, speed = 130, damage = 12 },
    spiral = noSpiral, phase2 = -1,
    drop = { red = 4, blue = 6 } },
}
