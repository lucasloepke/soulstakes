return {
  baseCost = 10, growth = 1.2,
  rows = 10, pegSpacing = 24, ballRadius = 5, pegRadius = 3,
  gravity = 1400, restitution = 0.35, jitter = 0.6, drag = 1, maxVx = 40, maxSpeed = 450,
  simSpeed = 1.8,              -- the table runs its physics this much faster than real time (~2 s per drop)
  dropMin = 72, dropMax = 144, -- dropper range in board px (buckets 3.5-6.5): edges stay ~5% long shots
  dropJitter = 3,              -- +/- px of random offset on each drop so balls don't balance on peg tops
  buckets = { -- left -> right, 9 buckets; edges are the rare big ones
    { stat = "chipDrops", amount = 0.10, label = "+10% CHIPS", short = "CHIP" },
    { stat = "area",      amount = 0.05, label = "+5% AREA", short = "AREA" },
    { stat = "fireRate",  amount = 0.04, label = "+4% FIRE RATE", short = "FIRE" },
    { stat = "health",    amount = 10,   label = "+10 HP", short = "HP" },
    { stat = "damage",    amount = 0.05, label = "+5% DAMAGE", short = "DMG" },
    { stat = "health",    amount = 10,   label = "+10 HP", short = "HP" },
    { stat = "speed",     amount = 0.04, label = "+4% SPEED", short = "SPD" },
    { stat = "magnet",    amount = 0.10, label = "+10% MAGNET", short = "MAG" },
    { stat = "damage",    amount = 0.10, label = "+10% DAMAGE", short = "DMG" },
  },
}
