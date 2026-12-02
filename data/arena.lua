-- The arena: one bounded, open, dark floor. Coordinates are centred: the floor spans
-- x in [-halfW, halfW], y in [-halfH, halfH]. Everything placed in it lives here.
return {
  halfW = 1200, halfH = 800,
  edge = 72,            -- rock and lava the camera may show past the floor edge
  -- how far the player's centre stays from each wall, so the whole sprite stays on the floor
  playerMargin = { left = 18, right = 18, top = 22, bottom = 24 },
  spawnMargin = 16,     -- enemies appear at least this far inside
  start = { x = 0, y = 70 },

  -- Fixed landmarks (decoration you walk over). r: how much room they keep clear around them.
  landmarks = {
    { kind = "ruin", x = 0, y = 0, r = 56 },
    { kind = "pillar", x = -520, y = -360, r = 26 }, { kind = "pillar", x = 520, y = -360, r = 26 },
    { kind = "pillar", x = -520, y = 360, r = 26 },  { kind = "pillar", x = 520, y = 360, r = 26 },
    { kind = "pillar", x = -960, y = -80, r = 26 },  { kind = "pillar", x = 960, y = 80, r = 26 },
    { kind = "pillar", x = -220, y = -620, r = 26 }, { kind = "pillar", x = 260, y = 640, r = 26 },
    { kind = "pillar", x = -880, y = 560, r = 26 },  { kind = "pillar", x = 880, y = -560, r = 26 },
    { kind = "candelabra", x = -150, y = -140, r = 16 }, { kind = "candelabra", x = 150, y = -140, r = 16 },
    { kind = "candelabra", x = -150, y = 140, r = 16 },  { kind = "candelabra", x = 150, y = 140, r = 16 },
    { kind = "candelabra", x = -700, y = -600, r = 16 }, { kind = "candelabra", x = 700, y = 600, r = 16 },
    { kind = "candelabra", x = -1040, y = 320, r = 16 }, { kind = "candelabra", x = 1040, y = -320, r = 16 },
    { kind = "candelabra", x = 40, y = -720, r = 16 },   { kind = "candelabra", x = -40, y = 720, r = 16 },
  },
  -- Small decals scattered by a fixed hash (bones, spilled chips): purely visual.
  decals = { count = 70, kinds = { "bones", "bones", "skull", "chips_spill", "chips_spill" } },

  -- Breakables come and go around the player (like light sources in a swarm game): about `target` stay
  -- within `near`; new ones appear `ringMin`..`ringMax` away and only off screen; ones past `despawn` go,
  -- also only off screen. pad: how far outside the view counts as off screen (sprite size and shake).
  breakables = {
    target = 8, near = 640, ringMin = 380, ringMax = 640, despawn = 900, every = 0.5, pad = 24,
    gap = 90, wallMargin = 40, landmarkGap = 24,
    kinds = { crate = 5, urn = 3, coffin = 2 }, -- weights
    radius = { crate = 9, urn = 7, coffin = 9 },
  },
  -- What a smashed breakable leaves behind.
  drops = {
    weights = { chips = 55, potion = 12, vacuum = 9, power_damage = 12, power_speed = 12 },
    chips = { { color = "green", min = 2, max = 4 }, { color = "blue", min = 0, max = 1 } },
    potionHeal = 0.3,      -- of max HP
    vacuumTime = 1.5,      -- seconds every chip on the floor flies to you
    powerTime = 15, powerDamage = 2, powerSpeed = 1.5,
    pickupRadius = 10,
  },
  -- Vaults: stand in the ring to open it for a chip burst; the swarm surges while one is up.
  vaults = {
    first = 60, jitter = 6, lastBy = 220,  -- seconds into the run
    distMin = 250, distMax = 500, radius = 44, wallGap = 24,
    need = 8, life = 60, surge = 2.5,
    burst = { red = 3, blue = 10, green = 16 },
  },
  -- Cursed slot machines: pay from this run's haul for a run-long buff, or a curse.
  cursed = {
    cost = 100, buffChance = 0.75, reach = 30, spinTime = 0.9,
    buffs = {
      { title = "Sharper cards", short = "+15% DAMAGE", mod = { stat = "damageMult", mul = 1.15 } },
      { title = "Quick hands", short = "+15% FIRE RATE", mod = { stat = "cooldownMult", mul = 1 / 1.15 } },
      { title = "Light feet", short = "+12% SPEED", mod = { stat = "speed", mul = 1.12 } },
      { title = "Long reach", short = "+40% MAGNET", mod = { stat = "magnetRadius", mul = 1.4 } },
      { title = "Thick blood", short = "+25 MAX HP", mod = { stat = "maxHp", add = 25 } },
      { title = "Weapon up", short = "+1 WEAPON LEVEL", weapon = true },
    },
    curses = {
      { title = "Dull cards", short = "-15% DAMAGE", mod = { stat = "damageMult", mul = 0.85 } },
      { title = "Heavy legs", short = "-12% SPEED", mod = { stat = "speed", mul = 0.88 } },
      { title = "Thin blood", short = "-20 MAX HP", mod = { stat = "maxHp", add = -20 } },
      { title = "Slow hands", short = "-12% FIRE RATE", mod = { stat = "cooldownMult", mul = 1.12 } },
      { title = "Short reach", short = "-30% MAGNET", mod = { stat = "magnetRadius", mul = 0.7 } },
    },
  },
  slots = { count = 3, gap = 700, startClear = 380, wallMargin = 80 },

  -- Lairs: a sleeping guardian in a ring of candles. Sealed until opens[i] seconds; walk in to wake it; it stays
  -- within `leash` of the centre and sleeps again after `sleepAfter` s straight with you outside the ring.
  lairs = { count = 2, opens = { 90, 180 }, radius = 90, leash = 60, sleepAfter = 5,
            startClear = 600, slotGap = 300, gap = 900, wallMargin = 140, candles = 8 },
  -- A beaten guardian's chest: { level-ups, weight }; a level nothing can take pays `fallback` chips instead.
  chest = { odds = { { 1, 60 }, { 3, 30 }, { 5, 10 } }, radius = 12, fallback = { color = "blue", n = 2 } },
}
