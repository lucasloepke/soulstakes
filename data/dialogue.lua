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
  -- buying a cheat from one of the casino games' branches (step 7b): he says one of these about half the time
  boughtBranch = {
    plinko = { "Physics is just a suggestion, kid.", "That board's been rigged since before you got here. Now it's rigged for you." },
    slots = { "Those reels owe you. Collect.", "Machines don't care who they pay. Remember that." },
    roulette = { "A wheel's only fair if nobody's touched it.", "Round and round. Now it rolls your way." },
  },
  -- the devil, from his window, when you come back to the floor having bought a cheat (bubbles), by his mood
  -- (src/game/devil_mood.lua): how many cheat levels you've bought in all
  devilSuspicious = {
    { who = "devil", text = "Hm. Lucky streak?" }, { who = "devil", text = "Where were you just now?" },
    { who = "devil", text = "I SAW THAT." }, { who = "devil", text = "The house always wins." },
  },
  devilAnnoyed = {
    { who = "devil", text = "Cheating? In MY casino?" }, { who = "devil", text = "Enjoy it while it lasts." },
    { who = "devil", text = "Someone's been talking to you." }, { who = "devil", text = "I know a marked card when I see one." },
  },
  devilFurious = {
    { who = "devil", text = "WHO SOLD YOU THAT?" }, { who = "devil", text = "I will find him. And then I'll find YOU." },
    { who = "devil", text = "Every chip you steal, I'll take back twice." }, { who = "devil", text = "THIS IS MY HOUSE." },
  },
  -- once he's annoyed, now and then while you're on the floor
  devilMutter = {
    { who = "devil", text = "...rigged. It's all rigged." }, { who = "devil", text = "Somebody's skimming." },
    { who = "devil", text = "I'm watching you." }, { who = "devil", text = "Count the chips. Count them AGAIN." },
    { who = "devil", text = "Something smells like cigarettes." },
  },
}
