# Make Kultapokeri look and feel like the 1986 RAY Pokeri

Approved on 2026-12-22.

**Why:** the first version was a generic blue 90s poker machine. Finnish players remember a specific one: RAY's
Pokeri from 1986. The game should feel like that machine.

## Sources

- Photo of the machine: http://www.hilavitkutin.com/wp-content/uploads/2017/10/h-videopokeri-2.jpg
  (screen, buttons, pay table, rules on the glass)
- Gameplay video: https://www.youtube.com/watch?v=x6KpbXeYwVg (card movements and their timing)
- History: http://www.nostalgiapelit.fi/historia.html (joker, attract mode, congratulation texts)

## Goals

- **Screen:** black, with a grey strip on top (PELIT, PANOS coin, VOITOT), the deck at the top left, a yellow pay
  table, five cards, and a bottom strip. The bottom strip shows VALITTU under held cards and turns violet on a win.
- **Cards:** big corner rank and suit, small pips on a pale yellow centre panel, red patterned back.
- **Cabinet:** red sides, grey front plate, lit banner, coin lamps and 11 lit buttons in two rows:
  VALITSE 1-5, then TUPLAUS, PIENI, SUURI, PANOS, VOITONMAKSU, JAKO.
- **Movement:** shuffle, deck travels right and drops the cards, cards turn over. On the draw, the thrown-away cards
  drop out and the last card is peeled slowly when it can decide the hand. For a double-up the hand goes back to the
  deck and one card is dealt.
- **Sound:** measured from the original; see "Sound" below.

## Rules

| Bet | Viitoset | Värisuora | Neloset | Täyskäsi | Väri | Suora | Kolmoset | Kaksi paria |
|---|---|---|---|---|---|---|---|---|
| 1 | - | 20 | 15 | 10 | 5 | 4 | 3 | 3 |
| 2 | - | 40 | 30 | 20 | 10 | 8 | 6* | 6* |
| 3 | 60 | 60 | 45 | 30 | 15 | 12 | 6 | 6 |
| 4 | 80 | 80 | 60 | 40 | 20 | 16 | 8 | 8 |
| 5 | 100 | 100 | 75 | 50 | 25 | 20 | 10 | 10 |

Bets 1 and 3 are read from the sources, and bet 5 from the table on the glass. The rest is worked out from those.
\* Guess: no source shows these two.

- The joker is in the deck only from a 3 mk bet up.
- Wins of up to 50 mk can be doubled. Bigger wins go straight to VOITOT.
- Double-up: ace is 1, small is 1-6, big is 8-13, a seven loses. Once TUPLAUS is pressed you must guess.
- PELIT is inserted money, VOITOT is collected wins. A bet uses PELIT first, then VOITOT.
- VOITONMAKSU collects a pending win. With no win pending it pays VOITOT out of the machine.

## Not goals

- No RAY name or logo, and no copy of the original double-up melody (Kimmo Koskinen composed it in 1986, so it is
  protected). Ours is a new tune to the brief he was given: saloon piano, as in Western films.
- No rigged deals. The real machine weighted its hands; this one shuffles fairly.

## Approaches considered

1. **Rebuild screen, cabinet, movement and rules (chosen).** Most work, but the rules are part of the feel.
2. Looks only: keeps the old bets and joker rule. Rejected: the 3 mk joker and the 50 mk limit shape how it plays.
3. Recolour the old screen: cheap, but the layout would still be wrong.

## Left to the builder

Pixel art, exact colours, sound design, phone layout. Old saves are converted: pennies are rounded up to whole marks.

## Sound

Measured with spectrograms from two videos: the [1986 machine](https://www.youtube.com/watch?v=x6KpbXeYwVg) and
RAY's [1990 casino model](https://www.youtube.com/watch?v=ewb0UNQMW-k), which shows won double-ups.

- Cards, holds, wins and losses are all bursts of noise. Only the music and the bet button have notes.
- The speaker is loudest around 1300 Hz, has a hole near 4000 Hz and a small bump at 5000 Hz.
- Shuffle: four swishes, 0.26 s apart. Hold: a sharp burst of 0.11 s.
- An exciting last card: pairs of knocks, 0.85 s apart.
- Win: three knocks, 0.28 s apart. Won double-up: four "da-DUM" pairs, 0.80 s apart.
- Loss: a loud burst of about 0.45 s. Win at the limit: 3 s of swelling noise.
- The music has plucked square waves, a buzzing bass near 60 Hz and noise drums. A quiet oom-pah plays while a
  win waits, at 0.30 s per note. The double-up tune plays at 0.195, 0.17 and 0.14 s per note, faster each round.

The bet button beeps one step higher for every mark, from 1 to 5. No recording of it was found: this is how a player
of the original remembers it, and the exact notes (523 to 784 Hz) are ours.

Our own choices: both melodies (the original's are not copied), the coin, payout, error and count-up sounds.
