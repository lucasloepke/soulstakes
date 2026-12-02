# Step 5a — Roulette spin, the Pit Boss, gold chip, double or nothing

Every run gets an opening gamble and a climax. Slots, new weapons, starting-weapon choice and relics are
step 5b: the slots' prizes (weapons, relics, wedges) don't exist yet, so a slots table now would pay nothing.

## Approaches

- **5a then 5b (picked).** Boss, gold chip, bet and roulette first; slots once there are prizes to win.
- All of step 5 at once, with stand-in slot prizes. Rejected: the slots would be rebuilt when real prizes land.
- Slots first. Rejected: gold chips only come from the boss, so slots need the boss anyway.

## Run flow

`spin → fight (0:00–5:00) → offer → boss → victory → run end`

1. **Roulette spin (0:00).** Before the clock starts, a 12-wedge wheel spins (~3 s, ease-out, ticks per wedge).
   A press skips to the result; a press after landing starts the run. The modifier lasts one run.
   Wheel: 7 blessings, 3 blessing-and-curse pairs, 2 curses (curses are the green wedges, like a zero).
   Pure logic in `src/game/roulette.lua`; wedges in `data/roulette.lua`; stats apply the modifier.
2. **Offer (5:00).** The world freezes; the devil (head + hands art) offers double or nothing on the haul.
   "Take the bet" / "Keep my chips". 0.5 s input grace.
3. **Boss.** The swarm clears in a puff (no chips), then a slow trickle of grey/green enemies. The Pit Boss
   (2500 HP, slow walker, contact damage) fires three patterns: an even ring, an aimed fan, and, below 50% HP,
   a two-arm spiral. HP bar at the top; the clock shows BOSS. Pure pattern logic in `src/game/boss_patterns.lua`.
4. **Victory.** Boss death: freeze + shake, remaining enemies and bullets clear, a chip burst plus one gold chip
   drop and get vacuumed to the player. The run ends ~1.5 s after the gold chip is collected.

## Settlement

| Outcome | Kept |
| --- | --- |
| Die before 5:00, or during the boss without the bet | 50% of the haul |
| Beat the boss, no bet | haul + 1 gold chip |
| Beat the boss, bet taken | 2 × haul + 1 gold chip |
| Die during the boss, bet taken | nothing |

Gold chips are saved (`save.goldChips`) and shown on the run end; the slots (5b) will spend them.

## Debug

F4 jumps to 10 s before the boss, or drops the boss to 1 HP during the fight. F7 cycles a forced roulette wedge.
`--wedge <id>` forces one for dev screenshots.

## Left to the builder

Boss art is a placeholder pixel map (`pit_boss`, 64×64) that a PNG in `assets/sprites/` can replace. Pattern
numbers live in `data/boss.lua` for tuning. No dedicated boss music yet.
