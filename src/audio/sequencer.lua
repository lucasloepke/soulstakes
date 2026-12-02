-- Renders a looping track (channels of 16th-note patterns) into samples. Pure.
local synth = require("src.audio.synth")
local seq = {}
local FADE = 64

-- Tokens: note name starts a note, "-" holds, "." is silence, "x"/"o" are drum hits.
function seq.parse(pattern)
  local events, step, last = {}, 0, nil
  for tok in pattern:gmatch("%S+") do
    if tok == "-" then
      if last then last.len = last.len + 1 end
    elseif tok == "." then
      last = nil
    elseif tok == "x" or tok == "o" then
      last = { step = step, drum = tok, len = 1 }
      events[#events + 1] = last
    else
      assert(tok:match("^[A-G][#b]?%-?%d+$"), "bad pattern token '" .. tok .. "'")
      last = { step = step, note = tok, len = 1 }
      events[#events + 1] = last
    end
    step = step + 1
  end
  return events, step
end

function seq.stepSeconds(bpm) return 60 / bpm / 4 end

function seq.render(track)
  local stepS = seq.stepSeconds(track.bpm)
  local total = math.floor(track.steps * stepS * synth.RATE + 0.5)
  local buf = {}
  for i = 1, total do buf[i] = 0 end
  for _, ch in pairs(track.channels) do
    local events, plen = seq.parse(ch.pattern)
    for rep = 0, math.ceil(track.steps / plen) - 1 do
      for _, e in ipairs(events) do
        local step = rep * plen + e.step
        if step < track.steps then
          local spec = {}
          for k, v in pairs(ch) do spec[k] = v end
          if e.drum then
            for k, v in pairs(ch.hits[e.drum]) do spec[k] = v end
          else
            spec.freq = synth.freq(e.note)
            spec.dur = e.len * stepS * (ch.gate or 0.9)
          end
          local s = synth.render(spec)
          local start = math.floor(step * stepS * synth.RATE + 0.5)
          for i = 1, #s do -- wrap tails past the end back to the start: seamless loop
            local j = (start + i - 1) % total + 1
            buf[j] = buf[j] + s[i]
          end
        end
      end
    end
  end
  for i = 1, math.min(FADE, total) do
    local k = (i - 1) / FADE
    buf[i] = buf[i] * k
    buf[total - i + 1] = buf[total - i + 1] * k
  end
  return synth.clamp(buf)
end

return seq
