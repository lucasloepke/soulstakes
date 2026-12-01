-- Object pool: live objects in an array, dead ones recycled. Pure.
local Pool = {}
Pool.__index = Pool

function Pool.new(factory) return setmetatable({ factory = factory, live = {}, free = {} }, Pool) end

function Pool:get()
  self:compact()
  local o = table.remove(self.free) or self.factory()
  o._dead = false
  self.live[#self.live + 1] = o
  return o
end

-- Marks dead; removed from the live list on the next compaction (safe during each()).
function Pool:release(o)
  if o._dead then return end
  o._dead = true
  self.dirty = true
end

function Pool:compact()
  if not self.dirty or self.iterating then return end
  local live, j = self.live, 0
  for i = 1, #live do
    local o = live[i]
    if o._dead then self.free[#self.free + 1] = o else j = j + 1; live[j] = o end
  end
  for i = #live, j + 1, -1 do live[i] = nil end
  self.dirty = false
end

function Pool:each(fn)
  local live = self.live
  self.iterating = true
  for i = 1, #live do -- objects added during iteration are skipped until next time
    local o = live[i]
    if o and not o._dead then fn(o) end
  end
  self.iterating = false
  self:compact()
end

function Pool:count() self:compact(); return #self.live end

return Pool
