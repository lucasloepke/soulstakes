local slots = require("src.game.slots")
local save = require("src.save")
local stats = require("src.game.stats")
local roulette = require("src.game.roulette")
local wedges = require("data.roulette")
local relics = require("data.relics")
local cfg = require("data.slots")

-- A save that has spun before (the very first spin always pays a weapon; see first_spin_*).
local function fresh() local s = save.defaults(); s.goldChips = 10; s.slots.spins = 1; return s end
local function lockedCount(s) local n = 0; for _, v in pairs(s.unlocked) do if not v then n = n + 1 end end; return n end

return {
  -- back-room cheats (step 7b)
  held_reel_owes_a_weapon_after_one_miss = function()
    local s = fresh(); s.slots.sinceWeapon = 1
    local r = slots.spin(s, constRng(0.99), { pity = 2, nudge = false, extra = false })
    T.eq(r.kind, "weapon"); T.eq(slots.pityLeft(s, { pity = 2 }), 1)
    local s2 = fresh(); s2.slots.sinceWeapon = 1; T.ok(slots.spin(s2, constRng(0.99)).kind ~= "weapon", "no cheat: still one to go")
  end,
  a_nudge_is_offered_only_off_a_weapon = function()
    local s = fresh(); local chips, rel = s.chips, 0
    local r = slots.spin(s, constRng(0.99), { pity = 3, nudge = true, extra = false })
    T.ok(r.kind ~= "weapon" and r.kind ~= "jackpot", r.kind); T.eq(slots.canNudge(r, { nudge = true }), true)
    T.eq(r.taken, nil); T.eq(s.chips, chips); for _ in pairs(s.relics) do rel = rel + 1 end; T.eq(rel, 0)
    T.eq(s.goldChips, 9); T.eq(s.slots.sinceWeapon, 0)
    local w = slots.spin(fresh(), constRng(0), { pity = 3, nudge = true, extra = false })
    T.eq(w.kind, "weapon"); T.eq(w.taken, true); T.eq(slots.canNudge(w, { nudge = true }), false)
  end,
  nudging_rerolls_once_and_pays_the_second = function()
    local s = fresh(); local rig = { pity = 3, nudge = true, extra = false }
    local r = slots.spin(s, constRng(0.99), rig)
    local r2 = slots.nudge(s, r, constRng(0), rig)
    T.eq(r2.kind, "weapon"); T.eq(r2.taken, true); T.eq(r2.nudged, true); T.eq(slots.canNudge(r2, rig), false)
    T.eq(s.unlocked[r2.id], true); T.eq(s.slots.spins, 2); T.eq(s.goldChips, 9); T.eq(s.slots.sinceWeapon, 0)
    local chipsBefore = s.chips; slots.take(s, r); T.eq(r.taken, nil, "the nudged-away result is never paid"); T.eq(s.chips, chipsBefore)
  end,
  taking_pays_the_first = function()
    local s = fresh(); local rig = { pity = 3, nudge = true, extra = false }
    local r = slots.spin(s, constRng(0.99), rig)
    slots.take(s, r); T.eq(r.taken, true); T.eq(s.slots.sinceWeapon, 1)
    local snapshot = s.chips; slots.take(s, r); T.eq(s.chips, snapshot); T.eq(s.slots.sinceWeapon, 1)
  end,
  first_spin_cannot_be_nudged = function()
    local s = save.defaults(); s.goldChips = 1
    local r = slots.spin(s, constRng(0.99), { pity = 3, nudge = true, extra = false })
    T.eq(r.kind, "weapon"); T.eq(r.taken, true)
  end,
  extra_reel_pays_chips_on_top = function()
    local s = fresh(); local before = s.chips
    local r = slots.spin(s, constRng(0), { pity = 3, nudge = false, extra = true })
    T.eq(r.kind, "weapon"); T.eq(#r.reels, 4); T.eq(r.reels[4], "sym_chip"); T.eq(r.extra, cfg.extraPay); T.eq(cfg.extraPay, 500)
    T.eq(s.chips, before + 500)
  end,
  no_rig_is_todays_spin = function()
    for seed = 1, 40 do
      local a, b = fresh(), fresh()
      local ra, rb = slots.spin(a, seededRng(seed)), slots.spin(b, seededRng(seed), { pity = 3, nudge = false, extra = false })
      T.eq(ra.kind, rb.kind); T.eq(ra.id, rb.id); T.eq(a.chips, b.chips); T.eq(#ra.reels, 3)
    end
  end,
  the_scene_pays_a_pending_result_when_you_leave = function()
    local src = io.open("src/scenes/slots.lua"):read("*a")
    T.ok(src:find("function slotsScene:leave%(%)") and src:find("slotsLogic.take"), "leaving takes the shown result")
    T.ok(src:find("slotsScene.quit = slotsScene.leave"), "quitting too")
  end,
  needs_a_gold_chip = function()
    local s = save.defaults()
    T.eq(slots.canSpin(s), false)
    T.eq(slots.spin(s, constRng(0)), nil)
    s.goldChips = 1; T.eq(slots.canSpin(s), true)
  end,
  spin_costs_one_gold_chip = function()
    local s = fresh(); slots.spin(s, constRng(0.99)); T.eq(s.goldChips, 9); T.eq(s.slots.spins, 2)
  end,
  low_roll_unlocks_a_weapon_with_three_of_its_symbol = function()
    local s = fresh()
    local r = slots.spin(s, constRng(0))
    T.eq(r.kind, "weapon"); T.eq(s.unlocked[r.id], true)
    T.eq(r.reels[1], r.reels[2]); T.eq(r.reels[2], r.reels[3])
    T.eq(s.slots.sinceWeapon, 0)
  end,
  pity_guarantees_a_weapon_on_the_third_spin = function()
    local s = fresh()
    local a = slots.spin(s, constRng(0.99)); local b = slots.spin(s, constRng(0.99))
    T.ok(a.kind ~= "weapon" and b.kind ~= "weapon")
    T.eq(slots.spin(s, constRng(0.99)).kind, "weapon")
  end,
  every_result_pays_something = function()
    local rng = seededRng(11)
    for _ = 1, 200 do
      local s = fresh()
      local before = s.chips
      local r = slots.spin(s, rng)
      if r.kind == "chips" or r.kind == "jackpot" then T.ok(s.chips > before)
      elseif r.kind == "relic" then T.eq(s.relics[r.id], 1)
      elseif r.kind == "wedge" then T.eq(s.wedges[r.id], true)
      else T.eq(r.kind, "weapon") end
    end
  end,
  pairs_never_look_like_three_of_a_kind = function()
    local rng = seededRng(5)
    for _ = 1, 300 do
      local s = fresh()
      local r = slots.spin(s, rng)
      if r.kind ~= "weapon" and r.kind ~= "jackpot" then T.ok(not (r.reels[1] == r.reels[2] and r.reels[2] == r.reels[3])) end
    end
  end,
  all_weapons_owned_pays_jackpot_instead = function()
    local s = fresh()
    for k in pairs(s.unlocked) do s.unlocked[k] = true end
    local r = slots.spin(s, constRng(0))
    T.eq(r.kind, "jackpot"); T.eq(s.chips, cfg.jackpot)
    T.eq(lockedCount(s), 0)
  end,
  wedges_run_out_then_relics = function()
    local s = fresh()
    for _, w in ipairs(wedges) do if w.locked then s.wedges[w.id] = true end end
    s.slots.sinceWeapon, s.goldChips = -99, 100 -- keep the pity out of it
    for i = 1, 60 do local r = slots.spin(s, seededRng(i)); T.ok(r.kind ~= "wedge") end
  end,
  wheel_hides_locked_wedges_until_won = function()
    T.eq(#roulette.wheel(wedges, {}), 12)
    T.eq(#roulette.wheel(wedges, { midas = true }), 13)
  end,
  relics_stack_into_stats = function()
    local base = stats.compute({}, {})
    local s = stats.compute({}, {}, nil, { rabbit = 2, flask = 1 })
    T.near(s.speed, base.speed * 1.1); T.eq(s.maxHp, base.maxHp + 10)
  end,
  every_relic_has_art_and_text = function()
    for _, r in ipairs(relics) do T.ok(r.name and r.desc and r.icon and r.stat and r.amount, r.id) end
  end,
  relic_reels_show_the_relic_won = function()
    local rng = seededRng(21)
    local seen = 0
    for _ = 1, 200 do
      local s = fresh()
      local r = slots.spin(s, rng)
      if r.kind == "relic" then
        seen = seen + 1
        local icon
        for _, d in ipairs(relics) do if d.id == r.id then icon = d.icon end end
        local n = 0
        for _, sym in ipairs(r.reels) do if sym == icon then n = n + 1 end end
        T.eq(n, 2, r.id)
      end
    end
    T.ok(seen > 0)
  end,
  first_spin_always_pays_a_weapon = function()
    for seed = 1, 40 do
      local s = save.defaults(); s.goldChips = 1
      local r = slots.spin(s, seededRng(seed))
      T.eq(r.kind, "weapon"); T.eq(s.unlocked[r.id], true)
    end
  end,
  first_spin_with_every_weapon_owned_pays_as_usual = function()
    local s = save.defaults(); s.goldChips = 1
    for id in pairs(s.unlocked) do s.unlocked[id] = true end
    T.eq(slots.spin(s, constRng(0.99)).kind ~= "weapon", true)
  end,
}
