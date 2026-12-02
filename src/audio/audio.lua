-- Audio engine: renders effects and music once, plays them through capped voice pools,
-- crossfades music and ducks it under big moments. love.* is only touched inside functions.
local synth = require("src.audio.synth")
local seq = require("src.audio.sequencer")
local bus = require("src.audio.bus")

local audio = {}
local effects, tracks, settings = {}, {}, nil
local current, previous -- music: { name, source, level }
local duckT, duckLevel = 0, 1
local CROSSFADE, DUCK = 0.6, 0.35

function audio.effectiveVolume(s, kind)
  if s.muted then return 0 end
  return s[kind] or 1
end

function audio.newVoicePool(max)
  return { max = max, i = 0, next = function(self) self.i = self.i % self.max + 1 return self.i end }
end

-- Mixes a recipe's layers into one sample array. Pure.
function audio.renderEffect(recipe)
  local out = {}
  for _, layer in ipairs(recipe.layers) do
    local offset = math.floor((layer.at or 0) * synth.RATE) + 1
    synth.mix(out, synth.render(layer), offset, 1)
  end
  local peak = 0
  for i = 1, #out do peak = math.max(peak, math.abs(out[i])) end
  if peak > 0.95 then -- layered recipes sum past full scale: scale down instead of clipping
    local k = 0.95 / peak
    for i = 1, #out do out[i] = out[i] * k end
  end
  return synth.clamp(out)
end

local function toSource(samples)
  local sd = love.sound.newSoundData(#samples, synth.RATE, 16, 1)
  for i = 1, #samples do sd:setSample(i - 1, samples[i]) end
  return love.audio.newSource(sd, "static")
end

function audio.load(s)
  settings = s
  for name, recipe in pairs(require("data.sfx")) do
    local base = toSource(audio.renderEffect(recipe))
    local max = recipe.max or 3
    local sources = { base }
    for i = 2, max do sources[i] = base:clone() end
    effects[name] = { sources = sources, pool = audio.newVoicePool(max), vol = recipe.vol or 1 }
  end
  for name, track in pairs(require("data.music")) do
    local src = toSource(seq.render(track))
    src:setLooping(true)
    tracks[name] = src
  end
  bus.setHandler(audio)
end

function audio.applySettings(s)
  settings = s or settings
  audio.update(0)
end

function audio.play(name, opts)
  local e = effects[name]
  if not e or not settings then return end
  opts = opts or {}
  local src = e.sources[e.pool:next()]
  src:stop()
  src:setPitch(math.max(0.1, opts.pitch or 1))
  src:setVolume(e.vol * (opts.volume or 1) * audio.effectiveVolume(settings, "sfx"))
  src:play()
end

-- name nil fades the current track out and leaves silence.
function audio.music(name)
  if current and current.name == name then return end
  if name == nil then
    if current then
      if previous then previous.source:stop() end
      previous, current = current, nil
    end
    return
  end
  local src = tracks[name]
  if not src then return end
  if previous then previous.source:stop() end
  previous = current
  current = { name = name, source = src, level = 0 }
  src:seek(0)
  src:setVolume(0)
  src:play()
end

function audio.currentMusic() return current and current.name end
function audio._setTrack(name, src) tracks[name] = src end -- tests only

function audio.duck(seconds) duckT = math.max(duckT, seconds) end

function audio.update(dt)
  if not settings then return end
  if duckT > 0 then
    duckT = duckT - dt
    duckLevel = math.max(DUCK, duckLevel - dt * 8)
  else
    duckLevel = math.min(1, duckLevel + dt / 0.3)
  end
  local vol = audio.effectiveVolume(settings, "music") * duckLevel
  if current then
    current.level = math.min(1, current.level + dt / CROSSFADE)
    current.source:setVolume(current.level * vol)
  end
  if previous then
    previous.level = previous.level - dt / CROSSFADE
    if previous.level <= 0 then previous.source:stop(); previous = nil
    else previous.source:setVolume(previous.level * vol) end
  end
end

return audio
