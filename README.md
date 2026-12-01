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

## Debug keys

(Added in Task 10.)

## Dev screenshots

`love . --scene <name> --shot <seconds> <file.png> [--keys k1,k2]` starts in a scene, presses keys,
saves a screenshot to the save directory and quits.
