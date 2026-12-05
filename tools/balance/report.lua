-- The balancing report. From the repo root:  luajit tools/balance/report.lua [--quick]
-- Prints a per-weapon table and each benchmark PASS/FAIL; exits 1 if any fails. Runs with the JIT off (repeatable).
package.path = "./?.lua;./?/init.lua;" .. package.path
local sim = require("tools.balance.sim")
local bots = require("tools.balance.bots")
local campaign = require("tools.balance.campaign")
local benchmarks = require("tools.balance.benchmarks")
local report = {}

report.WEAPONS = { "deck", "dice", "coin", "aura" }
report.SEEDS, report.QUICK = 20, 6
report.CAMPAIGN_SEEDS = 40 -- campaigns swing about 10 points between 20-seed draws
report.DESCENT_SEEDS = 30  -- descents through the circles (step 8), with and without slot 3

-- results.strong[weapon] = { T... } (attempt 1, fresh save); results.campaigns = { { runs, wonBy }... } (typical, Deck);
-- results.holstered = { T... } (circle 1, three slots, typical); results.descent / noSlot3 = campaign.descent's.
function report.collect(seeds, progress, campaignSeeds, descentSeeds)
  local R = { strong = {}, campaigns = {}, holstered = {}, descent = {}, noSlot3 = {} }
  for _, w in ipairs(report.WEAPONS) do
    R.strong[w] = {}
    for s = 1, seeds do
      local rng = sim.rng(s)
      R.strong[w][s] = sim.run({ weapon = w, seed = s, bot = bots.new("strong", w, rng) })
      if progress then progress() end
    end
  end
  for s = 1, campaignSeeds or seeds do
    R.campaigns[s] = campaign.run({ weapon = "deck", seed = s, bot = "typical", attempts = 3 })
    if progress then progress() end
  end
  local armed = campaign.newSave() -- dice and coin won at the slots, both holsters bought
  armed.unlocked.dice, armed.unlocked.coin = true, true
  for s = 1, seeds do
    R.holstered[s] = sim.run({ weapon = "deck", seed = s, save = armed, slots = 3, pool = campaign.pool(armed, "deck"),
      bot = bots.new("typical", "deck", sim.rng(s)) })
    if progress then progress() end
  end
  for s = 1, descentSeeds or seeds do
    R.descent[s] = campaign.descent({ seed = s, holsters = true })
    if progress then progress() end
    R.noSlot3[s] = campaign.descent({ seed = s, holsters = true, maxSlots = 2, circles = 2 })
    if progress then progress() end
  end
  return R
end

function report.evaluate(R)
  local rows = {}
  for _, b in ipairs(benchmarks.list) do
    local pass, shown = b.check(R)
    rows[#rows + 1] = { id = b.id, name = b.name, pass = pass, shown = shown }
  end
  return rows
end

function report.table(R)
  local M, P, C = benchmarks.median, benchmarks.pct, benchmarks.clock
  local lines = { string.format("%-6s %5s %6s %7s %7s %7s %5s %4s %6s", "weapon", "win", "boss", "death", "maxed",
    "evolved", "peak", "fb", "haul") }
  for _, w in ipairs(report.WEAPONS) do
    local L = R.strong[w] or {}
    if #L == 0 then lines[#lines + 1] = string.format("%-6s no data", w) else
      local dead = {}
      for _, T in ipairs(L) do if T.result ~= "won" then dead[#dead + 1] = T end end
      lines[#lines + 1] = string.format("%-6s %5s %6s %7s %7s %7s %5d %4g %6d", w,
        P(benchmarks.rate(L, function(T) return T.result == "won" end)),
        P(benchmarks.rate(L, function(T) return T.reachedBoss end)),
        #dead > 0 and C(M(dead, function(T) return T.t end)) or "-",
        C(M(L, function(T) return T.maxedAt end, math.huge)),
        C(M(L, function(T) return T.evolvedAt end, math.huge)),
        M(L, function(T) return T.peakAlive end), M(L, function(T) return T.fallbackPicks end),
        M(L, function(T) return T.haul end))
    end
  end
  local c = R.campaigns or {}
  if #c > 0 then
    local by = { 0, 0, 0 }
    for _, x in ipairs(c) do if x.wonBy then for i = x.wonBy, 3 do by[i] = by[i] + 1 end end end
    lines[#lines + 1] = string.format("typical Deck campaigns (%d): won by attempt 1 %s, 2 %s, 3 %s", #c,
      P(by[1] / #c), P(by[2] / #c), P(by[3] / #c))
  end
  for _, line in ipairs(report.circleLines(R)) do lines[#lines + 1] = line end
  return table.concat(lines, "\n")
end

-- Per circle, from the descents: how many arrived, when they won, the winning hauls (Wallet included once held)
-- and how many plinko balls such a haul buys from a fresh board (B9's measure), and the slots held.
function report.circleLines(R)
  local lines, M = {}, benchmarks.median
  if #(R.descent or {}) == 0 then return lines end
  lines[#lines + 1] = string.format("typical descents (%d), holsters bought when affordable:", #R.descent)
  for n = 1, 3 do
    local arrived = benchmarks.arrived(R.descent, n)
    if #arrived > 0 then
      local by, wins, slots = { 0, 0, 0, 0, 0 }, {}, {}
      for _, c in ipairs(arrived) do
        if c.wonBy then for i = c.wonBy, 5 do by[i] = by[i] + 1 end end
        for _, T in ipairs(c.runs) do
          slots[#slots + 1] = T.slots or 1
          if T.result == "won" then wins[#wins + 1] = T end
        end
      end
      local haul = M(wins, function(T) return T.haul end)
      lines[#lines + 1] = string.format("  circle %d: %d arrived, won by 1 %s, 2 %s, 3 %s, 5 %s; win haul %s (%s balls); slots %g", n,
        #arrived, benchmarks.pct(by[1] / #arrived), benchmarks.pct(by[2] / #arrived), benchmarks.pct(by[3] / #arrived),
        benchmarks.pct(by[5] / #arrived), haul and tostring(math.floor(haul)) or "-", haul and tostring(benchmarks.balls(haul)) or "-",
        M(slots, function(x) return x end))
    end
  end
  return lines
end

if arg and arg[0] and arg[0]:match("report%.lua$") then
  -- JIT-compiled maths can round differently from the interpreter, and when a loop gets compiled varies between
  -- processes, so a chaotic run can come out differently. The interpreter is exact and only about a third slower.
  if jit then jit.off() end
  local quick = false
  for _, a in ipairs(arg) do if a == "--quick" then quick = true end end
  local seeds = quick and report.QUICK or report.SEEDS
  local t0 = os.clock()
  local R = report.collect(seeds, function() io.stderr:write(".") end, not quick and report.CAMPAIGN_SEEDS or nil,
    not quick and report.DESCENT_SEEDS or nil)
  io.stderr:write(string.format(" %.0fs\n", os.clock() - t0))
  print(string.format("Balance report, %d seeds per weapon, %d campaigns, %d descents%s", seeds,
    quick and seeds or report.CAMPAIGN_SEEDS, quick and seeds or report.DESCENT_SEEDS, quick and " (quick)" or ""))
  print(report.table(R))
  print("")
  local fail = false
  for _, r in ipairs(report.evaluate(R)) do
    print(string.format("%-4s %-4s %-62s %s", r.id, r.pass and "PASS" or "FAIL", r.name, r.shown))
    if not r.pass then fail = true end
  end
  os.exit(fail and 1 or 0)
end

return report
