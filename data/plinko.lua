return {
  baseCost = 20, growth = 1.4, -- steep: the first balls are cheap, a big haul buys only a few more
  rows = 10, pegSpacing = 24, ballRadius = 5, pegRadius = 3,
  gravity = 1400, restitution = 0.35, jitter = 0.6, drag = 1, maxVx = 40, maxSpeed = 450,
  simSpeed = 1.8,              -- the table runs its physics this much faster than real time (~2 s per drop)
  dropMin = 72, dropMax = 144, -- dropper range in board px (buckets 3.5-6.5): edges stay ~5% long shots
  dropJitter = 3,              -- +/- px of random offset on each drop so balls don't balance on peg tops
  buckets = { -- left -> right, 9 buckets; edges are the rare big ones
    { stat = "chipDrops", amount = 0.12, label = "+12% CHIPS", short = "CHIP" },
    { stat = "area",      amount = 0.06, label = "+6% AREA", short = "AREA" },
    { stat = "fireRate",  amount = 0.05, label = "+5% FIRE RATE", short = "FIRE" },
    { stat = "health",    amount = 8,    label = "+8 HP", short = "HP" },
    { stat = "damage",    amount = 0.06, label = "+6% DAMAGE", short = "DMG" },
    { stat = "health",    amount = 8,    label = "+8 HP", short = "HP" },
    { stat = "speed",     amount = 0.05, label = "+5% SPEED", short = "SPD" },
    { stat = "magnet",    amount = 0.12, label = "+12% MAGNET", short = "MAG" },
    { stat = "damage",    amount = 0.12, label = "+12% DAMAGE", short = "DMG" },
  },
}
