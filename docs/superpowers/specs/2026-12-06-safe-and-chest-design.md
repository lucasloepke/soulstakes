# The vault becomes a safe; the chest is redrawn — design (step 9)

## Why

The user (2026-12-06): "the vaults and chest have bad art. also the vault being a chest but behaving differently is
confusing. maybe change it to be something other than a chest?" Both were the same small brown box with different
stripes. The vault opens by standing in its ring and sprays chips; the chest is a beaten guardian's reward and opens
the reel. Picked: the vault becomes a safe you crack by standing in its ring ("Yes, the safe").

## Approaches

1. **A safe with a turning dial** (picked): "stand here to crack it" reads at a glance and fits the name.
2. A bulging money sack: doesn't say "stand here".
3. A jackpot slot machine: confused with the cursed slot machines.

## Design

- **The safe** (`arena_safe`, 28×30, drawn at 2× so it's easy to spot): a squat iron safe on feet, a gold nameplate, hinges on the left, a gold lever
  on the right. Its dial (`arena_safe_dial`, 11×11) is drawn on the door, rotated.
  - While you stand in the ring the dial turns, like cracking a combination: right, left, right, one third of the
    opening each. It clicks as it passes each notch (24 over the opening), and the safe shakes harder near the end.
  - It no longer bobs; a safe sits on the floor.
  - When it opens, the door swings out (`arena_safe_open` with chips inside, plus `arena_safe_door` to its left). It
    stays about 1.8 s, then fades. The chip spray, sound and shake are as before.
- **The chest** (`arena_chest`, 24×20): domed wooden lid, gold rim, corners and lock, the lair's purple straps, a
  glint. It's drawn a little smaller per pixel (1.25× in the world, 2.5× on the reel screen) so it's about the same
  size as before. On the reel screen, the lid is shown open (`arena_chest_open`) for the last moment of the rattle.
- **Art** comes from code and palette colors only: a new `tools/gen_safe_chest_art.py`. The old vault and chest maps
  leave `tools/gen_arena_art.py`, so re-running it can't overwrite the new art.

## Non-goals

No change to when vaults appear, how long they take, what they pay, or how chests and lairs work.

## Testing

- Pure helpers in `src/run/vault_view.lua`: the dial's angle (0 when untouched, its direction reverses between
  thirds), the notch count, and the open safe's fade (fully visible at first, gone by 1.8 s).
- Every new sprite exists at its size.
- Screenshots of a vault being cracked and of the chest.
