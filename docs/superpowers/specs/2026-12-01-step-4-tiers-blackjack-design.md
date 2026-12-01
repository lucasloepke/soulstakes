# Soulstakes — Step 4 design: enemy tiers, chip denominations, blackjack, casino room

Source: Soulstakes Game Design Doc, build order step 4 ("green, blue, and red tiers with outlines and size
scaling, chip denominations, wagering weapons at blackjack. Test whether the minute-by-minute escalation
feels good"), plus decisions made in conversation on 2026-12-01.

## Intent

Make the 5-minute run escalate the way the design doc describes, and add the second casino table —
blackjack, the one table where you can lose — so the loop has a tense, decision-driven way to raise a
weapon's starting level. Also: a visual pass the user asked for (brighter floor, bigger and more interesting
gambler, an illustrated casino room).

## Goals

1. **Enemy tiers.** Grey (0:00), green (1:00), blue (2:00), red elites (3:00). Each tier has its own outline
   color, size, and stats; each tier has distinct-looking kinds that share its behaviors.

   | Tier | Kinds (sprite size) | HP | Speed | Contact dmg | Other |
   | --- | --- | --- | --- | --- | --- |
   | Grey | imp walker, imp swayer (16px) | 10 | 40 | 10 | |
   | Green | hellhound walker, ghost swayer (20px) | 30 | 55 | 15 | |
   | Blue | skeleton walker, wraith swayer (24px) | 100 | 50 | 20 | |
   | Red | demon walker (32px) | 300 | 35 | 25 | fires one slow bullet at the player every 2.5 s (15 dmg) |

   All tiers keep the existing +15% HP per minute. A per-minute spawn mix brings each tier in at a small
   share that grows while grey thins out; the total spawn rate still rises every minute.
2. **Chip denominations.** Each tier drops chips in its color: grey 1, green 5, blue 25, red 100 (chip value).
   The luck meter fills by chip *tier*, not value: grey +1, green +3, blue +6, red +12.
3. **Blackjack.** Wager a weapon (only the deck of cards exists) plus a chip stake.
   - Stake = 25 × 1.2^(hands played), paid when the hand is dealt. Fresh shuffled 52-card deck every hand.
   - Actions: Hit, Stand, Double (first two cards only: pay the stake again, take exactly one card, stand),
     Surrender (first two cards only: get half the stake back).
   - Dealer draws to 16, stands on all 17s; one hidden card revealed at the end. Naturals resolve right after
     the deal (both natural = push).
   - Win: the weapon starts every run 1 level higher (cap Lv 4). Natural 21: +2. After 3 losses in a row the
     next win gives +2 (pity). Doubling risks more chips but the reward stays +1.
   - Push: stake returned. Loss: stake gone, weapon safe. Surrender: half back, counts as a loss for pity.
   - A weapon already at the cap can't be wagered.
   - Every run starts the deck at its blackjack level.
4. **Casino room.** Main menu becomes Start Run / Casino / Stats / Quit. The casino is a small illustrated
   room: back wall, carpet, flickering candles, the devil watching from a high-roller window, a plinko cabinet
   and a blackjack table. Arrow keys / stick / mouse pick a table (the gambler walks over to it); confirm
   enters it; Back returns to the menu. Both tables' Back returns to the casino.
5. **Visual pass.** Floor tile roughly twice as bright (still dark enough for sprites to pop); menu backdrop
   brighter. Gambler redesigned and slightly bigger: a 20×22 pixel map drawn at 2× (40×44 on screen) — wide
   hat with a red band, long dark coat with gold trim, pale face with red eyes, red scarf, a fan of cards in
   hand. Player hitbox grows from 6 to 8 px.

## Non-goals

Boss, slots, gold chips, double or nothing, roulette (step 5); chests, passives beyond the two, maps (step 6);
back room and peeking (step 7). Blackjack splits and insurance (decided against).

## Decisions and why

| Decision | Why |
| --- | --- |
| Peeking replaces "see which cards are left" in the cheat tree | Simpler; lets blackjack shuffle fresh every hand |
| Hit / Stand / Double / Surrender; no split, no insurance | Real decisions without slowing the table; insurance is a bad side bet, surrender is the "get out" the user wanted |
| Luck meter fills by tier, not chip value | A red chip worth 100 would hand out a dozen card picks at once |
| New placeholder sprites per kind at true size | Tiers must read at a glance; non-integer scaling blurs pixel art |
| Casino screen instead of more main-menu items | Room for slots and the back room later; cheap stand-in for the doc's illustrated casino floor |

## Left to the builder

All numbers are starting points; tune in playtesting. Pixel-map designs for new sprites.
