# Changelog

## 0.7.0 – 2026-12-26
- Bees: two straw skeps with seven foragers each. By day, in dry and mild weather, they visit bushes, fruit trees and meadow flowers, ripen berries a little sooner and fill combs. Four bees carry a finished honeycomb to a hungry creature outdoors, or to the doorstep of the house. Honey feeds, soothes and cheers up. Click a skep to send honey to the selected creature.
- Telescope in the eastern ruins: on clear nights creatures observe the sky and learn astronomy in twelve steps, from the moon's borrowed light to distant galaxies. Friends standing by learn along, and the round eyepiece shows what the selected creature sees.
- Optional AI mind: a language model on your own computer (Ollama) can think for the creatures. Off by default, chosen in the menu, local addresses only. See the README.
- Senses for the AI mind: sight, hearing, smell, touch and taste, a memory for places, and learning by watching others. **N** shows what the selected creature perceives.
- Wild animals: squirrels, an owl, a falcon and a fox.
- Fixed: creatures could starve in the ruins, pacing between two bare fruit roots. A weakened creature now remembers the way to distant food.
- Words for the new things: about 70 more pairs in the word list (animals, bees, stars and planets, senses). Point at the fox, squirrel, owl, falcon, a bee, a skep, a butterfly, a firefly, the sun or the moon to teach its name.
- The creature panel folds to a strip (**H**). Sun and moon keep their place in the sky while the camera moves.
- Butterflies by day and fireflies at night; crickets sing softly now and then.
- Day and night: a sun and a moon that rise and set behind the hills, a warm sky at dusk and dawn, moon phases over eight nights, more stars, and windows that show the sky outside. The clock now shows the hour instead of the elapsed cycle time. Creatures tire sooner at night and later by day; the daily average is unchanged.
- Weather you can see: snowfall and a snow cover during frost, and passing rain showers that water the garden beds.
- Friendlier creatures: pear-shaped body with a light belly, big head, round eyes, leaf ears and a leafy sprout. The young in the birth sac match. Limbs are drawn as one continuous shape. The gene shown as back shape is now ear shape.
- Every one of the 24 activities holds its tool at the real fixture; duplicate tools removed.
- New backdrop of ruined towers, arcades and clouds, meadow plants, livelier fire, and calmer lamp light at night. Pen strokes are antialiased.
- Music: eight songs instead of four, with broken chords, bass, and a wooden flute that takes over the melody. Fixed: the songs sounded a fifth above the creatures humming along. New sounds for rain and bees.
- Burrowers keep their size when they enter and leave a burrow (they used to shrink abruptly at the mouth); tunnels and nest are wider, and an unfinished burrow shows them digging head down.
- The chemistry colours of the body view are readable on paper, and the page hint of the brain view no longer overlaps the column heads.

## 0.6.0 – 2026-12-13
- Teaching words is easier to follow: point at something and press Enter (or move straight to the text box); the thing stays marked with a dashed ring while you type, a line above the box says whether the word names a thing, names the current action or gives a command, and the nearest listener repeats the word ("Ap…?" while unsure, "Apfel!" when sure). You are told when nobody was close enough to hear.
- Add a built-in word list of about 1250 German/English pairs (food, nature, animals, body, family, feelings, home, tools, time, colours, numbers, places, actions, qualities, small words). Suggestions appear above the text box, those fitting the shown thing first (Tab completes, a click teaches it at once); in command mode it offers the words the creature already knows. A word from the list is understood in both languages ("apple" taught, "Apfel essen" obeyed) and spoken in the game's language; own names still work. Older saves move their words over.
- Stroking a creature right after it says learned words praises them and makes them stick; a tap weakens them, to correct a word it uses for the wrong thing. The status panel lists the words it knows.
- Redraw the poses of creatures, burrowers and the Grummel at 30 frames per second each, on staggered phases, like drawn animation; their positions still move every frame. With twelve creatures on screen the frame rate rises from about 51 to 92 FPS (276 FPS with them spread over the island).
- Add ambience, synthesized in code as seamless loops: soft wind by day, crickets at night, birds calling from bushes and the tree, crackling hearths while they burn and lapping water at the pond (both heard near them), and soft footsteps, lighter for small creatures.
- Livelier creature movement (drawing only): a lift at every step with the feet staying planted, a slight forward lean, a nodding head and arms swinging against the legs; glances, a weight shift and blinking when standing; deeper breathing at rest, little bounces when very happy, and turning round through the middle instead of flipping.
- Draw family lines in the family book like a printed pedigree: a bar joins both parents, one line drops to a bar over their children, and the generation rules break where a line passes (a lone sideways stroke under the neighbouring card looked like a stray line).
- Burrowers dig their burrows in stages, shown as a cutaway below the turf: mouth and spoil heap, a slanting tunnel to a nest chamber with straw, then a side passage to a store chamber and a back exit. They crawl through the tunnel, sleep curled up and breathing in the nest, dig on while resting, hoard a few spare fruits only when fruit is plentiful (never a creature's chosen meal) and eat from the store when hungry.
- Burrowers move on four legs with an alternating gait, bound when fleeing, sniff with a twitching nose and whiskers, sit up to look around, scratch and tilt forward when digging. The old burrow disc that stuck out above the ground and the pebbles on the turf are gone.
- Add sound, synthesized entirely in code: a bronze bell, drum, axe, taps, water drops, the ringing sound ball, short creature voices and a Grummel growl, positioned in the world; blows sound on the peak of each work gesture.
- Add four original songs (day, evening, night, morning) on a soft plucked tone with bass, played between quiet pauses; contented creatures on screen sometimes hum the current tune. Music and sound volume sliders in the menu, stored in `user://einstellungen.cfg`.
- Stand furniture properly on slopes: a stone footing from 4 px of drop (tables hung in the air before), flat bases for hearth and basin, a resting woodpile, plank raised beds, a door sill that reaches the ground, tapered bush trunks and outlined props.
- Refine trees and bushes with paired leaves, soft clustered washes and longitudinal bark; give the fruit tree a fuller crown, soften distant architecture and blend the paper-sky gradient.
- Separate creature names from age information, fit long names with a full-name tooltip, and show simultaneous conditions on separate readable rows.
- Block world clicks through status/detail panels, release dragged objects over GUI controls, and use each mouse event's own coordinates for accurate picking.
- Make visible upper parts of tall workstations clickable and teachable; add a localized day/night clock with pause status and improve pressed-button contrast.
- Remove the old two-pixel world filter so fine contours remain visible; antialias painted edges with strokes supported by the OpenGL renderer.
- Refine the cave, rock strata, pond, foliage and anatomy strokes; distinguish cups and bowls, curve the basin and tap, and give the filter a supported funnel and rounded rim.
- Add an automatic thirty-minute day/night cycle on the saved game clock, with dusk, dawn, moonlight and warm local lamp/hearth lighting; retain readable controls and frost tinting.
- Separate overlapping furniture, fruit roots and grave markers; keep mature bushes clear of workstations and migrate old fixture placements without duplicating workplaces or discarding progress.
- Ground tree trunks with flared roots; give workbenches timber joints and grain, tools fitted heads, wells stone courses, and baking stations a masonry oven.
- Replace faceted organic silhouettes with rounded foliage, curved anatomy, pottery and bedding; soften distant hills, paper clouds, windows and stone arches.
- Introduce an original illustrated field-guide treatment with warm paper, sepia ink, clipped hatching, pale room washes and restrained serif headings.
- Carry up to five nearby fruits in a visible basket, deposit only what fits, and release all remaining fruit on interruption; expand pantry capacity to five.
- Replace the compressed pedigree drawing with a scrollable family ledger, fixed card sizes, generation headings and focused relationship links.
- When acute hunger finds no available meal, search visible replenishing food sites on the ground instead of continuing unrelated work or sleep; switch to a real meal when it appears.
- Recover when another creature eats a target or it is deleted between frames, preventing a repeated script error from leaving a creature stuck while hunger rises.
- Reject queued food immediately so two creatures cannot eat the same fruit before deletion completes.
- Exercise real deletion frames in long simulations and explicitly check the founders for starvation.
- Let creatures pass workers and sleepers without shoving them off their spot; prevent spacing forces from reversing walking progress.
- Require same-floor physical contact for all original furniture, and reject warmth from an empty hearth immediately.
- Include an MP4 download alongside the activity GIF in the README.
- Interrupt nonessential work for acute hunger or exhaustion, preserve partial progress, and seek nearby safe meals before exhausted sleep; allow enough time for urgent food trips between floors.
- Give the usual recovery immunity when tea finishes a cold, without refreshing immunity in healthy creatures.
- Boil filtered water in two seconds instead of eight, reducing required heating time while keeping filtering optional.
- Tilt pouring and drinking jugs around the gripping hand and emit water from the rotated spout only during a pour.
- Stop workplace motion immediately when workers leave, cancel, or lose ingredients or heat; suppress blocked tool gestures.
- Prevent burrowers from repeatedly reversing at bridge edges when returning to their dens.
- Stop crafting and tool gestures when a worker is pushed out of reach; return to the workplace and resume preserved progress without duplicate output.
- Give all twenty-four activities distinct creature gestures and held tools; synchronize workplace animation, body lean and hands with game time.
- Rotate the axe through wind-up and impact, with its sharpened edge facing the wood in chopping and splitting poses.
- Add 24 learnable craft activities and original animated workplaces: woodcutting, water drawing, splitting, stoking, boiling, filtering, drinking, tea brewing/drinking, grain harvesting/milling, kneading, baking/eating bread, root harvesting, soup cooking/eating, herb harvesting, salve grinding/application, fibre harvesting, weaving, cot mending and drumming.
- Connect recipes through sixteen shared, capped supplies; persist stock, partial work, harvest regrowth, hearth fuel and bedding quality in save format 6.
- Make hearths consume fuel and let creatures relight them with firewood; distinguish raw, filtered and boiled water.
- Add Work (W) with recipe availability, a place finder and explicit creature orders; retain independent discovery and learning.
- Append twenty-four brain categories, paginate the brain display and migrate v2–v5 genomes and learned weights without overwriting their meanings.
- Resolve overlapping portable objects by nearest centre for naming and pickup, fixing a ball being named as a neighbouring cot.
- Let burrowers dig persistent dens, rest and shelter from predators, then emerge to forage.
- Layer the near bridge ropes in front of inhabitants and support furniture on terrain-following masonry.
- Deepen creature eye sockets, sharpen brows and add slit pupils.
- Reset the Grummel grace period on every new world; show sharper cave eyes only in the last 45 seconds before its emergence.
- Animate the Grummel lifting and eating captured burrowers over three seconds.
- Let resonance orbs fall through ladder openings and add right-click passes to the selected creature with a visible aiming arc.
- Preserve old saves and store new dens and animal shelter state.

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
