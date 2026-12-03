local card_pick = require("src.run.card_pick")
local cards = { { id = "a" }, { id = "b" }, { id = "c" } }
local function step(cp, seconds) for i = 1, math.floor(seconds * 60 + 0.5) do card_pick.update(cp, 1 / 60) end end
return {
  test_card_pick_locked_while_animating = function()
    local picked = 0; local cp = card_pick.new(cards, function() picked = picked + 1 end)
    step(cp, 0.1); card_pick.action(cp, "confirm"); step(cp, 0.1); card_pick.click(cp, 150, 150)
    step(cp, 2); T.eq(picked, 0, "presses during the fly-in are ignored")
  end,
  pick_fires_only_after_fly_out = function()
    local picked; local cp = card_pick.new(cards, function(c) picked = c end)
    step(cp, 1.0); T.ok(card_pick.ready(cp), "cards landed")
    card_pick.action(cp, "confirm"); step(cp, 0.2)
    T.eq(picked, nil, "still flying to the slot")
    step(cp, 0.5); T.eq(picked, cards[1])
  end,
  second_confirm_during_fly_out_ignored = function()
    local n = 0; local cp = card_pick.new(cards, function() n = n + 1 end)
    step(cp, 1.0); card_pick.action(cp, "confirm"); step(cp, 0.15); card_pick.action(cp, "right"); card_pick.action(cp, "confirm")
    step(cp, 1.0); T.eq(n, 1)
  end,
  cards_land_staggered = function()
    local cp = card_pick.new(cards, function() end)
    step(cp, 0.12)
    T.ok(card_pick.landed(cp, 1) == false or card_pick.landed(cp, 3) == false, "not all at once")
    step(cp, 1.0); for i = 1, 3 do T.ok(card_pick.landed(cp, i)) end
  end,
  picked_card_flies_to_its_slot = function() -- Review Focus 5
    local cp = card_pick.new({ { kind = "passive", id = "weighted_felt" } }, function() end, function(card) return 140, 330 end)
    local x, y = card_pick.flyTarget(cp); T.eq(x, 140); T.eq(y, 330)
  end,
  fallback_card_flies_to_the_old_spot = function()
    local cp = card_pick.new({ { kind = "fallback", id = "small_fortune" } }, function() end, function() return nil end)
    local x, y = card_pick.flyTarget(cp); T.eq(x, 19); T.eq(y, 341)
  end,
}
