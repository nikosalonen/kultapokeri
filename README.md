# Kultapokeri

A Finnish video poker machine for the markka era, made with LÖVE 11.5. It is modelled on RAY's
Pokeri machine from 1986: the same screen, buttons, pay table and card movements. It is a hobby project with no
connection to RAY or Veikkaus, and no real money is involved.

All graphics, the fonts and the sounds are generated in code; there are no asset files.

## Play

In the browser: https://nikosalonen.github.io/kultapokeri/

On your computer, with [LÖVE 11.5](https://love2d.org) installed:

```fish
love .
```

## Rules

- Five-card draw. Choose the cards to keep, then draw once. Two pairs or better pays.
- The bet is 1-5 mk. From 3 mk up the deck has a joker, which stands for any card.
- **PELIT** is the money you have inserted. **VOITOT** is what you have won. A bet uses PELIT first.
- You can double a win of up to 50 mk (**TUPLAUS**): guess whether the next card is **PIENI** (1-6, ace is 1)
  or **SUURI** (8-13). A seven always loses. A bigger win goes straight to VOITOT.
- **VOITONMAKSU** moves a win to VOITOT. With no win waiting, it pays VOITOT out of the machine, and that money
  is gone from the game.
- Your money is saved when you quit.

Wins in marks:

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

The sources for these rules are in
[the design document](docs/superpowers/specs/2026-12-22-ray-pokeri-look-and-feel-design.md).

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
| K / J        | Insert 5 mk / 1 mk |
| M            | Sound on/off |
| H            | Hide or show the cabinet |
| S            | Scanlines on/off |
| F            | Fullscreen |
| Esc          | Quit |

You can also click or tap the buttons, the green coin lamps and the cards. Press any button while the cards are
moving to speed them up. A phone held upright gets a taller machine with bigger buttons.

**PIILOTA KAAPPI** hides the cabinet and leaves just the screen and the buttons, drawn larger. **NÄYTÄ KAAPPI**
brings it back. The game remembers your choice.

## Code

Pure Lua, covered by the tests:

- `src/poker.lua` – deck, hand evaluation with the joker, pay table, double-up rule
- `src/game.lua` – game states and money
- `src/dealer.lua` – card movements
- `src/ui.lua` – buttons, keys, lamps, and what the screen shows when
- `src/layout.lua`, `src/picture.lua` – positions on the cabinet and in the CRT picture
- `src/chip.lua` – a model of the sound chip and the cabinet's speaker
- `src/effects.lua` – the sound effects, as recipes for the chip
- `src/music.lua` – the two tunes: while a win waits, and during double-up
- `src/save.lua` – saved money and settings

Drawing and sound:

- `src/screen.lua` – the CRT picture
- `src/cabinet.lua` – the machine around it
- `src/sprites.lua`, `src/sprite_data.lua`, `src/font.lua` – pixel art and fonts
- `src/sound.lua` – plays the effects and tunes
- `src/app.lua` – window scaling, CRT look, saving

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

## Tests

```fish
luajit tests/run.lua
luajit tests/font_check.lua
```
