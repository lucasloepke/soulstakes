-- Relics: small permanent bonuses won at the slots. They stack, and add to the same stat sums as
-- plinko upgrades (`stat` is an upgrade key; health adds max HP, the rest are fractions).
return {
  { id = "rabbit",    name = "Rabbit's Foot",    desc = "+5% move speed",  icon = "relic_rabbit",  stat = "speed",     amount = 0.05 },
  { id = "horseshoe", name = "Horseshoe",        desc = "+10% chip magnet", icon = "sym_horseshoe", stat = "magnet",    amount = 0.10 },
  { id = "clover",    name = "Four-Leaf Clover", desc = "+5% chip drops",  icon = "relic_clover",  stat = "chipDrops", amount = 0.05 },
  { id = "flask",     name = "Hip Flask",        desc = "+10 max HP",      icon = "relic_flask",   stat = "health",    amount = 10 },
  { id = "card",      name = "Marked Card",      desc = "+5% damage",      icon = "relic_card",    stat = "damage",    amount = 0.05 },
  { id = "watch",     name = "Pocket Watch",     desc = "+5% fire rate",   icon = "relic_watch",   stat = "fireRate",  amount = 0.05 },
}
