return {
  runLength = 300, deathKeep = 0.75,
  player = { hp = 100, speed = 110, radius = 7, iframes = 0.5 },
  magnet = { radius = 24, pullSpeed = 300 },
  luck = { base = 20, perLevel = 7 },   -- chips needed for the next pick = base + perLevel * picksSoFar
  fallbacks = { { id = "small_fortune", chips = 10 }, { id = "heal", hp = 30 } },
  passiveSlots = 5,
  weaponSlots = { max = 3, open = 1 }, -- the back room (step 7) opens the rest
}
