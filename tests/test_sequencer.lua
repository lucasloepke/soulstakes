local seq = require("src.audio.sequencer")
local synth = require("src.audio.synth")
local music = require("data.music")
local function round(x) return math.floor(x + 0.5) end
return {
  parse_notes_holds_rests = function()
    local e = seq.parse("A3 - - . C4 .")
    T.eq(#e, 2); T.eq(e[1].step, 0); T.eq(e[1].note, "A3"); T.eq(e[1].len, 3); T.eq(e[2].step, 4); T.eq(e[2].note, "C4"); T.eq(e[2].len, 1)
  end,
  parse_drums = function() local e = seq.parse("x . o ."); T.eq(#e, 2); T.eq(e[1].drum, "x"); T.eq(e[2].drum, "o"); T.eq(e[2].step, 2) end,
  parse_rejects_junk = function() T.ok(not pcall(seq.parse, "A3 zz")) end,
  step_seconds = function() T.near(seq.stepSeconds(120), 0.125) end,
  test_loop_length_and_seam = function()
    local track = { bpm = 120, steps = 16, channels = { lead = { wave = "square", vol = 0.5, attack = 0, decay = 0, sustain = 1, release = 0.2, pattern = "A4 - - - - - - - - - - - - - - -" } } }
    local s = seq.render(track)
    T.eq(#s, round(16 * seq.stepSeconds(120) * synth.RATE))
    T.ok(math.abs(s[1]) < 0.05, "start " .. s[1]); T.ok(math.abs(s[#s]) < 0.05, "end " .. s[#s])
  end,
  tracks_render_in_range = function()
    for name, track in pairs(music) do
      local s = seq.render(track)
      T.eq(#s, round(track.steps * seq.stepSeconds(track.bpm) * synth.RATE), name)
      for i = 1, #s, 97 do T.ok(s[i] >= -1 and s[i] <= 1, name) end
    end
  end,
  patterns_only_known_tokens = function()
    for name, track in pairs(music) do for ch, c in pairs(track.channels) do T.ok(pcall(seq.parse, c.pattern), name .. "." .. ch) end end
  end,
  test_scene_music_names_exist = function()
    local used = {}
    for f in io.popen("ls src/scenes/*.lua"):lines() do
      for name in io.open(f):read("*a"):gmatch('bus%.music%("([%w_]+)"%)') do used[name] = f end
    end
    T.ok(used.menu and used.casino, "expected menu and casino tracks to be used")
    for n = 1, require("src.game.circles").count() do -- the run plays its circle's track
      local name = require("src.game.circles").get(n).music; T.ok(music[name], "circle " .. n .. " uses missing track " .. name)
    end
    for name, f in pairs(used) do T.ok(music[name], f .. " uses missing track " .. name) end
  end,
  tracks_are_not_silent = function()
    for name, track in pairs(music) do local s, peak = seq.render(track), 0; for i = 1, #s do peak = math.max(peak, math.abs(s[i])) end; T.ok(peak > 0.2, name .. " peak " .. peak) end
  end,
  run_music_waits_for_the_wheel = function()
    local src = io.open("src/scenes/run.lua"):read("*a")
    local enter = src:match("function run:enter%(%)(.-)\nend\n")
    local fight = src:match("function run:startFight%(%)(.-)\nend\n")
    T.ok(enter:find('bus.music%("spin"%)'), "the wheel plays the spin jingle")
    T.ok(not enter:find('bus.music%("run"%)'), "no run music while the wheel spins")
    T.ok(fight:find("bus.music%(nil%)"), "the jingle fades out when you take the result")
    T.ok(not fight:find('bus.music%("run"%)'), "the run music waits a moment")
    local update = src:match("function run:update%(dt%)(.-)\nend\n")
    T.ok(update:find('bus.music%(self.circle.music%)'), "the run music (the circle's) starts after the pause")
  end,
  music_nil_fades_out = function()
    local audio = require("src.audio.audio")
    local stopped, vols = 0, {}
    local src = { setVolume = function(_, v) vols[#vols + 1] = v end, stop = function() stopped = stopped + 1 end,
      seek = function() end, play = function() end }
    audio._setTrack("t", src)
    audio.applySettings({ music = 1, sfx = 1, muted = false })
    audio.music("t")
    for _ = 1, 120 do audio.update(1 / 60) end
    audio.music(nil)
    for _ = 1, 120 do audio.update(1 / 60) end
    T.eq(stopped, 1); T.eq(audio.currentMusic(), nil)
  end,
}
