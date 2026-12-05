local dialogue = require("src.ui.dialogue")
local bubble = require("src.ui.bubble")
local speakers = require("data.speakers")
local lines = require("data.dialogue")

local function run(d, secs) local blips = 0; for _ = 1, math.floor(secs * 100) do if dialogue.update(d, 0.01) then blips = blips + 1 end end; return blips end

return {
  text_types_out_a_little_at_a_time = function()
    local d = dialogue.new({ { who = "fixer", text = "Cash up front" } })
    T.eq(dialogue.text(d), "")
    run(d, 0.1)
    local n = #dialogue.text(d)
    T.ok(n > 0 and n < #"Cash up front", "part of the line: " .. n)
    run(d, 2); T.eq(dialogue.text(d), "Cash up front"); T.eq(dialogue.typing(d), false)
  end,
  typing_blips_in_the_speakers_voice = function()
    local d = dialogue.new({ { who = "fixer", text = "Psst psst psst" } })
    T.ok(run(d, 2) >= 4, "some blips")
  end,
  a_full_stop_holds_the_typing_a_moment = function()
    local a = dialogue.new({ { who = "fixer", text = "Hm. Yes" } })
    local b = dialogue.new({ { who = "fixer", text = "Hm, Yes" } })
    run(a, 0.25); run(b, 0.25)
    T.ok(#dialogue.text(a) < #dialogue.text(b), "the full stop waits longer than the comma")
  end,
  confirm_finishes_the_line_then_moves_on_then_ends = function()
    local done = false
    local d = dialogue.new({ { who = "fixer", text = "One" }, { who = "fixer", text = "Two" } }, function() done = true end)
    T.eq(dialogue.advance(d), "finish"); T.eq(dialogue.text(d), "One")
    T.eq(dialogue.advance(d), "next"); T.eq(dialogue.line(d).text, "Two"); T.eq(dialogue.text(d), "")
    dialogue.advance(d); T.eq(dialogue.advance(d), "done"); T.eq(done, true); T.eq(d.done, true)
  end,
  plain_strings_take_the_default_speaker = function()
    local d = dialogue.new({ "Hello" }, nil, "fixer")
    T.eq(dialogue.line(d).who, "fixer")
  end,
  bubble_types_holds_then_fades_away = function()
    local b = bubble.new("Hey! Psst!", { who = "fixer" })
    bubble.update(b, 0.05); T.ok(#bubble.text(b) < #"Hey! Psst!")
    for _ = 1, 100 do bubble.update(b, 0.02) end
    T.eq(bubble.text(b), "Hey! Psst!"); T.eq(b.dead, false)
    for _ = 1, 400 do bubble.update(b, 0.02) end
    T.eq(b.dead, true)
  end,
  a_queue_says_its_lines_in_turn = function()
    local q = bubble.queue()
    bubble.push(q, "Hey! Psst!", { who = "fixer" }); bubble.push(q, "Over here.", { who = "fixer" })
    T.eq(bubble.current(q).text, "Hey! Psst!")
    for _ = 1, 150 do bubble.updateQueue(q, 0.02) end -- 3 s: the first is said and gone
    T.eq(bubble.current(q).text, "Over here.")
    for _ = 1, 500 do bubble.updateQueue(q, 0.02) end
    T.eq(bubble.current(q), nil)
  end,
  every_line_has_a_known_speaker = function()
    T.ok(speakers.fixer and speakers.devil)
    for key, list in pairs(lines) do
      for _, l in ipairs(list) do
        local who = type(l) == "table" and l.who or "fixer"
        T.ok(speakers[who], key .. ": unknown speaker " .. tostring(who))
      end
    end
  end,
  the_fixer_introduces_himself_and_asks_for_cash_up_front = function()
    local all = ""
    for _, l in ipairs(lines.intro) do all = all .. " " .. (type(l) == "table" and l.text or l) end
    T.ok(all:lower():find("up front"), "he demands payment up front")
    T.eq(lines.reveal[1], "Hey! Psst!")
  end,
}
