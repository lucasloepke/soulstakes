-- The run-start roulette wheel, clockwise from the top. kind: blessing | pair (blessing and curse) | curse.
-- mul multiplies a stat from src/game/stats.lua; add adds to it. Curses sit on the green wedges.
return {
  { id = "double_chips", kind = "blessing", name = "Double Chips", desc = "Enemies drop twice the chips", mul = { chipMult = 2 } },
  { id = "high_roller",  kind = "pair",     name = "High Roller",  desc = "+50% damage, -40 max HP", mul = { damageMult = 1.5 }, add = { maxHp = -40 } },
  { id = "hot_hand",     kind = "blessing", name = "Hot Hand",     desc = "+30% damage", mul = { damageMult = 1.3 } },
  { id = "cold_deck",    kind = "curse",    name = "Cold Deck",    desc = "-20% damage", mul = { damageMult = 0.8 } },
  { id = "fleet_foot",   kind = "blessing", name = "Fleet Foot",   desc = "+25% move speed", mul = { speed = 1.25 } },
  { id = "blood_money",  kind = "pair",     name = "Blood Money",  desc = "+50% chips, -30 max HP", mul = { chipMult = 1.5 }, add = { maxHp = -30 } },
  { id = "deep_pockets", kind = "blessing", name = "Deep Pockets", desc = "Double chip magnet range", mul = { magnetRadius = 2 } },
  { id = "quick_draw",   kind = "blessing", name = "Quick Draw",   desc = "+25% fire rate", mul = { cooldownMult = 0.8 } },
  { id = "reckless",     kind = "pair",     name = "Reckless",     desc = "+35% move speed, -25 max HP", mul = { speed = 1.35 }, add = { maxHp = -25 } },
  { id = "thick_skin",   kind = "blessing", name = "Thick Skin",   desc = "+50 max HP", add = { maxHp = 50 } },
  { id = "lead_boots",   kind = "curse",    name = "Lead Boots",   desc = "-20% move speed", mul = { speed = 0.8 } },
  { id = "loaded_dice",  kind = "blessing", name = "Loaded Dice",  desc = "+15% damage, +15% fire rate", mul = { damageMult = 1.15, cooldownMult = 0.87 } },
}
