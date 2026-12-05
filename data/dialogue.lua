-- What characters say. A line is a string (the fixer) or { who = <data/speakers.lua id>, text = ... }.
return {
  -- the door opens on the casino floor for the first time (bubbles)
  reveal = { "Hey! Psst!", "Over here." },
  -- now and then on the floor, while you can afford something (bubbles)
  psst = { "Psst.", "Got something for you.", "Pockets look heavy, kid.", "Psst. Over here." },
  -- the first time you step into the back room (a conversation)
  intro = {
    "Shut the door, kid. Quick. He listens at keyholes.",
    "I've been dealing in this casino since before the lights went red. Long enough to forget what the sun looks like.",
    "Saw you take down the Pit Boss. Nobody takes down the Pit Boss.",
    "You've got something. Raw. Sloppy. But it's there.",
    "Me? I sell edges. Little tricks the house never sees coming.",
    "Cash up front. Always. I don't run tabs, and I don't do refunds.",
    "Have a look around. You know where to find me.",
  },
  -- coming back to the back room
  greet = {
    "Back again.", "Shut the door behind you.", "He's been pacing all night. Good sign.",
    "Chips first. Questions later.", "Still breathing? Good. Breathing's good for business.",
  },
  bought = {
    "Pleasure doing business.", "You didn't get it from me.", "Use it well. He's watching.",
    "That's the spirit. Now go make him sweat.", "Smart money.",
  },
  broke = { "Come back when your pockets are heavier.", "Up front, kid. That's the rule.", "I don't run tabs.", "Short. Come back when you're not." },
  locked = { "Not yet. One trick at a time.", "Learn the first one, then we'll talk." },
  maxed = { "That's all I've got on that one." },
  stub = { "Still working on that one. Come back later.", "Not ready yet. Good things take time. Ask me, I've got plenty." },
  -- the devil, from his window, when you come back to the floor having bought a cheat (bubbles)
  devilBought = {
    { who = "devil", text = "I SAW THAT." }, { who = "devil", text = "Cheating? In MY casino?" },
    { who = "devil", text = "Enjoy it while it lasts." }, { who = "devil", text = "The house always wins." },
  },
}
