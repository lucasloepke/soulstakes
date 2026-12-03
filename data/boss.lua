-- The circle's boss at 5:00. Health, speed and contact damage live in data/enemies.lua (tier "boss").
return {
  kind = "pit_boss", name = "THE PIT BOSS",
  ring   = { every = 2.0, count = 22, speed = 130, damage = 15 },
  fan    = { every = 1.3, count = 8, spread = 44, speed = 190, damage = 12 },
  spiral = { every = 0.14, arms = 3, turn = 2.2, speed = 100, damage = 10 }, -- phase 2 only
  phase2 = 0.6,               -- spiral starts below this share of health
  trickle = 0.6,              -- swarm spawns per second during the fight
  drop = { red = 6, blue = 10 }, -- chip burst on death, plus one gold chip
}
