local fire = require("src.fx.fire")
local particles = require("src.fx.particles")
local function warm(f, n) for i = 1, n do fire.step(f) end end
return {
  fire_base_is_hot = function() local f = fire.new(40, 30, 6, 1); for x = 1, 40 do T.eq(fire.heat(f, x, 30), 6) end end,
  fire_cools_upward = function()
    local f = fire.new(40, 30, 6, 2); warm(f, 120)
    local top, low = 0, 0
    for x = 1, 40 do top = top + fire.heat(f, x, 3); low = low + fire.heat(f, x, 26) end
    T.ok(top < low, "top " .. top .. " low " .. low)
  end,
  test_fire_bounded = function()
    local f = fire.new(30, 20, 6, 3); warm(f, 2000)
    for y = 1, 20 do for x = 1, 30 do local h = fire.heat(f, x, y); T.ok(h >= 0 and h <= 6 and h == math.floor(h)) end end
  end,
  fire_deterministic = function()
    local a, b = fire.new(20, 20, 6, 7), fire.new(20, 20, 6, 7); warm(a, 50); warm(b, 50)
    for y = 1, 20 do for x = 1, 20 do T.eq(fire.heat(a, x, y), fire.heat(b, x, y)) end end
  end,
  burst_adds_particles = function() local p = particles.new(100); p:burst(0, 0, 30, {}, seededRng(1)); T.eq(p:count(), 30) end,
  test_particles_cap = function() local p = particles.new(50); for i = 1, 10 do p:burst(0, 0, 30, {}, seededRng(i)) end; T.eq(p:count(), 50) end,
  particles_die = function() local p = particles.new(100); p:burst(0, 0, 10, { life = 0.5 }, seededRng(2)); for i = 1, 40 do p:update(1 / 60) end; T.eq(p:count(), 0) end,
  gravity_pulls_down = function()
    local p = particles.new(10); p:burst(0, 0, 1, { speedMin = 0, speedMax = 0, gravity = 200, life = 2 }, seededRng(3))
    for i = 1, 30 do p:update(1 / 60) end
    local y; p:each(function(q) y = q.y end); T.ok(y > 10, "y " .. tostring(y))
  end,
}
