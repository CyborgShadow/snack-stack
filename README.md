# Snack Stack: Hamster Slide Puzzle

Play it: **https://cyborgshadow.github.io/snack-stack/**

Biscuit the hamster smells a sunflower seed. Swipe a snack and it slides until it
bumps into something. Clear a path and land Biscuit on the seed.

- No ads, no accounts, no tracking. Progress stays on your device.
- Endless levels made by a puzzle generator: every level is checked by a solver,
  so it is always solvable and "Best" is the true fewest moves.
- A new daily snack every day, stars for matching the best path, hints, undo.
- All art is original SVG, all music and sounds are synthesized in code.

## How it is built

One Flutter codebase (`app/`) for web, Android, iOS and desktop (Steam).

- `lib/engine.dart`: board rules, breadth-first solver and the seeded level generator.
  A level is a random fill whose shortest solution length lands in the level's range.
  Level *L* always uses seed `2000 + L * 7919`; the daily snack uses the date.
- `lib/game.dart`: game state, saving (`snackstack.v1` in localStorage or app preferences).
- `lib/art.dart`, `lib/ui/`: drawings and screens. `lib/audio/`: synthesizer.

Tests: `cd app && flutter test` (engine, sounds, and every screen on 11 screen sizes,
text up to 2x, light and dark). Add `SHOTS=1` and `--update-goldens` to
`test/layout_test.dart` to save screenshots to `test/goldens/`.

Every push to `main` deploys the web version with GitHub Actions.
