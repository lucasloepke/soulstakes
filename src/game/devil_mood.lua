-- The devil notices you cheating: his mood follows how many cheat levels you've bought. Flavour only. Pure.
local lines = require("data.dialogue")
local mood = {}

-- nil (he hasn't noticed), "suspicious" (1-3), "annoyed" (4-8) or "furious" (9+).
function mood.of(total)
  if total >= 9 then return "furious" elseif total >= 4 then return "annoyed" elseif total >= 1 then return "suspicious" end
  return nil
end

local BARKS = { suspicious = "devilSuspicious", annoyed = "devilAnnoyed", furious = "devilFurious" }

-- What he says from his window when you come back to the floor having bought a cheat.
function mood.barks(m) return m and lines[BARKS[m]] or {} end

-- Whether he mutters now and then while you stand on the floor.
function mood.mutters(m) return m == "annoyed" or m == "furious" end

return mood
