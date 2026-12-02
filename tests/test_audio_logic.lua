local bus = require("src.audio.bus")
local audio = require("src.audio.audio")
local synth = require("src.audio.synth")
local sfx = require("data.sfx")
local save = require("src.save")
return {
  test_effective_volume = function()
    T.eq(audio.effectiveVolume({ music = 0.6, sfx = 0.8, muted = true }, "music"), 0)
    T.near(audio.effectiveVolume({ music = 0.6, sfx = 0.8, muted = false }, "music"), 0.6)
    T.eq(audio.effectiveVolume({ music = 0.6, sfx = 0, muted = false }, "sfx"), 0)
  end,
  test_voice_pool_caps = function()
    local p = audio.newVoicePool(4); local seen = {}
    for i = 1, 5 do seen[i] = p:next() end
    T.eq(seen[1], 1); T.eq(seen[4], 4); T.eq(seen[5], 1)
  end,
  bus_noop_by_default = function() bus.setHandler(nil); bus.play("ui_press"); bus.music("casino"); bus.duck(1) end,
  bus_forwards = function()
    local got = {}
    bus.setHandler({ play = function(n, o) got[#got + 1] = { n, o } end, music = function() end, duck = function() end })
    bus.play("chip_red", { pitch = 1.2 }); bus.setHandler(nil)
    T.eq(got[1][1], "chip_red"); T.near(got[1][2].pitch, 1.2)
  end,
  every_sfx_recipe_renders = function()
    local names = { "chip_grey", "chip_green", "chip_blue", "chip_red", "ui_hover", "ui_press", "ui_disabled", "ui_back",
      "card_throw", "enemy_hit", "enemy_die", "player_hurt", "elite_shot", "deal_open", "card_pick", "run_won", "run_lost",
      "plinko_peg", "plinko_bucket", "plinko_jackpot", "bj_card", "bj_bet", "bj_win", "bj_blackjack", "bj_push", "bj_lose" }
    for _, n in ipairs(names) do
      local r = sfx[n]; T.ok(r, "missing sfx " .. n)
      local s = audio.renderEffect(r)
      T.ok(#s > 0 and #s <= 1.5 * synth.RATE, n .. " length " .. #s)
      for i = 1, #s do T.ok(s[i] >= -1 and s[i] <= 1, n) end
    end
  end,
  test_volume_step_clamps = function()
    local options = require("src.scenes.options")
    T.eq(options.stepVolume(1, 1), 1); T.eq(options.stepVolume(0, -1), 0); T.near(options.stepVolume(0.6, 1), 0.7)
    local v = 0; for i = 1, 10 do v = options.stepVolume(v, 1) end; T.eq(v, 1)
    local w = 1; for i = 1, 10 do w = options.stepVolume(w, -1) end; T.eq(w, 0)
  end,
  save_has_settings_defaults = function()
    local fs = { read = function(p) if p == "save.lua" then return "return {chips = 1}" end end, write = function() end }
    local d = save.load(fs); T.near(d.settings.music, 0.6); T.near(d.settings.sfx, 0.8); T.eq(d.settings.muted, false)
  end,
}
