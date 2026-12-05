local mood = require("src.game.devil_mood")
return {
  his_mood_follows_the_cheat_levels_bought = function()
    T.eq(mood.of(0), nil); T.eq(mood.of(1), "suspicious"); T.eq(mood.of(3), "suspicious")
    T.eq(mood.of(4), "annoyed"); T.eq(mood.of(8), "annoyed"); T.eq(mood.of(9), "furious"); T.eq(mood.of(30), "furious")
  end,
  every_mood_has_barks = function()
    for _, m in ipairs({ "suspicious", "annoyed", "furious" }) do
      local b = mood.barks(m); T.ok(#b >= 3, m)
      for _, l in ipairs(b) do T.eq(l.who, "devil"); T.ok(#l.text > 0) end
    end
    T.eq(#mood.barks(nil), 0)
  end,
  he_mutters_once_annoyed = function()
    T.eq(mood.mutters(nil), false); T.eq(mood.mutters("suspicious"), false)
    T.eq(mood.mutters("annoyed"), true); T.eq(mood.mutters("furious"), true)
    T.ok(#require("data.dialogue").devilMutter >= 4)
  end,
  the_fixer_has_a_line_for_each_new_branch = function()
    local lines = require("data.dialogue")
    for _, b in ipairs({ "plinko", "slots", "roulette" }) do T.ok(#lines.boughtBranch[b] >= 2, b) end
  end,
}
