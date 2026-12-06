-- The circles below the casino (step 8). A run is one night in one circle; the first win against a circle's
-- boss opens the next circle and pays that circle's boss relic. Rules: src/game/circles.lua.
-- scale: multipliers on the swarm and the lair guardians (bosses carry their own numbers in data/enemies.lua).
-- mixShift: each minute uses the mix row that many minutes later; extraMix: the rows past minute 4.
-- kinds: the swarm kinds this circle spawns. look: how src/run/arena_view.lua dresses the map. look.art (step 9):
-- the circle's own floor tiles (picked per cell; repeat a name to weight it), wall strip and corner, the tile past the
-- wall, the light the wall throws on the floor, candle light { r, g, b, a }, the darkness tint, and its ambient
-- effects (src/fx/ambient.lua). Art from tools/gen_circle_art.py. Without art a circle draws as the Pit.
local DEEP_MIX = {
  [5] = { grey = 25, green = 30, blue = 30, red = 15 },
  [6] = { grey = 18, green = 27, blue = 35, red = 20 },
}
local PLAIN = { floor = { 1, 1, 1 }, edge = { 1, 1, 1 }, sprites = {}, decals = nil }

return {
  {
    id = "pit", n = 1, name = "THE PIT", sin = "LIMBO", boss = "pit_boss", bossName = "Pit Boss",
    scale = { hp = 1, speed = 1, size = 1, damage = 1 }, mixShift = 0,
    kinds = { "imp", "imp_b", "hellhound", "ghost", "skeleton", "wraith", "demon" },
    look = PLAIN, music = "run",
    relic = { id = "keyring", name = "Pit Boss's Keyring", desc = "Every chest grants one extra level", icon = "relic_keyring" },
    panel = { title = "THE FIRST CIRCLE: LIMBO", line = "Welcome to the Pit. Everyone starts at the bottom of the top." },
    devilOpen = "You found the stairs. Mind the velvet.",
    devilRelic = "My Pit Boss's keys. He'll want those back.",
  },
  {
    id = "velvet", n = 2, name = "THE VELVET ROOM", sin = "LUST", boss = "lady_luck", bossName = "Lady Luck",
    scale = { hp = 1.45, speed = 1.05, size = 1.1, damage = 1.15 }, mixShift = 1, extraMix = DEEP_MIX,
    kinds = { "cherub", "hellhound", "banshee", "skeleton", "wraith", "demon" },
    look = { floor = { 1, 1, 1 }, edge = { 1, 1, 1 },
             art = { floors = { "velvet_floor_1", "velvet_floor_1", "velvet_floor_4", "velvet_floor_2", "velvet_floor_3" },
                     wall = "velvet_wall", corner = "velvet_corner", beyond = "velvet_beyond",
                     wallGlow = { 0.6, 0.15, 0.35 }, candle = { 1, 0.4, 0.7, 0.18 }, dark = { 0.07, 0.01, 0.06 },
                     ambient = { "petals" } },
             sprites = { pillar = { "velvet_post", "heart_mirror" } },
             decals = { "bones", "lipstick", "lipstick", "chips_spill", "skull" } },
    music = "run2",
    relic = { id = "favor", name = "Lady Luck's Favor", desc = "Every deal offers 4 cards", icon = "relic_favor" },
    panel = { title = "THE SECOND CIRCLE: LUST", line = "She's been dying to meet you. Everyone wants Lady Luck." },
    devilOpen = "The Buffet's open. Come hungry.",
    devilRelic = "She never smiled at me like that.",
  },
  {
    id = "buffet", n = 3, name = "THE BUFFET", sin = "GLUTTONY", boss = "whale", bossName = "the Whale",
    scale = { hp = 1.2, speed = 1.1, size = 1.2, damage = 1.3 }, mixShift = 2, extraMix = DEEP_MIX,
    kinds = { "ghoul", "hellhound", "banshee", "skeleton", "demon", "glutton" },
    look = { floor = { 1, 1, 1 }, edge = { 1, 1, 1 },
             art = { floors = { "buffet_floor_1", "buffet_floor_1", "buffet_floor_4", "buffet_floor_2", "buffet_floor_3" },
                     wall = "buffet_wall", corner = "buffet_corner", beyond = "buffet_beyond",
                     wallGlow = { 0.35, 0.45, 0.1 }, candle = { 0.85, 0.95, 0.35, 0.16 }, dark = { 0.03, 0.05, 0.01 },
                     ambient = { "steam", "flies" } },
             sprites = { pillar = "banquet_table" },
             decals = { "bones", "goblet", "goblet", "chips_spill", "skull" } },
    music = "run3",
    relic = { id = "wallet", name = "The Whale's Wallet", desc = "+25% to every haul", icon = "relic_wallet" },
    panel = { title = "THE THIRD CIRCLE: GLUTTONY", line = "All you can eat. All you can lose." },
    devilOpen = "The way below is sealed. For now.",
    devilRelic = "The Whale's wallet. Don't spend it all in one place. Spend it here.",
  },
}
