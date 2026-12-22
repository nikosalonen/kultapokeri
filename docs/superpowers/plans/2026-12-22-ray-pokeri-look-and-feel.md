# RAY Pokeri look and feel: implementation plan

**Goal:** Rebuild Kultapokeri as a close copy of the 1986 RAY Pokeri.

**Spec:** `docs/superpowers/specs/2026-12-22-ray-pokeri-look-and-feel-design.md`

**Architecture:** Rules, game state, card movement and layout are pure Lua with tests. Drawing is split in two: the
320x228 CRT picture (same on every device) and the cabinet around it (landscape or portrait).

**Constraints:** LÖVE 11.5 and love.js 11.4; no asset files; all money in whole marks.

## Tasks

- [x] **1. Rules** (`src/poker.lua`, `src/game.lua`, tests)
  - `poker.payout(handId, bet)` reads the table above; `poker.JOKER_MIN_BET = 3`
  - `poker.lastCardMatters(fourCards, withJoker)` is true when the fifth card can change the result
  - `Game.new{ pelit, voitot }`, `game.bet`, `insertCoin(1|5)`, `collect()`, `payOut()`, `guess("small"|"big")`
- [x] **2. Card movement** (`src/dealer.lua`, `tests/dealer_test.lua`)
  - `Dealer:deal`, `:replace`, `:startDouble`, `:revealDouble`, `:update(dt)`, `:busy()`, `:hurry()`
- [x] **3. Art** (`src/sprite_data.lua`, `src/sprites.lua`, `src/font.lua`): 51x86 cards, back, wide font, title
- [x] **4. Layout** (`src/layout.lua`, tests): picture position, 11 buttons and 2 coin lamps
- [x] **5. Drawing** (`src/screen.lua`, `src/cabinet.lua`) and control (`src/ui.lua`, `src/app.lua`)
- [x] **6. Sound** (`src/sound.lua`, `src/music.lua`, tests): one voice at a time
- [x] **7. README, web page, and checks in the browser** at desktop, phone upright and phone sideways sizes

## Review focus

- A button pressed while cards move or money counts must not be lost or act twice.
- A damaged or old save file must still start the game.
- PELIT 1 + VOITOT 2 must be enough for a 3 mk bet.
- Closing the game with a win pending must not lose the win.
- Two quick presses on VOITONMAKSU must collect, not collect and pay out.
