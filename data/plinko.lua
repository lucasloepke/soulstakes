return {
  baseCost = 10, growth = 1.2,
  rows = 10, pegSpacing = 24, ballRadius = 3, pegRadius = 2, gravity = 400, restitution = 0.5, jitter = 0.15,
  buckets = { -- left -> right, 9 buckets; edges are the rare big ones
    { stat = "chipDrops", amount = 0.10, label = "+10% CHIPS" },
    { stat = "area",      amount = 0.05, label = "+5% AREA" },
    { stat = "fireRate",  amount = 0.04, label = "+4% FIRE RATE" },
    { stat = "health",    amount = 10,   label = "+10 HP" },
    { stat = "damage",    amount = 0.05, label = "+5% DAMAGE" },
    { stat = "health",    amount = 10,   label = "+10 HP" },
    { stat = "speed",     amount = 0.04, label = "+4% SPEED" },
    { stat = "magnet",    amount = 0.10, label = "+10% MAGNET" },
    { stat = "damage",    amount = 0.10, label = "+10% DAMAGE" },
  },
}
