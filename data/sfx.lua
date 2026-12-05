-- Sound effect recipes. Each effect mixes one or more synth layers (see src/audio/synth.lua);
-- `at` delays a layer (seconds). vol = overall level, max = how many copies may play at once.
local function blip(wave, freq, dur, extra)
  local s = { wave = wave, freq = freq, dur = dur, attack = 0.002, decay = dur, sustain = 0, release = 0.01 }
  for k, v in pairs(extra or {}) do s[k] = v end
  return s
end
local function note(n, at, dur, wave, duty)
  local synth = require("src.audio.synth")
  return { wave = wave or "square", duty = duty or 0.25, freq = synth.freq(n), at = at, dur = dur, attack = 0.003, decay = 0.05, sustain = 0.6, release = 0.06 }
end

return {
  -- chips: brighter for small, heavier for big
  chip_grey  = { vol = 0.30, max = 6, layers = { blip("square", 1900, 0.03, { duty = 0.25 }), blip("square", 2850, 0.04, { duty = 0.25, at = 0.02 }) } },
  chip_green = { vol = 0.32, max = 6, layers = { blip("square", 1500, 0.04, { duty = 0.25 }), blip("square", 2250, 0.05, { duty = 0.25, at = 0.025 }), blip("triangle", 600, 0.05) } },
  chip_blue  = { vol = 0.34, max = 6, layers = { blip("square", 1200, 0.05, { duty = 0.25 }), blip("square", 1800, 0.06, { duty = 0.25, at = 0.03 }), blip("triangle", 400, 0.08) } },
  chip_red   = { vol = 0.36, max = 6, layers = { blip("square", 900, 0.05, { duty = 0.25 }), blip("square", 1350, 0.05, { duty = 0.25, at = 0.03 }),
                 blip("square", 2025, 0.08, { duty = 0.25, at = 0.06 }), blip("triangle", 300, 0.12) } },
  -- voices: a blip every couple of letters while someone talks (src/ui/dialogue.lua, src/ui/bubble.lua)
  talk_fixer = { vol = 0.16, max = 2, layers = { blip("square", 190, 0.045, { duty = 0.5, slide = -300 }), blip("noise", 900, 0.02) } },
  talk_devil = { vol = 0.20, max = 2, layers = { blip("saw", 95, 0.07, { slide = -120 }), blip("square", 142, 0.05, { duty = 0.125 }) } },
  -- the back room
  door_creak = { vol = 0.30, max = 1, layers = { blip("saw", 140, 0.5, { slide = 90, attack = 0.05, decay = 0.4, sustain = 0.3, release = 0.1 }),
                 blip("noise", 700, 0.35, { attack = 0.04 }) } },
  cheat_buy  = { vol = 0.34, max = 1, layers = { blip("square", 1350, 0.05, { duty = 0.25 }), blip("square", 2025, 0.06, { duty = 0.25, at = 0.04 }),
                 note("E5", 0.1, 0.07), note("A5", 0.17, 0.07), note("E6", 0.24, 0.18) } },
  ace_revive = { vol = 0.42, max = 1, layers = { note("A4", 0, 0.06, "square", 0.5), note("E5", 0.06, 0.06, "square", 0.5), note("A5", 0.12, 0.06, "square", 0.5),
                 note("E6", 0.18, 0.3, "square", 0.5), blip("noise", 3000, 0.3, { attack = 0.01 }) } },
  bj_swap    = { vol = 0.28, max = 1, layers = { blip("noise", 6000, 0.06), blip("square", 600, 0.08, { slide = 3000, duty = 0.25, at = 0.04 }) } },
  -- doors: going through one (src/ui/transition.lua). Three quick steps down going in, up coming out; the back
  -- room's door creaks and steps in a minor key.
  door_in      = { vol = 0.30, max = 1, layers = { note("E5", 0, 0.045, "square", 0.5), note("B4", 0.065, 0.045, "square", 0.5),
                   note("E4", 0.13, 0.09, "square", 0.5), blip("noise", 260, 0.12, { at = 0.13 }) } },
  door_out     = { vol = 0.30, max = 1, layers = { note("E4", 0, 0.045, "square", 0.5), note("B4", 0.065, 0.045, "square", 0.5),
                   note("E5", 0.13, 0.09, "square", 0.5), blip("noise", 260, 0.08) } },
  backroom_in  = { vol = 0.32, max = 1, layers = { blip("saw", 150, 0.22, { slide = 70, attack = 0.03, decay = 0.2, sustain = 0.3 }),
                   note("D5", 0.10, 0.05, "square", 0.5), note("A4", 0.17, 0.05, "square", 0.5), note("D4", 0.24, 0.12, "square", 0.5),
                   blip("noise", 220, 0.14, { at = 0.24 }) } },
  backroom_out = { vol = 0.32, max = 1, layers = { blip("saw", 190, 0.2, { slide = -60, attack = 0.03, decay = 0.2, sustain = 0.3 }),
                   note("D4", 0.08, 0.05, "square", 0.5), note("A4", 0.15, 0.05, "square", 0.5), note("D5", 0.22, 0.1, "square", 0.5) } },
  -- UI
  ui_hover    = { vol = 0.12, max = 3, layers = { blip("square", 1000, 0.015, { duty = 0.5 }) } },
  ui_press    = { vol = 0.28, max = 3, layers = { blip("square", 700, 0.05, { slide = -2500 }), blip("noise", 5000, 0.015) } },
  ui_disabled = { vol = 0.35, max = 2, layers = { blip("triangle", 110, 0.09), blip("noise", 600, 0.04) } },
  ui_back     = { vol = 0.22, max = 2, layers = { blip("square", 800, 0.07, { slide = -4000 }) } },
  -- run
  card_throw  = { vol = 0.14, max = 3, layers = { blip("noise", 7000, 0.05), blip("square", 500, 0.04, { slide = 6000, duty = 0.125 }) } },
  enemy_hit   = { vol = 0.16, max = 4, layers = { blip("noise", 3000, 0.03) } },
  enemy_die   = { vol = 0.20, max = 6, layers = { blip("square", 420, 0.08, { slide = -3500 }), blip("noise", 2000, 0.06) } },
  player_hurt = { vol = 0.40, max = 2, layers = { blip("square", 240, 0.16, { slide = -900, duty = 0.5 }), blip("noise", 1500, 0.1) } },
  elite_shot  = { vol = 0.22, max = 3, layers = { blip("saw", 190, 0.14, { slide = -350 }) } },
  deal_open   = { vol = 0.25, max = 1, layers = { note("C5", 0, 0.05), note("E5", 0.05, 0.05), note("G5", 0.1, 0.05), note("C6", 0.15, 0.12) } },
  card_pick   = { vol = 0.28, max = 2, layers = { blip("square", 880, 0.08, { slide = 6000, duty = 0.5 }), note("A5", 0.06, 0.1) } },
  run_won     = { vol = 0.35, max = 1, layers = { note("A4", 0, 0.1, "square", 0.5), note("C#5", 0.1, 0.1, "square", 0.5), note("E5", 0.2, 0.1, "square", 0.5),
                 note("A5", 0.3, 0.45, "square", 0.5), note("A3", 0.3, 0.45, "triangle") } },
  run_lost    = { vol = 0.35, max = 1, layers = { note("A4", 0, 0.18, "square", 0.5), note("F4", 0.2, 0.18, "square", 0.5), note("D4", 0.4, 0.18, "square", 0.5),
                 note("A3", 0.6, 0.5, "triangle") } },
  -- plinko
  plinko_peg     = { vol = 0.12, max = 6, layers = { blip("triangle", 1700, 0.025) } },
  plinko_bucket  = { vol = 0.30, max = 3, layers = { note("E5", 0, 0.08), note("B5", 0.05, 0.12) } },
  plinko_jackpot = { vol = 0.38, max = 1, layers = { note("A5", 0, 0.06), note("C#6", 0.06, 0.06), note("E6", 0.12, 0.06), note("A6", 0.18, 0.06),
                     note("E6", 0.24, 0.06), note("A6", 0.3, 0.3), blip("noise", 9000, 0.3, { at = 0.18 }) } },
  -- a chest evolves the weapon: longer and lower than the jackpot, a rising arpeggio over a low note
  evolve       = { vol = 0.42, max = 1, layers = { blip("triangle", 110, 1.1, { attack = 0.01, decay = 1.0, sustain = 0.4, release = 0.2, slide = -20 }),
                   note("A4", 0, 0.08), note("C#5", 0.08, 0.08), note("E5", 0.16, 0.08), note("A5", 0.24, 0.08),
                   note("C#6", 0.32, 0.08), note("E6", 0.4, 0.08), note("A6", 0.48, 0.5), note("A5", 0.48, 0.5, "triangle"),
                   blip("noise", 9000, 0.4, { at = 0.48 }) } },
  -- blackjack
  bj_card      = { vol = 0.25, max = 3, layers = { blip("noise", 3500, 0.03), blip("noise", 1200, 0.02, { at = 0.02 }) } },
  bj_bet       = { vol = 0.30, max = 2, layers = { blip("square", 1300, 0.03, { duty = 0.25 }), blip("square", 1300, 0.03, { duty = 0.25, at = 0.05 }), blip("triangle", 500, 0.06, { at = 0.05 }) } },
  bj_win       = { vol = 0.32, max = 1, layers = { note("C5", 0, 0.08), note("E5", 0.08, 0.08), note("G5", 0.16, 0.25) } },
  bj_blackjack = { vol = 0.36, max = 1, layers = { note("C5", 0, 0.07), note("E5", 0.07, 0.07), note("G5", 0.14, 0.07), note("C6", 0.21, 0.07),
                   note("E6", 0.28, 0.35), blip("noise", 9000, 0.25, { at = 0.28 }) } },
  bj_push      = { vol = 0.28, max = 1, layers = { note("E5", 0, 0.1), note("E5", 0.14, 0.12) } },
  bj_lose      = { vol = 0.32, max = 1, layers = { blip("square", 330, 0.18, { slide = -150, duty = 0.5 }), blip("square", 260, 0.3, { slide = -180, duty = 0.5, at = 0.2 }) } },
  -- launch intro
  intro_rumble = { vol = 0.45, max = 1, layers = { blip("noise", 140, 1.25, { attack = 0.4, decay = 0.85, sustain = 0.5, release = 0.2 }),
                   blip("triangle", 48, 1.25, { attack = 0.3, decay = 0.9, sustain = 0.6, release = 0.2, slide = -10 }) } },
  intro_crunch = { vol = 0.45, max = 4, layers = { blip("noise", 1400, 0.12), blip("square", 95, 0.1, { slide = -250, duty = 0.5 }), blip("noise", 400, 0.08, { at = 0.02 }) } },
  intro_roar   = { vol = 0.40, max = 1, layers = { blip("noise", 500, 1.1, { attack = 0.25, decay = 0.85, sustain = 0.4, release = 0.15 }),
                   blip("saw", 70, 1.1, { attack = 0.2, decay = 0.9, sustain = 0.5, release = 0.15, slide = 15 }) } },
  intro_sting  = { vol = 0.35, max = 1, layers = { blip("saw", 220, 0.7, { attack = 0.05, decay = 0.5, sustain = 0.6, release = 0.2, slide = 230 }),
                   note("A4", 0.45, 0.5, "square", 0.5), note("E5", 0.45, 0.5, "square", 0.25), note("A2", 0.45, 0.5, "triangle") } },
  -- level up: ding-ding-DING with a sparkle
  level_up  = { vol = 0.40, max = 1, layers = { note("C6", 0, 0.07, "square", 0.25), note("E6", 0.08, 0.07, "square", 0.25),
                note("G6", 0.16, 0.35, "square", 0.25), note("C5", 0.16, 0.35, "triangle"), blip("noise", 9000, 0.3, { at = 0.16 }) } },
  card_flip = { vol = 0.22, max = 3, layers = { blip("noise", 4500, 0.025), blip("square", 1400, 0.03, { at = 0.02, slide = 3000, duty = 0.25 }) } },
  -- roulette, double or nothing, boss
  roulette_tick = { vol = 0.22, max = 3, layers = { blip("square", 2400, 0.012, { duty = 0.25 }), blip("noise", 6000, 0.01) } },
  roulette_land = { vol = 0.34, max = 1, layers = { blip("noise", 2500, 0.04), note("E5", 0.04, 0.08), note("A5", 0.12, 0.25), note("A3", 0.12, 0.25, "triangle") } },
  devil_offer   = { vol = 0.36, max = 1, layers = { blip("saw", 80, 0.9, { attack = 0.15, decay = 0.7, sustain = 0.4, release = 0.15, slide = -20 }),
                    note("D4", 0.1, 0.5, "square", 0.5), note("G#4", 0.1, 0.5, "square", 0.25) } },
  bet_taken     = { vol = 0.36, max = 1, layers = { blip("square", 1300, 0.03, { duty = 0.25 }), blip("square", 1300, 0.03, { duty = 0.25, at = 0.05 }),
                    blip("square", 1300, 0.03, { duty = 0.25, at = 0.1 }), note("A4", 0.15, 0.3, "saw"), note("A2", 0.15, 0.3, "triangle") } },
  boss_roar     = { vol = 0.45, max = 1, layers = { blip("noise", 400, 0.9, { attack = 0.08, decay = 0.7, sustain = 0.4, release = 0.15 }),
                    blip("saw", 55, 0.9, { attack = 0.05, decay = 0.8, sustain = 0.5, release = 0.15, slide = 25 }) } },
  boss_shot     = { vol = 0.20, max = 2, layers = { blip("saw", 150, 0.12, { slide = -300 }), blip("noise", 900, 0.05) } },
  boss_down     = { vol = 0.45, max = 1, layers = { blip("noise", 800, 1.0, { attack = 0.01, decay = 0.9, sustain = 0.3, release = 0.2 }),
                    blip("square", 200, 0.6, { slide = -280, duty = 0.5 }), note("A4", 0.5, 0.1, "square", 0.5), note("C#5", 0.6, 0.1, "square", 0.5),
                    note("E5", 0.7, 0.1, "square", 0.5), note("A5", 0.8, 0.5, "square", 0.5), note("A3", 0.8, 0.5, "triangle") } },
  chip_gold     = { vol = 0.40, max = 1, layers = { note("E6", 0, 0.06), note("G#6", 0.06, 0.06), note("B6", 0.12, 0.06), note("E7", 0.18, 0.3),
                    blip("noise", 9000, 0.3, { at = 0.18 }) } },
  -- step 5b: new weapons and the slots
  dice_boom  = { vol = 0.28, max = 3, layers = { blip("noise", 900, 0.18), blip("square", 160, 0.14, { slide = -400, duty = 0.5 }) } },
  coin_ping  = { vol = 0.18, max = 4, layers = { blip("square", 2200, 0.05, { duty = 0.25 }), blip("triangle", 3300, 0.06, { at = 0.02 }) } },
  coin_flip  = { vol = 0.30, max = 2, layers = { note("E6", 0, 0.05), note("B6", 0.05, 0.12), blip("noise", 8000, 0.08) } },
  aura_hit   = { vol = 0.14, max = 4, layers = { blip("square", 1100, 0.03, { duty = 0.25 }), blip("noise", 4000, 0.02) } },
  slot_pull  = { vol = 0.30, max = 1, layers = { blip("noise", 1800, 0.12, { slide = -8000 }), blip("square", 300, 0.1, { slide = 600, duty = 0.5, at = 0.05 }) } },
  slot_stop  = { vol = 0.32, max = 3, layers = { blip("noise", 2200, 0.04), blip("square", 220, 0.06, { duty = 0.5 }) } },
  slot_win   = { vol = 0.32, max = 1, layers = { note("C5", 0, 0.07), note("G5", 0.07, 0.07), note("C6", 0.14, 0.22) } },
  -- arena
  smash        = { vol = 0.34, max = 3, layers = { blip("noise", 1800, 0.12), blip("square", 160, 0.1, { slide = -600, duty = 0.5 }), blip("noise", 600, 0.08, { at = 0.04 }) } },
  pickup_heal  = { vol = 0.32, max = 1, layers = { note("C5", 0, 0.06, "triangle"), note("E5", 0.06, 0.06, "triangle"), note("G5", 0.12, 0.16, "triangle") } },
  pickup_power = { vol = 0.34, max = 1, layers = { note("G4", 0, 0.05), note("D5", 0.05, 0.05), note("G5", 0.1, 0.05), note("D6", 0.15, 0.2) } },
  power_end    = { vol = 0.24, max = 1, layers = { blip("square", 900, 0.2, { slide = -2000, duty = 0.5 }) } },
  vacuum       = { vol = 0.30, max = 1, layers = { blip("saw", 200, 0.5, { slide = 1600 }), blip("noise", 3000, 0.3) } },
  vault_appear = { vol = 0.34, max = 1, layers = { note("A4", 0, 0.1, "triangle"), note("E5", 0.1, 0.1, "triangle"), note("A5", 0.2, 0.3, "triangle") } },
  vault_open   = { vol = 0.42, max = 1, layers = { note("C5", 0, 0.06), note("E5", 0.06, 0.06), note("G5", 0.12, 0.06), note("C6", 0.18, 0.08),
                   note("E6", 0.26, 0.08), note("G6", 0.34, 0.3), blip("noise", 4000, 0.2, { at = 0.18 }) } },
  vault_gone   = { vol = 0.28, max = 1, layers = { blip("triangle", 300, 0.4, { slide = -400 }) } },
  cursed_pull  = { vol = 0.30, max = 1, layers = { blip("saw", 120, 0.25, { slide = 200 }), blip("noise", 900, 0.15) } },
  cursed_buff  = { vol = 0.34, max = 1, layers = { note("E5", 0, 0.07), note("B5", 0.07, 0.07), note("E6", 0.14, 0.25) } },
  cursed_curse = { vol = 0.36, max = 1, layers = { note("E4", 0, 0.12, "saw"), note("A#3", 0.12, 0.12, "saw"), note("E3", 0.24, 0.35, "saw") } },
}
