-- The menu button from the UI kit (assets/art/ui_sheet.png): red frame normally, gold when selected,
-- dimmed when it can't be pressed. Any width; always H pixels tall.
local nine = require("src.ui.nine")
local colors = require("src.ui.colors")
local button = { H = 24 }

-- state: "normal" | "hot" | "off"; alpha fades the whole button (menus cascading in).
function button.draw(x, y, w, state, label, alpha)
  alpha = alpha or 1
  local v = state == "off" and 0.55 or 1
  love.graphics.setColor(v, v, v, alpha)
  nine.draw(state == "hot" and "ui_button_hot" or "ui_button", x, y, w, button.H, 8, 7, 8, 8)
  if label then
    local font = Game.fonts.normal
    love.graphics.setFont(font)
    local ty = math.floor(y + (button.H - font:getHeight()) / 2)
    colors.set("k", alpha); love.graphics.printf(label, math.floor(x) + 1, ty + 1, w, "center")
    colors.set(state == "hot" and "y" or (state == "off" and "g" or "w"), alpha)
    love.graphics.printf(label, math.floor(x), ty, w, "center")
  end
  love.graphics.setColor(1, 1, 1, 1)
end

-- The framed panel from the UI kit, any size (its stone edges repeat rather than stretch).
-- tint: 0..1 brightness (dims a panel that can't be chosen).
function button.panel(x, y, w, h, alpha, tint)
  local v = tint or 1
  love.graphics.setColor(v, v, v, alpha or 1)
  nine.draw("ui_panel", x, y, w, h, 24, 24, 24, 24, { tile = true })
  love.graphics.setColor(1, 1, 1, 1)
end

-- The long bar frame, any width (21 px tall). Returns the inner rectangle for a fill.
function button.bar(x, y, w, alpha)
  love.graphics.setColor(1, 1, 1, alpha or 1)
  nine.draw("ui_bar", x, y, w, 21, 14, 6, 14, 6)
  love.graphics.setColor(1, 1, 1, 1)
  return x + 8, y + 6, w - 16, 9
end

return button
