# Kultapokeri

A joker poker machine in the style of the 90s Finnish arcade poker machines, made with LÖVE 11.5.
All graphics, the font and the sounds are generated in code; there are no asset files.

## Play

In the browser: https://nikosalonen.github.io/kultapokeri/

On your computer, with [LÖVE 11.5](https://love2d.org) installed:

```fish
love .
```

## Rules

- Five-card draw from a 53-card deck. The joker is wild.
- Hold cards, then draw once. Two pairs or better pays.
- After a win you can **tuplata** (double up): guess whether the next card is
  **pieni** (A–6) or **iso** (8–K). A seven always loses. Doubling stops at 200,00 mk.
- Your money is saved when you quit.

| Hand        | Pays × bet |
|-------------|-----------:|
| Viitoset    | 50 |
| Värisuora   | 30 |
| Neloset     | 15 |
| Täyskäsi    | 8 |
| Väri        | 5 |
| Suora       | 4 |
| Kolmoset    | 2 |
| Kaksi paria | 1 |

## Controls

| Key          | Button |
|--------------|--------|
| Space, Enter | JAKO (deal / draw), VOITOT (collect) |
| 1–5          | LUKITSE (hold card); in double-up 2 = PIENI, 4 = ISO |
| ← / →        | PIENI / ISO in double-up |
| Tab          | PANOS (change bet) / TUPLAA (double up) |
| K            | Insert a 5 mk coin |
| M            | Sound on/off |
| S            | Scanlines on/off |
| F            | Fullscreen |
| Esc          | Quit |

You can also click or tap the cards and the buttons. Tap RAHAA to insert a coin.

On a phone held upright the machine switches to a taller, narrower layout with
big touch buttons and a +5 MK coin button.

## Code

- `src/poker.lua` – deck, hand evaluation with the joker, payouts, double-up rule
- `src/game.lua` – game states and actions (no drawing)
- `src/ui.lua` – screen, button panel, animations, input
- `src/app.lua` – window scaling, CRT look, saving
- `src/sprites.lua`, `src/sprite_data.lua` – pixel-art cards
- `src/font.lua` – pixel font
- `src/sound.lua` – synthesised sounds
- `web/index.html` – page for the browser version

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
