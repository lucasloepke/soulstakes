-- Integer-scaled, letterboxed mapping from the window to the 640x360 virtual screen. Pure.
local viewport = { W = 640, H = 360 }

function viewport.compute(winW, winH)
  local scale = math.max(1, math.floor(math.min(winW / viewport.W, winH / viewport.H)))
  return {
    scale = scale,
    ox = math.floor((winW - viewport.W * scale) / 2),
    oy = math.floor((winH - viewport.H * scale) / 2),
  }
end

function viewport.toVirtual(v, sx, sy)
  return math.floor((sx - v.ox) / v.scale), math.floor((sy - v.oy) / v.scale)
end

return viewport
