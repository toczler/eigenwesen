# Changelog

## 0.4.1 – 2026-12-11
- Ready-to-run builds for Windows and Linux (x86_64) with the game data embedded.
- Export presets (`export_presets.cfg`); the project now carries its version number.

## 0.4.0 – 2026-12-11
- The big house in the middle of the island, seen in cutaway: kitchen with a pantry that refills, bedroom with two nests
  and a warm egg lamp (eggs under it hatch faster), playroom with a ball. Two light lifts carry creatures between floors.
  Creatures sleep better inside; the Grummel leaves them alone there.
- The grove: a second, mossy island to the left, reached over a hanging bridge.
- Ecosystem: berry bushes grow, drop berries, age and wither; uneaten berries rot and may sprout.
  Hoppers (small animals) eat fruit and berries, carry the seeds away, have young when well fed and die of age or hunger.
  The Grummel hunts hoppers. Creatures can chase hoppers (fun) or cuddle them.
- Body chemistry: sugar, poison, adrenaline, happy hormone and antibodies act on the drives. New genes: detox and immunity.
  Poisoning can kill; antibodies end a cold early.
- Body view (K): substances now and over the last 4 minutes, all genes, and creatures/hoppers/bushes over 2 hours.
- New test `oeko_test.gd`. Saves from 0.2 and 0.3 are converted (the grove is added).

## 0.3.0 – unreleased
- Words: point at a thing and type its name; type a new word while a creature acts to name the action.
  Commands from known words ("ball play"), obedience learned from the outcome. Speech bubbles; creatures pass words on.
- Illness: a contagious cold; healing herb by the pond cures it and gives immunity.
- The Grummel: a rival from the cave that steals fruit, hits creatures and spreads the cold; three slaps chase it away.
- Drive urgency (hunger and pain first) – creatures no longer starve while fruit is plentiful.
- Bridge over the pond, cave on the island, text box for talking.
- Saves from 0.2 are converted (new brain categories start at zero).
- New look: an alien evening with moon, stars and three hazy mountain ranges (parallax), dark rock with a lit grass edge,
  glowing fruit, herbs and lamps. Creatures are compact critters with a glowing visor, antennae (round tips: female,
  pointed: male) and a tail fin; the Grummel has glowing red eyes. Dark panels with amber accents.

## 0.2.0 – unreleased
- Genome (colour, size, ears, lifespan, metabolism, learning rate, curiosity, sex, instincts), crossing over and mutation.
- Several creatures: they see each other, play together and cuddle. Fertile adults conceive eggs, eggs hatch.
- Health, ageing (baby, child, adult, old) and death by hunger, pain or old age.
- Family tree view (T), select creatures by clicking or Tab, "New egg" and "Restart".
- Learning credits each drive only for its own decrease; harm, petting and effort are shared.
- Exhausted creatures fall asleep; actions end after 25 s at the latest.
- New creature design: soft round bodies, big shiny eyes, rounded ears, fluffy tail, blushing cheeks;
  moods, sleep, old age and death are visible in the face. Female: flower, male: curl. New gene: fur pattern
  (plain, spots, stripes). Creatures are larger and keep a little distance from each other.
- New tests: breeding over 8 game hours, inheritance and save/load. Saves from 0.1 are not loaded.

## 0.1.0 – unreleased
- Floating island with a tree that drops fruit, mushrooms that grow back, a ball and a nest.
- One creature: five drives, a learning single-layer brain, growth from baby to adult.
- Player hand: pet, slap, carry and throw.
- Brain view, speed 1×–16×, pause, German/English, autosave (Godot format, ZSTD).
- Headless learning test.
