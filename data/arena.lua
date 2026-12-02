-- The arena: one bounded, open, dark floor. Coordinates are centred: the floor spans
-- x in [-halfW, halfW], y in [-halfH, halfH]. Everything placed in it lives here.
return {
  halfW = 1200, halfH = 800,
  edge = 72,            -- rock and lava the camera may show past the floor edge
  playerMargin = 10,    -- the player's centre stays this far inside the floor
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
  decals = { count = 70, kinds = { "bones", "bones", "skull", "chips_spill", "chips_spill", "crack" } },

  breakables = {
    count = 30, gap = 90, startClear = 160, wallMargin = 40, landmarkGap = 24,
    kinds = { crate = 5, urn = 3, coffin = 2 }, -- weights
  },
  slots = { count = 3, gap = 700, startClear = 380, wallMargin = 80 },
}
