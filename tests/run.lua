-- Tiny headless test runner: luajit tests/run.lua [filter]
package.path = "./?.lua;./?/init.lua;" .. package.path

T = {}
function T.eq(a, b, msg)
  if a ~= b then error((msg and msg .. ": " or "") .. "expected " .. tostring(b) .. ", got " .. tostring(a), 2) end
end
function T.near(a, b, eps, msg)
  if type(a) ~= "number" or math.abs(a - b) > (eps or 1e-9) then
    error((msg and msg .. ": " or "") .. "expected ~" .. tostring(b) .. ", got " .. tostring(a), 2)
  end
end
function T.ok(v, msg) if not v then error(msg or "expected truthy", 2) end end

-- Deterministic rng: rng() -> [0,1), rng(n) -> 1..n, rng(a,b) -> a..b
function seededRng(seed)
  local s = (seed or 1) % 2147483647
  if s <= 0 then s = s + 2147483646 end
  return function(a, b)
    s = (s * 16807) % 2147483647
    local f = (s - 1) / 2147483646
    if a and b then return a + math.floor(f * (b - a + 1)) end
    if a then return 1 + math.floor(f * a) end
    return f
  end
end
function constRng(v) return function(a, b)
  if a and b then return a end
  if a then return 1 end
  return v
end end

-- Blackjack: a deck whose cards are drawn in the listed order (draw = table.remove(deck, 1)).
function deckFrom(ranks)
  local d = {}
  for i, r in ipairs(ranks) do d[i] = { rank = r, suit = "s" } end
  return d
end

local filter = arg[1]
local files = {}
for f in io.popen("ls tests/test_*.lua 2>/dev/null"):lines() do files[#files + 1] = f end
table.sort(files)

local pass, fail = 0, 0
for _, file in ipairs(files) do
  local ok, suite = pcall(dofile, file)
  if not ok then
    fail = fail + 1; print("FAIL " .. file .. " (load): " .. tostring(suite))
  else
    local names = {}
    for name in pairs(suite) do names[#names + 1] = name end
    table.sort(names)
    for _, name in ipairs(names) do
      local full = file:match("tests/(.-)%.lua") .. "." .. name
      if not filter or full:find(filter, 1, true) then
        local ok2, err = pcall(suite[name])
        if ok2 then pass = pass + 1; print("PASS " .. full)
        else fail = fail + 1; print("FAIL " .. full .. ": " .. tostring(err)) end
      end
    end
  end
end
print(string.format("\n%d passed, %d failed", pass, fail))
os.exit(fail == 0 and 0 or 1)
