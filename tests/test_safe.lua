-- The vault is a safe you crack by standing in its ring; the chest is redrawn (step 9).
local V = require("data.arena").vaults

local function pngSize(name)
  local f = io.open("assets/sprites/" .. name .. ".png", "rb")
  if not f then return nil end
  local head = f:read(24); f:close()
  local function be(i) local a, b, c, d = head:byte(i, i + 3); return ((a * 256 + b) * 256 + c) * 256 + d end
  return be(17), be(21)
end

return {
  the_safe_and_chest_art_exists_at_its_sizes = function()
    local want = { arena_safe = { 28, 30 }, arena_safe_open = { 28, 30 }, arena_safe_door = { 8, 24 },
      arena_safe_dial = { 11, 11 }, arena_chest = { 24, 20 }, arena_chest_open = { 24, 20 } }
    for name, size in pairs(want) do
      local w, h = pngSize(name)
      T.eq(w, size[1], name .. " width"); T.eq(h, size[2], name .. " height")
    end
    T.eq(pngSize("arena_vault"), nil, "the old vault chest is gone")
  end,
  the_dial_turns_one_way_then_back_then_on = function()
    local view = require("src.run.vault_view")
    T.eq(view.dialAngle(0), 0)
    local function dir(a, b) return view.dialAngle(b) - view.dialAngle(a) end
    local third = V.need / 3
    T.ok(dir(0.1 * third, 0.9 * third) > 0, "first third turns right")
    T.ok(dir(1.1 * third, 1.9 * third) < 0, "second third turns back")
    T.ok(dir(2.1 * third, 2.9 * third) > 0, "last third turns right again")
    T.ok(math.abs(view.dialAngle(third + 1e-6) - view.dialAngle(third - 1e-6)) < 0.01, "no jump between thirds")
  end,
  the_dial_clicks_24_times = function()
    local view = require("src.run.vault_view")
    T.eq(view.notch(0), 0)
    T.eq(view.notch(V.need / 2), 12)
    T.eq(view.notch(V.need), 24)
  end,
  the_open_safe_lingers_then_fades = function()
    local view = require("src.run.vault_view")
    T.eq(view.openedAlpha(0), 1)
    T.eq(view.openedAlpha(1), 1)
    T.ok(view.openedAlpha(1.5) > 0 and view.openedAlpha(1.5) < 1, "fading")
    T.eq(view.openedAlpha(1.8), 0)
    T.eq(view.openedAlpha(5), 0)
  end,
}
