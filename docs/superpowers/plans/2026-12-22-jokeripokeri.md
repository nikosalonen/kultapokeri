# Jokeripokeri Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or
> superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add Jokeripokeri as the default machine, and a settings panel that switches back to the 1986 machine.

**Architecture:** Each machine is a table of data in `src/machines.lua`. `src/poker.lua` keeps only card logic, and
`src/game.lua` and `src/ui.lua` read rules and texts from the machine they are given. `src/bank.lua` keeps one game per
machine, so switching never disturbs a hand. Colours and printed texts are in `src/themes.lua`.

**Tech stack:** Lua 5.1 / LuaJIT, LÖVE 11.5, love.js 11.4.

**Spec:** `docs/superpowers/specs/2026-12-22-jokeripokeri-design.md`

## Global constraints

- Money is always a whole number: marks in KULTAPOKERI, cents in JOKERIPOKERI. Never a fraction.
- KULTAPOKERI plays, looks and sounds as before. Its current tests keep their expected values.
- Rules and state stay free of LÖVE, so that LuaJIT can test them. No asset files. No RAY name or logo.
- Work on a branch `jokeripokeri`, one commit per task. Pushing to `main` puts the game online, so it needs the
  user's yes.
- Every task ends with `luajit tests/run.lua` (0 failed) and `luajit tests/font_check.lua` (OK), and a game that runs.

## Review focus

Each line has a test in the task named.

1. Reloading after winning the extra joker: it is still there (Task 3).
2. Switching machines in the middle of a hand or a double-up, and back: nothing is lost (Tasks 3 and 5).
3. A player who already has marks and a hidden cabinet: both are kept, and the game opens as JOKERIPOKERI (Task 3).
4. 100 € or more in PELIT or VOITOT: the amount fits its box (Task 4).
5. The panel opened while cards move, a win counts up or example hands run: presses do not reach the game (Task 5).

---

### Task 1: Machines as data, and a hand checker for two jokers

**Files:** Create `src/machines.lua`, `tests/machines_test.lua`. Modify `src/poker.lua`, `src/game.lua`, `src/ui.lua`,
`src/screen.lua`, `src/cabinet.lua`, `src/sprites.lua`, `src/app.lua`, `tests/run.lua`, and the poker, game and UI tests.

**Produces:**
- `poker.HANDS`: list of `{ id, name }`, best first, with today's ids and names
- `poker.newDeck(jokers)`, `poker.lastCardMatters(fourCards, jokers)`: `jokers` is a number, 0-2
- `poker.evaluate(hand)`: any number of jokers. `poker.doubleUp(card, choice, redSevenKeeps)`: `"win"`, `"keep"` or `"lose"`
- `Machines.kulta`, `Machines.jokeri`, `Machines.DEFAULT = "jokeri"`
- `Machines.payout(machine, handId, bet)`: whole number, 0 when nothing is paid
- `Machines.amount(machine, value)`: `"12"` for marks, `"0,20"` for cents
- `Game.new{ machine = ... }` (required), `game.machine`, `game:stake()`. `game.bet` stays a step from 1 to 5.
- Removed: `poker.PAYTABLE`, `payout`, `entry`, `doubleUpWins`, `JOKER_MIN_BET`, `MAX_BET`; `Game.START_*`, `COINS`,
  `DOUBLE_MAX`, `usesJoker`

| Machine field | kulta | jokeri |
|---|---|---|
| `id`, `title`, `unit` | `"kulta"`, `"KULTAPOKERI"`, `"MK"` | `"jokeri"`, `"JOKERIPOKERI"`, `"€"` |
| `stakes` | 1, 2, 3, 4, 5 | 20, 40, 60, 80, 100 |
| `startBet`, `startMoney` | 3, 20 | 3, 1000 |
| `coins` (small, big) | 1, 5 | 100, 200 |
| `paytable` | today's `PAYTABLE` | `pays[bet]` = multiplier × stake; 50, 30, 15, 8, 4, 3, 2, 2 |
| `jokers` per bet | 0, 0, 1, 1, 1 | 1, 1, 1, 1, 1 |
| `doubleMax`, `mainPrize` | 50, 100 | 2500, 5000 |
| `jokerInDouble`, `redSevenKeeps` | false, false | true, true |
| `extraJokerHands` | nil | five_kind, straight_flush, four_kind, full_house |
| `countStep`, `payoutCoin` | 1, 5 | 20, 100 |
| `saveFile` | `money.txt` | `money-jokeri.txt` |

- [ ] **Step 1: Write the failing tests.** In `tests/poker_test.lua` add:

```lua
evaluates("As Ah Ad JO JO", "five_kind")
evaluates("9h JO JO Qh Kh", "straight_flush")
evaluates("Ah 2h JO JO 5h", "straight_flush")
evaluates("7c 7d JO JO 2c", "four_kind")
evaluates("2h 5h JO JO Kh", "flush")
evaluates("5c 6d JO JO 9c", "straight")
evaluates("2c 7d JO JO Ks", "three_kind")
```

  Also move today's `evaluate` into the test file as `slowEvaluate`, and compare it with the new one on 5,000 random
  hands with one joker (`math.randomseed(7)`), expecting no differences. Test `doubleUp`: `7h` and `7d` give `"keep"`
  with `redSevenKeeps` and `"lose"` without; `7s` always `"lose"`; `JO` always `"win"`; the old `guess(...)` cases
  become `"win"` or `"lose"`.

  In `tests/machines_test.lua`: `payout(jokeri, "full_house", 1) == 160`, `payout(jokeri, "five_kind", 5) == 5000`,
  `payout(jokeri, nil, 5) == 0`, `amount(jokeri, 20) == "0,20"`, `amount(jokeri, 12340) == "123,40"`,
  `amount(kulta, 12) == "12"`. Move the pay table tests there and run them for both machines.
- [ ] **Step 2:** Run `luajit tests/run.lua`. Expected: the new tests fail.
- [ ] **Step 3: Write `poker.evaluate` by counting**, not by trying every card. Take the cards that are not jokers:
  `same` = most cards of one rank + jokers; `ranks` = how many different ranks; `straight` = all ranks different, and
  they fit in five steps with the ace as 14 or as 1. The first match wins:

  | Condition | Hand |
  |---|---|
  | `same >= 5` | five_kind |
  | `straight` and one suit | straight_flush |
  | `same == 4` | four_kind |
  | `ranks == 2` | full_house |
  | one suit | flush |
  | `straight` | straight |
  | `same == 3` | three_kind |
  | two natural pairs | two_pair |

- [ ] **Step 4:** Write `src/machines.lua`. Change the other files to the new names; `App` passes `Machines.kulta` for now.
- [ ] **Step 5:** Run both checks. Expected: 0 failed. Run `love .`: the game is unchanged.
- [ ] **Step 6:** Commit "Describe the machine as data and check hands by counting".

### Task 2: Jokeripokeri rules

**Files:** Modify `src/game.lua`, `src/ui.lua` (it reads `event.won`), `tests/game_test.lua`,
`.github/workflows/pages.yml`. Create `tests/return_check.lua`.

**Consumes:** everything from Task 1.
**Produces:**
- `game.extraJoker`: the next round gets one more joker. `Game.new{ extraJoker = true }` restores it.
- `game.roundJokers`: jokers in this round's deck. `game:hasExtraJoker()`: true from winning it until its round is over.
- `draw()` event: `extraJoker = true` when this hand won one
- `guess()` event: `result` (`"win"`, `"keep"`, `"lose"`) replaces `won`. For `"keep"`, `win` is the kept amount and
  `collected` is true.

- [ ] **Step 1: Write the failing tests** (`jokeriGame(bet, ...)` builds a game with `Machines.jokeri`, the prepared
  decks, and a list `asked` of the joker counts requested):

```lua
test("jokeri: a full house at the top bet adds a joker to the next round only", function()
    local game, asked = jokeriGame(5, FULL_HOUSE, NOTHING, NOTHING)
    eq(dealAndKeep(game).extraJoker, true); game:collect()
    eq(game.extraJoker, true)
    game.bet = 1; dealAndKeep(game)
    eq(game.extraJoker, false)
    dealAndKeep(game)
    eq(table.concat(asked, " "), "1 2 1")
end)

test("jokeri: the extra joker needs the top bet and at least a full house", function()
    eq(dealAndKeep((jokeriGame(4, FULL_HOUSE))).extraJoker, nil)
    eq(dealAndKeep((jokeriGame(5, "2h 5h 9h Jh Kh"))).extraJoker, nil)
end)

test("jokeri: the extra joker is also in the deck of that round's double-up", function()
    local game, asked = jokeriGame(5, FULL_HOUSE, TWO_PAIR, "2c")
    dealAndKeep(game); game:collect(); dealAndKeep(game)
    game:startDouble(); game:guess("small")
    eq(table.concat(asked, " "), "1 2 2")
end)

test("jokeri: a red seven ends the double-up and keeps the win", function()
    local game = jokeriGame(5, TWO_PAIR, "7h")
    dealAndKeep(game); game:startDouble()
    local event = game:guess("big")
    eq(event.result, "keep"); eq(event.win, 200); eq(event.collected, true)
    eq(game.voitot, 200); eq(game.state, "ready")
end)

test("jokeri: 24 euros can be doubled, 30 euros goes straight to VOITOT", function()
    local STRAIGHT_FLUSH = "9h 10h Jh Qh Kh"
    eq(dealAndKeep((jokeriGame(4, STRAIGHT_FLUSH))).collected, false)
    eq(dealAndKeep((jokeriGame(5, STRAIGHT_FLUSH))).collected, true)
end)
```

  Also: a black seven gives `"lose"` and win 0, a joker doubles 200 to 400 with either guess, and in KULTAPOKERI
  `extraJoker` stays false and the double-up deck is asked for with 0 jokers.
- [ ] **Step 2:** Run them. Expected: the new tests fail.
- [ ] **Step 3:** Implement. `deal()` sets `roundJokers` and clears `extraJoker`. The double-up deck gets `roundJokers`
  when `machine.jokerInDouble`, otherwise 0.
- [ ] **Step 4: Write `tests/return_check.lua`**, which works out the exact return with perfect play and exits with 1
  when a figure is off by more than 0.001. Expected: one joker 90.196 %, two jokers 123.743 %, the 1 € bet overall
  91.039 %. Method: for all five-card hands, add the pay to each of the hand's 32 subsets. For each hand, start from
  those 32 sums and, one card at a time, subtract the sum with that card from the sum without it. That leaves the total
  for each choice of held cards; divide by the number of possible draws and take the best. With `p1` and `p2` as the
  chance of täyskäsi or better with one and two jokers, the share of two-joker rounds is `p1 / (1 + p1 - p2)`. It takes
  about 8 seconds. Run it in `pages.yml` after the other tests.
- [ ] **Step 5:** Run all three checks. Expected: 0 failed, and the three figures above.
- [ ] **Step 6:** Commit "Add the Jokeripokeri rules".

### Task 3: Separate money and remembered settings

**Files:** Create `src/bank.lua`, `src/settings.lua`, `tests/bank_test.lua`, `tests/settings_test.lua`. Modify
`src/save.lua`, `src/app.lua`, `src/sound.lua`, `tests/save_test.lua`, `tests/run.lua`.

**Produces:**
- `Save.encode(pelit, voitot, extraJoker)`: today's text, plus `" joker"` when true. `Save.decode` returns the three.
- `Bank.new(files, randomInt)`, where `files.read(name)` returns text or nil and `files.write(name, text)` writes
- `bank:game(machineId)`: the same `Game` every time. `bank:saveIfChanged(machineId)`: a pending win counts as VOITOT.
- `Settings.new(text)` with fields `machine`, `cabinet`, `sound`, `scanlines`, `isOpen` (starts false) and `onChange(key)`
- `Settings.ROWS`: keys `machine`, `cabinet`, `sound`, `scanlines` with labels PELI, KAAPPI, ÄÄNET, JUOVAT
- `settings:toggle(key)` (then calls `onChange`, when one is set), `settings:valueText(key)`, `settings:encode()`; `Settings.FILE = "settings.txt"`
- `Sound:setMuted(muted)` replaces `toggleMute`

- [ ] **Step 1: Write the failing tests:**

```lua
test("bank: an old player keeps the marks and starts Jokeripokeri with 10 euros", function()
    local bank = bankWith({ ["money.txt"] = "12 345" })
    eq(bank:game("kulta").pelit, 12); eq(bank:game("kulta").voitot, 345)
    eq(bank:game("jokeri").pelit, 1000); eq(bank:game("jokeri").voitot, 0)
end)

test("bank: the extra joker survives a restart", function()
    local bank, files = bankWith({})
    bank:game("jokeri").extraJoker = true
    bank:saveIfChanged("jokeri")
    eq(bankWith(files):game("jokeri").extraJoker, true)
end)

test("bank: a hand waits while the other machine is played", function()
    local bank = bankWith({})
    bank:game("jokeri"):deal(); bank:game("kulta"):deal()
    eq(bank:game("jokeri").state, "hold"); eq(#bank:game("jokeri").hand, 5)
end)

test("settings: defaults, and an old file that only knows the cabinet", function()
    eq(Settings.new(nil).machine, "jokeri"); eq(Settings.new(nil).cabinet, true)
    local old = Settings.new("cabinet off")
    eq(old.cabinet, false); eq(old.machine, "jokeri"); eq(old.sound, true)
end)
```

  Also: only kulta reads the old penny file `credits.txt`; `"10 20 rubbish"` is a damaged save; every setting survives
  `Settings.new(settings:encode())`; unknown values fall back to the default; `toggle("machine")` goes jokeri, kulta,
  jokeri; `valueText` gives JOKERIPOKERI/KULTAPOKERI, NÄKYVISSÄ/PIILOSSA and PÄÄLLÄ/POIS.
- [ ] **Step 2:** Run them. Expected: they fail.
- [ ] **Step 3:** Implement. `encode()` writes one `key value` line per setting. `App` uses `Bank` and `Settings` instead
  of its own money and settings code, but still plays kulta.
- [ ] **Step 4:** Run both checks. Expected: 0 failed. The game keeps its money and hidden cabinet over a restart.
- [ ] **Step 5:** Commit "Keep separate money for each machine and remember the settings".

### Task 4: Euros, the red seven and the extra joker on the screen

**Files:** Modify `src/ui.lua`, `src/screen.lua`, `src/font.lua`, `src/layout.lua`, `src/effects.lua`, and the UI, layout,
chip and font tests.

**Produces:**
- Button ids `coinSmall` and `coinBig` replace `coin1` and `coin5`. Keys J and K stay.
- `font.textWidth(text, wide)` and `font.pick(text, room)`: `"wide"` when the wide letters fit, else `"normal"`; no LÖVE
- `€` in `font.glyphs` and the font order: `plain("..###", ".#...", "####.", ".#...", "####.", ".#...", "..###")`
- `view.extraJoker`; effects `joker` and `keep`

- [ ] **Step 1: Write the failing tests:**

```lua
test("ui: a red seven keeps the win and says why", function()
    local ui, game, sound = newJokeri({ bet = 5 }, TWO_PAIR, "7d")
    dealAndKeep(ui); ui:press("tuplaus"); run(ui, 4)
    ui:press("suuri"); run(ui, 0.35)
    eq(sound.played.keep, 1); eq(sound.played.lose, nil)
    eq(ui:strip().right, "PUNAINEN 7")
    run(ui, 3); eq(ui:view().voitot, 200)
end)

test("ui: the extra joker sign waits for the cards and stays for its round", function()
    local ui, _, sound = newJokeri({ bet = 5 }, "Ah Ad Kc 5d 9s Kd Ks", NOTHING)
    ui:press("jako"); run(ui, 5)
    for slot = 1, 3 do ui:press(slot) end
    ui:press("jako"); run(ui, 1.5)
    eq(ui:view().extraJoker, false, "does not give the hand away")
    run(ui, 10)
    eq(ui:view().extraJoker, true); eq(sound.played.joker, 1)
    ui:press("voitonmaksu"); run(ui, 3)
    ui:press("jako"); run(ui, 5); eq(ui:view().extraJoker, true, "during its round")
    for slot = 1, 5 do ui:press(slot) end
    ui:press("jako"); run(ui, 10); eq(ui:view().extraJoker, false)
end)

test("font: big amounts still fit the money boxes", function()
    eq(font.pick("10,00", 44), "wide"); eq(font.pick("100,00", 44), "normal")
    truthy(font.textWidth("10000,00", false) <= 44)
end)
```

  Also: `coinBig` adds 200; the coin labels read `1 €` and `2 €`; `countUp(5000)` finishes within 2.5 s; the pitch in
  `joker` rises; `font_check.lua` requires `€`.
- [ ] **Step 2:** Run them. Expected: they fail.
- [ ] **Step 3: Implement.**
  - `UI:update` copies `game:hasExtraJoker()` to the sign only while the dealer is not busy.
  - Count-up step: `machine.countStep * math.ceil(amount / (machine.countStep * 100))`. Its speed follows the number of
    steps, not the amount. Pay-out uses `machine.payoutCoin`.
  - After `"keep"`: play `keep`, then count up with `right = "PUNAINEN 7"` in the strip.
  - Screen: every amount goes through `Machines.amount` and every unit is `machine.unit`. Money boxes leave 44 pixels
    for a euro amount and use `font.pick`. The strip's box is as wide as its text. In JOKERIPOKERI "PANOS 0,20 €" is
    written out instead of drawing the coin. LISÄJOKERI blinks at y 107, centred under the pay table.
  - `joker`: notes 523, 659, 784, 1047 Hz, 0.09 s apart, played on the second channel so that it does not cut the win
    sound. `keep`: 659 then 784 Hz, 0.12 s apart.
- [ ] **Step 4:** Run both checks. Expected: 0 failed.
- [ ] **Step 5:** Commit "Show euros, the red seven and the extra joker".

### Task 5: The settings panel and the switch

**Files:** Modify `src/ui.lua`, `src/screen.lua`, `src/picture.lua`, `src/layout.lua`, `src/app.lua`, `src/cabinet.lua`,
`tests/ui_test.lua`, `tests/layout_test.lua`.

**Consumes:** `Settings`, `Bank`.
**Produces:** button id `settings` replaces `cabinet` (label "ASE-" / "TUKSET", key A);
`UI.new(game, sprites, sound, font, wideFont, layout, settings)`; `Picture.settingsRow(i)` returns `{ x, y, w, h }`.

- [ ] **Step 1: Write the failing tests:**

```lua
test("ui: the settings panel takes the buttons, and the game does not", function()
    local ui, game = newJokeri({}, NOTHING)
    ui:press("jako"); run(ui, 0.2)
    ui:press("settings"); eq(ui.settings.isOpen, true)
    ui:press(1); eq(ui.settings.machine, "kulta")
    ui:press("jako"); eq(ui.settings.isOpen, false); eq(ui.dealer.hurried, false, "only closes")
    run(ui, 5); eq(game.state, "hold"); eq(game.held[1], false)
end)

test("ui: tapping a row changes it", function()
    local ui = newJokeri({}, NOTHING)
    ui:press("settings")
    local row = Picture.settingsRow(2)
    ui:clicked(ui.L.picture.x + row.x + 5, ui.L.picture.y + row.y + 5)
    eq(ui.settings.cabinet, false); eq(ui.settings.isOpen, true)
end)
```

  Also: with the panel open, a counting win keeps counting and VOITONMAKSU does not pay out; example hands neither start
  nor continue; only VALITSE 1-4 are lit; VALITSE 5 closes the panel; the four rows are inside the picture, do not
  overlap and are at least 30 pixels high; key A reaches `settings`.
- [ ] **Step 2:** Run them. Expected: they fail.
- [ ] **Step 3: Implement.** `UI:press` handles the panel before anything else. `App`:
  - `App.useMachine(id)` saves the current game, then swaps `App.ui` for that machine's own UI, made on first use. It
    copies `usingTouch` and sets the current layout. The panel stays open, because both UIs share `Settings`.
  - `settings.onChange` writes the file and applies the change: machine, layout, mute or scanlines.
  - H, M and S call `settings:toggle`. Esc closes an open panel, and quits otherwise.
  - The game opens with `settings.machine`.
- [ ] **Step 4:** Run both checks. Expected: 0 failed. In `love .`: deal in one machine, switch, deal in the other,
  switch back; the first hand is still there.
- [ ] **Step 5:** Commit "Add a settings panel that switches between the machines".

### Task 6: The blue machine

**Files:** Create `src/themes.lua`. Modify `src/cabinet.lua`, `src/screen.lua`, `src/sprites.lua`, `src/sprite_data.lua`,
`src/ui.lua`, `tests/sprite_data_test.lua`.

**Produces:** `Themes[machineId]` = `{ cabinet = colours, screen = colours, rules = lines }`, where colours replace the
defaults of the same name; `Sprites.build(font, wideFont)[machineId]` = today's sprite set, with shared card images.

- [ ] **Step 1: Write the failing tests:** the title letter `J` and the grid `data.jokeriJoker` pass `checkGrid`; every
  rules line is at most 15 characters; both themes name only colours that exist in the defaults.
- [ ] **Step 2:** Run them. Expected: they fail.
- [ ] **Step 3: Implement.**
  - Give printed text its own colour `print`, separate from `ink`. In kulta it equals `ink`.
  - Cabinet: body `0.13, 0.14, 0.16`; glass `0.10, 0.42, 0.72`; lines `0.55, 0.85, 0.97`; print `0.96, 0.97, 1.00`;
    header `0.05, 0.14, 0.36`; banner `0.98, 0.80, 0.22`.
  - Screen: background `0.04, 0.07, 0.26`; strips `0.56, 0.74, 0.92`.
  - Card back `0.08, 0.20, 0.62`. The joker is today's drawing with red turned blue and green turned yellow.
  - Printed pay table, headed "VOITOT X PANOS": 50, 30, 15, 8, 4, 3, 2, 2. Banner "PÄÄVOITTO 50 €".
  - Rules text: the joker is always in; täyskäsi or better at 1 € adds a joker; a red seven keeps the win, a black one loses.
- [ ] **Step 4:** Run both checks. Take pictures of both machines in landscape, portrait and without the cabinet. Compare
  KULTAPOKERI with pictures from `main`: only the ASETUKSET button may differ.
- [ ] **Step 5:** Commit "Give Jokeripokeri its blue cabinet, title and joker".

### Task 7: README and checks in the browser

**Files:** Modify `README.md`.

- [ ] **Step 1:** Describe both machines, their rules and pay tables, the settings panel, the keys, and the new files.
- [ ] **Step 2:** Play 60,000 frames of random presses under LÖVE, panel and switches included. Expected: no errors, and
  no money that is negative or a fraction.
- [ ] **Step 3:** Run `./scripts/build-web.sh` and check in the browser at desktop, phone upright and phone sideways
  sizes: first start opens JOKERIPOKERI; old marks are in KULTAPOKERI; the switch works in the middle of a hand;
  settings survive a reload; no console errors.
- [ ] **Step 4:** Commit "Document both machines". Then ask the user to try it before anything is pushed.
