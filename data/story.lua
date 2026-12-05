-- The opening, played once on a new save after the title (and from Options > Story): how you lost your soul.
-- Placeholder panels until the playable cutscene. Each panel: text, and art as sprites placed around the
-- middle of the picture box (x, y offsets in pixels, s scale, alpha), drawn in order by src/scenes/panels.lua.
return {
  {
    text = "You never lost. Not at cards, not at dice, not at anything. The chips just kept coming.",
    art = {
      { id = "player", x = 0, y = 6, s = 2 },
      { id = "chip_gold", x = -60, y = 30, s = 2 }, { id = "chip_red", x = -44, y = 36, s = 2 },
      { id = "chip_blue", x = 48, y = 34, s = 2 }, { id = "chip_gold", x = 64, y = 28, s = 2 },
      { id = "chip_green", x = -80, y = 40, s = 2 }, { id = "chip_red", x = 84, y = 40, s = 2 },
    },
  },
  {
    text = "Then one night the room emptied, and a gentleman in red sat down across from you. He dealt himself in.",
    art = {
      { id = "casino_blackjack", x = 0, y = 18 },
      { id = "player", x = -90, y = 8, s = 2 },
      { id = "devil_small", x = 90, y = 4, s = 2 },
    },
  },
  {
    text = "The last hand. Everything you had ever won, against one thing you swore you'd never miss.",
    art = {
      { id = "chip_gold", x = -120, y = 40, s = 2 }, { id = "chip_gold", x = -104, y = 34, s = 2 },
      { id = "chip_red", x = -136, y = 30, s = 2 }, { id = "chip_blue", x = -116, y = 22, s = 2 },
      { id = "chip_black", x = -98, y = 16, s = 2 }, { id = "chip_green", x = -132, y = 12, s = 2 },
      { id = "card", x = -20, y = 0, s = 3 }, { id = "card", x = 20, y = 0, s = 3 },
      { id = "title_chip", x = 112, y = 26, s = 1.5 },
      { id = "devil_hand_right", x = 150, y = -30, s = 1.5 },
    },
  },
  {
    text = "You missed it the moment it was gone. Your soul went into his pocket, and the floor opened.",
    art = {
      { id = "devil_face", x = 0, y = -36 },
      { id = "title_chip", x = 70, y = -40, alpha = 0.8 },
      { id = "player", x = 0, y = 48, s = 2, alpha = 0.5 },
    },
  },
  {
    text = "You woke on a casino floor that goes down and down. Win it back, he said. The house always wins. Play anyway.",
    art = {
      { id = "arena_candelabra", x = -96, y = 6, s = 2 }, { id = "arena_candelabra", x = 96, y = 6, s = 2 },
      { id = "arena_cursed_slot", x = 0, y = -34, s = 2 },
      { id = "player", x = 0, y = 46, s = 2 },
    },
  },
}
