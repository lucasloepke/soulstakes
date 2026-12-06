local cheats = require("src.game.cheats")
local defs = require("data.cheats")
local save = require("src.save")
local balance = require("data.balance")

local function rich(n) local s = save.defaults(); s.chips = n or 100000; return s end

return {
  no_stubs_left = function() for _, n in ipairs(defs.nodes) do T.ok(not n.stub, n.id) end end,
  the_ten_new_cheats_cost_what_the_spec_says = function()
    local want = { magnet = { 1500 }, bumper_pegs = { 4000 }, gold_buckets = { 9000 }, second_ball = { 18000 },
      held_reel = { 2000 }, nudge = { 5000 }, extra_reel = { 10000 }, weighted_wheel = { 1500, 4000, 9000 }, respin = { 6000 },
      rip_curses = { 12000 } }
    for id, costs in pairs(want) do
      local n = defs.byId[id]; T.ok(n, id); T.eq(#n.costs, #costs, id)
      for i, c in ipairs(costs) do T.eq(n.costs[i], c, id) end
      T.eq(n.icon, "cheat_" .. id)
    end
    T.eq(defs.byId.bumper_pegs.requires, "magnet"); T.eq(defs.byId.gold_buckets.requires, "bumper_pegs")
    T.eq(defs.byId.second_ball.requires, "gold_buckets"); T.eq(defs.byId.nudge.requires, "held_reel")
    T.eq(defs.byId.extra_reel.requires, "nudge"); T.eq(defs.byId.respin.requires, "weighted_wheel")
    T.eq(defs.byId.rip_curses.requires, "respin")
  end,
  an_empty_rig_changes_nothing = function()
    local s = save.defaults()
    local p, sl, r = cheats.rig(s, "plinko"), cheats.rig(s, "slots"), cheats.rig(s, "roulette")
    T.eq(p.magnet, false); T.eq(p.bumpers, false); T.eq(p.gold, false); T.eq(p.second, false)
    T.eq(sl.pity, 3); T.eq(sl.nudge, false); T.eq(sl.extra, false)
    T.eq(r.weight, 0); T.eq(r.respin, false); T.eq(r.noCurses, false)
  end,
  the_rig_follows_what_you_bought = function()
    local s = rich(); cheats.buy(s, "held_reel"); cheats.buy(s, "weighted_wheel"); cheats.buy(s, "weighted_wheel"); cheats.buy(s, "magnet")
    T.eq(cheats.rig(s, "slots").pity, 2); T.eq(cheats.rig(s, "roulette").weight, 2); T.eq(cheats.rig(s, "plinko").magnet, true)
    T.eq(cheats.total(s), 4)
  end,
  every_node_has_costs_and_a_known_requirement = function()
    for _, n in ipairs(defs.nodes) do
      if not n.stub then
        T.ok(#n.costs >= 1, n.id .. " has costs"); T.ok(type(n.name) == "string" and type(n.desc) == "string", n.id)
        if n.requires then T.ok(defs.byId[n.requires], n.id .. " requires a real node") end
      end
    end
  end,
  a_new_save_has_no_cheats_and_the_room_shut = function()
    local s = save.defaults()
    T.eq(cheats.level(s, "sleeve_holster"), 0); T.eq(cheats.backRoomOpen(s), false)
    s.slots.spins = 1; T.eq(cheats.backRoomOpen(s), true)
  end,
  buying_takes_the_chips_up_front = function()
    local s = rich(3000)
    local ok = cheats.buy(s, "sleeve_holster")
    T.eq(ok, true); T.eq(s.chips, 500); T.eq(cheats.level(s, "sleeve_holster"), 1)
  end,
  no_credit = function()
    local s = rich(2499)
    local ok, why = cheats.buy(s, "sleeve_holster")
    T.eq(ok, false); T.eq(why, "chips"); T.eq(s.chips, 2499); T.eq(cheats.level(s, "sleeve_holster"), 0)
  end,
  a_node_needs_its_requirement = function()
    local s = rich()
    local ok, why = cheats.buy(s, "hidden_holster")
    T.eq(ok, false); T.eq(why, "locked")
    T.eq(cheats.status(s, "hidden_holster"), "locked")
    cheats.buy(s, "sleeve_holster"); s.circle.wins[2] = 1
    T.eq(cheats.status(s, "hidden_holster"), "open")
  end,
  hidden_holster_waits_for_lady_luck = function()
    local s = rich(); cheats.buy(s, "sleeve_holster")
    T.eq(defs.byId.hidden_holster.requiresWin, 2); T.eq(defs.byId.hidden_holster.costs[1], 15000)
    T.eq(cheats.status(s, "hidden_holster"), "locked")
    local ok, why = cheats.buy(s, "hidden_holster"); T.eq(ok, false); T.eq(why, "locked")
    T.eq(cheats.lockText(s, "hidden_holster"), "Beat Lady Luck first.")
    s.circle.wins[2] = 1
    T.eq(cheats.status(s, "hidden_holster"), "open"); T.eq(cheats.lockText(s, "hidden_holster"), nil)
  end,
  the_cheat_requirement_comes_first = function()
    local s = rich(); s.circle.wins[2] = 1
    T.eq(cheats.lockText(s, "hidden_holster"), "Buy Sleeve Holster first.")
  end,
  an_owned_hidden_holster_survives_the_gate = function()
    local s = rich(); s.cheats.sleeve_holster = 1; s.cheats.hidden_holster = 1
    T.eq(cheats.status(s, "hidden_holster"), "max"); T.eq(cheats.weaponSlots(s), balance.weaponSlots.max)
  end,
  a_save_without_wins_is_locked_not_broken = function()
    local s = rich(); s.cheats.sleeve_holster = 1; s.circle.wins = {}
    T.eq(cheats.status(s, "hidden_holster"), "locked")
  end,
  a_gated_node_is_not_affordable = function()
    local s = rich(20000)
    for _, n in ipairs(defs.nodes) do if n.id ~= "hidden_holster" and not n.stub then s.cheats[n.id] = #n.costs end end
    T.eq(cheats.anyAffordable(s), false)
  end,
  levels_cost_more_and_stop_at_max = function()
    local s = rich()
    T.eq(cheats.cost(s, "lined_pockets"), 1500); cheats.buy(s, "lined_pockets")
    T.eq(cheats.cost(s, "lined_pockets"), 4000); cheats.buy(s, "lined_pockets")
    T.eq(cheats.cost(s, "lined_pockets"), 9000); cheats.buy(s, "lined_pockets")
    T.eq(cheats.cost(s, "lined_pockets"), nil); T.eq(cheats.status(s, "lined_pockets"), "max")
    local ok, why = cheats.buy(s, "lined_pockets"); T.eq(ok, false); T.eq(why, "max")
  end,
  weapon_slots_come_from_the_holsters = function()
    local s = rich()
    T.eq(cheats.weaponSlots(s), 1)
    cheats.buy(s, "sleeve_holster"); T.eq(cheats.weaponSlots(s), 2)
    s.circle.wins[2] = 1; cheats.buy(s, "hidden_holster"); T.eq(cheats.weaponSlots(s), balance.weaponSlots.max)
  end,
  lined_pockets_raise_the_death_share = function()
    local s = rich()
    T.near(cheats.deathKeep(s), balance.deathKeep)
    cheats.buy(s, "lined_pockets"); cheats.buy(s, "lined_pockets"); cheats.buy(s, "lined_pockets")
    T.near(cheats.deathKeep(s), balance.deathKeep + 0.15, 1e-9)
  end,
  shown_once_the_requirement_is_bought_else_a_question_mark = function()
    local s = rich()
    T.eq(cheats.shown(s, "marked_deck"), "hidden") -- needs Peek
    T.eq(cheats.shown(s, "card_swap"), "none")     -- two steps away: not drawn at all
    cheats.buy(s, "peek")
    T.eq(cheats.shown(s, "marked_deck"), "full"); T.eq(cheats.shown(s, "card_swap"), "hidden")
  end,
  something_affordable = function()
    local s = rich(0); T.eq(cheats.anyAffordable(s), false)
    s.chips = 1199; T.eq(cheats.anyAffordable(s), false); s.chips = 1200; T.eq(cheats.anyAffordable(s), true)
  end,
  cheats_survive_a_save_round_trip = function()
    local files = {}
    local fs = { read = function(p) return files[p] end, write = function(p, x) files[p] = x end }
    local s = rich(); cheats.buy(s, "peek"); s.backRoom.met = true
    save.write(fs, s)
    local l = save.load(fs)
    T.eq(cheats.level(l, "peek"), 1); T.eq(l.backRoom.met, true)
  end,
}
