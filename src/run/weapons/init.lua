-- Runtime module per weapon id. Each has new(rng) and obj:update(dt, player, w, mgr, onKill, onHit, onFire), obj:draw(sprites).
return {
  deck = require("src.run.weapons.deck"),
  dice = require("src.run.weapons.dice"),
  coin = require("src.run.weapons.coin"),
  aura = require("src.run.weapons.aura"),
}
