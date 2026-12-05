-- The back room's cheat tree (step 7a). Each node: id, branch, name, desc, icon, costs (one per level),
-- requires (a node id that must be bought first), and x, y: its place on the tree screen, from the hub.
-- stub nodes are part 2's branches (plinko, slots, roulette): drawn dark, not for sale yet.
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
    desc = "A third weapon slot.", costs = { 15000 }, requires = "sleeve_holster" },
  -- blackjack: up and to the left
  { id = "peek", branch = "blackjack", name = "Peek", icon = "cheat_peek", x = -66, y = -16,
    desc = "See the dealer's face-down card.", costs = { 1200 } },
  { id = "marked_deck", branch = "blackjack", name = "Marked Deck", icon = "cheat_marked", x = -122, y = -40,
    desc = "See your next card before you hit.", costs = { 3500 }, requires = "peek" },
  { id = "card_swap", branch = "blackjack", name = "Card Swap", icon = "cheat_swap", x = -150, y = -92,
    desc = "Once a hand, swap one of your cards for the next one in the deck.", costs = { 8000 }, requires = "marked_deck" },
  -- part 2: dark stubs for now
  { id = "plinko_stub", branch = "plinko", name = "Plinko", stub = true, x = -20, y = -70 },
  { id = "slots_stub", branch = "slots", name = "Slots", stub = true, x = 56, y = -60 },
  { id = "roulette_stub", branch = "roulette", name = "Roulette", stub = true, x = 92, y = 8 },
}
local byId = {}
for _, n in ipairs(nodes) do byId[n.id] = n end
return {
  nodes = nodes, byId = byId,
  deathKeepPerLevel = 0.05,     -- Lined Pockets
  aceHeal = 0.5,                -- Ace in the Hole: the share of max HP you get back
  aceRadius = 140, aceIframes = 2,
}
