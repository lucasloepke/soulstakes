# Intro Fire and Level-Up Rush Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax.

**Goal:** Replace the intro's sine-column fire with a pixel "Doom fire", and make levelling up feel addictive:
slow-mo, burst, LEVEL UP! slam, cards flying in and flipping, the pick flying to its slot.

**Architecture:** Same branch/PR (`feature/audio-feel`, PR #3). New pure modules `src/fx/fire.lua`,
`src/fx/particles.lua`, `src/run/levelup.lua` (timeline state machine) with tests; card_pick gains animation
state (pure, tested); drawing stays in scenes.

**Spec (decided in conversation 2026-12-01):** Doom-fire grid of ~4 px cells, heat rises with random decay and
sideways drift, ramp black → dark red → red → orange → gold → white-hot at the base, embers floating up.
Level-up: ~0.3 s slow-mo (time × 0.2) + freeze + shake; gold burst of ~40 particles and a ring shockwave from the
player; quick white flash; "LEVEL UP!" slams in (oversized → normal with bounce); cards fly in from below
staggered, flip face-up (card-flip sound), land with a bounce; the selected card glows with sparkles; on pick the
card shrinks and flies to its loadout slot with a trail, the slot flashes, the others fade; the luck bar flashes
white and drains; new rising "ding-ding-DING" sound replaces the deal chime. Particles render on the 640×360 canvas.

## Review Focus
1. Level-up with several picks owed at once: each pick gets the full sequence (or a shortened repeat), never a stuck overlay. Test `test_levelup_chain`.
2. Pausing (Esc) during slow-mo or the card fly-in: resumes cleanly; no time leak. Test `test_levelup_pause_safe`.
3. Particle counts are capped (a big chip cascade can't spawn unbounded particles). Test `test_particles_cap`.
4. Picking during fly-in/flip is ignored; picking twice is impossible. Test `test_card_pick_locked_while_animating`.
5. Fire stays within its grid and heat range for long runs. Test `test_fire_bounded`.

## Tasks
1. **Doom fire** — `fire.new(cols, rows, maxHeat, seed)`, `fire.step(f)`, `fire.heat(f, x, y)`; base row = maxHeat; each cell takes the heat of a cell below (random -1..+1 drift) minus random decay 0..1. Intro uses 160×46 cells × 4 px at 30 steps/s over the bottom of the screen, ramp `k d r R o y w`, plus ember particles (Task 2 module once it exists; Task 1 draws simple embers). Tests: base row hot, top row cooler on average after warm-up, all heat in [0, maxHeat], same seed → same grid.
2. **Particles** — `particles.new(max)`, `p:burst(x, y, n, opts, rng)` (opts: speed min/max, spread angle, life, colors list, gravity, drag, size), `p:update(dt)`, `p:count()`, `p:each(fn)`. Cap at `max` (oldest replaced). Tests: burst count, cap, particles die after life, gravity pulls down.
3. **Level-up sequence** — `levelup.new()`; `lu:start()`; `lu:update(realDt) -> timeScale, events` with phases: `slowmo` (0.3 s, scale 0.2; events "burst", "flash", "text" at start) → `deal` (event "open_deal"). Run: when picks are owed and no sequence/overlay is active, start it; scale run dt; on "burst" spawn particles at the player + ring + freeze(0.06) + shake(3, 0.25) + `level_up` sound; "open_deal" opens the card overlay. "LEVEL UP!" text drawn by the run for 0.9 s with a scale bounce. HUD luck bar flashes white on drain. Tests: timeline order and durations, chain of two owed picks yields two "open_deal" events in order, pause (no update calls) holds the state.
4. **Card animation** — card_pick gains per-card `appear` timers (fly from y+200, stagger 0.08 s, flip via x-scale 0→1 halfway, bounce on land, `card_flip` sound per card), inputs ignored until all landed; on pick `flyT` 0.35 s toward the loadout slot (x 19, y 341) shrinking to 0.2 with a trail, others fade, then `onPick`. Selected card sparkles (particles). Tests: onPick only after the fly completes; confirm during fly-in ignored; second confirm during fly-out ignored.
5. **Review, fixes, push** to PR #3.
