-- Each circle's boss at 5:00, by kind (data/circles.lua names which). Health, speed and contact damage live in
-- data/enemies.lua (the boss tiers). Every pattern is optional (src/game/boss_patterns.lua):
-- ring, gapRing (a ring with holes that turn), fan, burst (heavy chips that split), spiral (phase 2; twin: a
-- second set turning the other way), summon (calls up swarm kinds; phase2only).
return {
  pit_boss = {
    kind = "pit_boss", name = "THE PIT BOSS",
    ring   = { every = 2.0, count = 16, speed = 130, damage = 15 },
    fan    = { every = 1.3, count = 5, spread = 52, speed = 190, damage = 12 },
    spiral = { every = 0.14, arms = 3, turn = 2.2, speed = 100, damage = 10 }, -- phase 2 only
    phase2 = 0.6,               -- spiral starts below this share of health
    trickle = 0.6,              -- swarm spawns per second during the fight
    drop = { red = 6, blue = 10 }, -- chip burst on death, plus one gold chip
  },
  lady_luck = {
    kind = "lady_luck", name = "LADY LUCK", roar = { pitch = 1.45 },
    gapRing = { every = 2.4, count = 28, gaps = 2, gapWidth = 3, spin = 0.35, speed = 115, damage = 18 },
    fan     = { every = 1.5, count = 5, spread = 60, speed = 175, damage = 15, look = "heart" },
    spiral  = { every = 0.16, arms = 2, turn = 1.9, speed = 105, damage = 13, twin = true },
    phase2 = 0.6, trickle = 0.7,
    drop = { red = 9, blue = 14 },
  },
  whale = {
    kind = "whale", name = "THE WHALE", roar = { pitch = 0.6 },
    burst  = { every = 2.8, count = 3, spread = 50, speed = 85, damage = 26, size = 2,
               split = { after = 0.9, n = 8, speed = 130, damage = 14 } },
    ring   = { every = 3.0, count = 12, speed = 80, damage = 20 },
    summon = { every = 6, count = 6, kind = "ghoul", phase2only = true },
    phase2 = 0.5, trickle = 0.8,
    drop = { red = 13, blue = 20 },
  },
}
