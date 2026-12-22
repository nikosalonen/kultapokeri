# Add Jokeripokeri, with a switch back to the original

Status: waiting for approval.

**Why:** Jokeripokeri is the machine that followed the 1986 Pokeri and became RAY's most common one. The game should
play like it by default, and the 1986 machine should stay one switch away.

## What the player gets

- The game opens as **JOKERIPOKERI**: euros, a blue glass cabinet, the joker always in the deck.
- The grey button in the top row becomes **ASETUKSET** (key A). It opens a panel on the game screen:

```
              ASETUKSET
  1  PELI            JOKERIPOKERI
  2  KAAPPI             NÄKYVISSÄ
  3  ÄÄNET                PÄÄLLÄ
  4  JUOVAT               PÄÄLLÄ
     VALITSE 1-4 VAIHTAA, MUU NAPPI SULKEE
```

- Tap a row, or press VALITSE 1-4 or the keys 1-4, to change it. PELI switches between JOKERIPOKERI and KULTAPOKERI.
  Any other button closes the panel and does nothing else.
- Each machine has its own money and its own table. You can switch in the middle of a hand: the hand waits until you
  switch back. Closing the game loses an unfinished hand, as today.
- All four settings are remembered. The keys H, M and S still work directly.

## Rules of each machine

KULTAPOKERI keeps every rule in [the 1986 design](2026-12-22-ray-pokeri-look-and-feel-design.md). JOKERIPOKERI:

| Hand | × bet | 0,20 € | 0,40 € | 0,60 € | 0,80 € | 1,00 € |
|---|--:|--:|--:|--:|--:|--:|
| Viitoset | 50 | 10,00 | 20,00 | 30,00 | 40,00 | 50,00 |
| Värisuora | 30 | 6,00 | 12,00 | 18,00 | 24,00 | 30,00 |
| Neloset | 15 | 3,00 | 6,00 | 9,00 | 12,00 | 15,00 |
| Täyskäsi | 8 | 1,60 | 3,20 | 4,80 | 6,40 | 8,00 |
| Väri | 4 | 0,80 | 1,60 | 2,40 | 3,20 | 4,00 |
| Suora | 3 | 0,60 | 1,20 | 1,80 | 2,40 | 3,00 |
| Kolmoset | 2 | 0,40 | 0,80 | 1,20 | 1,60 | 2,00 |
| Kaksi paria | 2 | 0,40 | 0,80 | 1,20 | 1,60 | 2,00 |

- One joker is in the deck at every bet.
- **Extra joker:** täyskäsi or better at the 1,00 € bet puts a second joker in the deck for the next round, whatever
  that round's bet is. It is also in the deck when a win from that round is doubled. It is saved when you quit.
- **Doubling:** a win of up to 25,00 € can be doubled. Ace is 1, PIENI is 1-6, SUURI is 8-13.
  - A joker wins whichever way you guessed.
  - A red seven ends the doubling and you keep the win. It goes to VOITOT.
  - A black seven loses.
- A win over 25,00 € goes straight to VOITOT.

## Sources and how sure we are

- Pay table, extra joker, 50 € top prize, 1 € top bet: [Rahapeliopas](http://www.rahapeliopas.fi/raypokeri/joker/).
- Doubling limit and red seven: [Wikipedia](https://fi.wikipedia.org/wiki/RAY_Pokeri).
- **Checked by calculation:** perfect play with this table and one joker returns 90.196 %. Rahapeliopas gives
  90.1958 %. With the extra joker the 1 € bet returns 91.04 %. RAY said the extra joker adds about one percentage point.
- **Worked out:** the joker winning in a double-up. No source says it, but it is what makes the return
  (24 × 2 + 2 × 1 + 1 × 2) / 53 = 98.1132 %, the published figure. Without the red seven rule it gives 94.3396 %, the
  published figure for ships, which do not have that rule.
- **Not found:** a picture of the game screen, or a recording. Screen colours, joker art and sounds are ours, to be
  corrected if you remember better or find a photo or video. The cabinet follows two small photos on Rahapeliopas.

## Look and sound

- **Cabinet:** charcoal body, blue glass, white print, yellow prize banner "PÄÄVOITTO 50 €", title JOKERIPOKERI.
- **Screen:** the same layout and card movements as the 1986 machine, on dark blue, with light blue strips. Amounts
  read "0,20". The bet is written out next to PANOS, because it does not fit in the coin.
- **Cards:** blue backs, and a joker in blue and yellow. The other cards are shared.
- **Extra joker sign:** a blinking LISÄJOKERI under the pay table, from the moment it is won until its round ends.
- **Sound:** all current sounds, plus a rising run for the extra joker and a two-note chime for the red seven. The five
  bet beeps match the five bets.

## Decisions made for you

- Jokeripokeri starts with 10,00 € and a 0,60 € bet. The coin buttons insert 1 € and 2 €.
- Your saved marks stay with KULTAPOKERI. Nothing is converted.
- Hiding the cabinet takes two presses instead of one (or key H). The panel needs that button, and phones have no keys.
- The page, the saved data folder and the web address stay "Kultapokeri".

## Not goals

- No RAY name or logo, and no rigged deals.
- No 100 € version, no ship versions, no online jackpots, no 50 cent coin.
- No change to how KULTAPOKERI plays, looks or sounds.

## Approaches considered

1. **Describe each machine as data and run both on the same engine (chosen).** Rules, money and colours live in one
   table per machine. The dealing, screen and cabinet code is shared.
2. Copy the game and change the copy. Quick at first, but every later fix would have to be made twice.
3. Replace the 1986 machine. Simplest, but you asked to keep it.
