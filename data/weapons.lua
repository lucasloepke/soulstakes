return { deck = {
  name = "Deck of Cards", icon = "icon_deck",
  base = { count = 1, damage = 10, cooldown = 0.8, speed = 220, spread = 30, lifetime = 1.2, pierce = 0, size = 1 },
  path = { -- path[n] applies when reaching level n (2..8)
    [2] = { count = 1 }, [3] = { damageMult = 0.25 }, [4] = { count = 1 }, [5] = { cooldownMult = -0.15 },
    [6] = { pierce = 1 }, [7] = { count = 1 }, [8] = { pierce = 1, count = 1 },
  },
  pathText = { [2] = "+1 card", [3] = "+25% damage", [4] = "+1 card", [5] = "-15% cooldown",
    [6] = "Cards pierce +1", [7] = "+1 card", [8] = "+1 card, pierce +1" },
  maxLevel = 8,
}}
