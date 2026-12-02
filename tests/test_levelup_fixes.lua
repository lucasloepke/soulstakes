local card_pick = require("src.run.card_pick")
local cards = { { id = "a" }, { id = "b" }, { id = "c" } }
return {
  level_text_does_not_jump_when_deal_opens = function()
    local layout = require("src.run.level_text").layout
    for _, age in ipairs({ 0.05, 0.2, 0.5, 0.9 }) do
      local y1 = layout(age, false); local y2 = layout(age, true)
      T.eq(y1, y2, "age " .. age)
    end
    local _, s0 = layout(0, false); local _, s1 = layout(0.9, false)
    T.ok(s0 > 2 and math.abs(s1 - 1) < 0.1, "slams from big to normal")
  end,
  picked_card_leaves_a_trail = function()
    local cp = card_pick.new(cards, function() end)
    for i = 1, 45 do card_pick.update(cp, 1 / 60) end
    card_pick.action(cp, "confirm")
    for i = 1, 8 do card_pick.update(cp, 1 / 60) end
    local trail = 0; cp.fx:each(function(q) if q.trail then trail = trail + 1 end end)
    T.ok(trail > 0, "trail particles while flying to the slot")
  end,
}
