local panel = require("src.ui.options_panel")
local pause = require("src.run.pause")
local save = require("src.save")

local function withGame(fn)
  local old = Game
  Game = { save = save.defaults(), saveNow = function() end }
  local ok, err = pcall(fn)
  Game = old
  if not ok then error(err, 0) end
end

local function rowOf(p, key) for i, k in ipairs(panel.ROWS) do if k == key then return i end end end

return {
  aim_style_row_cycles = function()
    withGame(function()
      local p = panel.new({ onBack = function() end })
      p.row = rowOf(p, "aim")
      T.eq(Game.save.settings.aim, "movement")
      p:action("right"); T.eq(Game.save.settings.aim, "mouse")
      p:action("right"); T.eq(Game.save.settings.aim, "auto")
      p:action("left"); T.eq(Game.save.settings.aim, "mouse")
      p:action("confirm"); T.eq(Game.save.settings.aim, "auto")
    end)
  end,
  back_calls_on_back = function()
    withGame(function()
      local backs = 0
      local p = panel.new({ onBack = function() backs = backs + 1 end })
      p:action("back"); T.eq(backs, 1)
      p.row = rowOf(p, "back"); p:action("confirm"); T.eq(backs, 2)
    end)
  end,
  pause_menu_opens_options = function()
    withGame(function()
      local run = { paused = true }
      local pz = pause.new(run)
      local labels = {}
      for _, it in ipairs(pz.list.items) do labels[#labels + 1] = it.label end
      T.eq(table.concat(labels, ","), "Resume,Options,Abandon Run")
      pz.list.items[2].onConfirm()
      T.ok(pz.options ~= nil)
      pz.options:action("back")
      T.eq(pz.options, nil); T.eq(run.paused, true)
    end)
  end,
  r_cycles_aim_from_any_row = function()
    withGame(function()
      local p = panel.new({ onBack = function() end })
      p.row = 1
      p:action("aim"); T.eq(Game.save.settings.aim, "mouse")
      p:action("aim"); T.eq(Game.save.settings.aim, "auto")
      T.eq(p.row, 1)
    end)
  end,
  r_is_the_aim_key = function()
    local input = require("src.core.input")
    T.eq(input.menuAction("key", "r"), "aim")
    T.eq(input.menuAction("pad", "y"), "aim")
  end,
  aim_row_shows_the_key = function() T.eq(panel.LABELS.aim, "Aim style (R)") end,
}
