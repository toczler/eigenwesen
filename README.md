# Eigenwesen

Field-guide style: warm paper, rounded organic silhouettes, fine sepia contours and clipped pen hatching, with a five-fruit carrying basket
and a scrollable family ledger. The ledger keeps fixed card sizes across all generations; click a card to inspect relatives,
use All to restore the complete history, and Latest to jump to recent generations.

![Field-guide house](docs/v0.7/field-guide-house.png)

Trees now use branching leaf studies and overlapping soft washes, with bark following the trunk and flared roots.
Distant arcades sit more quietly behind the foreground, against a continuous paper-sky gradient.

![Botanical study](docs/v0.7/botanical-study.png)

The world moves through a thirty-minute cycle of game time. The sun rises and sets behind the hills in a warm dusk,
the moon changes its shape from night to night, the house windows show the sky outside, and lamps and hearths glow.
Creatures tire a little sooner at night. Pausing holds the cycle; saving and loading preserves its phase.

![One day: noon, sunset, night, sunrise](docs/v0.7/day-cycle.png)
![Night lighting](docs/v0.7/night-lighting.png)

Bees live in two straw skeps. On dry, mild days they visit bushes, fruit trees and meadow flowers, help berries ripen
and fill their combs. Four bees then carry a honeycomb to a hungry creature outdoors, or to the doorstep of the house.

![Bees carrying a honeycomb to a creature](docs/v0.7/bees.png)
![A rain shower](docs/v0.7/rain.png)
![Snow during a frost](docs/v0.7/snow.png)

Squirrels climb the fruit trees and bury berries, an owl hoots from the ruins at night, a falcon circles by day and chases the
Grummel off, and a fox prowls the grove at dusk.

![Squirrels, owl, falcon and fox](docs/v0.7/wild-animals.png)

A brass telescope stands in the ruins. On clear nights creatures learn astronomy there, one discovery after another;
friends standing beside the observer learn along.

![Watching the stars](docs/v0.7/telescope.png)
![The twelve discoveries in the eyepiece](docs/v0.7/astronomy.png)

![Five-fruit basket](docs/v0.7/fruit-basket.png)
![Family ledger](docs/v0.7/family-ledger.png)
![Teaching a word: the shown thing is ringed, suggestions from the German/English word list](docs/v0.7/teaching-words.png)
![A burrow in cutaway: tunnel, nest and store chamber](docs/v0.7/burrows.png)


A small artificial-life game made with Godot 4. You look after a little population of creatures on two floating islands with a furnished three-storey house, an eastern cistern and a ruined sanctuary.
You cannot control them directly. Each has drives (hunger, tiredness, boredom, pain, loneliness, longing), a small
brain that learns from what happens to it, and a genome it passes on to its young. You guide them by petting,
slapping and handing them things.

The world uses warm paper washes, sepia ink contours, rounded organic forms and weathered stone.
The interface stays sharp at window resolution. The creatures have a pear-shaped body with a light belly, a big head with
round eyes, two leaf-shaped ears and a small leafy sprout that turns autumn-coloured in old age.
Their faces show joy, sorrow, sleepiness and pain; one hand holds food or the tool of the moment.
Skin colour, size, ear shape and spots reflect inherited genes. The Grummel stays the only eerie figure on the island.

![Weathered ladder shafts and climbing poses](docs/v0.7/ladder-shafts.png)
![The eastern cistern](docs/v0.7/cistern.png)
![The ruined sanctuary](docs/v0.7/ruins.png)
More views of the current release:

![Pause menu](docs/v0.7/menu.png)
![The grove and the body view](docs/v0.7/screen5.png)
![Creatures in all moods](docs/v0.7/creatures.png)
![The creature and the Grummel speaking](docs/v0.7/monsters.png)
![Food and translucent birth sacs](docs/v0.7/food-birth-sac.png)
![Brain view](docs/v0.7/screen2.png)

## How it works
- **Body:** six drives rise over time. Eating, resting, playing, cuddling and being petted lower them.
  Starving, strong pain and old age wear down health; at zero the creature dies. A fully exhausted creature falls asleep.
- **Brain:** a single-layer network. Its inputs are the drives together with the kind of object the creature looks at
  (nothing, fruit, mushroom, resonance orb, resting cot, your hand, another creature, herb, Grummel, burrower,
  hearth, washbasin, workbench, bell, pantry). Its outputs are seven actions
  (wait, wander, eat, use, rest, go away, bond). The creature picks the best object/action pair, with a little random curiosity.
- **Learning:** when an action ends, each drive's weight learns from how much that drive went down. Harm (a drive going up),
  your petting (+) or slapping (−) and a small effort cost are shared among the drives that were active.
  Example: fruit is good to eat, but mushrooms hurt. A newborn tries both and soon avoids mushrooms.
- **Genes:** skin colour, size, ear shape, pattern, lifespan (3–5 game hours), metabolism, learning rate, curiosity, detox, immunity, sex and the
  instincts (the brain's starting weights). Two adults of different sex who cuddle may conceive a young creature. The child gets
  each gene from one parent (with crossing over) and a few mutations. A newborn appears curled inside a translucent birth sac:
  it sleeps with one paw at its cheek, visible through the soft membrane. It takes its first breath after two game minutes.
- **Life:** baby → child → adult (fertile) → old. Up to twelve creatures and birth sacs in total, with at most four babies, children and birth sacs at once.
- **Food:** fibrous seed pods, dark wrinkled berries, leathery gilled fungi and a pale-seeded healing herb share the world's muted botanical palette.
  Fruit on the tree and berries on the bushes use the same drawings as the loose food; berries shrink and brown before rotting.
- **Bees:** seven foragers per skep collect nectar by day; night, rain and frost keep them at home. A visited bush ripens its berries
  a little sooner. About sixty loads make a comb, and a skep keeps up to three. Honey satisfies hunger, soothes aches and raises the
  happy hormone. Click a skep to send a comb to the selected creature, or to see how full the next one is.
- **Weather:** passing showers water the garden beds, so they regrow faster; during a frost it snows and the ground turns white.
- **Language:** point at something with the mouse and press Enter: a dashed ring marks the thing, and the word you type
  becomes its name for the creatures nearby (the nearest one repeats it). A built-in list of about 1320 German/English
  words is suggested above the box (Tab completes); list words are understood in both languages, own names work too.
  Stroking a creature right after it says a learned word praises it, a tap corrects it.
  A new word typed while the selected creature does something names that action. Words it knows make a command,
  e.g. "orb use" after teaching those words. Older player-taught commands such as "ball play" keep working. Whether it obeys depends on its obedience, which grows when obeying paid off (pet it!).
  Creatures say what they are about to do in speech bubbles, and others nearby pick up the words.
  Without learned words they use rough young calls or terse expressions such as "It gnaws." and "Stay back."
  These innate calls do not teach vocabulary. Player-taught words keep their spelling and meaning in either interface language.
- **Illness:** a contagious cold (sneezing, tiredness, aches, slowly lowers health). A healing herb grows by the pond;
  eating it cures the cold and gives immunity for a while. You can also carry the herb to a sick creature.
- **The Grummel:** a heavy, crooked scavenger with a sunken face and long grasping arms comes out of its cave.
  It claims food with "Mine.", warns "AWAY." and mutters "Away…" when retreating. It steals fruit, hits creatures and passes on the cold.
  A new world gives you 15 game minutes before its first visit. Slap it three times (right click) and it runs back into its cave.
- **The house:** a wider three-storey shelter with a hearth room, resting hall and workshop. Worn cots replace nest bowls;
  a warming lamp accelerates birth-sac development. Two recessed stone-and-timber ladders connect the floors.
  Creatures sleep better inside, the Grummel leaves them alone, and resonance orbs fall through the ladder openings.
- **Furniture:** creatures see fixtures as targets and learn their effects through the same brain as food and companions.
  A pantry holds four meals and regrows one every two game minutes. Resting at a lit hearth reduces tiredness and pain.
  Washbasins consume water to ease poisoning and pain, then refill slowly. Workbench activity eases boredom and eventually
  crafts a carryable resonance orb. Bells ease loneliness and adrenaline in nearby creatures, with a cooldown.
  Click fixtures to take fruit, toggle fire, refill water, help craft or ring a bell. Hover over one for a hint;
  point at it while speaking to teach its name.
- **Beyond the cave:** about 2,000 more world pixels lead east through a cistern crossing to a ruined sanctuary.
  Fruiting roots, healing herbs, a washbasin, hearth, pantry, cot and bell support exploration and resting away from home.
  The Places selector moves the camera to the grove, house, cistern or ruins; F follows a creature again.
- **The grove and its ecosystem:** over the hanging bridge lies a mossy island. Berry bushes grow there, drop berries,
  age and wither. Uneaten berries rot and may sprout. Burrowers eat fruit and berries, drop the seeds elsewhere (new bushes),
  have young when well fed and die of age or hunger. Well-fed burrowers dig persistent dens in stages (tunnel and nest, then a store chamber and a back exit, shown as a cutaway), sleep curled up inside, hoard spare fruit when there is plenty and eat from the store when hungry. The Grummel hunts exposed animals with a visible grasp-and-feeding animation. Creatures love to chase them.
- **Chemistry:** five substances act on the drives: sugar (from food, keeps hunger down), poison (from mushrooms, hurts,
  broken down at a rate set by the genes, too much kills), adrenaline (fright: faster but tiring), happy hormone
  (petting, playing, cuddling: eases pain and boredom) and antibodies (rise during a cold and end it).
- **Urgency:** hunger and pain count more than boredom or loneliness when a creature decides.
- **Brain view (B)** shows what the selected creature would do right now (green = likes it, red = avoids it) and the weights per drive.
  **Body view (K)** shows the substances (now and over the last minutes), all genes, and how many creatures, burrowers and
  bushes lived over the last two hours. **Family tree (T)** shows the last five generations with causes of death.

## Work and supplies

![Twenty-four activity animations](docs/v0.7/work-animations.gif)

[Download the activity animation video (MP4)](docs/v0.7/work-animations.mp4)

Open **Work (W)** to inspect shared stores and all recipes. **Show** finds a workplace; **Ask creature** sends the selected
creature there. Clicking a workplace also asks it to work. Creatures can discover the same places independently and learn
from the effects; player orders do not grant vocabulary or inherited skill. New categories are on pages 2 and 3 of the
brain view (Page Up / Down).

Start with coppice → splitting block → firewood rack. A felled tree topples and regrows; each log splits into three fuel pieces.
The firewood rack consumes fuel to relight or extend the nearest hearth. Fires run out if nobody supplies them.
Draw water, optionally filter it, then boil it near a lit hearth. Raw, filtered and boiled water have separate simulated
cleanliness grades; drinking, tea and cooking use the boiled supply. Filtered water takes 2 seconds at the kettle instead of 8 for raw water, reducing required heating time after the extra filtering work. Stocks are shared across the island, capped at 40 per
material. Work takes game time, harvest sites replenish, missing ingredients block recipes, and all stocks and partial work
survive saving. Old worlds receive the new workplaces while retaining their learned words and brain weights.

Each activity has a creature pose and moving hands/tools: axe swings, rope pulling, pouring, stirring, pressing dough,
weaving, stitching, drinking, eating and drumming. Pouring and drinking tilt the jug around the gripping hand; water flows
from its spout only while pouring. Workplaces stop moving when their worker leaves or ingredients/fire become unavailable;
pausing freezes the animations.

At acute hunger, creatures interrupt nonessential activities and seek nearby safe fruit, stocked pantries, bread or soup,
including trips between floors. Emergency meals take precedence over exhausted sleep; an ongoing escape still comes first.
If food disappears before arrival, creatures abandon the lost target and can look for another meal; a shared fruit is consumed once.
When no meal is available in sight, acute hunger sends them to nearby replenishing landscape food sites on the ground.
This search uses the usual walking and ladders, and switches to an actual meal when food becomes available.
Creatures passing a worker or sleeper no longer push it away. Furniture requires contact on the same floor.
Exhaustion can interrupt a long work order. Interrupted progress remains at the workplace, and learning reflects actual
effects. Tea that finishes a cold grants the same temporary immunity as normal recovery.

There are **25 activities**, including woodcutting and boiling plus 23 others:

| # | Activity | Inputs → result |
|---|---|---|
| 1 | Fell coppice | Regrowing tree → 3 timber |
| 2 | Draw well water | Replenishing well → 3 raw water |
| 3 | Split logs | 1 timber → 3 firewood |
| 4 | Stoke a hearth | 1 firewood → 240 seconds of fire |
| 5 | Boil water | 1 raw or filtered water + nearby fire → 1 clean water |
| 6 | Filter water | 1 raw water → 1 filtered water |
| 7 | Drink clean water | 1 clean water → less pain, fear and tiredness |
| 8 | Brew tea | 1 clean water + 1 herbs + nearby fire → 2 tea |
| 9 | Drink tea | 1 tea → soothe pain, tiredness and loneliness; shorten a cold |
| 10 | Harvest grain | Regrowing grain bed → 3 grain |
| 11 | Mill grain | 1 grain → 2 flour |
| 12 | Knead dough | 1 flour + 1 clean water → 2 dough |
| 13 | Bake bread | 1 dough + nearby fire → 2 bread |
| 14 | Eat bread | 1 bread → satisfy hunger and supply sugar |
| 15 | Harvest roots | Regrowing root bed → 3 roots |
| 16 | Cook soup | 1 roots + 1 clean water + nearby fire → 2 soup |
| 17 | Eat soup | 1 soup → satisfy hunger and ease pain |
| 18 | Harvest herbs | Regrowing herb bed → 2 herbs |
| 19 | Grind salve | 2 herbs → 2 salve |
| 20 | Apply salve | 1 salve → less pain and fear |
| 21 | Cut fibre grass | Regrowing reeds → 3 fibres |
| 22 | Weave cloth | 2 fibres → 1 cloth |
| 23 | Mend bedding | 1 cloth → improve an actual nearby cot; wears with use |
| 24 | Play the drum | Rhythmic activity → ease boredom and loneliness, including nearby companions |
| 25 | Watch the stars | Clear night → the next astronomy discovery, less boredom; friends nearby learn too |

## A local AI as the creature's mind (optional)

![The senses view](docs/v0.7/senses.png)

With [Ollama](https://ollama.com) running on the same computer, choose a model at **AI mind** in the pause menu.
The game asks Ollama which models are installed; none is built in or downloaded. If the list is empty, install Ollama and run
for example `ollama pull qwen3:8b`. A port set in `OLLAMA_HOST` is respected. Other model servers are not supported.
The label beside the clock shows loading, thinking and tokens per second. The model shares the graphics card with the game:
if it leaves less than about 3 GB free, the game stutters, so pick a smaller one. Without Ollama everything else works as usual.
The model then does not play the game from above: it *is* one creature at a time and gets only what that creature can know.

- **Senses:** it sees less far at night and in rain and never through walls. It hears sounds and speech with their direction,
  smells food and danger close by, and feels warmth, rain, strokes and slaps. Food has a taste.
- **Learning the world:** unknown things are described only by their looks ("a stone ring with a rope and a bucket").
  It has to try them out, or watch somebody else, to find out what they do. It remembers what happened and where things are.
- **Learning the language:** it hears a word together with what the speaker turns to, may say only words it knows, and can name
  a thing it has tried. Others pick that name up, and your own teaching works as before.
- **Still a creature:** the model only forms an intention. Hunger, fright and exhaustion win, and the inherited brain
  keeps learning from the results.

**N** shows the senses, and the status panel quotes the current thought. The AI mind is off by default, accepts only addresses on this computer
(`127.0.0.1`, `localhost`) and sends nothing over the network. Tested with `qwen3:14b` (about 10 GB of graphics memory,
some two seconds per thought).
`-- --ki=<model>` selects a model at start.

## Controls
| Input | Action |
|---|---|
| Left click on a creature | select it and pet it (reward) |
| Right click on a creature | slap (punishment) |
| Right click on the Grummel | slap it (three times: it runs away) |
| Enter | talk: type a word or command, Enter again to say it |
| Left drag on an object or birth sac | carry and move it |
| Hold an orb + right click | toss to the selected creature on the same floor; dots show the arc |
| Left click on a skep | send honey to the selected creature |
| Left click on furniture | use it; workplaces ask the selected creature to work |
| W / Work button | paused recipe and supplies catalogue |
| Page Up / Page Down | change the brain view category page |
| Esc / Menu | pause menu: resume, save/load, language, music and sound volume, birth sac, restart, quit |
| Places | move the camera to a region |
| Tab | next creature |
| T | family tree |
| A / D, arrow keys | move the camera (F: follow again) |
| Space | pause |
| H | fold or open the creature panel (also the small button on it) |
| B | brain view |
| K | body view (chemistry, genes, islands) |
| N | senses of the selected creature (with the AI mind) |
| F5 | save (also autosaves every 5 minutes and on quit) |

The clock at the upper right shows the part of the day, the hour and the pause status. Hover over the creature panel for its full name.
The visible tops of tall tools and workstations can be clicked, and status panels block clicks into the world.
Releasing a dragged object over the interface ends the drag.

The speed button cycles 1× to 16×. "New birth sac" adds a translucent birth sac with random genes; "Restart" starts a new island.
The user interface is in German and English (language setting in the menu). Opening the menu pauses the world;
closing it restores the previous pause state. Switching language preserves the current population.
Older saves receive the new furniture, and their genes, vocabulary and learned weights are expanded without changing existing meanings.

## Run
Download the build for your system from the [latest release](https://github.com/toczler/eigenwesen/releases/latest):
- **Windows:** unzip and start `Eigenwesen.exe`.
- **Linux:** unpack, then `./Eigenwesen.x86_64`.

From source: open the folder in Godot 4.7 or later and press Play, or run `godot --path .`.

Build it yourself (needs the Godot 4.7 export templates):
```
godot --headless --path . --export-release "Windows Desktop" export/windows/Eigenwesen.exe
godot --headless --path . --export-release "Linux" export/linux/Eigenwesen.x86_64
```

Tests (headless):
```
godot --headless --path . -s tests/lernen_test.gd -- --keinspeichern        # learning, 5 islands x 1 game hour
godot --headless --path . -s tests/bevoelkerung_test.gd -- --keinspeichern  # breeding, 3 islands x 8 game hours
godot --headless --path . -s tests/genom_test.gd -- --keinspeichern         # inheritance, save/load
godot --headless --path . -s tests/sprache_test.gd -- --keinspeichern       # words, commands, cold, herb, Grummel
godot --headless --path . -s tests/woerter_test.gd -- --keinspeichern       # word list, teaching by pointing, praise
godot --headless --path . -s tests/einrichtung_test.gd -- --keinspeichern   # furniture, learning, map, menu, v4 migration
godot --headless --path . -s tests/oeko_test.gd -- --keinspeichern          # chemistry, house, ladders, grove ecosystem
godot --headless --path . -s tests/wuehler_test.gd -- --keinspeichern       # burrows in stages, hoarding, store, save/load
godot --headless --path . -s tests/bienen_test.gd -- --keinspeichern        # bees, weather, honey delivery, save/load
godot --headless --path . -s tests/waldtiere_test.gd -- --keinspeichern     # squirrels, owl, falcon, fox
godot --headless --path . -s tests/geist_test.gd -- --keinspeichern         # optional AI mind, senses (no model needed)
```

## Notes
- Identifiers in the code are German (`wesen` = creature, `gehirn` = brain, `triebe` = drives, `genom` = genome); comments are English.
- All graphics are drawn in code (`_draw`): paper washes, sepia ink contours and pen hatching. There are no external assets.
- All sounds and songs are synthesized in code as well (`skripte/klang.gd`): bell, drum, axe, water, the sound ball, creature voices, and eight original songs, two each for day, evening, night and morning, with plucked melody, chords, bass and a wooden flute. Contented creatures sometimes hum along. Wind, rain, birds, bees, crickets, crackling hearths, the pond and footsteps make the ambience.

## Roadmap
- Ideas: seasons, more animal species, an app icon.

## License
MIT, see [LICENSE](LICENSE).
