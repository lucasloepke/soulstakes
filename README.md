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

- Run: WASD / arrows / gamepad left stick to move. Everything fires automatically. Esc / Start pauses.
- Menus: Up/Down to move, Enter / Space / gamepad A / click to choose, Esc / gamepad B to go back.
- Plinko: Left/Right or the mouse to aim, Enter or click the board to drop a ball.
- F11 or Alt+Enter toggles fullscreen.

## Debug keys

| Key | Effect |
| --- | --- |
| F1 | God mode (player takes no damage) |
| F2 | Cycle time scale 1 → 2 → 4 → 0.25 → 1 (run only) |
| F3 | +1000 chips to the save |
| F4 | Skip the run timer to 4:50 |
| F5 | Overlay: FPS, enemies, cards, chips on the ground |
| F12 | Reset save to defaults (press twice within 2 s) |

## Milestone 1 check

Play 10 full runs. If run plus plinko isn't fun yet, fix that before adding anything else.
All tuning numbers live in `data/` (weapons, enemies and spawn curve, deal, plinko physics and prices).

## Dev screenshots

`love . --scene <name> --shot <seconds> <file.png> [--keys k1,k2] [--stress N]` starts in a scene,
presses keys, saves a screenshot to the save directory and quits. `--stress N` spawns N imps at run start.
`love . --scene gallery` shows every sprite.
