local scene = require("src.core.scene")
return {
  intro_timeline_letters = function()
    local intro = require("src.scenes.intro")
    local letters = {}
    for _, e in ipairs(intro.timeline) do if e.letter then letters[#letters + 1] = e end end
    T.eq(#letters, 10)
    local word = ""; for _, e in ipairs(letters) do word = word .. e.letter end
    T.eq(word, "SOULSTAKES")
    for i = 2, #letters do T.ok(letters[i].at > letters[i - 1].at) end
    local fire; for _, e in ipairs(intro.timeline) do if e.fire then fire = e.at end end
    T.ok(fire and fire > letters[#letters].at, "fire comes after the last letter")
  end,
  test_intro_skip_once = function()
    package.loaded["src.scenes.intro"] = nil
    local intro = require("src.scenes.intro")
    local switches = 0
    scene.register("menu", { enter = function() switches = switches + 1 end })
    scene.register("intro", intro)
    scene.switch("intro")
    intro:keypressed("space") -- too early: ignored
    intro:update(0.3)
    intro:keypressed("space"); intro:keypressed("return"); intro:mousepressed(10, 10, 1)
    T.eq(switches, 0, "a short fade plays before the menu")
    for i = 1, 60 do if scene.currentName() == "intro" then intro:update(1 / 60) end end
    T.eq(switches, 1)
  end,
  intro_waits_for_a_press = function()
    package.loaded["src.scenes.intro"] = nil
    local intro = require("src.scenes.intro")
    local switched = false
    scene.register("menu", { enter = function() switched = true end })
    scene.register("intro", intro); scene.switch("intro")
    for i = 1, 60 * 30 do intro:update(1 / 60) end -- 30 seconds
    T.eq(switched, false, "the title screen never advances by itself")
    T.ok(intro:promptVisible(), "the press-any-button prompt is showing")
  end,
  prompt_hidden_at_first = function()
    package.loaded["src.scenes.intro"] = nil
    local intro = require("src.scenes.intro")
    scene.register("intro", intro); scene.switch("intro")
    intro:update(1.0); T.eq(intro:promptVisible(), false)
  end,
}
