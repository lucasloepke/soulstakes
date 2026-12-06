-- The back room's cheat tree (steps 7a, 7b). Each node: id, branch, name, desc, icon, costs (one per level),
-- requires (a node id that must be bought first), and x, y: its place on the tree screen, from the hub.
local nodes = {
  -- you: the centre branch, down from the hub
  { id = "sleeve_holster", branch = "you", name = "Sleeve Holster", icon = "cheat_holster", x = 0, y = 46,
    desc = "A second weapon slot. The deal offers your other weapons; they all level together.", costs = { 2500 } },
  { id = "lined_pockets", branch = "you", name = "Lined Pockets", icon = "cheat_pockets", x = -52, y = 66,
    desc = "Keep 5% more of your chips when you die.", costs = { 1500, 4000, 9000 } },
  { id = "ace_in_the_hole", branch = "you", name = "Ace in the Hole", icon = "cheat_ace", x = 52, y = 92,
    desc = "Once a run, survive a killing blow at half HP. Nearby enemies are blasted back.", costs = { 6000 },
    requires = "sleeve_holster" },
  { id = "hidden_holster", branch = "you", name = "Hidden Holster", icon = "cheat_holster2", x = 0, y = 104,
    desc = "A third weapon slot.", costs = { 15000 }, requires = "sleeve_holster",
    requiresWin = 2 }, -- circle 2's boss beaten first (slot 3 is a late-game reward)
  -- blackjack: up and to the left
  { id = "peek", branch = "blackjack", name = "Peek", icon = "cheat_peek", x = -66, y = -16,
    desc = "See the dealer's face-down card.", costs = { 1200 } },
  { id = "marked_deck", branch = "blackjack", name = "Marked Deck", icon = "cheat_marked", x = -122, y = -40,
    desc = "See your next card before you hit.", costs = { 3500 }, requires = "peek" },
  { id = "card_swap", branch = "blackjack", name = "Card Swap", icon = "cheat_swap", x = -150, y = -92,
    desc = "Once a hand, swap one of your cards for the next one in the deck.", costs = { 8000 }, requires = "marked_deck" },
  -- plinko: straight up from the hub (step 7b)
  { id = "magnet", branch = "plinko", name = "Magnet", icon = "cheat_magnet", x = -22, y = -46,
    desc = "The ball drifts toward the spot you aimed at.", costs = { 1500 } },
  { id = "bumper_pegs", branch = "plinko", name = "Bumper Pegs", icon = "cheat_bumper_pegs", x = -48, y = -88,
    desc = "Two extra pegs low on the board kick balls out toward the gold buckets.", costs = { 4000 }, requires = "magnet" },
  { id = "gold_buckets", branch = "plinko", name = "Gold Buckets", icon = "cheat_gold_buckets", x = -4, y = -92,
    desc = "Two more buckets turn gold and pay double.", costs = { 9000 }, requires = "bumper_pegs" },
  { id = "second_ball", branch = "plinko", name = "Second Ball", icon = "cheat_second_ball", x = 40, y = -92,
    desc = "Every ball you buy drops a free second one.", costs = { 18000 }, requires = "gold_buckets" },
  -- slots: up and to the right
  { id = "held_reel", branch = "slots", name = "Held Reel", icon = "cheat_held_reel", x = 52, y = -40,
    desc = "A weapon is guaranteed every 2 spins instead of 3.", costs = { 2000 } },
  { id = "nudge", branch = "slots", name = "Nudge", icon = "cheat_nudge", x = 96, y = -72,
    desc = "A spin that didn't pay a weapon can be nudged into one reroll.", costs = { 5000 }, requires = "held_reel" },
  { id = "extra_reel", branch = "slots", name = "Extra Reel", icon = "cheat_extra_reel", x = 144, y = -100,
    desc = "A fourth reel: every spin also pays 500 chips.", costs = { 10000 }, requires = "nudge" },
  -- roulette: to the right
  { id = "weighted_wheel", branch = "roulette", name = "Weighted Wheel", icon = "cheat_weighted_wheel", x = 62, y = 6,
    desc = "Blessing wedges are wider: +25% a level.", costs = { 1500, 4000, 9000 } },
  { id = "respin", branch = "roulette", name = "Re-spin", icon = "cheat_respin", x = 112, y = -16,
    desc = "Once a run, spin the wheel again before you take the result.", costs = { 6000 }, requires = "weighted_wheel" },
  { id = "rip_curses", branch = "roulette", name = "Rip the Curses", icon = "cheat_rip_curses", x = 160, y = 8,
    desc = "Cold Deck and Lead Boots come off the wheel.", costs = { 12000 }, requires = "respin" },
}
local byId = {}
for _, n in ipairs(nodes) do byId[n.id] = n end
return {
  nodes = nodes, byId = byId,
  deathKeepPerLevel = 0.05,     -- Lined Pockets
  aceHeal = 0.5,                -- Ace in the Hole: the share of max HP you get back
  aceRadius = 140, aceIframes = 2,
  wheelWeightPerLevel = 0.25,   -- Weighted Wheel: a blessing wedge's width, 1 + this a level
}
