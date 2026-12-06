# Each circle its own look — design (step 9, part 2)

## Why

The user (2026-12-06): "the levels should have a different feel and look each." Today the three circles differ only
by a floor tint, a tint on the lava, a couple of landmark sprites, floor decals, the enemy mix and the music. The
floor tiles, the rock-and-lava border and the light are the same everywhere, so the Velvet Room and the Buffet read
as the Pit with a filter on it.

The user picked the direction from a throwaway mockup of the Velvet Room (branch `spike/velvet-room`): a carpet
floor, pink light, drifting petals, and, after the first border looked "strange", a tufted velvet wall with a gilt
rail and darkness beyond instead of curtains over a haze. "Yes, plan all three."

## Goals

1. **The Pit stays as it is**: flagstones, rock band, lava, warm firelight. It's the baseline the others change from.
2. **The Velvet Room (Lust), a decadent lounge**: deep red carpet with faint diamond seams and small gold studs; a
   tufted, buttoned velvet wall with a gilt rail at the floor; plain darkness beyond the wall; plum darkness and pink
   candle light; rose petals drifting.
3. **The Buffet (Gluttony), a banquet hall left to rot**: greasy black-and-white checkered tile, stained; a grimy
   tiled kitchen wall with a counter edge at the floor; darkness beyond; a sickly yellow-green light; steam rising
   and flies in small buzzing swarms.
4. **One way to describe a look**: each circle's entry in `data/circles.lua` says its floor tiles, its wall, what lies
   beyond, its light colors and its ambient effect. A circle with none of these draws exactly like the Pit.
5. **Art from code**, like the arena's tiles today: a generator script draws every new tile from `data/palette.lua`
   colors only, so it can be re-run and tuned.

## Non-goals

- Any gameplay or balance change: enemies, numbers, the arena's size and the wall's position stay as tuned.
- New art for the middle ruin (the broken roulette table), lairs, vaults, cursed slot machines, the chest or the HUD.
  They stay as they are in every circle (a later pass if wanted).
- New props. The circles keep their current landmark swaps (velvet posts and heart mirrors; banquet tables) and
  decals.
- Music (each circle already has its own track).

## Anti-goals

- Anything that makes enemies, bullets, chips or pickups harder to see. The first mockup's bright gold lattice did
  this and was toned down; every floor stays dark and low-contrast under the action.
- A border that only works from one side (the mockup's rotated curtains read as stripes on the left and right).
- Pixel art in colors outside the palette. (Light colors, the darkness tint and glows are blends, not pixels, and
  are free.)

## Constraints

- The floor is 32×32 tiles; the border band is one cell (32 px) outside the floor and is drawn as a 160×32 strip,
  rotated for each side, plus a 32×32 corner. The space beyond is a 128×128 seamless tile. New art keeps these sizes,
  so `src/run/arena_view.lua`'s drawing loops stay the same.
- The darkness amount stays 0.72; only its tint changes.
- Love2D, LuaJIT; tests `luajit tests/run.lua`; screenshots via the dev flags (`--scene run --circle n --at x,y`).

## Approaches

1. **Generated tiles per circle, described in circle data** (picked). A new `tools/gen_circle_art.py` draws the
   Velvet Room's and the Buffet's tiles from the palette; each circle's `look` names them along with its light
   colors and ambient effect; `arena_view`, the darkness and a small ambient-effects module read the look. Same way
   the Pit's art was made, and the mockup proved it reads.
2. **Tints and more props only**: what the game has now, which the user said isn't enough.
3. **Hand-drawn tile sheets**: would look best but needs an artist; nothing here blocks swapping them in later, since
   the look only names sprites.

## Design

### The look, in `data/circles.lua`

Each circle's `look` gains an optional `art` table. Circle 1 has none.

| Field | Meaning | Velvet Room | Buffet |
| --- | --- | --- | --- |
| `floors` | floor tile names, picked per cell by the same fixed hash as today (repeat a name to weight it) | 4 carpet variants | 4 checker variants |
| `wall`, `corner` | the border strip (160×32, floor side at the bottom) and its corner (floor sides bottom and right) | tufted velvet, gilt rail | kitchen tile, counter edge |
| `beyond` | the 128×128 tile past the wall | near-black | near-black |
| `wallGlow` | color of the soft light the border throws onto the floor's edge | dim plum | dim sickly green |
| `candle` | candelabra light color and strength `{ r, g, b, a }` | pink | yellow-green |
| `dark` | the darkness tint `{ r, g, b }` | plum | murky green |
| `ambient` | a list of effects: `"petals"`, `"steam"`, `"flies"` (empty or nil: none) | `{ "petals" }` | `{ "steam", "flies" }` |

With `art`, the floor tint and edge tint fields are ignored (set to white). Without it, everything draws as today:
flagstones, rock band, lava with its pulse and orange glow, warm candles, the default darkness tint.

### The art: `tools/gen_circle_art.py`

Draws, from palette colors only, into `assets/sprites/`:
- `velvet_floor_1..4`, `velvet_wall`, `velvet_corner`, `velvet_beyond`: as in the approved mockup's final version
  (32 px seam diamonds in dark rose with gold studs; 32×25 tufted diamonds lit from above with gold buttons; gilt rail
  rows at the floor side; near-black beyond with faint dark-red mottling).
- `buffet_floor_1..4`: 16 px black (`k`/`d`) and bone (`w`/`G`) checks, dulled, with grease and food stains (`n`,
  `N`, `o`) on some tiles. The light squares must stay dim enough under the darkness that bone-white bullets and
  skeletons still read. If they don't, the light squares drop to grey (`g`).
- `buffet_wall`, `buffet_corner`: grimy square kitchen tiles (`G`/`g` with dark grout, stains running down) above a
  wood-and-steel counter edge at the floor side.
- `buffet_beyond`: near-black.

The spike's generator (`tools/spike_gen_velvet.py` on the spike branch) is the starting point for the Velvet Room's
art; the spike branch itself isn't merged.

### Drawing: `src/run/arena_view.lua`

- `view.floorName(ix, iy)` (pure): the tile name for a cell from the look's `floors`, or today's flagstone pick.
- The border pass draws `wall`/`corner` and the `beyond` tile instead of the rock and lava when the look has `art`.
  The beyond tile doesn't pulse; the edge glow uses `wallGlow` at a lower strength than the lava's.
- `view.lights` gives candelabras the look's `candle` color.

### Darkness: `src/fx/darkness.lua`

Already takes a tint; `src/scenes/run.lua` passes the look's `dark` (or nothing, for the default).

### Ambient effects: new `src/fx/ambient.lua`

Pure state plus a `draw`, screen-space, drawn after the darkness so it stays visible, under the HUD:
- `ambient.new(kinds, seed)` (a list from the look, or nil), `ambient.update(a, dt, camDX, camDY)`, `ambient.draw(a)`.
- **petals**: about 40 small rose petals (3×2 px, palette `R`/`P` tints) drifting down and sideways, swaying, a
  little parallax with the camera, wrapping at the screen edges.
- **steam**: a few soft pale wisps rising and fading; **flies**: three or four swarms of 5–6 black specks jittering
  around slowly wandering centers.
- An empty or nil list draws nothing. Fixed seed, so screenshots and tests are repeatable.

### Testing

- Every circle's `art` names sprites that exist as PNGs; every field above is present when `art` is.
- `view.floorName` returns flagstones for the Pit and only the look's names for the others, the same per cell every
  call.
- `ambient`: petals and flies stay on screen (wrap), steam wisps fade out and respawn, the count holds steady over
  minutes of updates, nil or `{}` makes nothing, `{ "steam", "flies" }` makes both.
- The generator runs cleanly and only uses palette colors (the sprite tests' palette check covers the maps; a test
  reads each new PNG's size).
- Screenshots of each circle in the middle and at a corner, checked for readability with enemies on screen.

## Left to the builder

- Exact pixel recipes for the Buffet's tiles, the stains and the counter edge, within the colors and sizes above.
- Exact light colors, glow strengths and ambient counts, tuned by screenshot.
- How the generator is organised internally.
