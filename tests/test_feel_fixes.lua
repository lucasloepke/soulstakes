local bus = require("src.audio.bus")
local function recording(fn)
  local got = {}
  bus.setHandler({ play = function(n) got[#got + 1] = n end, music = function() end, duck = function() end })
  local ok, err = pcall(fn, got); bus.setHandler(nil)
  if not ok then error(err, 0) end
  return got
end
local function count(list, name) local n = 0; for _, x in ipairs(list) do if x == name then n = n + 1 end end; return n end

return {
  haul_counter_is_silent = function()
    local cc = require("src.ui.chip_counter")
    local got = recording(function()
      cc.reset("haul", 0); cc.setSilent("haul", true)
      for i = 1, 60 do cc.set("haul", i); cc.update(1 / 60) end
    end)
    T.eq(count(got, "chip_grey"), 0)
  end,
  save_counter_clinks_on_gain_not_on_spend = function()
    local cc = require("src.ui.chip_counter")
    local up = recording(function() cc.reset("save", 0); cc.set("save", 100); for i = 1, 40 do cc.update(1 / 60) end end)
    T.ok(count(up, "chip_grey") > 0)
    local down = recording(function() cc.reset("save", 100); cc.set("save", 50); for i = 1, 40 do cc.update(1 / 60) end end)
    T.eq(count(down, "chip_grey"), 0)
  end,
  effects_do_not_clip = function()
    local audio = require("src.audio.audio")
    for name, recipe in pairs(require("data.sfx")) do
      local s, clipped = audio.renderEffect(recipe), 0
      for i = 1, #s do if math.abs(s[i]) >= 0.999 then clipped = clipped + 1 end end
      T.ok(clipped <= #s * 0.01, name .. " clips " .. clipped .. "/" .. #s)
    end
  end,
  options_click_zones = function()
    local o = require("src.scenes.options")
    T.eq(o.clickStep(o.BAR_X + 5), -1)
    T.eq(o.clickStep(o.BAR_X + 95), 1)
    T.eq(o.clickStep(o.BAR_X - 60), nil) -- the label only selects the row
  end,
  blackjack_back_mid_hand_thunks = function()
    local save = require("src.save")
    local oldLove, oldGame = love, Game
    love = { math = { random = seededRng(5) } }
    Game = { save = save.defaults(), saveNow = function() end }; Game.save.chips = 1000
    package.loaded["src.scenes.blackjack"] = nil
    local sc = require("src.scenes.blackjack")
    local got = recording(function()
      sc:enter(); sc:deal(); sc.hand = require("src.blackjack.rules").deal(deckFrom({ 10, 10, 6, 9 })); sc:afterAction()
      sc:action("back")
    end)
    love, Game = oldLove, oldGame
    T.ok(count(got, "ui_disabled") >= 1)
  end,
}
