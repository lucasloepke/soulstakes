local synth = require("src.audio.synth")
local function crossings(s, a, b) local n = 0; for i = a + 1, b do if (s[i] > 0) ~= (s[i - 1] > 0) then n = n + 1 end end; return n end
return {
  freq_a4 = function() T.near(synth.freq("A4"), 440, 1e-6) end,
  freq_sharps_flats = function() T.near(synth.freq("C#5"), synth.freq("Db5"), 1e-9); T.near(synth.freq("A5"), 880, 1e-6); T.near(synth.freq("C4"), 261.6256, 1e-3) end,
  length_includes_release = function() local s = synth.render({ wave = "square", freq = 440, dur = 0.1, attack = 0, decay = 0, sustain = 1, release = 0.05 }); T.eq(#s, math.ceil(0.15 * synth.RATE)) end,
  in_range = function()
    for _, w in ipairs({ "square", "triangle", "saw", "noise" }) do
      for _, v in ipairs(synth.render({ wave = w, freq = 300, dur = 0.05, attack = 0.01, decay = 0.01, sustain = 0.5, release = 0.02, vol = 1 })) do T.ok(v >= -1 and v <= 1, w) end
    end
  end,
  ends_silent = function() local s = synth.render({ wave = "square", freq = 440, dur = 0.05, attack = 0, decay = 0, sustain = 1, release = 0.02 }); T.near(s[#s], 0, 0.02) end,
  square_frequency = function()
    local s = synth.render({ wave = "square", freq = 100, dur = 0.1, attack = 0, decay = 0, sustain = 1, release = 0 })
    local n = crossings(s, 1, #s); T.ok(n >= 19 and n <= 21, n)
  end,
  slide_raises_pitch = function()
    local s = synth.render({ wave = "square", freq = 200, slide = 2000, dur = 0.2, attack = 0, decay = 0, sustain = 1, release = 0 })
    local h = math.floor(#s / 2); T.ok(crossings(s, h, #s) > crossings(s, 1, h))
  end,
  noise_deterministic = function()
    local spec = { wave = "noise", freq = 1000, dur = 0.01, attack = 0, decay = 0, sustain = 1, release = 0 }
    T.eq(synth.render(spec)[50], synth.render(spec)[50])
  end,
  mix_extends_and_adds = function() local into = { 0.1 }; synth.mix(into, { 0.2, 0.3 }, 1, 1); T.near(into[1], 0.3); T.near(into[2], 0.3) end,
  clamp_limits = function() local s = synth.clamp({ 2, -3, 0.5 }); T.eq(s[1], 1); T.eq(s[2], -1); T.eq(s[3], 0.5) end,
}
