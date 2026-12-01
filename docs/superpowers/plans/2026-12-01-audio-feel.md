# Audio and Feel Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Synthesized sound effects and two dark-chiptune music loops, tactile UI (ticking chip counters, button sounds, freeze-frame and shake on big wins), an Options screen with volumes and mute, and a leaner hero sprite.

**Architecture:** A pure synth (`src/audio/synth.lua`) turns instrument specs into sample arrays; a pure sequencer (`src/audio/sequencer.lua`) renders note patterns into a loop. A thin Love wrapper (`src/audio/audio.lua`) turns samples into Sources, plays effects with a few voices each, and crossfades music. Game code never touches Sources: it calls a pure event bus (`src/audio/bus.lua`), so pure modules like `menu_list` can emit sounds and tests can record them. Juice (freeze, shake, counter ticking) lives in pure helpers applied by `main.lua` and the scenes.

**Tech Stack:** Love2D 11.5 (`love.sound.newSoundData`, `love.audio.newSource`), LuaJIT tests.

**Spec:** `docs/superpowers/specs/2026-12-01-audio-feel-design.md`

## Global Constraints

- Sample rate 22050 Hz, mono, 16-bit. Every sample in [-1, 1].
- No audio files in the repo; no third-party libraries.
- Pure modules (`src/audio/synth.lua`, `src/audio/sequencer.lua`, `src/audio/bus.lua`, `src/ui/juice.lua`, `src/ui/ticker.lua`, `data/`) never reference `love`.
- Save gains `settings = { music = 0.6, sfx = 0.8, muted = false, fullscreen = false }`; old saves migrate through the existing merge.
- Dev screenshots keep using the `soulstakes-dev` save. Audio still plays during dev shots; `--mute` on the command line silences it.
- Branch `feature/audio-feel` from `main`. Commit at the end of every task; push at the end.

## Review Focus

1. **Many sounds at once** (400 enemies dying, plinko balls hitting pegs): voice limits must cap playing copies per effect so nothing stutters or grows without bound. Test: `test_voice_pool_caps` (Task 3).
2. **Volume edge cases:** volume 0, muted, and un-muting restore the previous levels; volumes clamp to 0..1 in 0.1 steps. Tests: `test_effective_volume`, `test_volume_step_clamps` (Tasks 3, 6).
3. **Freeze-frame never soft-locks:** overlapping freezes don't stack past a cap, and input still works during a freeze. Test: `test_freeze_caps` (Task 5).
4. **Counter ticking with big jumps** (F3 +1000, plinko spend): it reaches the exact target quickly (≤ 0.6 s) and plays a bounded number of clinks. Test: `test_ticker_reaches_target`, `test_ticker_clink_budget` (Task 5).
5. **Music loops seamlessly:** the loop length is exactly bars × beats, with no click at the seam (first and last samples near 0). Test: `test_loop_length_and_seam` (Task 2).

---

## File structure

```
src/audio/synth.lua      pure: note → frequency, wave voices, ADSR, slides, render(spec) -> samples
src/audio/sequencer.lua  pure: render(track) -> samples (mixes channels from note patterns)
src/audio/bus.lua        pure: play(name, opts) forwards to a handler (no-op until audio loads); music(name), duck()
src/audio/audio.lua      love: builds SoundData/Sources, voice pools, music crossfade/duck, volumes
data/sfx.lua             effect recipes
data/music.lua           two tracks: "casino" and "run"
src/ui/juice.lua         pure: shake and freeze state
src/ui/ticker.lua        pure: animated counter with clink events
src/scenes/options.lua   options screen
tests/test_synth.lua tests/test_sequencer.lua tests/test_audio_logic.lua tests/test_juice.lua tests/test_sfx_hooks.lua
```

---

### Task 1: Synth (pure)

**Files:** Create `src/audio/synth.lua`; test `tests/test_synth.lua`

**Interfaces (produces):**
- `synth.RATE = 22050`
- `synth.freq(note) -> hz` — note names like `"A4"` (440), `"C#5"`, `"Eb3"`; A4 = 440, equal temperament.
- `synth.render(spec) -> samples` (1-based array of floats). `spec = { wave = "square"|"triangle"|"saw"|"noise", freq = hz, slide = hzPerSecond (default 0), duty = 0.5, dur = seconds, attack, decay, sustain (0..1), release, vol = 1, vibrato = { rate, depth } (optional) }`. Length = `ceil((dur + release) * RATE)`. Envelope: linear attack → decay to sustain → hold until `dur` → linear release to 0. Noise uses a deterministic LFSR so renders are reproducible.
- `synth.mix(into, samples, offset, gain)` — adds `samples * gain` into `into` starting at 1-based `offset`, extending `into` as needed.
- `synth.clamp(samples)` — clamps to [-1, 1] in place; returns samples.

- [ ] **Step 1: Failing tests:**

```lua
freq_a4 = function() T.near(synth.freq("A4"), 440, 1e-6) end,
freq_sharps_flats = function() T.near(synth.freq("C#5"), synth.freq("Db5"), 1e-9); T.near(synth.freq("A5"), 880, 1e-6) end,
length_includes_release = function() local s = synth.render({ wave = "square", freq = 440, dur = 0.1, attack = 0, decay = 0, sustain = 1, release = 0.05 }); T.eq(#s, math.ceil(0.15 * synth.RATE)) end,
in_range = function() for _, w in ipairs({ "square", "triangle", "saw", "noise" }) do for _, v in ipairs(synth.render({ wave = w, freq = 300, dur = 0.05, attack = 0.01, decay = 0.01, sustain = 0.5, release = 0.02, vol = 1 })) do T.ok(v >= -1 and v <= 1) end end end,
ends_silent = function() local s = synth.render({ wave = "square", freq = 440, dur = 0.05, attack = 0, decay = 0, sustain = 1, release = 0.02 }); T.near(s[#s], 0, 0.02) end,
square_frequency = function() -- count sign changes over 0.1 s of 100 Hz: ~20
  local s = synth.render({ wave = "square", freq = 100, dur = 0.1, attack = 0, decay = 0, sustain = 1, release = 0 })
  local n = 0; for i = 2, #s do if (s[i] > 0) ~= (s[i - 1] > 0) then n = n + 1 end end; T.ok(n >= 19 and n <= 21, n)
end,
slide_raises_pitch = function() -- second half has more crossings than first
  local s = synth.render({ wave = "square", freq = 200, slide = 2000, dur = 0.2, attack = 0, decay = 0, sustain = 1, release = 0 })
  local function crossings(a, b) local n = 0; for i = a + 1, b do if (s[i] > 0) ~= (s[i - 1] > 0) then n = n + 1 end end; return n end
  T.ok(crossings(#s // 2, #s) > crossings(1, #s // 2))
end,
noise_deterministic = function() local a = synth.render({ wave = "noise", freq = 1000, dur = 0.01, attack = 0, decay = 0, sustain = 1, release = 0 }); local b = synth.render({ wave = "noise", freq = 1000, dur = 0.01, attack = 0, decay = 0, sustain = 1, release = 0 }); T.eq(a[50], b[50]) end,
mix_extends_and_adds = function() local into = { 0.1 }; synth.mix(into, { 0.2, 0.3 }, 1, 1); T.near(into[1], 0.3); T.near(into[2], 0.3) end,
```
(LuaJIT has no `//`: write `math.floor(#s / 2)`.)
- [ ] **Step 2: Run — FAIL.** `luajit tests/run.lua synth`
- [ ] **Step 3: Implement.**  - [ ] **Step 4: Run — PASS.**
- [ ] **Step 5: Commit** — `feat: pure audio synth`

---

### Task 2: Sequencer and the two music tracks (pure)

**Files:** Create `src/audio/sequencer.lua`, `data/music.lua`; test `tests/test_sequencer.lua`

**Track format (`data/music.lua`):**
```lua
-- steps are 16th notes. Pattern tokens, space-separated, one per step:
--   note name ("A3", "C#4") starts a note; "-" holds the previous note; "." is silence; "x"/"o" are drum hits.
return {
  casino = { bpm = 88, steps = 128, -- 8 bars of 4/4
    channels = {
      bass = { wave = "triangle", vol = 0.35, attack = 0.005, decay = 0.05, sustain = 0.8, release = 0.05, pattern = "..." },
      arp  = { wave = "square", duty = 0.25, vol = 0.12, ... },
      lead = { wave = "square", duty = 0.5, vol = 0.10, vibrato = { rate = 5, depth = 0.01 }, ... },
    } },
  run = { bpm = 140, steps = 128, channels = { bass = ..., arp = ..., lead = ..., kick = { wave = "noise", ... "x" hits }, hat = ... } },
}
```
Both tracks use the same dark progression in A minor (Am – F – Dm – E, two bars each); the run track drives the bass in 8ths and adds kick and hat. A channel's pattern may be shorter than `steps`; it repeats to fill.

**Interfaces (produces):**
- `sequencer.parse(pattern) -> events` — `{ {step, note|nil, len, drum = "x"|"o"|nil} }`, 0-based steps; holds extend `len`.
- `sequencer.stepSeconds(bpm) -> seconds` (16th note = 60 / bpm / 4).
- `sequencer.render(track) -> samples` — length exactly `round(steps * stepSeconds * RATE)`; tails that run past the end wrap to the start (so the loop is seamless); result clamped; first/last samples faded over 64 samples.

- [ ] **Step 1: Failing tests:** `parse_notes_holds_rests` (`"A3 - - . C4 ."` → two events: A3 at 0 len 3, C4 at 4 len 1), `parse_drums`, `step_seconds` (bpm 120 → 0.125), `test_loop_length_and_seam` (render a 16-step test track; `#s == round(16 * stepSeconds * RATE)`; `|s[1]| < 0.05` and `|s[#s]| < 0.05`), `tracks_render_in_range` (both real tracks render, every sample in [-1, 1], length matches), `patterns_only_known_tokens` (every token in every real track parses: a note name, `-`, `.`, `x`, `o`).
- [ ] **Step 2: Run — FAIL.**  - [ ] **Step 3: Implement and compose the two tracks.**  - [ ] **Step 4: Run — PASS.**
- [ ] **Step 5: Commit** — `feat: chiptune sequencer and two music tracks`

---

### Task 3: Audio bus, Love wrapper, effect recipes, settings

**Files:** Create `src/audio/bus.lua`, `src/audio/audio.lua`, `data/sfx.lua`; modify `src/save.lua`, `main.lua`, `src/devshot.lua`; test `tests/test_audio_logic.lua`

**Interfaces (produces):**
- `bus.play(name, opts)`, `bus.music(trackName)`, `bus.duck(seconds)`, `bus.setHandler(h)` where `h = { play = fn, music = fn, duck = fn }`; default is a no-op. `opts = { pitch = 1, volume = 1 }`.
- `audio.effectiveVolume(settings, kind) -> 0..1` (pure helper exported from audio.lua's top, no love at require time): 0 if muted, else `settings[kind]`.
- `audio.newVoicePool(max)` (pure part): `pool:next() -> index` round-robin over `max` slots — used to cap copies per effect.
- `audio.load(settings)` — renders every recipe in `data/sfx.lua` and both tracks, creates Sources (effects: `max` clones each, default 4), installs itself as the bus handler. Loads in under ~1.5 s.
- `audio.play(name, opts)` — picks the next voice, stops it, sets pitch and volume (`recipe.vol * opts.volume * effectiveVolume("sfx")`), plays.
- `audio.music(name)` — crossfades over 0.6 s from the current track; same name is a no-op.
- `audio.duck(seconds)` — music volume ×0.35 for `seconds`, then back over 0.3 s.
- `audio.update(dt)` (called from `love.update`) — crossfade and duck ramps.
- `audio.applySettings(settings)` — re-reads volumes (used by Options and mute).
- `data/sfx.lua`: one entry per effect, `{ layers = { spec, spec... }, vol, max }` (layers are mixed). Names (fixed for later tasks): `chip_grey chip_green chip_blue chip_red ui_hover ui_press ui_disabled ui_back card_throw enemy_hit enemy_die player_hurt elite_shot deal_open card_pick run_won run_lost plinko_peg plinko_bucket plinko_jackpot bj_card bj_bet bj_win bj_blackjack bj_push bj_lose`.
- Save defaults gain `settings = { music = 0.6, sfx = 0.8, muted = false, fullscreen = false }`.
- `main.lua`: `audio.load(Game.save.settings)` after the save loads (skipped when `--mute`); `audio.update(dt)`; apply saved fullscreen at start.

- [ ] **Step 1: Failing tests:** `test_effective_volume` (muted → 0; music 0.6 → 0.6; sfx 0 → 0), `test_voice_pool_caps` (max 4: `next()` cycles 1,2,3,4,1; never > 4), `bus_noop_by_default` (calling `bus.play` with no handler doesn't error), `bus_forwards` (a recording handler receives name and opts), `every_sfx_recipe_renders` (each recipe's layers render with `synth.render`, in range, under 1.5 s long), `save_has_settings_defaults` (old save `return {chips=1}` loads `settings.music == 0.6`).
- [ ] **Step 2: Run — FAIL.**  - [ ] **Step 3: Implement.**  - [ ] **Step 4: Run — PASS.**
- [ ] **Step 5: Verify** — launch normally: the menu music plays (listen with a dev run, no `--mute`); `--mute` launches silently. Note load time in the ledger.
- [ ] **Step 6: Commit** — `feat: audio engine, effect recipes, settings`

---

### Task 4: Hook sounds and music into the game

**Files:** Modify `src/ui/menu_list.lua`, `src/run/card_pick.lua`, `src/scenes/*.lua`, `src/run/projectiles.lua`, `src/run/enemies.lua`, `src/run/player.lua`, `src/plinko/board.lua` (peg hit callback only), `src/run/chips.lua`; test `tests/test_sfx_hooks.lua`

**Interfaces:**
- `menu_list`: `ui_hover` when the selection changes (keys or mouse), `ui_press` on confirm of an enabled item, `ui_disabled` on confirm/click of a disabled item. All through `bus.play`.
- `card_pick`: `ui_hover` on change, `card_pick` on pick. Run: `deal_open` when the deal opens.
- Chips: `chips.chainPitch(chainCount) -> pitch` (pure): `1 + 0.06 * min(chainCount, 12)`; chain count resets when no chip is collected for 0.4 s. Pickup plays `chip_<color>` at that pitch.
- Run: `card_throw` per volley (not per card), `enemy_hit` (max once per 0.05 s), `enemy_die`, `player_hurt`, `elite_shot`, `run_won` / `run_lost` (+ `bus.duck(1.5)`).
- Plinko: `board.step` accepts an optional `onPeg(ball, peg)` callback; the scene plays `plinko_peg` at pitch `0.9 + rng() * 0.3` (max once per 0.03 s per ball); `plinko_bucket` on landing, `plinko_jackpot` + duck on an edge bucket.
- Blackjack: `bj_bet` on Deal and Double, `bj_card` per card dealt and per dealer reveal, outcome sting (`bj_win`, `bj_blackjack`, `bj_push`, `bj_lose` — lose also for surrender).
- Music: menu, stats, casino, plinko, blackjack, options → `bus.music("casino")`; run → `bus.music("run")`; run end keeps whatever plays.
- `ui_back` on Esc/back in every scene that handles back.

- [ ] **Step 1: Failing tests** (`tests/test_sfx_hooks.lua`, with a recording bus handler installed in a helper and removed after each test):
  `menu_hover_and_press_sound` (move down → `ui_hover`; confirm + update → `ui_press`), `menu_disabled_thunk`, `menu_no_hover_sound_when_selection_unchanged` (hover over the already-selected item → no sound), `chain_pitch_rises_and_caps` (`chainPitch(0) == 1`, `chainPitch(3) ≈ 1.18`, `chainPitch(50) == chainPitch(12)`), `chips_manager_reports_color_for_sound` (collect callback receives the chip color), `board_reports_peg_hits` (a dropped ball calls `onPeg` at least once).
- [ ] **Step 2: Run — FAIL.**  - [ ] **Step 3: Implement.**  - [ ] **Step 4: Run — PASS.**
- [ ] **Step 5: Verify** — dev runs with sound on: menu navigation, a run with chips, plinko, a blackjack hand; no errors in the log. Stress `--stress 400` keeps FPS ≥ 60 with sounds.
- [ ] **Step 6: Commit** — `feat: sound effects and music throughout`

---

### Task 5: Tactile feel — ticking counters, freeze-frame, shake

**Files:** Create `src/ui/juice.lua`, `src/ui/ticker.lua`; modify `src/ui/chip_counter.lua`, `main.lua`, `src/scenes/plinko.lua`, `src/scenes/blackjack.lua`, `src/run/hud.lua`; test `tests/test_juice.lua`

**Interfaces:**
- `juice.shake(amount, seconds)`, `juice.freeze(seconds)` (total freeze capped at 0.12 s), `juice.update(dt) -> scaledDt` (returns 0 while frozen), `juice.offset(rng) -> dx, dy` (integer pixels; 0,0 when not shaking). `main.lua` passes `juice.update(dt)` to scenes' `update` and offsets the canvas draw by `juice.offset`. Input is never blocked.
- `ticker.new(value)`; `t:set(target)`; `t:update(dt) -> clinks` (moves the displayed value toward the target, reaching it within 0.6 s for any jump; returns how many clink sounds to play this frame, at most 1 per 0.04 s); `t.shown` (integer for display).
- `chip_counter.draw(x, y, amount, label)` keeps its signature, but each screen owns a ticker for the save's chips: it sets `ticker:set(Game.save.chips)` each frame, plays `chip_grey` at a slight random pitch per clink, and draws `ticker.shown`. The run HUD does the same for the haul.
- Plinko edge bucket: `juice.freeze(0.08)`, `juice.shake(3, 0.2)`. Blackjack win: `juice.shake(2, 0.15)`; natural: `juice.freeze(0.1)`, `juice.shake(4, 0.25)`.

- [ ] **Step 1: Failing tests:** `test_freeze_caps` (three `freeze(0.1)` calls → frozen at most 0.12 s total), `freeze_returns_zero_dt`, `shake_offset_zero_when_idle`, `shake_decays_to_zero`, `test_ticker_reaches_target` (0 → 1000 reaches exactly 1000 within 0.6 s of 1/60 updates), `ticker_counts_down_too` (1000 → 250), `test_ticker_clink_budget` (0 → 1000 over 0.6 s yields ≤ 16 clinks), `ticker_small_change_clinks_once` (0 → 1 → exactly 1 clink).
- [ ] **Step 2: Run — FAIL.**  - [ ] **Step 3: Implement.**  - [ ] **Step 4: Run — PASS.**
- [ ] **Step 5: Verify** — screenshots mid-shake are fine; check by playing: F3 makes the counter roll up with clinks; edge bucket and blackjack win feel punchy.
- [ ] **Step 6: Commit** — `feat: ticking chip counters, freeze-frame and shake on big wins`

---

### Task 6: Options screen and mute

**Files:** Create `src/scenes/options.lua`; modify `src/scenes/menu.lua`, `main.lua`, `src/debug.lua` (no key clash), `README.md`; test `tests/test_audio_logic.lua`

**Interfaces:**
- `options.stepVolume(v, dir) -> v` (pure, exported): `±0.1`, clamped to 0..1, rounded to one decimal.
- Main menu: Start Run / Casino / Stats / **Options** / Quit.
- Options rows: **Music** `[■■■■■■□□□□] 60%`, **SFX** `[...] 80%`, **Fullscreen** `On/Off`, **Back**. Up/down choose a row (hover sound); left/right change it (`ui_press` at the new level; music volume changes are audible immediately); confirm on Fullscreen toggles; mouse: click the left/right half of a bar to step down/up. Saved on every change.
- **M** anywhere toggles `settings.muted` (saved), shows "MUTED" / "SOUND ON" for 1.5 s via the debug message line.
- README: controls (M, Options).

- [ ] **Step 1: Failing tests:** `test_volume_step_clamps` (`stepVolume(1, 1) == 1`, `stepVolume(0, -1) == 0`, `stepVolume(0.6, 1) == 0.7`, ten steps up from 0 equals exactly 1.0).
- [ ] **Step 2: Run — FAIL.**  - [ ] **Step 3: Implement.**  - [ ] **Step 4: Run — PASS.**
- [ ] **Step 5: Verify** — screenshot of Options; change values, relaunch, values persist; M mutes and unmutes to the previous levels.
- [ ] **Step 6: Commit** — `feat: options screen with volumes, fullscreen, and mute`

---

### Task 7: Hero sprite

**Files:** Modify `data/sprites.lua`, `tests/test_sprites.lua`, `src/run/player.lua` (shadow at `y + 22`), `src/scenes/casino.lua` (shadow)

- [ ] **Step 1: Failing test:** change `player_is_20x22_at_2x` to `player_is_20x24_at_2x` (`#rows == 24`, `#rows[1] == 20`, `scale == 2`) and add `player_is_lean` — the widest row's filled width is ≤ 14 of 20 columns and the waist rows (rows 14–16) are each ≤ 10 filled columns.
- [ ] **Step 2: Run — FAIL.**
- [ ] **Step 3: Draw** — tall hat with gold band (`k`, `y`), pale face with red eyes and a set jaw, broad shoulders tapering to a narrow belted waist (`y` buckle), long duster (`d`, `k` shading) split at the back, red scarf trailing to one side, one arm raised holding a card (`w`, `R` pip), boots (`k`).
- [ ] **Step 4: Run — PASS.** Screenshot the gallery, menu, a run and the casino; the hero reads as heroic and lean.
- [ ] **Step 5: Commit** — `feat: leaner hero sprite`

---

### Task 8: Final check and push

- [ ] **Step 1:** `luajit tests/run.lua` — all PASS.
- [ ] **Step 2:** Full-loop dev run with sound on: menu → run → run end → casino → plinko and blackjack → options; no errors in the log.
- [ ] **Step 3:** Commit, push `feature/audio-feel`.
