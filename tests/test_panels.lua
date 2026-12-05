-- The way into a run (circle pick, weapon pick, a circle's intro panel), the opening story, and the panels scene.
local save = require("src.save")
local circles = require("src.game.circles")
local scene = require("src.core.scene")
local function exists(name)
  if require("data.sprites")[name] then return true end
  local f = io.open("assets/sprites/" .. name .. ".png", "rb"); if f then f:close(); return true end
  return false
end

-- Runs fn with a stubbed Game, then puts the globals back.
local function withGame(s, fn)
  local oldGame = Game
  local saved = 0
  Game = { save = s, saveNow = function() saved = saved + 1 end }
  local ok, err = pcall(fn, function() return saved end)
  Game = oldGame
  if not ok then error(err, 0) end
end

-- Registers stand-in scenes that record what they were entered with.
local function stubs(names)
  local seen = {}
  for _, n in ipairs(names) do scene.register(n, { enter = function(_, p) seen[#seen + 1] = { name = n, params = p } end }) end
  return seen
end
local function freshPanels()
  package.loaded["src.scenes.panels"] = nil
  local p = require("src.scenes.panels")
  scene.register("panels", p)
  return p
end
local function list(n) local l = {}; for i = 1, n do l[i] = { title = "T" .. i, text = "line " .. i } end; return l end

return {
  the_flow_skips_what_isnt_needed = function()
    local s = save.defaults()
    T.eq((circles.startFlow(s)), "panels", "a fresh save sees circle 1's panel first")
    s.circle.seen[1] = true
    T.eq((circles.startFlow(s)), "run", "seen: straight into the run")
    s.unlocked.dice = true
    T.eq((circles.startFlow(s)), "pick_weapon", "two weapons: pick one")
    s.circle.open = 2
    T.eq((circles.startFlow(s)), "pick_circle", "two circles: pick one first")
  end,
  the_circle_panel_names_the_circle_and_goes_to_the_run = function()
    local s = save.defaults()
    s.circle.open, s.circle.last = 3, 2
    local name, p = circles.afterWeapon(s)
    T.eq(name, "panels"); T.eq(p.next, "run"); T.eq(#p.list, 1)
    T.eq(p.list[1].title, circles.get(2).panel.title); T.eq(p.list[1].text, circles.get(2).panel.line)
    for _, a in ipairs(p.list[1].art or {}) do T.ok(exists(a.id), "circle panel art " .. a.id) end
  end,
  panels_advance_and_finish = function()
    withGame(save.defaults(), function(saves)
      local seen = stubs({ "run" })
      local p, done = freshPanels(), 0
      scene.switch("panels", { list = list(3), next = "run", nextParams = { x = 1 }, onDone = function() done = done + 1 end })
      p:action("confirm"); T.eq(p.i, 1, "a press right as the panels open is ignored")
      p:update(1)
      p:action("confirm"); T.eq(p.i, 2)
      p:action("confirm"); T.eq(p.i, 2, "a double press can't skip a panel")
      p:update(1); p:action("confirm"); T.eq(p.i, 3); T.eq(#seen, 0)
      p:update(1); p:action("confirm")
      T.eq(#seen, 1); T.eq(seen[1].name, "run"); T.eq(seen[1].params.x, 1)
      T.eq(done, 1); T.ok(saves() >= 1, "saved when the panels finish")
      p:action("confirm"); p:action("back"); T.eq(done, 1, "onDone runs once"); T.eq(#seen, 1)
    end)
  end,
  back_skips_every_panel = function()
    withGame(save.defaults(), function()
      local seen = stubs({ "menu" })
      local p, done = freshPanels(), 0
      scene.switch("panels", { list = list(5), next = "menu", onDone = function() done = done + 1 end })
      p:action("back")
      T.eq(#seen, 1); T.eq(seen[1].name, "menu"); T.eq(done, 1)
    end)
  end,
  a_circles_panel_shows_once = function()
    local s = save.defaults()
    withGame(s, function()
      stubs({ "run" })
      local p = freshPanels()
      scene.switch(circles.startFlow(s))
      T.eq(scene.currentName(), "panels")
      p:action("back")
      T.eq(scene.currentName(), "run"); T.eq(s.circle.seen[1], true)
      T.eq((circles.startFlow(s)), "run", "the second time, no panel")
    end)
  end,
  a_new_save_sees_the_story_once = function()
    local s = save.defaults()
    local name, p = circles.afterIntro(s)
    T.eq(name, "panels"); T.eq(p.next, "menu")
    T.ok(#p.list >= 4 and #p.list <= 6, "4 to 6 story panels")
    p.onDone()
    T.eq(s.story.seen, true)
    T.eq((circles.afterIntro(s)), "menu", "seen: straight to the menu")
    T.eq((circles.afterIntro(nil)), "menu", "no save (tests): the menu")
  end,
  every_story_panel_has_text_and_real_sprites = function()
    for i, panel in ipairs(require("data.story")) do
      T.ok(type(panel.text) == "string" and #panel.text > 0, "panel " .. i .. " has text")
      T.ok(panel.art and #panel.art > 0, "panel " .. i .. " has art")
      for _, a in ipairs(panel.art) do T.ok(exists(a.id), "story panel " .. i .. " sprite " .. a.id) end
    end
  end,
  the_story_replays_from_options = function()
    withGame(save.defaults(), function()
      local seen = stubs({ "panels" })
      package.loaded["src.scenes.options"] = nil
      local opts = require("src.scenes.options")
      local bus = require("src.audio.bus")
      local music = bus.music; bus.music = function() end
      opts:enter()
      bus.music = music
      local row
      for i, k in ipairs(opts.panel.rows) do if k == "story" then row = i end end
      T.ok(row, "Options has a Story row"); T.ok(row < #opts.panel.rows, "above Back")
      opts.panel.row = row; opts:action("confirm")
      T.eq(#seen, 1); T.eq(seen[1].name, "panels"); T.eq(seen[1].params.next, "options")
      T.eq(#seen[1].params.list, #require("data.story"))
    end)
  end,
  the_pause_menu_has_no_story_row = function()
    local panel = require("src.ui.options_panel")
    local p = panel.new({ onBack = function() end })
    for _, k in ipairs(p.rows) do T.ok(k ~= "story", "no story in the shared rows") end
  end,
  pick_circle_defaults_to_the_last_and_remembers = function()
    local s = save.defaults()
    s.circle.open, s.circle.last, s.circle.seen = 3, 2, { true, true, true }
    withGame(s, function(saves)
      local seen = stubs({ "run", "menu" })
      package.loaded["src.scenes.pick_circle"] = nil
      local pc = require("src.scenes.pick_circle")
      scene.register("pick_circle", pc); scene.switch("pick_circle")
      T.eq(pc.sel, 2); pc:update(1)
      pc:action("right"); T.eq(pc.sel, 3)
      pc:action("right"); T.eq(pc.sel, 3, "no fourth circle")
      pc:action("confirm")
      T.eq(s.circle.last, 3); T.ok(saves() >= 1)
      T.eq(seen[#seen].name, "run", "one weapon, panel seen: the run")
      scene.switch("pick_circle"); pc:action("back"); T.eq(seen[#seen].name, "menu")
    end)
  end,
}
