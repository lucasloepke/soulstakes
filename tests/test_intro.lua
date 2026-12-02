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
    local oldGame = Game
    Game = { fonts = {} }
    package.loaded["src.scenes.intro"] = nil
    local intro = require("src.scenes.intro")
    local switches = 0
    scene.register("menu", { enter = function() switches = switches + 1 end })
    scene.register("intro", intro)
    scene.switch("intro")
    intro:keypressed("space") -- too early: ignored
    T.eq(switches, 0)
    intro:update(0.3)
    intro:keypressed("space"); intro:keypressed("return"); intro:mousepressed(10, 10, 1)
    Game = oldGame
    T.eq(switches, 1)
  end,
  intro_ends_on_its_own = function()
    local intro = require("src.scenes.intro")
    local switched = false
    scene.register("menu", { enter = function() switched = true end })
    scene.register("intro", intro); scene.switch("intro")
    for i = 1, 400 do if scene.currentName() == "intro" then intro:update(1 / 60) end end
    T.ok(switched)
  end,
}
