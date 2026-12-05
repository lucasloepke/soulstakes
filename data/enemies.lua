return {
  tiers = {
    -- scale: how big the swarm's sprites draw (radius grows with it)
    grey  = { hp = 10,  speed = 40, damage = 10, radius = 7.5,  scale = 1.25, chip = "grey" },
    green = { hp = 30,  speed = 55, damage = 15, radius = 10,   scale = 1.25, chip = "green" },
    blue  = { hp = 100, speed = 50, damage = 20, radius = 12.5, scale = 1.25, chip = "blue" },
    red   = { hp = 300, speed = 35, damage = 25, radius = 16,   scale = 1.25, chip = "red",
              shoot = { every = 2.5, speed = 120, damage = 15 } },
    -- never spawned by the swarm (not in `mix`); the run places it at 5:00. Patterns: data/boss.lua
    boss  = { hp = 2500, speed = 28, damage = 30, radius = 26, chip = "red" },
    -- the deeper circles' bosses (step 8); their patterns are in data/boss.lua
    lady_luck = { hp = 5000, speed = 34, damage = 35, radius = 24, chip = "red" },
    whale     = { hp = 8750, speed = 20, damage = 45, radius = 34, chip = "red" },
    -- lair guardians (step 6b): woken in their lair, never spawned by the swarm. Patterns: data/lairs.lua
    croupier  = { hp = 1500, speed = 30, damage = 20, radius = 18, chip = "red" },
    collector = { hp = 3500, speed = 32, damage = 25, radius = 20, chip = "red" },
  },
  -- weight: how often a kind is picked within its tier (default 1). Most enemies charge straight;
  -- the swaying kinds are an occasional variant.
  kinds = {
    imp       = { tier = "grey",  sprite = "imp", weight = 9 },
    imp_b     = { tier = "grey",  sprite = "imp_b", weight = 1, sway = { amp = 12, freq = 1.2 } },
    hellhound = { tier = "green", sprite = "hellhound", weight = 9 },
    ghost     = { tier = "green", sprite = "ghost", weight = 1, sway = { amp = 14, freq = 1.0 } },
    skeleton  = { tier = "blue",  sprite = "skeleton", weight = 9 },
    wraith    = { tier = "blue",  sprite = "wraith", weight = 1, sway = { amp = 16, freq = 0.8 } },
    demon     = { tier = "red",   sprite = "demon" },
    -- the deeper circles' swarm (step 8): data/circles.lua says which circle spawns which
    cherub    = { tier = "grey",  sprite = "cherub", weight = 9, sway = { amp = 6, freq = 2.2 } },
    banshee   = { tier = "green", sprite = "banshee", weight = 3, sway = { amp = 16, freq = 0.9 } },
    ghoul     = { tier = "grey",  sprite = "ghoul", weight = 9 },
    glutton   = { tier = "red",   sprite = "glutton", bulk = { hp = 1.6, size = 1.3, speed = 0.7 } },
    pit_boss  = { tier = "boss",  sprite = "pit_boss", boss = true },
    lady_luck = { tier = "lady_luck", sprite = "pit_boss", boss = true },
    whale     = { tier = "whale", sprite = "pit_boss", boss = true },
    croupier  = { tier = "croupier",  sprite = "guardian_croupier", guardian = true },
    collector = { tier = "collector", sprite = "guardian_collector", guardian = true },
  },
  -- spawn share by minute (percent per tier; kinds within a tier are picked by weight)
  mix = {
    [0] = { grey = 100 },
    [1] = { grey = 80, green = 20 },
    [2] = { grey = 60, green = 30, blue = 10 },
    [3] = { grey = 45, green = 30, blue = 18, red = 7 },
    [4] = { grey = 35, green = 30, blue = 25, red = 10 },
  },
  scaling = { hpPerMinute = 0.15 },
  spawn = { base = 1.0, perMinute = 0.95, maxAlive = 400, ringMin = 340, ringMax = 380 },
  chips = {
    grey  = { value = 1,   xp = 1 },
    green = { value = 5,   xp = 3 },
    blue  = { value = 25,  xp = 6 },
    red   = { value = 100, xp = 12 },
    gold  = { value = 0,   xp = 0, gold = true }, -- the boss's prize: spent only at the slots
  },
}
