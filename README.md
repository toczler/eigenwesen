# Eigenwesen

A small artificial-life game made with Godot 4. You look after a little population of creatures on two floating islands with a furnished three-storey house, an eastern cistern and a ruined sanctuary.
You cannot control them directly. Each has drives (hunger, tiredness, boredom, pain, loneliness, longing), a small
brain that learns from what happens to it, and a genome it passes on to its young. You guide them by petting,
slapping and handing them things.

The world uses a fine pixel raster, weathered stone, pointed arches and a warm umber dusk.
The interface stays sharp at window resolution. The creatures have a bent spine, a small lowered head, unequal arms and splayed three-fingered hands.
A long supporting arm rolls with the gait; a shorter grasping arm brings food to a moving horizontal jaw.
Layered ivory highlights, deep crimson shadows and fine skin texture emphasise the asymmetric anatomy.
Skin colour, back proportions and pigmentation reflect inherited genes;
posture, eye brightness and movement communicate the creatures' condition.

![The house](docs/screen4.png)
![Weathered ladder shafts and climbing poses](docs/ladder-shafts.png)
![The eastern cistern](docs/cistern.png)
![The ruined sanctuary](docs/ruins.png)
![Pause menu](docs/menu.png)
![Island](docs/screen1.png)
![The grove and the body view](docs/screen5.png)
![Creatures in all moods](docs/creatures.png)
![The creature and the Grummel speaking](docs/monsters.png)
![Food and translucent birth sacs](docs/food-birth-sac.png)
![Brain view](docs/screen2.png)
![Family tree](docs/screen3.png)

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
- **Genes:** skin colour, size, back shape, pattern, lifespan (3–5 game hours), metabolism, learning rate, curiosity, detox, immunity, sex and the
  instincts (the brain's starting weights). Two adults of different sex who cuddle may conceive a young creature. The child gets
  each gene from one parent (with crossing over) and a few mutations. A newborn appears curled inside a translucent birth sac:
  skin and folded limbs remain visible through the soft membrane. It takes its first breath after two game minutes.
- **Life:** baby → child → adult (fertile) → old. Up to 8 young and adult creatures plus birth sacs; old ones do not count.
- **Food:** fibrous seed pods, dark wrinkled berries, leathery gilled fungi and a pale-seeded healing herb share the world's muted botanical palette.
  Fruit on the tree and berries on the bushes use the same drawings as the loose food; berries shrink and brown before rotting.
- **Language:** type a word into the text box (Enter) while pointing at something, and the creatures nearby learn its name.
  A new word typed while the selected creature does something names that action. Words it knows make a command,
  e.g. "orb use" after teaching those words. Older player-taught commands such as "ball play" keep working. Whether it obeys depends on its obedience, which grows when obeying paid off (pet it!).
  Creatures say what they are about to do in speech bubbles, and others nearby pick up the words.
  Without learned words they use rough young calls or terse expressions such as "It gnaws." and "Stay back."
  These innate calls do not teach vocabulary. Player-taught words keep their spelling and meaning in either interface language.
- **Illness:** a contagious cold (sneezing, tiredness, aches, slowly lowers health). A healing herb grows by the pond;
  eating it cures the cold and gives immunity for a while. You can also carry the herb to a sick creature.
- **The Grummel:** a heavy, crooked scavenger with a sunken face and long grasping arms comes out of its cave.
  It claims food with "Mine.", warns "AWAY." and mutters "Away…" when retreating. It steals fruit, hits creatures and passes on the cold.
  Slap it three times (right click) and it runs back into its cave.
- **The house:** a wider three-storey shelter with a hearth room, resting hall and workshop. Worn cots replace nest bowls;
  a warming lamp accelerates birth-sac development. Two recessed stone-and-timber ladders connect the floors.
  Creatures sleep better inside, the Grummel leaves them alone, and dropped objects stay on their floor.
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
  have young when well fed and die of age or hunger. The Grummel hunts them. Creatures love to chase them.
- **Chemistry:** five substances act on the drives: sugar (from food, keeps hunger down), poison (from mushrooms, hurts,
  broken down at a rate set by the genes, too much kills), adrenaline (fright: faster but tiring), happy hormone
  (petting, playing, cuddling: eases pain and boredom) and antibodies (rise during a cold and end it).
- **Urgency:** hunger and pain count more than boredom or loneliness when a creature decides.
- **Brain view (B)** shows what the selected creature would do right now (green = likes it, red = avoids it) and the weights per drive.
  **Body view (K)** shows the substances (now and over the last minutes), all genes, and how many creatures, burrowers and
  bushes lived over the last two hours. **Family tree (T)** shows the last five generations with causes of death.

## Controls
| Input | Action |
|---|---|
| Left click on a creature | select it and pet it (reward) |
| Right click on a creature | slap (punishment) |
| Right click on the Grummel | slap it (three times: it runs away) |
| Enter | talk: type a word or command, Enter again to say it |
| Left drag on an object or birth sac | carry and move it |
| Left click on furniture | use it; hover for its function |
| Esc / Menu | pause menu: resume, save/load, language, birth sac, restart, quit |
| Places | move the camera to a region |
| Tab | next creature |
| T | family tree |
| A / D, arrow keys | move the camera (F: follow again) |
| Space | pause |
| B | brain view |
| K | body view (chemistry, genes, islands) |
| F5 | save (also autosaves every 5 minutes and on quit) |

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
godot --headless --path . -s tests/einrichtung_test.gd -- --keinspeichern   # furniture, learning, map, menu, v4 migration
godot --headless --path . -s tests/oeko_test.gd -- --keinspeichern          # chemistry, house, ladders, grove ecosystem
```

## Notes
- Identifiers in the code are German (`wesen` = creature, `gehirn` = brain, `triebe` = drives, `genom` = genome); comments are English.
- All graphics are drawn in code (`_draw`): flat colours, dark outlines, a few glowing details. There are no external assets.

## Roadmap
- Ideas: seasons, more animal species, an app icon.

## License
MIT, see [LICENSE](LICENSE).
