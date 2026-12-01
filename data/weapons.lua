return { deck = {
  name = "Deck of Cards",
  base = { count = 3, damage = 8, cooldown = 1.0, speed = 220, spread = 30, lifetime = 1.2, pierce = 0, size = 1 },
  path = { -- path[n] applies when reaching level n (2..8)
    [2] = { count = 1 }, [3] = { damageMult = 0.25 }, [4] = { pierce = 1 }, [5] = { cooldownMult = -0.15 },
    [6] = { count = 1 }, [7] = { damageMult = 0.25 }, [8] = { pierce = 1, count = 1 },
  },
  pathText = { [2] = "+1 card", [3] = "+25% damage", [4] = "Cards pierce +1", [5] = "-15% cooldown",
    [6] = "+1 card", [7] = "+25% damage", [8] = "+1 card, pierce +1" },
  maxLevel = 8,
}}
