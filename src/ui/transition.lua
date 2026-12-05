-- Going through a door: a door sound, the screen steps down to black, the scene changes in the dark, and it
-- steps back up, like walking into a building in an old handheld game. Input waits while it plays.
-- transition.go(name, params, { sfx, hush }): hush fades the music out at the door (a room with its own tune).
local scene = require("src.core.scene")
local bus = require("src.audio.bus")

local transition = { OUT = 0.22, HOLD = 0.12, IN = 0.26 }
local state

function transition.reset() state = nil end
function transition.busy() return state ~= nil end

function transition.go(name, params, opts)
  if state then return end
  opts = opts or {}
  state = { t = 0, name = name, params = params, switched = false }
  if opts.sfx then bus.play(opts.sfx) end
  if opts.hush then bus.music(nil) end
end

function transition.update(dt)
  if not state then return end
  state.t = state.t + dt
  if not state.switched and state.t >= transition.OUT then
    state.switched = true
    scene.switch(state.name, state.params)
  end
  if state.t >= transition.OUT + transition.HOLD + transition.IN then state = nil end
end

-- How dark, in quarter steps (0, .25, .5, .75, 1).
function transition.alpha()
  if not state then return 0 end
  local t, k = state.t, 1
  if t < transition.OUT then k = t / transition.OUT
  elseif t > transition.OUT + transition.HOLD then k = 1 - (t - transition.OUT - transition.HOLD) / transition.IN end
  return math.max(0, math.min(1, math.floor(k * 4 + 0.5) / 4))
end

function transition.draw(w, h)
  local a = transition.alpha()
  if a <= 0 then return end
  love.graphics.setColor(0, 0, 0, a)
  love.graphics.rectangle("fill", 0, 0, w, h)
  love.graphics.setColor(1, 1, 1, 1)
end

return transition
