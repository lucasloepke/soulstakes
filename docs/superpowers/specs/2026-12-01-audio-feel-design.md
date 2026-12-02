# Soulstakes — Audio and feel design (before step 5)

User request (2026-12-01): add sounds ("basic chip stuff"), music, make the game feel tactile with meaningful
buttons, and rework the main character to look like a hero rather than chunky.

## Intent

Every action should answer back. Chips clink, buttons click, wins land with weight, and a dark chiptune score
sets the mood. Placeholder-grade like the sprites, but consistent and easy to tune.

## Goals

1. **Synthesized audio, no asset files.** Square / triangle / noise voices with ADSR envelopes and pitch slides,
   rendered into Love SoundData at startup. Sound effects are a data table (`data/sfx.lua`); music is note
   patterns (`data/music.lua`).
2. **Sound effects:**
   - chips: pickup clink whose pitch rises while chaining pickups; heavier clinks for green, blue, red;
   - UI: hover tick, press click, disabled thunk, back;
   - run: card throw, enemy hit, enemy death pop, player hurt, elite shot, deal opens, card picked, run won and
     run lost stings;
   - plinko: peg tick (varied pitch), bucket land, edge-bucket fanfare;
   - blackjack: card deal/flip, chips bet, win / blackjack / push / lose stings.
3. **Music: dark chiptune, two loops.** Menus and casino: a moody minor-key arpeggio over a slow bass. Runs: the
   same progression, faster and driving, with noise drums. Crossfade on scene changes; duck briefly under big
   stings.
4. **Tactile feel:** chip counters tick toward their new value with clinks; buttons click on hover and press,
   disabled buttons thunk; big wins (edge plinko buckets, blackjack win or natural) get a short freeze-frame and
   screen shake.
5. **Options:** main menu gains **Options** with Music volume, SFX volume, Fullscreen (left/right to change),
   saved to the save file. **M** toggles mute anywhere.
6. **Hero sprite:** 20×24 map at 2× (40×48): taller and lean, broad shoulders, narrow waist, tall hat with a gold
   band, flowing red scarf, long duster split at the back, a card raised between two fingers.

## Non-goals

Recorded or licensed audio; per-enemy sounds; boss music (step 5); a full juice pass (design doc step 9).

## Approaches

Only sensible approach: synthesize at startup in Lua. Pre-rendered WAVs would add binary files and a generation
script without sounding better at this stage; licensed packs need downloads and licence checks.

## Left to the builder

Exact sound recipes and the melodies, within the structure above; all levels tuned by ear.
