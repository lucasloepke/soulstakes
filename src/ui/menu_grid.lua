-- Moving around buttons laid out in two dimensions (the main menu): arrows go to the nearest button in
-- that direction, the pointer finds the button under it. rects[i] = { x, y, w, h }. Pure (tested).
local grid = {}

local function centre(r) return r.x + r.w / 2, r.y + r.h / 2 end

-- The button to select after pressing dir ("up" | "down" | "left" | "right") on button sel; sel when
-- there is none that way. Left and right stay within the row (buttons whose heights overlap); up and
-- down take the nearest across, then the nearest along. Ties go to the earlier button.
function grid.move(rects, sel, dir)
  local s = rects[sel]
  local sx, sy = centre(s)
  local best, bestScore
  for i, r in ipairs(rects) do
    if i ~= sel then
      local cx, cy = centre(r)
      local dx, dy = cx - sx, cy - sy
      local score
      if dir == "left" or dir == "right" then
        local sameRow = r.y < s.y + s.h and s.y < r.y + r.h
        if sameRow and (dir == "right" and dx > 0 or dir == "left" and dx < 0) then score = math.abs(dx) end
      elseif dir == "up" or dir == "down" then
        if dir == "down" and dy > 0 or dir == "up" and dy < 0 then score = math.abs(dx) * 4 + math.abs(dy) end
      end
      if score and (not bestScore or score < bestScore) then best, bestScore = i, score end
    end
  end
  return best or sel
end

-- The button under the point (x, y), or nil.
function grid.at(rects, x, y)
  for i, r in ipairs(rects) do
    if x >= r.x and x < r.x + r.w and y >= r.y and y < r.y + r.h then return i end
  end
end

return grid
