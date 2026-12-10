# Eigenwesen

A small artificial-life game made with Godot 4. You raise a creature on a floating island.
You cannot control it directly. It has drives (hunger, tiredness, boredom, pain, loneliness) and a small
brain that learns from what happens to it, and you guide it by petting, slapping and handing it things.

![Island](docs/screen1.png)
![Brain view](docs/screen2.png)

## How it works
- **Body:** five drives rise over time. Eating, resting, playing and being petted lower them.
- **Brain:** a single-layer network. Its inputs are the drives together with the kind of object the creature looks at
  (nothing, fruit, mushroom, ball, nest, your hand). Its outputs are six actions (wait, wander, eat, play, rest, go away).
  The creature picks the best object/action pair, with a little random curiosity.
- **Learning:** when an action ends, the reward is how much the drives went down, plus your petting (+) or slapping (−),
  minus a small effort cost. The weights used for the decision move towards that reward.
  Example: fruit is good to eat, but mushrooms hurt. A newborn tries both and soon avoids mushrooms.
- **Brain view (B):** shows what the creature would do right now (green = likes it, red = avoids it) and the weights per drive.

## Controls
| Input | Action |
|---|---|
| Left click on the creature | pet (reward) |
| Right click on the creature | slap (punishment) |
| Left drag on an object | carry and throw |
| A / D, arrow keys | move the camera (F: follow again) |
| Space | pause |
| B | brain view |
| F5 | save (also autosaves every 5 minutes and on quit) |

The speed button cycles 1× to 16×. The user interface is in German and English (button "DE/EN").

## Run
Open the folder in Godot 4.7 or later and press Play. Or run `godot --path .`.

Test (headless, simulates five creatures for one game hour each):
```
godot --headless --path . -s tests/lernen_test.gd -- --keinspeichern
```

## Notes
- Identifiers in the code are German (`wesen` = creature, `gehirn` = brain, `triebe` = drives); comments are English.
- All graphics are drawn in code (`_draw`). There are no external assets.

## Roadmap
- v0.2: genes, eggs, breeding, ageing and death, family tree
- v0.3: words and commands, illnesses, a rival species, more areas
- v0.4: ecosystem (plants, small animals), genome and chemistry viewers

## License
MIT, see [LICENSE](LICENSE).
