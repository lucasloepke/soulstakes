local menu_list = require("src.ui.menu_list")
local function item(label, enabled) return { label = label, onConfirm = function() end, enabled = enabled == false and function() return false end or nil } end
return {
  down_wraps = function() local m = menu_list.new({ item("A"), item("B") }, {}); m:action("down"); m:action("down"); T.eq(m.selected, 1) end,
  up_wraps = function() local m = menu_list.new({ item("A"), item("B") }, {}); m:action("up"); T.eq(m.selected, 2) end,
  skips_disabled = function() local m = menu_list.new({ item("A"), item("B", false), item("C") }, {}); m:action("down"); T.eq(m.selected, 3) end,
  starts_on_first_enabled = function() local m = menu_list.new({ item("A", false), item("B") }, {}); T.eq(m.selected, 2) end,
  confirm_fires_after_press = function()
    local hit = false; local m = menu_list.new({ { label = "A", onConfirm = function() hit = true end } }, {})
    m:action("confirm"); T.eq(hit, false); m:update(0.1); T.eq(hit, true)
  end,
  confirm_fires_once = function()
    local n = 0; local m = menu_list.new({ { label = "A", onConfirm = function() n = n + 1 end } }, {})
    m:action("confirm"); m:action("confirm"); m:update(0.1); m:update(0.1); T.eq(n, 1)
  end,
  confirm_disabled_does_nothing = function()
    local hit = false; local m = menu_list.new({ item("A"), { label = "B", onConfirm = function() hit = true end, enabled = function() return false end } }, {})
    m.selected = 2; m:action("confirm"); m:update(0.1); T.eq(hit, false)
  end,
  hover_selects_item_under_point = function()
    local m = menu_list.new({ item("A"), item("B"), item("C") }, { x = 100, y = 50, width = 120, spacing = 18 })
    m:hover(150, 50 + 18 + 5); T.eq(m.selected, 2)
  end,
  hover_outside_keeps_selection = function()
    local m = menu_list.new({ item("A"), item("B") }, { x = 100, y = 50, width = 120 }); m:hover(5, 5); T.eq(m.selected, 1)
  end,
  click_confirms_hovered = function()
    local hit; local m = menu_list.new({ item("A"), { label = "B", onConfirm = function() hit = "B" end } }, { x = 0, y = 0, width = 100, spacing = 18 })
    T.ok(m:click(10, 20)); m:update(0.1); T.eq(hit, "B")
  end,
  default_spacing_keeps_buttons_apart = function()
    local m = menu_list.new({ item("A"), item("B") })
    T.ok(m.spacing > menu_list.HEIGHT)
  end,
}
