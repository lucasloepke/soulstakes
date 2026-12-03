local report = require("tools.balance.report")
local function runs(n, won, reached)
  local out = {}
  for i = 1, n do
    out[i] = { result = i <= won and "won" or "died", reachedBoss = i <= reached, t = 200, maxedAt = 130,
      evolvedAt = 195, peakAlive = 100, fallbackPicks = 1, haul = 1000 }
  end
  return out
end
local function row(rows, id) for _, r in ipairs(rows) do if r.id == id then return r end end end
local function results(deck)
  return { strong = { deck = deck, dice = runs(20, 5, 12), coin = runs(20, 5, 12), aura = runs(20, 5, 12) },
    campaigns = {} }
end
return {
  b1_passes_inside_the_band = function()
    local r = row(report.evaluate(results(runs(20, 5, 12))), "B1"); T.eq(r.pass, true)
  end,
  b1_fails_outside = function()
    local r = row(report.evaluate(results(runs(20, 0, 12))), "B1"); T.eq(r.pass, false)
  end,
  empty_sample_is_no_data = function()
    local rows = report.evaluate(results({}))
    T.eq(row(rows, "B1").pass, false); T.eq(row(rows, "B1").shown, "no data")
    T.eq(row(rows, "B2").pass, false); T.eq(row(rows, "B2").shown, "no data")
  end,
  b2_counts_wins_by_attempt = function()
    local c = {}
    for i = 1, 20 do c[i] = { wonBy = (i <= 2 and 1) or (i <= 14 and 3) or nil } end
    local res = results(runs(20, 5, 12)); res.campaigns = c
    local r = row(report.evaluate(res), "B2"); T.eq(r.pass, true, r.shown)
    c[3].wonBy = 1; c[4].wonBy = 1 -- 4 of 20 win attempt 1: over 15%
    T.eq(row(report.evaluate(res), "B2").pass, false)
  end,
  b3_flags_a_weapon_far_from_the_deck = function()
    local res = results(runs(20, 5, 12)); res.strong.coin = runs(20, 15, 20)
    local r = row(report.evaluate(res), "B3"); T.eq(r.pass, false); T.ok(r.shown:find("coin"), r.shown)
  end,
  never_maxing_counts_as_late = function()
    local d = runs(20, 5, 12); for i = 1, 11 do d[i].maxedAt = nil end
    T.eq(row(report.evaluate(results(d)), "B4").pass, false)
  end,
}
