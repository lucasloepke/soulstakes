local card_pick = require("src.run.card_pick")
local menu_list = require("src.ui.menu_list")
local grace = require("src.ui.grace")
local save = require("src.save")
local serialize = require("src.core.serialize")
local function memFs(files) files = files or {}; return { files = files, read = function(p) return files[p] end, write = function(p, s) files[p] = s end } end
local cards = { { id = "a" }, { id = "b" }, { id = "c" } }
return {
  grace_blocks_then_allows = function() local g = grace.new(0.2); T.eq(g:ready(), false); g:update(0.1); T.eq(g:ready(), false); g:update(0.15); T.eq(g:ready(), true) end,
  card_pick_ignores_confirm_right_after_opening = function()
    local picked; local cp = card_pick.new(cards, function(c) picked = c end)
    card_pick.action(cp, "confirm"); card_pick.update(cp, 0.5); T.eq(picked, nil)
  end,
  card_pick_ignores_click_right_after_opening = function()
    local picked; local cp = card_pick.new(cards, function(c) picked = c end)
    card_pick.click(cp, 150, 150); card_pick.update(cp, 0.5); T.eq(picked, nil)
  end,
  card_pick_accepts_confirm_after_grace = function()
    local picked; local cp = card_pick.new(cards, function(c) picked = c end)
    card_pick.update(cp, 0.3); card_pick.action(cp, "confirm"); card_pick.update(cp, 0.2); T.eq(picked, cards[1])
  end,
  menu_cancel_drops_pending_press = function()
    local hit = false; local m = menu_list.new({ { label = "A", onConfirm = function() hit = true end } }, {})
    m:action("confirm"); m:cancel(); m:update(0.5); T.eq(hit, false)
  end,
  save_write_keeps_backup = function() local fs = memFs(); local d = save.defaults(); d.chips = 5; save.write(fs, d); d.chips = 9; save.write(fs, d); T.ok(fs.files["save.bak"]); T.eq(serialize.decode(fs.files["save.bak"]).chips, 5) end,
  save_load_falls_back_to_backup = function()
    local fs = memFs({ ["save.lua"] = "return {chips = 3,", ["save.bak"] = "return {chips = 77}" }); T.eq(save.load(fs).chips, 77)
  end,
  decode_rejects_bytecode = function() T.eq(serialize.decode(string.dump(function() return {} end)), nil) end,
}
