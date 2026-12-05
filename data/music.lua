-- Dark chiptune loops. Steps are 16th notes; one bar = 16 tokens.
--   note name starts a note, "-" holds it, "." is silence, "x"/"o" are drum hits.
-- menu and run: A minor, Am - F - Dm - E (two bars each), 8 bars = 128 steps.
-- casino: C major, C - Am - F - G, swung (long-short) eighths, a playful lounge tune.

local function rep(s, n) local t = {}; for i = 1, n do t[i] = s end; return table.concat(t, " ") end

-- casino: slow bass, sparse arpeggio, a mournful lead
local casinoBass = table.concat({
  rep("A2 - - - - - - . E2 - - - - - - .", 2),
  rep("F2 - - - - - - . C3 - - - - - - .", 2),
  rep("D2 - - - - - - . A2 - - - - - - .", 2),
  rep("E2 - - - - - - . B2 - - - - - - .", 2),
}, " ")
local casinoArp = table.concat({
  rep("A3 . C4 . E4 . C4 . A3 . C4 . E4 . A4 .", 2),
  rep("F3 . A3 . C4 . A3 . F3 . A3 . C4 . F4 .", 2),
  rep("D3 . F3 . A3 . F3 . D3 . F3 . A3 . D4 .", 2),
  rep("E3 . G#3 . B3 . G#3 . E3 . G#3 . B3 . E4 .", 2),
}, " ")
local lead = table.concat({
  "E5 - - - D5 - C5 - B4 - - - C5 - - -",
  "A4 - - - - - - - . . . . . . . .",
  "C5 - - - D5 - E5 - F5 - - - E5 - - -",
  "C5 - - - - - - - . . . . . . . .",
  "D5 - - - F5 - A5 - G5 - - - F5 - - -",
  "E5 - - - D5 - - - . . . . . . . .",
  "B4 - - - C5 - D5 - E5 - - - G#5 - - -",
  "E5 - - - - - - - . . . . . . . .",
}, " ")

-- run: the same progression, driving
local runBass = table.concat({
  rep("A2 . A3 . A2 . A3 . A2 . A3 . G2 . G3 .", 2),
  rep("F2 . F3 . F2 . F3 . F2 . F3 . E2 . E3 .", 2),
  rep("D2 . D3 . D2 . D3 . D2 . D3 . C3 . D3 .", 2),
  rep("E2 . E3 . E2 . E3 . E2 . E3 . D3 . E3 .", 2),
}, " ")
local runArp = table.concat({
  rep("A3 C4 E4 A4 E4 C4 A3 C4 E4 A4 E4 C4 A3 C4 E4 C4", 2),
  rep("F3 A3 C4 F4 C4 A3 F3 A3 C4 F4 C4 A3 F3 A3 C4 A3", 2),
  rep("D3 F3 A3 D4 A3 F3 D3 F3 A3 D4 A3 F3 D3 F3 A3 F3", 2),
  rep("E3 G#3 B3 E4 B3 G#3 E3 G#3 B3 E4 B3 G#3 E3 G#3 B3 G#3", 2),
}, " ")

-- casino: swing feel on the 16th grid = "long (3 steps) short (1 step)" pairs
local swingArp = table.concat({
  rep("C4 - - E4 G4 - - E4 C5 - - G4 E4 - - G4", 2),
  rep("A3 - - C4 E4 - - C4 A4 - - E4 C4 - - E4", 2),
  rep("F3 - - A3 C4 - - A3 F4 - - C4 A3 - - C4", 2),
  rep("G3 - - B3 D4 - - B3 G4 - - D4 B3 - - D4", 2),
}, " ")
local walkingBass = table.concat({
  "C2 - - - E2 - - - G2 - - - A2 - - -", "C3 - - - B2 - - - A2 - - - G2 - - -",
  "A2 - - - C3 - - - E3 - - - C3 - - -", "A2 - - - G2 - - - F2 - - - E2 - - -",
  "F2 - - - A2 - - - C3 - - - A2 - - -", "F2 - - - E2 - - - D2 - - - C2 - - -",
  "G2 - - - B2 - - - D3 - - - B2 - - -", "G2 - - - F2 - - - E2 - - - D2 - - -",
}, " ")
local loungeLead = table.concat({
  "E5 - - G5 - - E5 - C5 - - - D5 - E5 -",
  "G5 - - - - - . . E5 - G5 - A5 - G5 -",
  "A5 - - G5 - - E5 - C5 - - - E5 - - -",
  "D5 - - C5 - - A4 - . . . . . . . .",
  "A5 - - A5 - - G5 - F5 - - - A5 - C6 -",
  "C6 - - - A5 - - - . . F5 - G5 - A5 -",
  "B5 - - A5 - - G5 - D5 - - - G5 - B5 -",
  "D6 - - - - - C6 - B5 - A5 - G5 - - -",
}, " ")


-- Moves every note name in a pattern by `semi` semitones (sharps only, as the patterns are written).
local NAMES = { "C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B" }
local INDEX = {}; for i, n in ipairs(NAMES) do INDEX[n] = i - 1 end
local function transpose(pattern, semi)
  return (pattern:gsub("([A-G]#?)(%d)", function(n, o)
    local v = INDEX[n] + tonumber(o) * 12 + semi
    return NAMES[v % 12 + 1] .. math.floor(v / 12)
  end))
end

-- run2 (the Velvet Room): the run's drive moved to D minor, under a slinking, sultry lead.
local velvetLead = table.concat({
  "E5 - - - - - D#5 - E5 - - - C5 - - -",
  "A4 - - - - - - - . . E5 - F5 - E5 -",
  "C5 - - - - - B4 - C5 - - - A4 - - -",
  "F4 - - - - - - - . . A4 - C5 - D5 -",
  "D5 - - - - - C#5 - D5 - - - A4 - - -",
  "F4 - - - - - - - . . D5 - E5 - F5 -",
  "E5 - - - - - D5 - B4 - - - G#4 - - -",
  "E4 - - - - - - - . . . . . . . .",
}, " ")
-- run3 (the Buffet): E minor, slower and heavier: a stomping bass, a low groaning lead.
local buffetBass = table.concat({
  rep("A1 - . A1 - . A2 . A1 - . A1 - . G1 .", 2),
  rep("F1 - . F1 - . F2 . F1 - . F1 - . E1 .", 2),
  rep("D1 - . D1 - . D2 . D1 - . D1 - . C2 .", 2),
  rep("E1 - . E1 - . E2 . E1 - . E1 - . D2 .", 2),
}, " ")
local buffetLead = table.concat({
  "A3 - - - - - - - C4 - - - B3 - A3 -",
  "E3 - - - - - - - . . . . . . . .",
  "F3 - - - A3 - - - C4 - - - A3 - - -",
  "G#3 - - - - - - - . . . . . . . .",
  "D4 - - - C4 - - - A3 - - - F3 - - -",
  "E3 - - - - - - - . . . . A3 - C4 -",
  "B3 - - - - - A3 - G#3 - - - E3 - - -",
  "E3 - - - - - - - . . . . . . . .",
}, " ")

-- spin: the roulette wheel at the start of a run, a bright carnival loop in C (4 bars) until you take the result
local spinBass = table.concat({
  "C3 . . . G2 . . . C3 . . . G2 . . .", "F2 . . . C3 . . . F2 . . . C3 . . .",
  "G2 . . . D3 . . . G2 . . . D3 . . .", "C3 . . . G2 . . . C3 . E2 . G2 . . .",
}, " ")
local spinArp = table.concat({
  "C5 E5 G5 C6 G5 E5 C5 E5 G5 C6 G5 E5 C5 E5 G5 E5", "F4 A4 C5 F5 C5 A4 F4 A4 C5 F5 C5 A4 F4 A4 C5 A4",
  "G4 B4 D5 G5 D5 B4 G4 B4 D5 G5 D5 B4 G4 B4 D5 B4", "C5 E5 G5 C6 G5 E5 C5 E5 G5 C6 G5 E5 C6 . . .",
}, " ")
local spinLead = table.concat({
  "G5 - E5 - C5 - E5 - G5 - - - A5 - G5 -", "F5 - A5 - C6 - A5 - F5 - - - E5 - D5 -",
  "D5 - G5 - B5 - G5 - D5 - - - F5 - E5 -", "C5 - E5 - G5 - C6 - - - . . . . . .",
}, " ")

-- backroom: the fixer's room. D minor, slow and sneaky: a plucked bass, a music-box arp on the off-beats, a
-- wavering lead with its own faint echo three steps behind, and a clock ticking. Dm - Dm6 - Bb - A, Dm - Dm(b9)
-- - Gm - A7.
local function rotate(pattern, n) -- moves the last n steps to the front (for the echo)
  local t = {}
  for tok in pattern:gmatch("%S+") do t[#t + 1] = tok end
  local out = {}
  for i = 1, #t do out[i] = t[(i - 1 - n) % #t + 1] end
  return table.concat(out, " ")
end
local backBass = table.concat({
  "D2 - . . A2 - . . D2 - . . A2 - . .", "D2 - . . B2 - . . D2 - . . B2 - . .",
  "Bb1 - . . F2 - . . Bb1 - . . F2 - . .", "A1 - . . E2 - . . A1 - . . C#2 - . .",
  "D2 - . . A2 - . . D2 - . . A2 - . .", "D2 - . . Eb2 - . . D2 - . . Eb2 - . .",
  "G1 - . . D2 - . . G1 - . . Bb1 - . .", "A1 - . . E2 - . . A1 - . G#1 - A1 - .",
}, " ")
local backArp = table.concat({
  ". . F4 . . . A4 . . . F4 . . . D5 .", ". . F4 . . . B4 . . . F4 . . . D5 .",
  ". . F4 . . . Bb4 . . . F4 . . . D5 .", ". . E4 . . . A4 . . . E4 . . . C#5 .",
  ". . F4 . . . A4 . . . F4 . . . D5 .", ". . F4 . . . A4 . . . F4 . . . Eb5 .",
  ". . G4 . . . Bb4 . . . G4 . . . D5 .", ". . E4 . . . G4 . . . E4 . . . C#5 .",
}, " ")
local backLead = table.concat({
  ". . . . . . . . A4 - - - Bb4 - A4 -", "F4 - - - - - - - . . . . D4 - E4 -",
  "F4 - - - D5 - - - C5 - - - Bb4 - - -", "A4 - - - - - - - C#5 - - - - - . .",
  ". . . . . . . . D5 - - - E5 - F5 -", "Eb5 - - - - - - - D5 - - - C5 - - -",
  "Bb4 - - - G4 - - - Bb4 - - - D5 - - -", "C#5 - - - - - - - E4 - - - A4 - - -",
}, " ")

return {
  backroom = { bpm = 72, steps = 128, channels = {
    bass = { wave = "triangle", vol = 0.56, attack = 0.004, decay = 0.25, sustain = 0.25, release = 0.12, gate = 0.9, pattern = backBass },
    arp  = { wave = "square", duty = 0.125, vol = 0.045, attack = 0.002, decay = 0.2, sustain = 0.05, release = 0.15, gate = 0.5, pattern = backArp },
    lead = { wave = "square", duty = 0.5, vol = 0.09, attack = 0.08, decay = 0.2, sustain = 0.7, release = 0.25,
             vibrato = { rate = 4.5, depth = 0.014 }, gate = 0.95, pattern = backLead },
    echo = { wave = "triangle", vol = 0.11, attack = 0.08, decay = 0.2, sustain = 0.6, release = 0.3,
             vibrato = { rate = 4.5, depth = 0.014 }, gate = 0.9, pattern = rotate(backLead, 3) },
    tick = { wave = "noise", vol = 0.035, pattern = rep("o . . . . . . . o . . . . . . .", 8),
             hits = { o = { freq = 12000, dur = 0.012, attack = 0.001, decay = 0.012, sustain = 0, release = 0.004 } } },
  } },
  spin = { bpm = 152, steps = 64, channels = {
    bass = { wave = "triangle", vol = 0.40, attack = 0.003, decay = 0.08, sustain = 0.5, release = 0.04, gate = 0.7, pattern = spinBass },
    arp  = { wave = "square", duty = 0.125, vol = 0.06, attack = 0.001, decay = 0.04, sustain = 0.2, release = 0.03, gate = 0.5, pattern = spinArp },
    lead = { wave = "square", duty = 0.25, vol = 0.10, attack = 0.005, decay = 0.06, sustain = 0.6, release = 0.05,
             vibrato = { rate = 7, depth = 0.008 }, gate = 0.8, pattern = spinLead },
    hat = { wave = "noise", vol = 0.06, pattern = "o . o . o . o . o . o . o . o .",
            hits = { o = { freq = 10000, dur = 0.02, attack = 0.001, decay = 0.02, sustain = 0, release = 0.005 } } },
  } },
  casino = { bpm = 120, steps = 128, channels = {
    bass = { wave = "triangle", vol = 0.42, attack = 0.004, decay = 0.1, sustain = 0.6, release = 0.05, gate = 0.85, pattern = walkingBass },
    arp  = { wave = "square", duty = 0.25, vol = 0.08, attack = 0.002, decay = 0.06, sustain = 0.3, release = 0.04, gate = 0.7, pattern = swingArp },
    lead = { wave = "square", duty = 0.5, vol = 0.11, attack = 0.01, decay = 0.08, sustain = 0.6, release = 0.08,
             vibrato = { rate = 6, depth = 0.01 }, gate = 0.85, pattern = loungeLead },
    snare = { wave = "noise", vol = 0.10, pattern = ". . . . x . . . . . . . x . . .",
              hits = { x = { freq = 5000, dur = 0.06, attack = 0.001, decay = 0.06, sustain = 0, release = 0.02 } } },
    hat = { wave = "noise", vol = 0.06, pattern = "o . . o o . . o o . . o o . . o",
            hits = { o = { freq = 10000, dur = 0.02, attack = 0.001, decay = 0.02, sustain = 0, release = 0.005 } } },
  } },
  menu = { bpm = 88, steps = 128, channels = {
    bass = { wave = "triangle", vol = 0.45, attack = 0.005, decay = 0.1, sustain = 0.8, release = 0.08, pattern = casinoBass },
    arp  = { wave = "square", duty = 0.25, vol = 0.10, attack = 0.002, decay = 0.08, sustain = 0.3, release = 0.06, gate = 0.6, pattern = casinoArp },
    lead = { wave = "square", duty = 0.5, vol = 0.12, attack = 0.02, decay = 0.1, sustain = 0.7, release = 0.15,
             vibrato = { rate = 5, depth = 0.008 }, pattern = lead },
  } },
  run = { bpm = 140, steps = 128, channels = {
    bass = { wave = "triangle", vol = 0.45, attack = 0.002, decay = 0.05, sustain = 0.7, release = 0.03, gate = 0.8, pattern = runBass },
    arp  = { wave = "square", duty = 0.25, vol = 0.07, attack = 0.001, decay = 0.05, sustain = 0.2, release = 0.03, gate = 0.5, pattern = runArp },
    lead = { wave = "square", duty = 0.5, vol = 0.11, attack = 0.01, decay = 0.08, sustain = 0.7, release = 0.08,
             vibrato = { rate = 6, depth = 0.006 }, pattern = lead },
    kick = { wave = "triangle", vol = 0.45, pattern = "x . . . x . . . x . . . x . . .",
             hits = { x = { freq = 140, slide = -1400, dur = 0.07, attack = 0.001, decay = 0.06, sustain = 0, release = 0.01 } } },
    snare = { wave = "noise", vol = 0.22, pattern = ". . . . x . . . . . . . x . . .",
              hits = { x = { freq = 4000, dur = 0.08, attack = 0.001, decay = 0.08, sustain = 0, release = 0.02 } } },
    hat = { wave = "noise", vol = 0.08, pattern = ". . o . . . o . . . o . . . o .",
            hits = { o = { freq = 9000, dur = 0.025, attack = 0.001, decay = 0.025, sustain = 0, release = 0.005 } } },
  } },
  run2 = { bpm = 132, steps = 128, channels = {
    bass = { wave = "triangle", vol = 0.45, attack = 0.002, decay = 0.05, sustain = 0.7, release = 0.03, gate = 0.8, pattern = transpose(runBass, 5) },
    arp  = { wave = "square", duty = 0.125, vol = 0.06, attack = 0.001, decay = 0.05, sustain = 0.2, release = 0.05, gate = 0.5, pattern = transpose(runArp, 5) },
    lead = { wave = "square", duty = 0.25, vol = 0.11, attack = 0.03, decay = 0.1, sustain = 0.7, release = 0.12,
             vibrato = { rate = 4, depth = 0.012 }, pattern = transpose(velvetLead, 5) },
    kick = { wave = "triangle", vol = 0.42, pattern = "x . . . . . x . x . . . . . . .",
             hits = { x = { freq = 140, slide = -1400, dur = 0.07, attack = 0.001, decay = 0.06, sustain = 0, release = 0.01 } } },
    snare = { wave = "noise", vol = 0.2, pattern = ". . . . x . . . . . . . x . . .",
              hits = { x = { freq = 4000, dur = 0.08, attack = 0.001, decay = 0.08, sustain = 0, release = 0.02 } } },
    hat = { wave = "noise", vol = 0.07, pattern = ". . o . . o o . . . o . . o o .",
            hits = { o = { freq = 9000, dur = 0.025, attack = 0.001, decay = 0.025, sustain = 0, release = 0.005 } } },
  } },
  run3 = { bpm = 116, steps = 128, channels = {
    bass = { wave = "square", duty = 0.5, vol = 0.32, attack = 0.002, decay = 0.08, sustain = 0.7, release = 0.04, gate = 0.9, pattern = transpose(buffetBass, 7) },
    arp  = { wave = "square", duty = 0.25, vol = 0.05, attack = 0.001, decay = 0.05, sustain = 0.2, release = 0.03, gate = 0.5, pattern = transpose(runArp, 7 - 12) },
    lead = { wave = "triangle", vol = 0.2, attack = 0.04, decay = 0.1, sustain = 0.8, release = 0.15,
             vibrato = { rate = 3, depth = 0.015 }, pattern = transpose(buffetLead, 7) },
    kick = { wave = "triangle", vol = 0.5, pattern = "x . . x . . x . x . . x . . . .",
             hits = { x = { freq = 120, slide = -1200, dur = 0.09, attack = 0.001, decay = 0.08, sustain = 0, release = 0.01 } } },
    snare = { wave = "noise", vol = 0.24, pattern = ". . . . x . . . . . . . x . . x",
              hits = { x = { freq = 3000, dur = 0.1, attack = 0.001, decay = 0.1, sustain = 0, release = 0.02 } } },
  } },
}
