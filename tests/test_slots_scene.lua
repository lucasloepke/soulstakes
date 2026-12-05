-- Drives the slots scene headless with a stubbed love/Game: the Nudge flow, and leaving pays what's shown.
local save = require("src.save")
local function withSlots(cheatsBought, fn)
  local oldLove, oldGame = love, Game
  love = { math = { random = seededRng(5) } }
  Game = { save = save.defaults(), saveNow = function() end }
  Game.save.goldChips, Game.save.slots.spins = 3, 1
  for _, id in ipairs(require("data.weapons").order) do Game.save.unlocked[id] = true end -- no weapon left to win
  for id, l in pairs(cheatsBought) do Game.save.cheats[id] = l end
  package.loaded["src.scenes.slots"] = nil
  local sc = require("src.scenes.slots")
  local ok, err = pcall(function() sc:enter(); sc:update(0.5); fn(sc) end)
  love, Game = oldLove, oldGame
  if not ok then error(err, 0) end
end
local function settle(sc) for _ = 1, 400 do if not sc.spin then return end; sc:update(1 / 60) end; error("reels never stopped") end

return {
  a_nudgeable_spin_waits_and_leaving_pays_it = function()
    withSlots({ held_reel = 1, nudge = 1, extra_reel = 1 }, function(sc)
      local tries = 0
      repeat
        tries = tries + 1; sc:pull(); settle(sc)
        if not sc.pending then sc.list:update(0) end
      until sc.pending or tries > 3
      T.ok(sc.pending, "a non-jackpot result waits on a nudge")
      local before = Game.save.chips
      sc:leave()
      T.eq(sc.pending, nil); T.ok(Game.save.chips >= before + 500, "paid on the way out, extra reel included")
    end)
  end,
  leaving_while_the_reels_spin_pays_the_result = function()
    withSlots({ held_reel = 1, nudge = 1, extra_reel = 1 }, function(sc)
      local r
      repeat -- a spin whose result waits (not the jackpot, which pays at once)
        sc:pull(); r = sc.spin.result
        if r.taken then settle(sc) end
      until not r.taken or Game.save.goldChips == 0
      T.ok(not r.taken, "found a spin that waits on a nudge")
      local before = Game.save.chips
      sc:update(0.2); T.ok(sc.spin, "the reels are still spinning"); sc:leave()
      T.ok(r.taken, "the shown result is paid")
      T.ok(Game.save.chips >= before + 500, "the extra reel's chips too")
    end)
  end,
  nudging_spins_again = function()
    withSlots({ held_reel = 1, nudge = 1 }, function(sc)
      repeat sc:pull(); settle(sc) until sc.pending or Game.save.goldChips == 0
      if not sc.pending then return end
      sc:nudge(); T.ok(sc.spin, "the reels spin again"); settle(sc)
      T.eq(sc.pending, nil); T.ok(sc.result.r.nudged, "showing the nudged result")
    end)
  end,
}
