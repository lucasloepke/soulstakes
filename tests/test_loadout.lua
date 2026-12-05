local loadout = require("src.ui.loadout")
local deal = require("src.game.deal")
return {
  two_rows_with_locked_weapon_slots = function()
    local st = deal.newState(3, "deck")
    local L = loadout.layout(st, 8, 352)
    T.eq(#L.weapons, 3); T.eq(#L.passives, 5)
    T.ok(L.weapons[1].item and not L.weapons[1].locked); T.ok(L.weapons[2].locked and L.weapons[3].locked)
    T.ok(L.weapons[1].y < L.passives[1].y)
  end,
  rows_sit_on_the_bottom_edge = function()
    local L = loadout.layout(deal.newState(1, "deck"), 8, 352)
    T.eq(L.passives[1].y + loadout.SLOT, 352); T.eq(L.weapons[1].y + loadout.SLOT + 4, L.passives[1].y)
    T.eq(L.passives[2].x - L.passives[1].x, loadout.SLOT + 4); T.eq(L.weapons[1].x, 8)
  end,
  evolved_weapon_shows_evo = function()
    local st = deal.newState(8, "dice"); st.weapons[1].evolved = true
    local it = loadout.layout(st, 8, 352).weapons[1].item
    T.eq(it.icon, "icon_snake_eyes"); T.eq(it.level, "EVO")
  end,
  passives_keep_the_order_taken = function()
    local st = deal.newState(1, "deck")
    deal.apply(st, { kind = "passive", id = "soft_shoes" }); deal.apply(st, { kind = "passive", id = "house_edge" })
    local L = loadout.layout(st, 8, 352)
    T.eq(L.passives[1].item.icon, "icon_shoes"); T.eq(L.passives[2].item.icon, "icon_edge"); T.eq(L.passives[3].item, nil)
  end,
  new_passive_lands_in_next_free_slot = function()
    local st = deal.newState(1, "deck")
    deal.apply(st, { kind = "passive", id = "house_edge" }); deal.apply(st, { kind = "passive", id = "soft_shoes" })
    local L = loadout.layout(st, 8, 352)
    local x, y = loadout.slotFor(st, { kind = "passive", id = "comp_drinks" })
    T.eq(x, L.passives[3].x + 11); T.eq(y, L.passives[3].y + 11)
    x = loadout.slotFor(st, { kind = "passive", id = "house_edge" }); T.eq(x, L.passives[1].x + 11)
  end,
  weapon_card_lands_in_the_weapon_slot = function()
    local st = deal.newState(1, "deck")
    local L = loadout.layout(st, 8, 352)
    local x, y = loadout.slotFor(st, { kind = "weapon" })
    T.eq(x, L.weapons[1].x + 11); T.eq(y, L.weapons[1].y + 11)
  end,
  holsters_open_weapon_slots_and_weapons_fill_them_in_order = function()
    local st = deal.newState(2, "deck", { slots = 2, pool = { { id = "dice", level = 1 } } })
    local L = loadout.layout(st, 8, 352)
    T.ok(not L.weapons[2].locked and L.weapons[2].item == nil); T.ok(L.weapons[3].locked)
    local x = loadout.slotFor(st, { kind = "weapon", id = "dice", new = true }); T.eq(x, L.weapons[2].x + 11)
    deal.apply(st, { kind = "weapon", id = "dice", new = true, startLevel = 1 })
    L = loadout.layout(st, 8, 352)
    T.eq(L.weapons[2].item.icon, "icon_dice"); T.eq(L.weapons[2].item.level, 1)
    x = loadout.slotFor(st, { kind = "weapon", id = "dice" }); T.eq(x, L.weapons[2].x + 11)
  end,
}

