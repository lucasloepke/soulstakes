local scene = require("src.core.scene")
return {
  switch_calls_leave_then_enter = function()
    local log = {}
    scene.register("a", { leave = function() log[#log + 1] = "leave a" end })
    scene.register("b", { enter = function(self, p) log[#log + 1] = "enter b " .. p.x end })
    scene.switch("a"); scene.switch("b", { x = 1 })
    T.eq(log[1], "leave a"); T.eq(log[2], "enter b 1")
  end,
  dispatch_missing_callback_is_noop = function() scene.register("c", {}); scene.switch("c"); scene.dispatch("update", 0.1) end,
}
