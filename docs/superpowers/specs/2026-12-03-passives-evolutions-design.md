# Step 6c — Passives and weapon evolutions

A run gets a real build: five passive slots from the start, eight passives to choose from, and an evolution
for every weapon, the way Vampire Survivors does it. Weapons and passives look different on the level-up cards
and in the loadout. Extra weapon slots appear locked, as the thing players work toward (the back room, step 7).

## Why

- The run has nothing to choose after the weapon and one passive are maxed (12 picks). After that every level-up
  pauses the game for Small Fortune, Stiff Drink or Big Fortune. Five slots of eight passives give 25 more real
  picks and a build to plan.
- An evolution is a goal inside a run, and a power spike that may answer the late-run flood (see
  `docs/superpowers/backlog/balancing.md`). Balance is checked after this step, not tuned inside it.
- Showing empty and locked slots tells players what they're working toward.

## Decided with the user

- Evolutions work like Vampire Survivors': each weapon pairs with one passive; the weapon evolves when it is
  maxed, its passive is owned, and a chest is opened.
- **5 passive slots, all open from the start of every run.** Each passive still maxes at level 5.
- **Weapon slots are the coveted unlock**: 3 at most for now. A run still has one weapon in 6c; the other two
  slots show locked. They open in the back room (step 7).
- Weapon and passive cards are told apart at a glance (different borders), and the loadout shows weapons and
  passives in separate rows with their empty and locked slots.

## Approaches

- **Evolution from a chest, VS style (picked by the user).** Max the weapon, own its partner passive, open a
  chest. Chests already exist (the lair guardians, 6b), so the reward has a place and a moment.
- Evolution as a level-up card once the conditions are met. Rejected: no moment, and it competes with passives
  for one of three card spots.
- Evolution bought in the casino between runs. Rejected: takes the build out of the run.

## Passives

Eight passives. Each levels 1 → 5. "Pairs with" marks the evolution partner; the rest are general.

| Passive | id | Per level | Stat | Pairs with |
| --- | --- | --- | --- | --- |
| Sleight of Hand (exists) | `sleight_of_hand` | +8% fire rate | fireRate | Deck of Cards |
| Weighted Felt | `weighted_felt` | +10% area (blast size, ring size, card size) | area | Dice Bombs |
| Lucky Streak | `lucky_streak` | +5% chance a hit deals double damage | crit | Lucky Coin |
| Comp Drinks | `comp_drinks` | heal 0.2 HP per second | regen | Roulette Aura |
| Loaded Pockets (exists) | `loaded_pockets` | +25% chip magnet | magnet | — |
| House Edge | `house_edge` | +8% damage | damage | — |
| Bouncer's Vest | `bouncers_vest` | 1 less damage from every hit (never below 1) | armor | — |
| Soft Shoes | `soft_shoes` | +6% move speed | speed | — |

New stats (in `src/game/stats.lua`, starting at 0): `critChance` (a hit deals double damage on a roll; the Lucky
Coin's own 25% flip is a separate roll), `regen` (HP per second, never above max HP) and `armor` (subtracted from
each hit taken, minimum 1). Passive `area`, `damage` and `speed` add to the same sums as plinko upgrades and relics.

My calls on the details:
- A hit that wins both the crit roll and the coin's flip deals double damage once, not four times.
- Armor applies to every hit the player takes: contact, enemy shots, and boss and guardian bullets.
- Regen ticks only while run time passes (not while a card pick, chest or the pause menu is open).

## The deal (level-up cards)

- Candidates: the run's weapon while it can level, every owned passive below level 5, and every passive not yet
  owned while a passive slot is free.
- **The weapon card is always one of the three while the weapon can level** (my call: with eight passives in
  the pool a random draw would often hide it, and the evolution depends on maxing it). The other two are drawn
  at random from the passive candidates.
- Fallback cards (Small Fortune, Stiff Drink, Big Fortune) only fill spots when fewer than three candidates are
  left, as today.
- Evolutions never appear as cards; they come from chests.

### Card look

- **Weapon cards**: gold border, and a small "WEAPON" tag at the top.
- **Passive cards**: purple border (palette `P`/`p`), and a "PASSIVE" tag.
- **A passive that pairs with the run's weapon** shows that weapon's icon in a corner of the card, so the player
  can see the evolution coming. Once the passive is owned, its later cards still show it.
- Fallback cards keep their current look.

## Evolutions

A weapon evolves when all three hold: it is at its max level (8), its partner passive is owned at any level, and
a chest is opened. The evolution replaces the weapon in its slot (same slot, new name, icon and behaviour). An
evolved weapon no longer levels, so its card leaves the deal.

| Weapon | Partner | Evolution | Behaviour (starting numbers; balance comes later) |
| --- | --- | --- | --- |
| Deck of Cards | Sleight of Hand | **Stacked Deck** | Each volley throws a full ring of 12 cards, evenly spaced and turned with the aim. Cards pierce 5. Damage and cooldown as Lv 8. |
| Dice Bombs | Weighted Felt | **Snake Eyes** | Dice roll 4–6 instead of 1–6. 0.15 s after each blast, two blasts of half the radius and half the damage go off 20 px away at random angles. |
| Lucky Coin | Lucky Streak | **Double Eagle** | Every hit is a flip (double damage). Coins keep bouncing to the nearest enemy in range until their lifetime (raised to 2.5 s) runs out. |
| Roulette Aura | Comp Drinks | **Wheel of Fortune** | An inner orbit (the user's call, like Halls of Torment): a second ring of as many chips at half the radius, turning the other way; each ring has its own hit timers. Spin ×1.5. Each hit has a 5% chance to heal 1 HP. |

Each evolution lives in `data/weapons.lua` under its weapon as `evolution = { name, icon, passive, ... }` with
its numbers, so later tuning stays in data.

### The chest

- When the run's weapon can evolve, the chest's first line is the evolution: "Deck of Cards → STACKED DECK",
  with its own landing: the new icon, light rays, a gold flash and a bigger sound than a 5-chip jackpot.
- The chest then rolls 1 / 3 / 5 level-ups as today, for everything else. The evolution doesn't use up one of them.
- If the weapon is maxed but the partner passive isn't owned, the chest is a normal chest.

When it's reachable: a run has two chests, the lair guardians' (lairs open at 1:30 and 3:00). Maxing the weapon
from Lv 1 takes 7 picks (119 XP at today's numbers). A player who takes the weapon card each time, which is
always offered, gets there around 2:30, so the second guardian's chest is the usual evolution moment. A player
who beats the second guardian before evolving can't evolve that run; that's the cost of the choice. The
balancing pass re-checks this timing.

## Loadout (HUD, bottom-left)

Two rows replace the single row. The weapon row sits above the passive row.

```
 WEAPONS   [Deck 8]  [ 🔒 ]  [ 🔒 ]
 PASSIVES  [SoH 3] [Felt 1] [    ] [    ] [    ]
```

- **Weapon row**: 3 slots with gold frames. Slot 1 holds the run's weapon; slots 2 and 3 are dark, with a
  padlock, until the back room unlocks them (step 7).
- **Passive row**: 5 slots with purple frames. Empty slots are dim frames; owned passives show their icon and
  level.
- An **evolved weapon** shows its own icon, a slow gold glow behind it, and "EVO" in place of the level number.
- The picked card flies to the slot it fills (the weapon slot, or the passive's slot), and that slot flashes, as
  the single slot does now.
- The pause menu's loadout (`src/run/pause.lua`) uses the same two rows.
- No text labels in the HUD itself (the frame colours carry it); the sketch's labels are for this doc.

## Art

New 16×16 icons, drawn as pixel maps in `data/sprites.lua` like `icon_deck` and `icon_sleight`:
- the six new passives: `icon_felt`, `icon_streak`, `icon_drinks`, `icon_edge`, `icon_vest`, `icon_shoes`
- the four evolutions: `icon_stacked_deck`, `icon_snake_eyes`, `icon_double_eagle`, `icon_wheel`
- a padlock: `icon_lock`

Evolved weapons may need new projectile art (a darker card back for the Stacked Deck, for example): the
builder's call, using existing sprites where they read fine.

## Goals, non-goals, anti-goals

- Goals: a build to plan inside every run; one evolution per run within reach of a player who goes for it;
  weapons and passives told apart at a glance; locked weapon slots visible.
- Non-goals: more than one weapon per run (step 7); balancing the run (after this step, from the balancing
  backlog); unlocking passive slots (all five are open); evolutions that need two passives.
- Anti-goals: an evolution a player can't work toward because its passive rarely shows up (the partner must come
  up in ordinary play); level-up screens that only offer filler while slots are still open.

## Left to the builder

- Exact card tag and border pixels, the padlock and icon designs, and the evolution landing's effects.
- How each evolution's behaviour is implemented in its weapon runtime (`src/run/weapons/*.lua`), keeping the
  numbers in `data/weapons.lua`.
- Tests for: the deal's candidates and the always-offered weapon card; the evolution condition (all three
  parts, and each missing); the chest's evolution line; the new stats (crit, regen, armor); the loadout's slot
  layout.
