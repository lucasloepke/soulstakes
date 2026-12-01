return {
  imp_walker   = { sprite = "imp", hp = 10, speed = 40, radius = 6, damage = 10, chip = "grey" },
  imp_swayer   = { sprite = "imp_b", hp = 10, speed = 38, radius = 6, damage = 10, chip = "grey", sway = { amp = 20, freq = 2 } },
  scaling = { hpPerMinute = 0.15 },   -- hp x (1 + 0.15 x minute)
  spawn = { base = 1.0, perMinute = 0.8, maxAlive = 400, swayerShare = 0.4, ringMin = 340, ringMax = 380 },
  chips = { grey = 1 },
}
