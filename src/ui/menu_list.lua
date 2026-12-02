-- Navigable vertical button list: keyboard/gamepad actions, mouse hover/click.
-- Pure except draw(), so navigation is unit-tested.
local bus = require("src.audio.bus")
local M = {}
M.__index = M

local PRESS_TIME = 0.08
local HEIGHT = 16

local function isEnabled(item) return item ~= nil and (not item.enabled or item.enabled()) end

function M.new(items, opts)
  opts = opts or {}
  local m = setmetatable({
    items = items, x = opts.x or 0, y = opts.y or 0, width = opts.width or 160,
    spacing = opts.spacing or 20, selected = 1, pressT = nil,
  }, M)
  for i, it in ipairs(items) do if isEnabled(it) then m.selected = i break end end
  return m
end

function M:move(dir)
  local n = #self.items
  for step = 1, n do
    local i = (self.selected - 1 + dir * step) % n + 1
    if isEnabled(self.items[i]) then
      if i ~= self.selected then bus.play("ui_hover") end
      self.selected = i return
    end
  end
end

function M:action(a)
  if self.pressT then return end
  if a == "up" then self:move(-1)
  elseif a == "down" then self:move(1)
  elseif a == "confirm" then
    if isEnabled(self.items[self.selected]) then self.pressT = PRESS_TIME; bus.play("ui_press")
    elseif self.items[self.selected] then bus.play("ui_disabled") end
  end
end

function M:indexAt(vx, vy)
  if vx < self.x or vx > self.x + self.width then return nil end
  for i = 1, #self.items do
    local top = self.y + (i - 1) * self.spacing
    if vy >= top and vy < top + HEIGHT then return i end
  end
end

function M:hover(vx, vy)
  if self.pressT then return end
  local i = self:indexAt(vx, vy)
  if i and isEnabled(self.items[i]) and i ~= self.selected then self.selected = i; bus.play("ui_hover") end
end

function M:click(vx, vy)
  local i = self:indexAt(vx, vy)
  if i and not isEnabled(self.items[i]) then bus.play("ui_disabled") end
  if not i or not isEnabled(self.items[i]) then return false end
  self:hover(vx, vy)
  self:action("confirm")
  return true
end

-- Drops a pending (pressed but not yet fired) confirm.
function M:cancel() self.pressT = nil end

function M:update(dt)
  if self.pressT then
    self.pressT = self.pressT - dt
    if self.pressT <= 0 then
      self.pressT = nil
      local it = self.items[self.selected]
      if it.onConfirm then it.onConfirm() end
    end
  end
end

function M:draw()
  local colors = require("src.ui.colors")
  local font = Game.fonts.normal
  love.graphics.setFont(font)
  for i, it in ipairs(self.items) do
    local x, y = self.x, self.y + (i - 1) * self.spacing
    local sel, on = i == self.selected, isEnabled(it)
    local lift = sel and -1 or 0
    if sel and self.pressT then lift = 1 end
    colors.set("k"); love.graphics.rectangle("fill", x + 2, y + 2, self.width, HEIGHT)
    colors.set(sel and "r" or "d"); love.graphics.rectangle("fill", x, y + lift, self.width, HEIGHT)
    colors.set(sel and "y" or (on and "g" or "d")); love.graphics.rectangle("line", x + 0.5, y + lift + 0.5, self.width - 1, HEIGHT - 1)
    colors.set(not on and "g" or (sel and "y" or "w"))
    love.graphics.printf(it.label, x, y + lift + 1, self.width, "center")
    if not on and it.hint then
      love.graphics.setFont(Game.fonts.small)
      colors.set("g"); love.graphics.print(it.hint, x + self.width + 6, y + 3)
      love.graphics.setFont(font)
    end
  end
  love.graphics.setColor(1, 1, 1, 1)
end

return M
