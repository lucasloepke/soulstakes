# Plan — Step 5b: slots, new weapons, starting-weapon choice, relics

Spec: `docs/superpowers/specs/2026-12-02-slots-weapons-design.md`. Stacked on step 5a (`feature/boss-roulette`).

1. Weapons as data: `data/weapons.lua` gains `order`, dice / coin / aura; `weapon_stats.compute(id, level, stats)`
   replaces the deck-only path (the `deck()` helper stays). The deal carries `weaponId`.
2. Runtime per weapon in `src/run/weapons/` (deck re-exports `src/run/projectiles.lua`). Enemies gain `slowT`.
3. Save: `unlocked`, `startWeapon`, `relics`, `wedges`, `slots`; empty default tables load as open maps.
4. Relics (`data/relics.lua`) add to the upgrade sums in `stats.compute`; locked roulette wedges join the wheel
   once won (`roulette.wheel`).
5. Slots logic (`src/game/slots.lua`, `data/slots.lua`) and scene; casino gets a third hotspot.
6. Weapon picker scene before a run (only with 2+ weapons); blackjack wagers on the selected weapon.
7. Stats screen: bosses, gold chips, weapons won, relics, and totals that include relics.
8. Verified with dev screenshots on a modified dev save (restored afterwards).

## Review focus

- `src/save.lua` open-map merge: only empty default tables are open; scalar values only.
- `src/game/slots.lua` pity and the "always pays" rule; the jackpot once every weapon is owned.
- `src/run/weapons/*`: shared `mgr:query` scratch table while hitting; pooled enemy references held by coins
  and the aura's weak table.
- Weapon balance (dice / coin / aura vs the deck) is unplaytested.
