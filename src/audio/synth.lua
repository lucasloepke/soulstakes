-- Tiny synthesizer: renders one voice into an array of samples in [-1, 1]. Pure.
local synth = { RATE = 22050 }

local SEMI = { C = 0, D = 2, E = 4, F = 5, G = 7, A = 9, B = 11 }

-- "A4" -> 440, "C#5", "Eb3"
function synth.freq(note)
  local letter, acc, oct = note:match("^([A-G])([#b]?)(%-?%d+)$")
  assert(letter, "bad note name " .. tostring(note))
  local midi = (tonumber(oct) + 1) * 12 + SEMI[letter] + (acc == "#" and 1 or acc == "b" and -1 or 0)
  return 440 * 2 ^ ((midi - 69) / 12)
end

local function envelope(spec, t)
  local a, d, s, dur, r = spec.attack or 0, spec.decay or 0, spec.sustain or 1, spec.dur, spec.release or 0
  local function held(x)
    if x < a then return x / a end
    if x < a + d then return 1 - (1 - s) * (x - a) / d end
    return s
  end
  if t < dur then return held(t) end
  if r <= 0 then return 0 end
  return held(dur) * math.max(0, 1 - (t - dur) / r)
end

function synth.render(spec)
  local rate = synth.RATE
  local n = math.ceil((spec.dur + (spec.release or 0)) * rate)
  local out = {}
  local wave, duty, vol = spec.wave or "square", spec.duty or 0.5, spec.vol or 1
  local f0, slide = spec.freq or 440, spec.slide or 0
  local vib = spec.vibrato
  local phase = 0
  local lfsr, held, nextFlip = 0x7ACE, 0, 0
  for i = 1, n do
    local t = (i - 1) / rate
    local f = math.max(1, f0 + slide * t)
    if vib then f = f * (1 + vib.depth * math.sin(2 * math.pi * vib.rate * t)) end
    local v
    if wave == "noise" then
      if t >= nextFlip then
        local bit = ((lfsr % 2) ~= (math.floor(lfsr / 2) % 2)) and 1 or 0 -- 15-bit LFSR feedback
        lfsr = math.floor(lfsr / 2) + bit * 16384
        held = (lfsr % 2 == 1) and 1 or -1
        nextFlip = t + 1 / f
      end
      v = held
    elseif wave == "square" then v = phase < duty and 1 or -1
    elseif wave == "triangle" then v = phase < 0.5 and (phase * 4 - 1) or (3 - phase * 4)
    else v = phase * 2 - 1 end -- saw
    out[i] = v * vol * envelope(spec, t)
    phase = (phase + f / rate) % 1
  end
  return synth.clamp(out)
end

-- Adds samples * gain into `into` starting at 1-based offset, growing it as needed.
function synth.mix(into, samples, offset, gain)
  gain = gain or 1
  local base = (offset or 1) - 1
  for j = #into + 1, base do into[j] = 0 end -- fill any gap so the array has no holes
  for i = 1, #samples do
    local j = base + i
    into[j] = (into[j] or 0) + samples[i] * gain
  end
  return into
end

function synth.clamp(s)
  for i = 1, #s do
    local v = s[i]
    if v > 1 then s[i] = 1 elseif v < -1 then s[i] = -1 end
  end
  return s
end

return synth
