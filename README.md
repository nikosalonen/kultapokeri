# Kultapokeri

Two Finnish video poker machines in one game, made with LÖVE 11.5 and modelled on RAY's machines:

- **JOKERIPOKERI**, the euro machine with a joker always in the deck. The game starts with this one.
- **KULTAPOKERI**, the original Pokeri from 1986, played in marks.

You switch between them in the settings (**ASETUKSET**). It is a hobby project with no connection to RAY or
Veikkaus, and no real money is involved.

All graphics, the fonts and the sounds are generated in code; there are no asset files.

## Play

In the browser: https://nikosalonen.github.io/kultapokeri/

On your computer, with [LÖVE 11.5](https://love2d.org) installed:

```fish
love .
```

## Rules

Both machines:

- Five-card draw. Choose the cards to keep, then draw once. Two pairs or better pays. The joker stands for any card.
- **PELIT** is the money you have inserted. **VOITOT** is what you have won. A bet uses PELIT first.
- You can double a win (**TUPLAUS**): guess whether the next card is **PIENI** (1-6, ace is 1) or **SUURI** (8-13).
  A win over the machine's limit goes straight to VOITOT.
- **VOITONMAKSU** moves a win to VOITOT. With no win waiting, it pays VOITOT out of the machine, and that money
  is gone from the game.
- Each machine has its own money, and the game saves it whenever it changes.

| | JOKERIPOKERI | KULTAPOKERI |
|---|---|---|
| Bet | 0,20-1,00 € | 1-5 mk |
| Joker | always in the deck | in the deck from 3 mk up |
| Limit for doubling | 25 € | 50 mk |
| Seven in a double-up | a black seven loses; a red one keeps the win and ends the doubling | always loses |
| Joker in a double-up | wins | not in the deck |

**Extra joker (LISÄJOKERI):** in JOKERIPOKERI, täyskäsi or better with the 1,00 € bet puts a second joker in the deck
for the next round, whatever you bet on it.

### Wins in JOKERIPOKERI

| Hand        | × bet | 0,20 € | 0,40 € | 0,60 € | 0,80 € | 1,00 € |
|-------------|------:|-------:|-------:|-------:|-------:|-------:|
| Viitoset    |    50 |  10,00 |  20,00 |  30,00 |  40,00 |  50,00 |
| Värisuora   |    30 |   6,00 |  12,00 |  18,00 |  24,00 |  30,00 |
| Neloset     |    15 |   3,00 |   6,00 |   9,00 |  12,00 |  15,00 |
| Täyskäsi    |     8 |   1,60 |   3,20 |   4,80 |   6,40 |   8,00 |
| Väri        |     4 |   0,80 |   1,60 |   2,40 |   3,20 |   4,00 |
| Suora       |     3 |   0,60 |   1,20 |   1,80 |   2,40 |   3,00 |
| Kolmoset    |     2 |   0,40 |   0,80 |   1,20 |   1,60 |   2,00 |
| Kaksi paria |     2 |   0,40 |   0,80 |   1,20 |   1,60 |   2,00 |

With perfect play the machine pays back 90.2 % of the bets, or 91.0 % when you always bet 1,00 €.

### Wins in KULTAPOKERI

| Hand        | 1 mk | 2 mk | 3 mk | 4 mk | 5 mk |
|-------------|-----:|-----:|-----:|-----:|-----:|
| Viitoset    |    - |    - |   60 |   80 |  100 |
| Värisuora   |   20 |   40 |   60 |   80 |  100 |
| Neloset     |   15 |   30 |   45 |   60 |   75 |
| Täyskäsi    |   10 |   20 |   30 |   40 |   50 |
| Väri        |    5 |   10 |   15 |   20 |   25 |
| Suora       |    4 |    8 |   12 |   16 |   20 |
| Kolmoset    |    3 |    6 |    6 |    8 |   10 |
| Kaksi paria |    3 |    6 |    6 |    8 |   10 |

The sources for these rules are in the design documents for
[JOKERIPOKERI](docs/superpowers/specs/2026-12-22-jokeripokeri-design.md) and
[KULTAPOKERI](docs/superpowers/specs/2026-12-22-ray-pokeri-look-and-feel-design.md). No picture of the euro machine's
screen was found, so its screen colours, card backs and joker are our own.

## Controls

| Key          | Button |
|--------------|--------|
| 1-5          | VALITSE (keep a card) |
| Space, Enter | JAKO (deal / draw), or VOITONMAKSU when a win is waiting |
| T            | TUPLAUS (double) |
| ← / →        | PIENI / SUURI |
| P            | PANOS (change the bet) |
| V            | VOITONMAKSU (collect / pay out) |
| Tab          | PANOS, or TUPLAUS when a win is waiting |
| K / J        | Insert 2 € / 1 €, or 5 mk / 1 mk |
| A            | ASETUKSET (settings) |
| M            | Sound on/off |
| H            | Hide or show the cabinet |
| S            | Scanlines on/off |
| F            | Fullscreen |
| Esc          | Close the settings, or quit |

You can also click or tap the buttons, the green coin lamps and the cards. Press any button while the cards are
moving to speed them up. A phone held upright gets a taller machine with bigger buttons.

### Settings

**ASETUKSET** opens a panel on the screen. Press VALITSE 1-4, or tap a row, to change a setting. Any other button closes
the panel.

1. **PELI** – JOKERIPOKERI or KULTAPOKERI. You can switch in the middle of a hand; it waits for you.
2. **KAAPPI** – show the cabinet, or just the screen and the buttons, drawn larger.
3. **ÄÄNET** – sound.
4. **JUOVAT** – scanlines.

The game remembers your choices.

## Code

Pure Lua, covered by the tests:

- `src/machines.lua` – the two machines as data: bets, pay tables and rule differences
- `src/poker.lua` – deck, hand evaluation with any number of jokers, double-up rule
- `src/game.lua` – game states and money
- `src/bank.lua`, `src/save.lua` – one game and one saved purse for each machine
- `src/settings.lua` – the player's settings
- `src/themes.lua` – the colours and printed rules of each machine
- `src/dealer.lua` – card movements
- `src/ui.lua` – buttons, keys, lamps, and what the screen shows when
- `src/layout.lua`, `src/picture.lua` – positions on the cabinet and in the CRT picture
- `src/chip.lua` – a model of the sound chip and the cabinet's speaker
- `src/effects.lua` – the sound effects, as recipes for the chip
- `src/music.lua` – the two tunes: while a win waits, and during double-up

Drawing and sound:

- `src/screen.lua` – the CRT picture
- `src/cabinet.lua` – the machine around it
- `src/sprites.lua`, `src/sprite_data.lua`, `src/font.lua` – pixel art and fonts
- `src/sound.lua` – plays the effects and tunes
- `src/app.lua` – window scaling, CRT look, saving, switching machines

## Web version

`scripts/build-web.sh` builds the browser version into `build/web` with
[love.js](https://github.com/Davidobot/love.js) (LÖVE 11.4 compiled to WebAssembly).
It needs Node.js. `web/index.html` replaces love.js's default page.

```fish
./scripts/build-web.sh
python3 -m http.server 8000 --directory build/web
```

Every push to `main` runs the tests, builds the web version and deploys it to
GitHub Pages (`.github/workflows/pages.yml`).

The public page counts visits with [counter.dev](https://counter.dev). Copies served
from any other address are not counted.

## Tests

```fish
luajit tests/run.lua
luajit tests/font_check.lua
luajit tests/return_check.lua
```

`return_check.lua` works out the exact return of JOKERIPOKERI with perfect play and compares it with RAY's published
figures. It takes about ten seconds.
