local cheats = require("src.game.cheats")
local defs = require("data.cheats")
local save = require("src.save")
local balance = require("data.balance")

local function rich(n) local s = save.defaults(); s.chips = n or 100000; return s end

return {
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
    cheats.buy(s, "sleeve_holster")
    T.eq(cheats.status(s, "hidden_holster"), "open")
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
    cheats.buy(s, "hidden_holster"); T.eq(cheats.weaponSlots(s), balance.weaponSlots.max)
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
