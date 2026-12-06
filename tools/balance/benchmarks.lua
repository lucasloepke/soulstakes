-- The balancing benchmarks (B1-B6, B8, B9; B7 is the blackjack cap unit test), and the circles' (B10-B13, step 8).
-- R.holstered: circle 1 runs with three slots; R.descent / R.noSlot3: campaigns carried through the circles, with
-- and without slot 3 (tools/balance/campaign.lua's descent).
-- Each check(results) -> pass, shown. An empty sample is a FAIL shown as "no data".
local B = {}
local plinko = require("data.plinko")
local economy = require("src.game.economy")

-- How many plinko balls `chips` buys from a fresh save.
function B.balls(chips)
  local n, spent = 0, 0
  while true do
    local price = economy.price(plinko.baseCost, plinko.growth, n)
    if spent + price > chips then return n end
    spent, n = spent + price, n + 1
  end
end

local function rate(list, f) local n = 0; for _, x in ipairs(list) do if f(x) then n = n + 1 end end; return n / #list end
local function median(list, f, missing)
  local v = {}
  for _, x in ipairs(list) do local y = f(x); if y == nil then y = missing end; if y ~= nil then v[#v + 1] = y end end
  if #v == 0 then return nil end
  table.sort(v)
  local m = (#v + 1) / 2
  return (v[math.floor(m)] + v[math.ceil(m)]) / 2
end
B.rate, B.median = rate, median

local function pct(x) return string.format("%d%%", math.floor(x * 100 + 0.5)) end
local function clock(s)
  if s == nil or s == math.huge then return "never" end
  return string.format("%d:%02d", math.floor(s / 60), math.floor(s % 60))
end
B.pct, B.clock = pct, clock
local function won(T) return T.result == "won" end
local function within(x, lo, hi) return x >= lo - 1e-9 and x <= hi + 1e-9 end

B.list = {
  { id = "B1", name = "Strong Deck, attempt 1: wins 15-40%, reaches boss 40-80%", check = function(R)
    local d = R.strong.deck or {}
    if #d == 0 then return false, "no data" end
    local w, r = rate(d, won), rate(d, function(T) return T.reachedBoss end)
    return within(w, 0.15, 0.40) and within(r, 0.40, 0.80), "wins " .. pct(w) .. ", reaches " .. pct(r)
  end },
  { id = "B2", name = "Typical Deck campaigns: attempt 1 <= 15%, won by 3 in 60-85%", check = function(R)
    local c = R.campaigns or {}
    if #c == 0 then return false, "no data" end
    local w1 = rate(c, function(x) return x.wonBy == 1 end)
    local w3 = rate(c, function(x) return x.wonBy and x.wonBy <= 3 end)
    return w1 <= 0.15 + 1e-9 and within(w3, 0.60, 0.85), "attempt 1 " .. pct(w1) .. ", by 3 " .. pct(w3)
  end },
  { id = "B3", name = "Weapon parity: each within 20 points of the Deck", check = function(R)
    local d = R.strong.deck or {}
    if #d == 0 then return false, "no data" end
    local dw, ok, parts = rate(d, won), true, {}
    for _, id in ipairs({ "dice", "coin", "aura" }) do
      local s = R.strong[id] or {}
      if #s == 0 then ok = false; parts[#parts + 1] = id .. " no data"
      else
        local w = rate(s, won)
        if math.abs(w - dw) > 0.20 + 1e-9 then ok = false end
        parts[#parts + 1] = id .. " " .. pct(w)
      end
    end
    return ok, "deck " .. pct(dw) .. "; " .. table.concat(parts, ", ")
  end },
  { id = "B4", name = "Pacing (strong Deck): maxes 1:45-2:45, evolves >= 3:00", check = function(R)
    local d = R.strong.deck or {}
    if #d == 0 then return false, "no data" end
    local m = median(d, function(T) return T.maxedAt end, math.huge) -- never maxing counts as late
    local e = median(d, function(T) return T.evolvedAt end, math.huge)
    return within(m, 105, 165) and e >= 180, "maxes " .. clock(m) .. ", evolves " .. clock(e)
  end },
  { id = "B5", name = "Filler (strong, all weapons): median fallback picks <= 3", check = function(R)
    local all = {}
    for _, list in pairs(R.strong) do for _, T in ipairs(list) do all[#all + 1] = T end end
    if #all == 0 then return false, "no data" end
    local m = median(all, function(T) return T.fallbackPicks end)
    return m <= 3, string.format("median %g", m)
  end },
  { id = "B6", name = "Flood (strong, each weapon): median peak alive <= 160", check = function(R)
    local worst, at
    for id, list in pairs(R.strong) do
      local m = median(list, function(T) return T.peakAlive end)
      if m and (not worst or m > worst) then worst, at = m, id end
    end
    if not worst then return false, "no data" end
    return worst <= 160, string.format("worst %s %g", at, worst)
  end },
  { id = "B8", name = "Build (strong Deck): not fully built before 5:00 (median)", check = function(R)
    local d = R.strong.deck or {}
    if #d == 0 then return false, "no data" end
    local m = median(d, function(T) return T.builtAt end, math.huge) -- never fully built counts as late
    return m >= 300, "fully built " .. clock(m)
  end },
  { id = "B9", name = "Economy (strong Deck wins): haul buys <= 15 plinko balls", check = function(R)
    local wins = {}
    for _, T in ipairs(R.strong.deck or {}) do if T.result == "won" then wins[#wins + 1] = T end end
    if #wins == 0 then return false, "no data" end
    local m = median(wins, function(T) return T.haul end)
    local n = B.balls(m)
    return n <= 15, string.format("haul %d = %d balls", m, n)
  end },
  { id = "B10", name = "Holstered (3 slots, typical), circle 1: measured", check = function(R)
    local h = R.holstered or {}
    if #h == 0 then return true, "no data" end
    return true, "wins " .. pct(rate(h, won)) .. ", reaches " .. pct(rate(h, function(T) return T.reachedBoss end))
  end },
  { id = "B11", name = "Typical descent, circle 2: won by attempt 5 in 55-85%, by 2 <= 25%", check = function(R)
    return B.circlePacing(R.descent, 2)
  end },
  { id = "B12", name = "Typical descent, circle 3: won by attempt 5 in 55-85%, by 2 <= 25%", check = function(R)
    return B.circlePacing(R.descent, 3)
  end },
  { id = "B13", name = "Without slot 3, circle 3 won by attempt 5 >= 15 points less", check = function(R)
    local with, without = B.arrived(R.descent, 3), B.arrived(R.noSlot3, 3) -- slot 3 opens after circle 2
    if #with == 0 or #without == 0 then return false, "no data" end
    local a, b = rate(with, function(c) return c.wonBy and c.wonBy <= 5 end), rate(without, function(c) return c.wonBy and c.wonBy <= 5 end)
    return a - b >= 0.15 - 1e-9, "with " .. pct(a) .. ", without " .. pct(b)
  end },
}

-- The circle-n records of the campaigns that reached circle n.
function B.arrived(list, n)
  local out = {}
  for _, d in ipairs(list or {}) do if d.circles and d.circles[n] then out[#out + 1] = d.circles[n] end end
  return out
end

-- A circle's boss beatable after 3 to 5 runs: most arrivals win it by attempt 5, few by attempt 2.
function B.circlePacing(list, n)
  local c = B.arrived(list, n)
  if #c == 0 then return false, "no data" end
  local w5 = rate(c, function(x) return x.wonBy and x.wonBy <= 5 end)
  local w2 = rate(c, function(x) return x.wonBy and x.wonBy <= 2 end)
  return within(w5, 0.55, 0.85) and w2 <= 0.25 + 1e-9, string.format("%d arrived: by 2 %s, by 5 %s", #c, pct(w2), pct(w5))
end

return B
