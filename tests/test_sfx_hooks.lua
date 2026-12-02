local bus = require("src.audio.bus")
local menu_list = require("src.ui.menu_list")
local chips = require("src.run.chips")
local board = require("src.plinko.board")
local cfg = require("data.plinko")

local function recording(fn)
  local got = {}
  bus.setHandler({ play = function(n, o) got[#got + 1] = n end, music = function() end, duck = function() end })
  local ok, err = pcall(fn, got)
  bus.setHandler(nil)
  if not ok then error(err, 0) end
  return got
end
local function has(list, name) for _, n in ipairs(list) do if n == name then return true end end return false end
local function item(label, enabled) return { label = label, onConfirm = function() end, enabled = enabled == false and function() return false end or nil } end

return {
  menu_hover_and_press_sound = function()
    local got = recording(function()
      local m = menu_list.new({ item("A"), item("B") }, {}); m:action("down"); m:action("confirm"); m:update(0.2)
    end)
    T.ok(has(got, "ui_hover"), "hover"); T.ok(has(got, "ui_press"), "press")
  end,
  menu_disabled_thunk = function()
    local got = recording(function() local m = menu_list.new({ item("A"), item("B", false) }, {}); m.selected = 2; m:action("confirm") end)
    T.ok(has(got, "ui_disabled"))
  end,
  menu_click_disabled_thunks = function()
    local got = recording(function() local m = menu_list.new({ item("A", false), item("B") }, { x = 0, y = 0, width = 100 }); m:click(10, 5) end)
    T.ok(has(got, "ui_disabled"))
  end,
  menu_no_hover_sound_when_selection_unchanged = function()
    local got = recording(function() local m = menu_list.new({ item("A"), item("B") }, { x = 0, y = 0, width = 100 }); m:hover(10, 5); m:hover(10, 6) end)
    T.eq(#got, 0)
  end,
  test_progress_pitch_range = function()
    T.near(chips.progressPitch(0, 10), 1.0); T.near(chips.progressPitch(5, 10), 1.4)
    T.near(chips.progressPitch(10, 10), 1.8); T.near(chips.progressPitch(25, 10), 1.8); T.near(chips.progressPitch(3, 0), 1.8)
  end,
  chips_manager_reports_color = function()
    local m = chips.newManager(constRng(0.5)); m:drop(0, 0, "green", 1)
    local color; m:update(0.01, { x = 0, y = 0, radius = 8 }, 24, 300, function(v, xp, c) color = c end)
    T.eq(color, "green")
  end,
  board_reports_peg_hits = function()
    local b = board.new(cfg, 0, 0); board.dropBall(b, b.width / 2 + 1)
    local hits = 0
    for i = 1, 300 do board.step(b, 1 / 60, seededRng(1), function() hits = hits + 1 end) end
    T.ok(hits > 0)
  end,
}
