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

return {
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
}
