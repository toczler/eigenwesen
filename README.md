# Eigenwesen

A small artificial-life game made with Godot 4. You look after a little population of creatures on two floating islands with a big house.
You cannot control them directly. Each has drives (hunger, tiredness, boredom, pain, loneliness, longing), a small
brain that learns from what happens to it, and a genome it passes on to its young. You guide them by petting,
slapping and handing them things.

![The house](docs/screen4.png)
![Island](docs/screen1.png)
![The grove and the body view](docs/screen5.png)
![Creatures in all moods](docs/creatures.png)
![Brain view](docs/screen2.png)
![Family tree](docs/screen3.png)

## How it works
- **Body:** six drives rise over time. Eating, resting, playing, cuddling and being petted lower them.
  Starving, strong pain and old age wear down health; at zero the creature dies. A fully exhausted creature falls asleep.
- **Brain:** a single-layer network. Its inputs are the drives together with the kind of object the creature looks at
  (nothing, fruit, mushroom, ball, nest, your hand, another creature, herb, Grummel, hopper). Its outputs are seven actions
  (wait, wander, eat, play, rest, go away, cuddle). The creature picks the best object/action pair, with a little random curiosity.
- **Learning:** when an action ends, each drive's weight learns from how much that drive went down. Harm (a drive going up),
  your petting (+) or slapping (−) and a small effort cost are shared among the drives that were active.
  Example: fruit is good to eat, but mushrooms hurt. A newborn tries both and soon avoids mushrooms.
- **Genes:** colour, size, antennae, pattern, lifespan (3–5 game hours), metabolism, learning rate, curiosity, detox, immunity, sex and the
  instincts (the brain's starting weights). Two adults of different sex who cuddle may conceive an egg. The child gets
  each gene from one parent (with crossing over) and a few mutations. Eggs hatch after two game minutes.
- **Life:** baby → child → adult (fertile) → old. Up to 8 young and adult creatures plus eggs; old ones do not count.
- **Language:** type a word into the text box (Enter) while pointing at something, and the creatures nearby learn its name.
  A new word typed while the selected creature does something names that action. Words it knows make a command,
  e.g. "ball play". Whether it obeys depends on its obedience, which grows when obeying paid off (pet it!).
  Creatures say what they are about to do in speech bubbles, and others nearby pick up the words.
- **Illness:** a contagious cold (sneezing, tiredness, aches, slowly lowers health). A healing herb grows by the pond;
  eating it cures the cold and gives immunity for a while. You can also carry the herb to a sick creature.
- **The Grummel:** now and then a grumpy rival comes out of its cave. It steals fruit, hits creatures and passes on the cold.
  Slap it three times (right click) and it runs back into its cave.
- **The house:** three floors seen in cutaway – kitchen (the pantry refills with fruit), bedroom (nests, and an egg lamp:
  eggs under it hatch faster) and playroom. Creatures float between floors in two light lifts. They sleep better inside,
  and the Grummel does not bother anyone in the house. Drop things on a floor and they stay there.
- **The grove and its ecosystem:** over the hanging bridge lies a mossy island. Berry bushes grow there, drop berries,
  age and wither. Uneaten berries rot and may sprout. Hoppers eat fruit and berries, drop the seeds elsewhere (new bushes),
  have young when well fed and die of age or hunger. The Grummel hunts them. Creatures love to chase them.
- **Chemistry:** five substances act on the drives: sugar (from food, keeps hunger down), poison (from mushrooms, hurts,
  broken down at a rate set by the genes, too much kills), adrenaline (fright: faster but tiring), happy hormone
  (petting, playing, cuddling: eases pain and boredom) and antibodies (rise during a cold and end it).
- **Urgency:** hunger and pain count more than boredom or loneliness when a creature decides.
- **Brain view (B)** shows what the selected creature would do right now (green = likes it, red = avoids it) and the weights per drive.
  **Body view (K)** shows the substances (now and over the last minutes), all genes, and how many creatures, hoppers and
  bushes lived over the last two hours. **Family tree (T)** shows the last five generations with causes of death.

## Controls
| Input | Action |
|---|---|
| Left click on a creature | select it and pet it (reward) |
| Right click on a creature | slap (punishment) |
| Right click on the Grummel | slap it (three times: it runs away) |
| Enter | talk: type a word or command, Enter again to say it |
| Left drag on an object or egg | carry and throw |
| Tab | next creature |
| T | family tree |
| A / D, arrow keys | move the camera (F: follow again) |
| Space | pause |
| B | brain view |
| K | body view (chemistry, genes, islands) |
| F5 | save (also autosaves every 5 minutes and on quit) |

The speed button cycles 1× to 16×. "New egg" adds an egg with random genes, "Restart" starts a new island.
The user interface is in German and English (button "DE/EN").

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
godot --headless --path . -s tests/oeko_test.gd -- --keinspeichern          # chemistry, house, lifts, grove ecosystem
```

## Notes
- Identifiers in the code are German (`wesen` = creature, `gehirn` = brain, `triebe` = drives, `genom` = genome); comments are English.
- All graphics are drawn in code (`_draw`): flat colours, dark outlines, a few glowing details. There are no external assets.

## Roadmap
- Ideas: more rooms and machines in the house, seasons, more animals, an app icon.

## License
MIT, see [LICENSE](LICENSE).
