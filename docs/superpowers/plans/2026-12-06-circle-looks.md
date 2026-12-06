# Circle Looks Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The Velvet Room and the Buffet each get their own floor, wall, light and drifting air; the Pit stays as is.

**Architecture:** A generator draws the new tiles from the palette. Each circle's `look.art` in `data/circles.lua`
names its tiles, light colors and ambient effects; `arena_view` and the darkness read it, and a new pure
`src/fx/ambient.lua` draws petals, steam and flies. A look without `art` draws exactly as today.

**Tech Stack:** Lua (LuaJIT), Love2D; Python 3 for art (`tools/pngio.py`); tests `luajit tests/run.lua [filter]`.

**Spec:** `docs/superpowers/specs/2026-12-06-circle-looks-design.md`

## Global Constraints

- No gameplay or balance change; the arena size and the border's position are unchanged.
- Tile sizes: floor 32×32; wall strip 160×32 (floor side at the bottom); corner 32×32 (floor sides bottom and right);
  beyond 128×128 seamless.
- Pixel art uses `data/palette.lua` colors only; light colors, tints and glows are free.
- The darkness amount stays 0.72; only its tint changes.
- Enemies, bullets, chips and pickups must stay easy to see on every floor.
- The spike branch `spike/velvet-room` is a source to copy from, never merged.

## Review Focus

1. A look without `art` (the Pit) → flagstones, rock, lava pulse, orange glow, warm candles, default darkness, no
   ambient (Task 2 test `the_pit_draws_as_before`, Task 3 test `no_ambient_makes_nothing`).
2. Bone-white bullets and skeletons over the Buffet's light squares → still readable (Task 4 screenshot with enemies;
   squares drop to `g` if not).
3. A long run (minutes) → ambient particle counts hold steady and stay on screen (Task 3 test
   `ambient_counts_hold_over_minutes`).
4. A camera jump (respawn, dev `--at`) → petals don't streak or bunch (Task 3: parallax uses the camera delta,
   clamped; test `a_camera_jump_doesnt_fling_petals`).
5. A sprite name in `art` that doesn't exist → caught by test, not at run time (Task 2 test
   `every_circle_art_sprite_exists`).

---

### Task 1: The tile generator and the art

**Files:** Create `tools/gen_circle_art.py`, `assets/sprites/velvet_*.png`, `assets/sprites/buffet_*.png`;
Test `tests/test_circle_art.lua`

**Interfaces:**
- Produces sprite names: `velvet_floor_1..4`, `velvet_wall`, `velvet_corner`, `velvet_beyond`, `buffet_floor_1..4`,
  `buffet_wall`, `buffet_corner`, `buffet_beyond`.

- [ ] **Step 1: Write the failing test** `the_circle_tiles_exist_at_their_sizes`: for each name above, open
  `assets/sprites/<name>.png`, read width/height from the PNG header (bytes 17–24, big-endian), and assert:
  floors 32×32, walls 160×32, corners 32×32, beyonds 128×128.
- [ ] **Step 2: Run** `luajit tests/run.lua circle_art` — expected: FAIL (files missing).
- [ ] **Step 3: Implement** `tools/gen_circle_art.py`: port the Velvet Room functions from
  `git show spike/velvet-room:tools/spike_gen_velvet.py` (floor, tufted wall and corner, beyond; rename `edge`→`wall`,
  `haze`→`beyond`); add the Buffet: 16 px checks `k`/`d` against `G`/`g` (dulled), stains `n`/`N`/`o` on some tiles;
  kitchen-tile wall (8 px `G`/`g` squares, `d` grout, a few stain streaks down) over a counter edge (`N`/`n` wood, a
  `g`/`G` steel lip, `k` last row); near-black beyond. Run it: `python3 tools/gen_circle_art.py`.
- [ ] **Step 4: Run** `luajit tests/run.lua` — expected: all pass.
- [ ] **Step 5: Commit** `art(9): the Velvet Room's and the Buffet's tiles, generated from the palette`

### Task 2: Looks drive the floor, wall and light

**Files:** Modify `data/circles.lua` (circles 2 and 3 `look`), `src/run/arena_view.lua`, `src/scenes/run.lua:709`;
Test `tests/test_circle_art.lua`

**Interfaces:**
- Consumes: Task 1's sprite names.
- Produces: `look.art = { floors = {names}, wall, corner, beyond, wallGlow = {r,g,b}, candle = {r,g,b,a}, dark = {r,g,b},
  ambient = {kinds} }`; `view.floorName(ix, iy) -> string`; `view.look() -> look`.

- [ ] **Step 1: Write the failing tests**
  - `every_circle_art_sprite_exists`: for each circle with `look.art`, every name in `floors`, `wall`, `corner`,
    `beyond` has a PNG; `wallGlow`, `candle`, `dark` are present; `look.floor` and `look.edge` are `{1,1,1}`.
  - `the_pit_draws_as_before`: `circles.get(1).look.art == nil`; after `view.setLook(circles.get(1).look)`,
    `view.floorName(ix, iy)` matches `^arena_floor_%d+$` for a 10×10 block of cells.
  - `a_circle_floor_uses_only_its_tiles`: with circle 2's look, every `floorName` in a 20×20 block is one of its
    `floors`, and calling twice gives the same name per cell.
- [ ] **Step 2: Run** `luajit tests/run.lua circle_art` — expected: FAIL (`floorName` nil, no `art`).
- [ ] **Step 3: Implement.** Circle 2 `art`: the four velvet floors weighted `{1,1,4,2,3}`, wall/corner/beyond, `wallGlow
  {0.6,0.15,0.35}`, `candle {1,0.4,0.7,0.18}`, `dark {0.07,0.01,0.06}`, `ambient {"petals"}`. Circle 3: buffet tiles,
  `wallGlow {0.35,0.45,0.1}`, `candle {0.85,0.95,0.35,0.16}`, `dark {0.03,0.05,0.01}`, `ambient {"steam","flies"}`.
  `arena_view`: `floorName`; the border pass uses `wall`/`corner`/`beyond` (no pulse, `wallGlow` at 0.6× the lava
  glow's strength) when `art`; candelabra glow from `candle`. `run.lua`: pass `look.art.dark` to `darkness.draw`.
- [ ] **Step 4: Run** `luajit tests/run.lua` — expected: all pass.
- [ ] **Step 5: Commit** `feat(9): each circle's look picks its floor, wall, light and darkness`

### Task 3: Petals, steam and flies

**Files:** Create `src/fx/ambient.lua`; Modify `src/scenes/run.lua` (create on enter, update, draw after darkness);
Test `tests/test_ambient.lua`

**Interfaces:**
- Consumes: `look.art.ambient` from Task 2.
- Produces: `ambient.new(kinds|nil, seed) -> a`; `ambient.update(a, dt, camDX, camDY)`; `ambient.draw(a)`;
  `ambient.count(a) -> integer` (live particles; test helper).

- [ ] **Step 1: Write the failing tests**
  - `no_ambient_makes_nothing`: `count(new(nil, 1)) == 0` and `count(new({}, 1)) == 0` after 10 s of updates.
  - `petals_drift_and_wrap`: `new({"petals"}, 1)`, 60 s at 1/60 → count 40, every petal within `[-8, 648]×[-8, 368]`.
  - `steam_and_flies_together`: `new({"steam","flies"}, 1)` has both kinds (`a.parts` entries carry `kind`).
  - `ambient_counts_hold_over_minutes`: 5 minutes at 1/30 → count equals the count after 1 s.
  - `a_camera_jump_doesnt_fling_petals`: one update with camDX = 2000 moves no petal more than 40 px.
- [ ] **Step 2: Run** `luajit tests/run.lua ambient` — expected: FAIL (module missing).
- [ ] **Step 3: Implement** `src/fx/ambient.lua` (pure state, own seeded rng; parallax 0.2× of the camera delta,
  clamped to ±8 px a frame; petals ~40, steam ~10 wisps rising and fading then respawning low, flies 4 swarms × 6
  specks around wandering centers). Hook into `run.lua`.
- [ ] **Step 4: Run** `luajit tests/run.lua` — expected: all pass.
- [ ] **Step 5: Commit** `feat(9): rose petals in the Velvet Room; steam and flies at the Buffet`

### Task 4: Screenshot, tune, record

**Files:** Modify `tools/gen_circle_art.py`, `data/circles.lua` as tuning needs; `docs/superpowers/roadmap.md`

- [ ] **Step 1: Screenshot** circles 1–3 in the middle (`--scene run --circle n --keys return,f20,return --shot 6`) and at
  a corner (`--at -1050,-650`), with enemies on screen (back up and restore the dev save).
- [ ] **Step 2: Tune** until each reads as its place and enemies, bullets and chips stand out; regenerate art.
- [ ] **Step 3: Run** `luajit tests/run.lua` — expected: all pass.
- [ ] **Step 4: Commit** `balance(9): circle looks tuned by screenshot` and update the roadmap (step 9 parts done).
