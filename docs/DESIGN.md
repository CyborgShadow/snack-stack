# Snack Stack design notes

**Rule:** a move slides one piece (a snack or Biscuit) in one direction until it
touches a wall, a pebble or another piece. Pieces never stop halfway. The level is
solved when Biscuit is on the seed.

This is deliberately different from slide-any-distance block puzzles: you can't
park a piece where you like, so pebbles and other snacks are your stoppers.

**Generator:** fill a W×H board with pebbles and random snacks (1×1 berries, 2×1
carrots, pea pods and bananas, 3×1 corn and baguettes, 2×2 cheese and waffles) until
a set number of cells are empty, put Biscuit on a random free cell, then run a
breadth-first search for the shortest solution. Accept the fill when the length is in
the level's range and at least one snack has to move. Same-size snacks are
interchangeable in the search, which keeps it small.

**Difficulty:** levels 1-10 are 5×5 (par 2-8), 11-45 are 6×6 (par 6-14), then 7×7
(par 8-16). From level 11 the range cycles breather / normal / hard. Labels: Easy
(par ≤4), Medium (≤8), Hard (≤12), Tricky.

**Stars:** 3 at par, 2 within par + half, otherwise 1.

**Web gotcha:** on the web Dart integers are JavaScript numbers, so `-1 << 30` is a
large positive number there. `test/engine_test.dart` pins the first 30 levels and CI
runs it in Chrome too, so the web and the apps always get the same levels.
