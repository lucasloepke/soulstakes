-- Weapons: base stats at level 1, and path[n] applied on reaching level n (2..8). In a path step,
-- count / pierce / bounces add; damageMult / cooldownMult / radiusMult add to a multiplier that starts at 1.
-- evolution: what the weapon becomes at max level with its partner passive owned, when a chest opens
-- (set: fields replaced on the computed weapon; mult: fields multiplied).
-- `order` is the display order; the deck is unlocked from the start, the rest come from the slots.
return {
  order = { "deck", "dice", "coin", "aura" },
  deck = {
    name = "Deck of Cards", icon = "icon_deck", symbol = "card",
    desc = "Throws a fan of cards at the nearest enemy.",
    short = "Fans of cards",
    base = { count = 1, damage = 10, cooldown = 0.8, speed = 220, spread = 30, lifetime = 1.2, pierce = 0, size = 1 },
    path = {
      [2] = { count = 1 }, [3] = { damageMult = 0.25 }, [4] = { count = 1 }, [5] = { cooldownMult = -0.15 },
      [6] = { pierce = 1 }, [7] = { count = 1 }, [8] = { pierce = 1, count = 1 },
    },
    pathText = { [2] = "+1 card", [3] = "+25% damage", [4] = "+1 card", [5] = "-15% cooldown",
      [6] = "Cards pierce +1", [7] = "+1 card", [8] = "+1 card, pierce +1" },
    maxLevel = 8,
    evolution = { passive = "sleight_of_hand", name = "Stacked Deck", icon = "icon_stacked_deck",
      desc = "A full ring of piercing cards every volley, thrown harder and faster.", set = { ring = 12, pierce = 5 },
      mult = { damage = 2, cooldown = 0.7 } }, -- only one card of the ring reaches a single target
  },
  dice = {
    name = "Dice Bombs", icon = "icon_dice", symbol = "die",
    desc = "Lobs dice that explode for 1 to 6 times their damage.",
    short = "Exploding dice",
    base = { count = 1, damage = 6, cooldown = 1.25, radius = 30, flight = 0.45, range = 200, size = 1 },
    path = {
      [2] = { count = 1 }, [3] = { damageMult = 0.25 }, [4] = { radiusMult = 0.25 }, [5] = { cooldownMult = -0.15 },
      [6] = { count = 1 }, [7] = { damageMult = 0.25 }, [8] = { count = 1, radiusMult = 0.25 },
    },
    pathText = { [2] = "+1 die", [3] = "+25% damage", [4] = "+25% blast size", [5] = "-15% cooldown",
      [6] = "+1 die", [7] = "+25% damage", [8] = "+1 die, +25% blast size" },
    maxLevel = 8,
    evolution = { passive = "weighted_felt", name = "Snake Eyes", icon = "icon_snake_eyes",
      desc = "Dice roll 4 to 6, and every blast splits in two.",
      set = { minRoll = 4, splits = 2, splitDelay = 0.15, splitDist = 20, splitScale = 0.5 } },
  },
  coin = {
    name = "Lucky Coin", icon = "icon_coin", symbol = "coin",
    desc = "A coin that ricochets between enemies; 1 in 4 hits flip for double damage.",
    short = "A ricocheting coin",
    base = { count = 1, damage = 7, cooldown = 1.25, speed = 260, bounces = 2, bounceRange = 110, flip = 0.25, lifetime = 1.5, size = 1 },
    path = {
      [2] = { bounces = 1 }, [3] = { damageMult = 0.25 }, [4] = { count = 1 }, [5] = { cooldownMult = -0.15 },
      [6] = { bounces = 2 }, [7] = { damageMult = 0.3 }, [8] = { count = 1, bounces = 1 },
    },
    pathText = { [2] = "+1 bounce", [3] = "+25% damage", [4] = "+1 coin", [5] = "-15% cooldown",
      [6] = "+2 bounces", [7] = "+30% damage", [8] = "+1 coin, +1 bounce" },
    maxLevel = 8,
    evolution = { passive = "lucky_streak", name = "Double Eagle", icon = "icon_double_eagle",
      desc = "Half of all hits flip, and coins bounce until they fade.", set = { flip = 0.5, lifetime = 2.5, endless = true } },
  },
  aura = {
    name = "Roulette Aura", icon = "icon_aura", symbol = "wheel",
    desc = "Chips spin around you; each hit doubles, knocks back, or slows.",
    short = "Chips orbit you",
    base = { count = 3, damage = 13, radius = 88, spin = 3.0, hitEvery = 0.5, size = 1 },
    path = {
      [2] = { count = 1 }, [3] = { damageMult = 0.25 }, [4] = { radiusMult = 0.2 }, [5] = { count = 1 },
      [6] = { damageMult = 0.25 }, [7] = { count = 1 }, [8] = { count = 1, radiusMult = 0.2 },
    },
    pathText = { [2] = "+1 chip", [3] = "+25% damage", [4] = "+20% ring size", [5] = "+1 chip",
      [6] = "+25% damage", [7] = "+1 chip", [8] = "+1 chip, +20% ring size" },
    maxLevel = 8,
    evolution = { passive = "comp_drinks", name = "Wheel of Fortune", icon = "icon_wheel",
      desc = "A second ring of chips orbits inside, turning the other way; hits can heal you.",
      set = { inner = 0.5, healChance = 0.05, heal = 1 }, mult = { spin = 1.5 } },
  },
}
