-- Dev-only automation: `love . --scene <name> --shot <seconds> <file.png> [--keys k1,k2,...]`
-- Starts in a scene, optionally presses keys (one every 0.3 s), saves a screenshot to the
-- save directory, then quits. Used to check visuals without a human.
local devshot = { active = false }
local t, shotAt, file, keys, keyIdx, nextKey = 0, nil, nil, {}, 1, 0.5

function devshot.parse(args)
  for i = 1, #args do
    if args[i] == "--shot" then shotAt, file = tonumber(args[i + 1]), args[i + 2]; devshot.active = true end
    if args[i] == "--scene" then devshot.scene = args[i + 1] end
    if args[i] == "--mute" then devshot.mute = true end
    if args[i] == "--wedge" then devshot.wedge = args[i + 1] end
    if args[i] == "--at" then
      local x, y = args[i + 1]:match("^(-?%d+),(-?%d+)$")
      devshot.at = x and { x = tonumber(x), y = tonumber(y) } or { place = args[i + 1] } -- or "slot" / "vault"
    end
    if args[i] == "--haul" then devshot.haul = tonumber(args[i + 1]) end
    if args[i] == "--give" then devshot.give = args[i + 1] end -- a second weapon in hand from the start (needs a free slot)
    if args[i] == "--mouse" then -- a cursor at this virtual-screen spot (after the keys), e.g. for mouse aim
      local x, y = args[i + 1]:match("^(%d+),(%d+)$")
      devshot.mouse = x and { x = tonumber(x), y = tonumber(y) }
    end
    if args[i] == "--aim" then devshot.aim = args[i + 1] end -- this run's aim style (not saved)
    if args[i] == "--circle" then devshot.circle = tonumber(args[i + 1]) end -- this run's circle (not saved)
    if args[i] == "--start" then devshot.start = tonumber(args[i + 1]) end   -- the fight starts at this second
    if args[i] == "--won" then devshot.won = tonumber(args[i + 1]) end       -- --scene run_end: a win in this circle
    if args[i] == "--stress" then devshot.stress = tonumber(args[i + 1]) end
    if args[i] == "--keys" then for k in args[i + 1]:gmatch("[^,]+") do keys[#keys + 1] = k end end
  end
end

function devshot.install()
  if not devshot.active then return end
  -- In automation, errors print and quit instead of showing the blue error screen.
  love.errorhandler = function(msg)
    print("ERROR " .. tostring(msg) .. "\n" .. debug.traceback())
    return nil
  end
end

function devshot.update(dt)
  if not devshot.active then return end
  t = t + dt
  if t > shotAt + 5 then print("TIMEOUT"); love.event.quit(1) end
  if keyIdx <= #keys and t >= nextKey then
    love.keypressed(keys[keyIdx]); keyIdx = keyIdx + 1; nextKey = t + 0.3
  end
  if devshot.mouse and keyIdx > #keys then
    require("src.core.scene").dispatch("mousemoved", devshot.mouse.x, devshot.mouse.y)
  end
  if t >= shotAt and file then
    local name = file
    love.graphics.captureScreenshot(function(img)
      img:encode("png", name)
      print("SHOT " .. love.filesystem.getSaveDirectory() .. "/" .. name)
      love.event.quit()
    end)
    file = nil
  end
end

return devshot
