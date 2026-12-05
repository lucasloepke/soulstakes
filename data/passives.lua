-- Passives: up to balance.passiveSlots of them per run, each levelling 1..maxLevel. `stat` is the key in
-- src/game/stats.lua the level adds perLevel to. Four of them are a weapon's evolution partner
-- (data/weapons.lua, evolution.passive).
return {
  sleight_of_hand = { name = "Sleight of Hand", icon = "icon_sleight",  desc = "+8% fire rate",         stat = "fireRate", perLevel = 0.08, maxLevel = 5 },
  weighted_felt   = { name = "Weighted Felt",   icon = "icon_felt",     desc = "+10% area",             stat = "area",     perLevel = 0.10, maxLevel = 5 },
  lucky_streak    = { name = "Lucky Streak",    icon = "icon_streak",   desc = "+5% double damage chance", stat = "crit",  perLevel = 0.05, maxLevel = 5 },
  comp_drinks     = { name = "Comp Drinks",     icon = "icon_drinks",   desc = "Heal 0.2 HP a second",  stat = "regen",    perLevel = 0.2,  maxLevel = 5 },
  loaded_pockets  = { name = "Loaded Pockets",  icon = "icon_pockets",  desc = "+25% chip magnet",      stat = "magnet",   perLevel = 0.25, maxLevel = 5 },
  house_edge      = { name = "House Edge",      icon = "icon_edge",     desc = "+8% damage",            stat = "damage",   perLevel = 0.08, maxLevel = 5 },
  bouncers_vest   = { name = "Bouncer's Vest",  icon = "icon_vest",     desc = "Take 6% less damage",       stat = "armor", perLevel = 0.06,  maxLevel = 5 },
  soft_shoes      = { name = "Soft Shoes",      icon = "icon_shoes",    desc = "+6% move speed",        stat = "speed",    perLevel = 0.06, maxLevel = 5 },
}
