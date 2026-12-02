# Step 5b — Slots, three new weapons, starting-weapon choice, relics

Gold chips from the boss (5a) get somewhere to go. The slots are the jackpot table: they unlock weapons,
pay relics and new roulette wedges, and always pay something.

## Approaches

- **Doc-faithful, one weapon slot (picked).** Runs still hold one weapon. New weapons join your pool and you
  pick one before a run. More slots come with the back room (a later step).
- Give everyone extra weapon slots now. Rejected: it pre-empts the back room's most valuable cheat.
- Ship only the slots, weapons later. Rejected: the slots' main prize would be empty.

## Weapons (each levels 1–8 in a run, like the deck)

| Weapon | Behaviour | Level path highlights |
| --- | --- | --- |
| Deck of cards | Fan of cards at the nearest enemy (unchanged) | more cards, pierce |
| Dice bombs | Lobs a die at a nearby enemy; it lands and explodes for 1–6 × base damage in a radius | more dice, bigger blast |
| Lucky coin | Flies at the nearest enemy and ricochets to the next; each hit has a 25% flip for double damage | more bounces, more coins |
| Roulette aura | Chips orbit you; each hit procs double damage, a knockback, or a slow | more chips, wider ring |

Weapons are data (`data/weapons.lua`) plus one runtime module each (`src/run/weapons/`). Pure pieces
(dice roll and blast, coin target and flip, aura positions and proc) are unit-tested.

## Starting weapon

Start Run opens a weapon picker once more than one weapon is unlocked. Locked weapons show as "?".
The choice is remembered. Blackjack upgrades the selected weapon and can switch between unlocked ones.

## Slots (third casino table)

1 gold chip per spin. Outcome is decided first, then the reels are arranged to show it.

| Result | Reels | Chance |
| --- | --- | --- |
| New weapon (a random locked one) | three of its symbol | 30%; guaranteed on the 3rd spin without one |
| Relic | two of that relic's icon | 50% of the rest |
| New roulette wedge (while any are locked) | two sevens | 20% of the rest, else a relic |
| Chips (500) | two chips | 30% of the rest |
| Jackpot (2000 chips), once every weapon is unlocked | three chips | replaces the weapon result |

## Relics

Small permanent stacking bonuses kept in the save: Rabbit's Foot +5% speed, Horseshoe +10% magnet,
Four-Leaf Clover +5% chip drops, Hip Flask +10 max HP, Marked Card +5% damage, Pocket Watch +5% fire rate.
They feed the same stat sums as plinko upgrades. The stats screen lists them.

## New roulette wedges (locked until the slots pay them)

Midas (×2.5 chips), Card Shark (+40% fire rate), Lucky Seven (+77 max HP), Hellhound Pace (+40% speed).

## Left to the builder

All new sprites are placeholder pixel maps. Numbers live in `data/weapons.lua`, `data/slots.lua`,
`data/relics.lua`. Weapon balance is unplaytested.
