-- The pause screen lists the build for whichever weapon the run holds.
local weapon_stats = require("src.game.weapon_stats")
local stats = require("src.game.stats")
local weapons = require("data.weapons")

return {
  pause_rows_work_for_every_weapon = function()
    Game = Game or {}
    Game.save = Game.save or { upgrades = {} }
    local pause = require("src.run.pause")
    for _, id in ipairs(weapons.order) do
      local s = stats.compute({}, {})
      local run = { stats = s, weapon = weapon_stats.compute(id, 1, s), deal = { weapons = { { id = id, level = 1 } } },
        player = { maxHp = 100 }, haul = 0 }
      local rows = pause.rows(run)
      T.ok(#rows >= 6, id)
      for _, r in ipairs(rows) do T.ok(type(r[1]) == "string" and type(r[2]) == "string", id .. " " .. tostring(r[1])) end
    end
  end,
  pause_lists_the_extra_weapons = function()
    Game = Game or {}
    Game.save = Game.save or { upgrades = {} }
    local pause = require("src.run.pause")
    local s = stats.compute({}, {})
    local run = { stats = s, weapon = weapon_stats.compute("deck", 1, s), player = { maxHp = 100 }, haul = 0,
      deal = { weapons = { { id = "deck", level = 1 }, { id = "dice", level = 3 } } } }
    local found
    for _, r in ipairs(pause.rows(run)) do if r[1] == weapons.dice.name then found = r[2] end end
    T.eq(found, "Lv 3")
  end,
}
