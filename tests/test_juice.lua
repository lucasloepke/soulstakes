local juice = require("src.ui.juice")
local ticker = require("src.ui.ticker")
local function run(t, target, seconds) local clinks = 0; t:set(target); for i = 1, math.floor(seconds * 60 + 0.5) do clinks = clinks + t:update(1 / 60) end; return clinks end
return {
  test_freeze_caps = function()
    juice.reset(); juice.freeze(0.1); juice.freeze(0.1); juice.freeze(0.1)
    local frozen = 0; for i = 1, 60 do if juice.update(1 / 60) == 0 then frozen = frozen + 1 / 60 end end
    T.ok(frozen <= 0.12 + 1e-6, "frozen " .. frozen)
  end,
  freeze_returns_zero_dt = function() juice.reset(); juice.freeze(0.05); T.eq(juice.update(1 / 60), 0) end,
  unfrozen_passes_dt = function() juice.reset(); T.near(juice.update(0.016), 0.016) end,
  shake_offset_zero_when_idle = function() juice.reset(); local x, y = juice.offset(seededRng(1)); T.eq(x, 0); T.eq(y, 0) end,
  shake_offsets_while_active = function() juice.reset(); juice.shake(4, 0.2); local any = false; local r = seededRng(2); for i = 1, 10 do local x, y = juice.offset(r); if x ~= 0 or y ~= 0 then any = true end end; T.ok(any) end,
  shake_decays_to_zero = function() juice.reset(); juice.shake(4, 0.2); for i = 1, 20 do juice.update(1 / 60) end; local x, y = juice.offset(seededRng(3)); T.eq(x, 0); T.eq(y, 0) end,
  test_ticker_reaches_target = function() local t = ticker.new(0); run(t, 1000, 0.6); T.eq(t.shown, 1000) end,
  ticker_counts_down_too = function() local t = ticker.new(1000); run(t, 250, 0.6); T.eq(t.shown, 250) end,
  test_ticker_clink_budget = function() local t = ticker.new(0); T.ok(run(t, 1000, 0.6) <= 16) end,
  ticker_small_change_clinks_once = function() local t = ticker.new(0); T.eq(run(t, 1, 0.6), 1); T.eq(t.shown, 1) end,
  ticker_no_change_no_clink = function() local t = ticker.new(5); T.eq(run(t, 5, 0.6), 0) end,
}
