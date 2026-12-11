# Changelog

## 0.5.0 – 2026-12-11
- Expand the map east by about 2,000 world pixels with a walkable cistern, fruiting roots and ruined sanctuary.
- Widen the house and furnish its hearth room, resting hall and workshop with cots, hearth, washbasin, pantry, workbench and bell.
- Let creatures learn five new furniture categories: eat pantry stock, rest at a fire, wash poison away, craft resonance orbs and ring social calls.
- Add persistent furniture stocks, water, work progress and fire state; convert older saves without losing learned category meanings.
- Add a pausing menu, save/load controls, language setting, furniture hints and camera shortcuts to each region.
- Preserve the current world when switching language and restore the previous pause state when closing the menu.
- Replace glossy balls and bowl nests with bound resonance stones and worn cots; rebuild the small animals as folded-hide burrowers.
- Replace monitor-like wall ornaments, roof vents and glowing plant tips with archive shelves, masonry chimneys and dry seed stems.
- Replace the glowing lift columns with recessed stone ladder shafts, worn oak rungs, iron ties and candle niches.
- Add a climbing pose with alternating hand and foot grips anchored to the ladder rungs; validate ascent and descent through both shafts.
- Redesign food as fibrous pods, dark wrinkled berries, gilled fungi and a pale-seeded herb, including the matching tree fruit and pantry sign.
- Replace the shell egg with a translucent birth sac containing a visible, skin-covered curled youngster, soft membrane highlights and subtle movement.
- Rename birth controls, counters, pregnancy and birth messages in German and English; keep existing genome, saved category IDs and development timing compatible.
- Redesign the world with a finer pixel raster, warm umber colours, distant ruined arcades, pointed windows and restrained lighting; keep the HUD sharp.
- Rebuild the creature anatomy from scratch: bent spine, small lowered head, unequal arms, splayed three-fingered hands, bent legs and a horizontal feeding jaw.
- Give the new body its own rolling supporting-arm gait, shorter feeding-arm motion, resting pose and inherited back proportions.
- Add layered ivory highlights, deep crimson shadows, sinews, irregular fingers and deterministic skin texture.
- Rebuild the Grummel as a heavy, crooked humanoid scavenger with a sunken face and long grasping arms.
- Replace baby babble and playful reactions with rough calls and terse contextual expressions in German and English.
- Give the Grummel sparse territorial and retreat calls without changing its behaviour RNG; preserve player-taught vocabulary, commands and social learning.
- Replace the domed house roof and nursery decorations with weathered slabs and masonry chimneys.
- Keep inherited appearance, life stages and visible illness, sleep, pregnancy and death states.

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
