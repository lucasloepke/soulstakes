# Soulstakes

Run-based bullet heaven where you cheat the devil's casino to win back your soul. Love2D (Lua).

## Setup (macOS)

- Love 11.5: download `love-11.5-macos.zip` from https://github.com/love2d/love/releases/tag/11.5 and move
  `love.app` to `/Applications` (Homebrew's cask is disabled). Open it once from Finder so macOS allows it.
- Tests: `brew install luajit`

Handy alias: `alias love=/Applications/love.app/Contents/MacOS/love`

## Run

```bash
/Applications/love.app/Contents/MacOS/love .
```

## Test

```bash
luajit tests/run.lua
```

Pure game logic (`src/core`, `src/game`, `src/plinko/board.lua`, `data/`) never touches `love`, so it tests headless.

## Controls

- Run: WASD / arrows / gamepad left stick to move. Weapons fire on their own; Options > Aim style picks where:
  Movement (default: the way you last moved, shown by a gold chevron), Mouse (toward the cursor, which becomes a
  crosshair) or Auto (the nearest enemy). R / gamepad Y cycles the aim style mid-run. Esc / Start pauses; the
  pause menu has Options too.
  Walk into crates, urns and coffins to smash them. Stand in a vault's ring for 8 s to open it.
  Next to a cursed slot machine, Enter / gamepad A pays from this run's chips for a buff (or a curse).
  Two lairs hold a sleeping guardian; they open at 1:30 and 3:00. Walk into the candle ring to wake it; from
  then on it hunts you. Beat it for a chest: walk over it and a slot reel spins
  for 1, 3 or 5 free level-ups (Enter skips to the result, then to the end; Enter again takes them).
  Edge arrows point to the vault (gold), open lairs and chests (purple), slot machines you can afford (green)
  and the boss (red).
- Menus: Up/Down to move, Enter / Space / gamepad A / click to choose, Esc / gamepad B to go back.
- Casino: Left/Right or the mouse to pick a table, Enter or click to sit down, Esc to leave.
- Plinko: Left/Right or the mouse to aim, Enter or click the board to drop a ball.
- Blackjack: Deal, then Hit / Stand / Double / Surrender. A win makes your weapon start every run
  one level higher (max Lv 4); a natural 21 gives +2; after 3 losses in a row the next win gives +2.
- Slots: Spin costs 1 gold chip (beat the boss for one). Three of a kind wins a weapon, two of a charm wins
  that relic, two sevens a roulette wedge, two chips pay chips. A weapon is guaranteed on the 3rd spin without one.
- Start Run asks which weapon to start with once you've won a second one. Blackjack upgrades the selected
  weapon; "Switch weapon" changes it.
- F11 or Alt+Enter toggles fullscreen. M mutes / unmutes. Options (main menu or pause menu) sets music and sound volume, fullscreen and the aim style.

## Debug keys

| Key | Effect |
| --- | --- |
| F1 | God mode (player takes no damage) |
| F2 | Cycle time scale 1 → 2 → 4 → 0.25 → 1 (run only) |
| F3 | +1000 chips to the save |
| F4 | Skip the run timer to 4:50; during the boss fight, drop the boss to 1 HP |
| F5 | Overlay: FPS, enemies, weapon shots, chips on the ground |
| F6 | Force a level-up (run only) |
| F7 | Force the next roulette wedge (cycles; last step is random again) |
| F12 | Reset save to defaults (press twice within 2 s) |

## Milestone 1 check

Play 10 full runs. If run plus plinko isn't fun yet, fix that before adding anything else.
All tuning numbers live in `data/`: enemy tiers, kinds, per-minute spawn mix and chip values in
`data/enemies.lua`; blackjack stakes and caps in `data/blackjack.lua`; plinko physics and prices in
`data/plinko.lua`; weapons, passives and the deal in `data/weapons.lua`, `data/passives.lua`, `data/balance.lua`;
the boss in `data/boss.lua`; the lair guardians' patterns and drops in `data/lairs.lua` (their HP and speed in
`data/enemies.lua`, lair timing and chest odds in `data/arena.lua`); the roulette wheel in `data/roulette.lua`; slots odds in `data/slots.lua`; relics in `data/relics.lua`; the arena
(size, landmarks, breakables and drops, vaults, cursed slot buffs and curses) in `data/arena.lua`.

## Art

- Any PNG in `assets/sprites/` is loaded under its file name, and replaces the placeholder sprite of
  the same name (e.g. `imp.png`). The hero is `player.png`, 32x32 facing right, drawn at 1.5x in a run and 2x
  in the casino and menu (`player.SCALE`, `SHOW_SCALE` in `src/run/player.lua`); a `player_left.png` would be used instead of the mirror. Placeholders still waiting for real art include `pit_boss`,
  `slots_cabinet`, the weapon icons (`icon_dice`, `icon_coin`, `icon_aura`), the reel symbols (`sym_*`) and relics (`relic_*`).
- The UI kit (buttons, panel, ring, bar) comes from `assets/art/ui_sheet.png`; `python3 tools/split_ui.py`
  cuts it into `assets/sprites/ui_*.png`. Buttons and panels are drawn nine-sliced (`src/ui/nine.lua`,
  `src/ui/button.lua`), so they fit any size.
- Arena tiles and props (`arena_*`, `pickup_*`) are generated from the palette by
  `python3 tools/gen_arena_art.py` (pass a path to also write a 4x contact sheet). Replace any of them with
  a hand-made PNG of the same name.
- The devil comes from `assets/art/devil_sheet.png`. Split a sheet of separate pieces into one PNG each:
  `python3 tools/split_sheet.py assets/art/devil_sheet.png assets/sprites devil_face devil_hand_left devil_hand_right`
  (largest piece first, then left to right). Where the pieces sit relative to the face is in `data/devil.lua`.

## Dev screenshots

`love . --scene <name> --shot <seconds> <file.png> [--keys k1,k2] [--stress N]` starts in a scene,
presses keys, saves a screenshot to the save directory and quits. `--stress N` spawns N imps at run start; `--wedge <id>` forces the roulette wedge (ids in `data/roulette.lua`).
`--at x,y` starts the run at an arena position (`--at slot` next to a cursed slot machine, `--at vault` in the
first vault, which then appears at 0:01, `--at lair` next to lair 1 opened at 0:01, `--at lairfight` inside it,
`--at lairchest` on its chest); `--haul N` starts with N chips; `--aim auto|movement|mouse` sets this run's aim
style without saving it; `--mouse x,y` puts the cursor at that spot on the 640x360 screen once the keys are done.
`love . --scene gallery` shows every sprite.
