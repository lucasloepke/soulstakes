local weapon_stats = require("src.game.weapon_stats")
local stats = require("src.game.stats")
local weapons = require("data.weapons")
local deal = require("src.game.deal")
local dice = require("src.run.weapons.dice")
local coin = require("src.run.weapons.coin")
local aura = require("src.run.weapons.aura")
local base = function() return stats.compute({}, {}) end
local function e(x, y, dead) return { x = x, y = y, radius = 6, _dead = dead } end

return {
  every_weapon_has_a_full_path = function()
    for _, id in ipairs(weapons.order) do
      local d = weapons[id]
      T.ok(d.name and d.icon and d.desc and d.symbol, id)
      for n = 2, d.maxLevel do T.ok(d.path[n] and d.pathText[n], id .. " level " .. n) end
    end
  end,
  compute_matches_deck_helper = function()
    local a, b = weapon_stats.compute("deck", 8, base()), weapon_stats.deck(8, base())
    T.eq(a.count, b.count); T.near(a.damage, b.damage); T.near(a.cooldown, b.cooldown)
  end,
  dice_blast_grows_with_level_and_area = function()
    local r1 = weapon_stats.compute("dice", 1, base()).radius
    T.ok(weapon_stats.compute("dice", 8, base()).radius > r1)
    T.near(weapon_stats.compute("dice", 1, stats.compute({ area = 0.5 }, {})).radius, r1 * 1.5)
  end,
  coin_bounces_grow = function()
    T.ok(weapon_stats.compute("coin", 8, base()).bounces > weapon_stats.compute("coin", 1, base()).bounces)
  end,
  aura_fire_rate_speeds_hits = function()
    local slow = weapon_stats.compute("aura", 1, base()).hitEvery
    T.ok(weapon_stats.compute("aura", 1, stats.compute({ fireRate = 0.5 }, {})).hitEvery < slow)
  end,
  deal_offers_the_run_weapon = function()
    local s = deal.newState(1, "coin")
    local found
    for i = 1, 20 do for _, c in ipairs(deal.draw(s, seededRng(i))) do if c.kind == "weapon" then found = c end end end
    T.eq(found.id, "coin"); T.eq(found.title, weapons.coin.name)
    deal.apply(s, found, {}); T.eq(s.weapons[1].level, 2)
  end,
  deal_defaults_to_deck = function() T.eq(deal.newState().weapons[1].id, "deck") end,

  dice_roll_is_one_to_six = function()
    T.eq(dice.roll(constRng(0)), 1); T.eq(dice.roll(constRng(0.999)), 6)
  end,
  dice_blast_hits_only_inside_radius = function()
    local list = { e(10, 0), e(40, 0), e(0, 33), e(5, 5, true) }
    local hits = dice.inBlast(list, 0, 0, 30)
    T.eq(#hits, 1); T.eq(hits[1].x, 10)
  end,
  coin_next_target_skips_hit_and_far = function()
    local a, b, c = e(20, 0), e(50, 0), e(500, 0)
    local hit = { [a] = true }
    T.eq(coin.nextTarget({ a, b, c }, 0, 0, hit, 120), b)
    hit[b] = true
    T.eq(coin.nextTarget({ a, b, c }, 0, 0, hit, 120), nil)
  end,
  coin_flip_doubles = function()
    local d, flipped = coin.flip(10, 0.25, constRng(0.1)); T.eq(d, 20); T.eq(flipped, true)
    d, flipped = coin.flip(10, 0.25, constRng(0.5)); T.eq(d, 10); T.eq(flipped, false)
  end,
  aura_chips_are_evenly_spaced_on_the_ring = function()
    local pos = aura.positions(4, 40, 0, 100, 50)
    T.eq(#pos, 4)
    T.near(pos[1].x, 140, 1e-9); T.near(pos[1].y, 50, 1e-9)
    T.near(pos[2].x, 100, 1e-9); T.near(pos[2].y, 90, 1e-9)
  end,
  aura_has_one_orbit_until_it_evolves = function()
    local o = aura.orbits({ radius = 40 }, 0.3)
    T.eq(#o, 1); T.eq(o[1].r, 40); T.near(o[1].angle, 0.3, 1e-9)
  end,
  inner_orbit_sits_inside_and_turns_the_other_way = function()
    local o = aura.orbits({ radius = 40, inner = 0.5 }, 0.3)
    T.eq(#o, 2); T.eq(o[2].r, 20); T.near(o[2].angle, -0.3, 1e-9)
  end,
  aura_proc_covers_three_effects = function()
    T.eq(aura.proc(constRng(0)), "double"); T.eq(aura.proc(constRng(0.5)), "knock"); T.eq(aura.proc(constRng(0.9)), "slow")
  end,
  snake_eyes_roll_four_to_six = function()
    for i = 0, 99 do local v = dice.roll(function() return i / 100 end, 4); T.ok(v >= 4 and v <= 6, "rolled " .. v) end
    T.eq(dice.roll(function() return 0 end), 1)
  end,
  ring_spreads_evenly = function()
    local aim = require("src.game.aim")
    T.near(aim.ring(0, 1, 12), 0, 1e-9); T.near(aim.ring(0, 4, 12), math.pi / 2, 1e-9)
  end,
  every_weapon_has_a_short_line_for_its_new_card = function()
    for _, id in ipairs(require("data.weapons").order) do
      local w = require("data.weapons")[id]
      T.ok(type(w.short) == "string" and #w.short <= 22, id)
    end
  end,
}

