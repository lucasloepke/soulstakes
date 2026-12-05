local transition = require("src.ui.transition")
local scene = require("src.core.scene")
local bus = require("src.audio.bus")

local function setup()
  transition.reset()
  local log = { entered = {}, sounds = {}, music = {} }
  scene.register("a", {})
  scene.register("b", { enter = function(_, p) log.entered[#log.entered + 1] = p end })
  scene.switch("a")
  bus.setHandler({ play = function(n) log.sounds[#log.sounds + 1] = n end,
    music = function(m) log.music[#log.music + 1] = m or "silence" end, duck = function() end })
  return log
end
local function run(sec) for _ = 1, math.floor(sec * 60 + 0.5) do transition.update(1 / 60) end end

return {
  goes_dark_then_switches_then_clears = function()
    local log = setup()
    transition.go("b", { x = 1 }, { sfx = "door_in" })
    T.eq(log.sounds[1], "door_in"); T.eq(transition.busy(), true)
    T.eq(scene.currentName(), "a")
    run(transition.OUT * 0.5); T.ok(transition.alpha() > 0 and transition.alpha() < 1, "fading " .. transition.alpha())
    run(transition.OUT * 0.5 + 0.02); T.eq(scene.currentName(), "b"); T.eq(log.entered[1].x, 1); T.eq(transition.alpha(), 1)
    run(transition.HOLD + transition.IN + 0.05)
    T.eq(transition.alpha(), 0); T.eq(transition.busy(), false)
  end,
  the_fade_steps_like_an_old_console = function()
    setup(); transition.go("b")
    local seen = {}
    for _ = 1, 200 do transition.update(1 / 240); seen[transition.alpha()] = true end
    local n = 0; for a in pairs(seen) do n = n + 1; T.ok(a * 4 == math.floor(a * 4), "a quarter step: " .. a) end
    T.ok(n >= 4, "several steps, got " .. n)
  end,
  a_second_go_while_fading_is_ignored = function()
    local log = setup()
    transition.go("b", nil, { sfx = "door_in" }); transition.go("a", nil, { sfx = "door_out" })
    T.eq(#log.sounds, 1)
    run(transition.OUT + transition.HOLD + transition.IN + 0.1)
    T.eq(scene.currentName(), "b"); T.eq(#log.entered, 1)
  end,
  hush_cuts_the_music_at_the_door = function()
    local log = setup()
    transition.go("b", nil, { hush = true }); T.eq(log.music[1], "silence")
    local log2 = setup(); transition.go("b"); T.eq(#log2.music, 0)
  end,
  the_floor_and_its_doors_use_it = function()
    local function src(f) return io.open("src/scenes/" .. f .. ".lua"):read("*a") end
    T.ok(src("casino"):find('transition.go%(to, nil'), "the floor's stops")
    T.ok(src("backroom"):find('transition.go%("casino"'), "out of the back room")
    for _, f in ipairs({ "blackjack", "plinko", "slots" }) do
      T.ok(not src(f):find('scene.switch%("casino"') and not src(f):find("scene.switch%(EXIT%)"), f .. " leaves through the door")
    end
  end,
}
