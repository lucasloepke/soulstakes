local bots = require("tools.balance.bots")
local function world(enemies, extra)
  local w = { p = { x = 0, y = 0, hp = 100, maxHp = 100 }, enemies = enemies or {}, bullets = {}, chips = {}, t = 10, ringR = 60 }
  for k, v in pairs(extra or {}) do w[k] = v end
  return w
end
local function same(a1, a2, b1, b2) return math.abs(a1 - b1) < 1e-9 and math.abs(a2 - b2) < 1e-9 end
local weaponCard, chipsCard = { kind = "weapon" }, { kind = "fallback", id = "small_fortune", chips = 10 }
return {
  strong_takes_the_weapon_card = function()
    local b = bots.new("strong", "deck", seededRng(1))
    T.eq(b:choose({ chipsCard, weaponCard, { kind = "passive", id = "soft_shoes" } }, world().p), weaponCard)
  end,
  typical_sometimes_picks_at_random = function()
    local b = bots.new("typical", "deck", constRng(0.1)) -- 0.1 < 0.3: a random card, rng(n) -> 1
    T.eq(b:choose({ chipsCard, weaponCard }, world().p), chipsCard)
    local b2 = bots.new("typical", "deck", constRng(0.9))
    T.eq(b2:choose({ chipsCard, weaponCard }, world().p), weaponCard)
  end,
  typical_skips_late_vaults = function()
    local t, s = bots.new("typical", "deck", seededRng(1)), bots.new("strong", "deck", seededRng(1))
    T.eq(t:wantsVault(200), false); T.eq(t:wantsVault(120), true)
    T.eq(s:wantsVault(200), true); T.eq(s:wantsVault(120), true)
  end,
  typical_only_sees_the_screen = function()
    local far = { chips = { { x = 0, y = 195 } } } -- a chip just off screen (half height 180)
    local ax, ay = bots.new("typical", "deck", seededRng(1)):steer(world({}))
    local bx, by = bots.new("typical", "deck", seededRng(1)):steer(world({}, far))
    T.ok(same(ax, ay, bx, by))
    local sx, sy = bots.new("strong", "deck", seededRng(1)):steer(world({}))
    local tx, ty = bots.new("strong", "deck", seededRng(1)):steer(world({}, far))
    T.ok(not same(sx, sy, tx, ty), "the strong bot goes for it")
  end,
  aura_bot_holds_ground = function()
    local ax, ay = bots.new("strong", "aura", seededRng(1)):steer(world({}, { aura = true }))
    local bx, by = bots.new("strong", "aura", seededRng(1)):steer(world({ { x = 48, y = 0, radius = 6 } }, { aura = true }))
    T.ok(same(ax, ay, bx, by), "an enemy at 0.8 of the ring is left to the chips")
    local cx, cy = bots.new("strong", "aura", seededRng(1)):steer(world({ { x = 18, y = 0, radius = 6 } }, { aura = true }))
    T.ok(not same(ax, ay, cx, cy), "one inside half the ring is backed away from")
  end,
  aura_bot_closes_on_the_boss = function()
    local boss = { x = 300, y = 0, radius = 26 }
    local dx = bots.new("strong", "aura", seededRng(1)):steer(world({ boss }, { aura = true, boss = boss }))
    T.ok(dx > 0, "walks toward a boss outside its ring")
    local kx = bots.new("strong", "deck", seededRng(1)):steer(world({ boss }, { boss = boss }))
    local nx = bots.new("strong", "deck", seededRng(1)):steer(world({}, {}))
    T.ok(math.abs(kx - nx) < 1e-9, "a ranged bot doesn't chase him (he's past its 160 px)")
  end,
  typical_holds_its_course_between_plans = function()
    local b = bots.new("typical", "deck", seededRng(1))
    local ax, ay = b:steer(world({}), 1 / 30)
    local bx, by = b:steer(world({ { x = 20, y = 0, radius = 6 } }), 1 / 30)
    T.ok(same(ax, ay, bx, by), "no re-plan within 0.1 s")
  end,
  seeks_a_breakable_when_safe = function()
    local crate = { x = 250, y = 0, r = 9, alive = true }
    local dx = bots.new("strong", "deck", seededRng(1)):steer(world({}, { breakables = { crate }, pickups = {} }))
    T.ok(dx > 0.3, "walks to a crate 250 px off: " .. dx)
    local fx = bots.new("strong", "deck", seededRng(1)):steer(world({}, { breakables = {}, pickups = { { kind = "potion", x = -250, y = 0 } } }))
    T.ok(fx < -0.3, "and to a pickup: " .. fx)
  end,
}
