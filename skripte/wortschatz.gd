extends RefCounted
## 13.12.2026: the word list. About 1320 German/English word pairs the player can teach.
## A taught word is stored under its German key, so a creature taught "apple" also understands "Apfel"
## and says the word in the language the game is set to. Words not in the list still work as own names.
##
## One line per word: German|English|kind|concept
##   kind: n noun, v verb, a adjective, w other word
##   concept: a name from C.KAT_NAMEN or C.AKT_NAMEN; suggested when the player points at that thing
##   (or the creature does that action). Empty: the word can name anything the player shows.
## Lines starting with "#" start a topic.

const C = preload("res://skripte/konst.gd")

const LISTE := """
# Spielwelt
Frucht|fruit|n|Frucht
Pilz|mushroom|n|Pilz
Klangkugel|resonance orb|n|Klangkugel
Kugel|orb|n|Klangkugel
Ball|ball|n|Klangkugel
Spielzeug|toy|n|Klangkugel
Ruhestatt|resting cot|n|Ruhestatt
Bett|bed|n|Ruhestatt
Nest|nest|n|Ruhestatt
Lager|camp|n|Ruhestatt
Matte|mat|n|Ruhestatt
Hand|hand|n|Hand
Wesen|creature|n|Wesen
Kraut|herb|n|Kraut
Heilkraut|remedy|n|Kraut
Medizin|medicine|n|Kraut
Arznei|cure|n|Kraut
Grummel|grummel|n|Grummel
Feind|enemy|n|Grummel
Ungeheuer|monster|n|Grummel
Räuber|robber|n|Grummel
Wühler|burrower|n|Wühler
Tier|animal|n|Wühler
Herd|hearth|n|Herd
Feuer|fire|n|Herd
Ofen|oven|n|Herd
Flamme|flame|n|Herd
Waschbecken|washbasin|n|Waschbecken
Becken|basin|n|Waschbecken
Wasser|water|n|Waschbecken
Werkbank|workbench|n|Werkbank
Tisch|table|n|Werkbank
Glocke|bell|n|Glocke
Geläut|chime|n|Glocke
Vorrat|pantry|n|Vorrat
Schrank|cupboard|n|Vorrat
Speisekammer|larder|n|Vorrat
Holzschlag|coppice|n|Holzschlag
Schöpfbrunnen|draw well|n|Schöpfbrunnen
Brunnen|well|n|Schöpfbrunnen
Spaltblock|chopping block|n|Spaltblock
Hackklotz|block|n|Spaltblock
Holzlege|woodpile|n|Holzlege
Holzstapel|log pile|n|Holzlege
Siedekessel|cauldron|n|Siedekessel
Kessel|kettle|n|Siedekessel
Kiesfilter|gravel filter|n|Kiesfilter
Trinkkrug|jug|n|Trinkkrug
Krug|pitcher|n|Trinkkrug
Teekessel|tea kettle|n|Teekessel
Teetisch|tea table|n|Teetisch
Tee|tea|n|Teetisch
Kornbeet|grain bed|n|Kornbeet
Korn|grain|n|Kornbeet
Handmühle|hand mill|n|Handmühle
Mühle|mill|n|Handmühle
Teigtrog|trough|n|Teigtrog
Teig|dough|n|Teigtrog
Backplatte|griddle|n|Backplatte
Brotbrett|breadboard|n|Brotbrett
Brot|bread|n|Brotbrett
Wurzelbeet|root bed|n|Wurzelbeet
Wurzel|root|n|Wurzelbeet
Suppentopf|soup pot|n|Suppentopf
Topf|pot|n|Suppentopf
Suppenschale|soup bowl|n|Suppenschale
Suppe|soup|n|Suppenschale
Schüssel|dish|n|Suppenschale
Kräuterbeet|herb bed|n|Kräuterbeet
Garten|garden|n|Kräuterbeet
Mörser|mortar|n|Mörser
Stößel|pestle|n|Mörser
Salbentisch|salve table|n|Salbentisch
Salbe|salve|n|Salbentisch
Fasergras|fibre grass|n|Fasergras
Faser|fibre|n|Fasergras
Webrahmen|loom|n|Webrahmen
Stoff|cloth|n|Webrahmen
Flickkorb|mending basket|n|Flickkorb
Korb|basket|n|Flickkorb
Teleskop|telescope|n|Teleskop
Fernrohr|spyglass|n|Teleskop
Hauttrommel|hide drum|n|Hauttrommel
Trommel|drum|n|Hauttrommel
Arbeit|work|n|
Werkstatt|workshop|n|
Fruchtblase|sac|n|
Ei|egg|n|
Insel|island|n|
Brücke|bridge|n|
Höhle|cave|n|
Bau|burrow|n|
Zaun|fence|n|
Leiter|ladder|n|
Haus|house|n|
Lampe|lamp|n|
Friedhof|graveyard|n|
Grab|grave|n|
Umhang|cloak|n|
# Nahrung
Apfel|apple|n|Frucht
Birne|pear|n|Frucht
Pflaume|plum|n|Frucht
Kirsche|cherry|n|Frucht
Beere|berry|n|Frucht
Erdbeere|strawberry|n|Frucht
Himbeere|raspberry|n|Frucht
Brombeere|blackberry|n|Frucht
Heidelbeere|blueberry|n|Frucht
Traube|grape|n|Frucht
Obst|produce|n|Frucht
Nuss|nut|n|Frucht
Haselnuss|hazelnut|n|Frucht
Walnuss|walnut|n|Frucht
Eichel|acorn|n|Frucht
Kastanie|chestnut|n|Frucht
Quitte|quince|n|Frucht
Pfirsich|peach|n|Frucht
Aprikose|apricot|n|Frucht
Feige|fig|n|Frucht
Melone|melon|n|Frucht
Kürbis|pumpkin|n|Frucht
Zitrone|lemon|n|Frucht
Orange|orange|n|Frucht
Banane|banana|n|Frucht
Schwamm|sponge|n|Pilz
Pfifferling|chanterelle|n|Pilz
Steinpilz|porcino|n|Pilz
Champignon|champignon|n|Pilz
Giftpilz|toadstool|n|Pilz
Nahrung|food|n|
Mahlzeit|meal|n|
Futter|feed|n|
Snack|snack|n|
Frühstück|breakfast|n|
Mittagessen|lunch|n|
Abendessen|dinner|n|
Mehl|flour|n|
Kuchen|cake|n|
Keks|biscuit|n|
Brei|porridge|n|
Honig|honey|n|
Zucker|sugar|n|
Salz|salt|n|
Butter|butter|n|
Käse|cheese|n|
Milch|milk|n|
Saft|juice|n|
Kompott|compote|n|
Marmelade|jam|n|
Gemüse|vegetable|n|
Möhre|carrot|n|
Rübe|turnip|n|
Kartoffel|potato|n|
Zwiebel|onion|n|
Knoblauch|garlic|n|
Erbse|pea|n|
Bohne|bean|n|
Linse|lentil|n|
Kohl|cabbage|n|
Salat|salad|n|
Gurke|cucumber|n|
Tomate|tomato|n|
Mais|corn|n|
Weizen|wheat|n|
Hafer|oats|n|
Gerste|barley|n|
Roggen|rye|n|
Reis|rice|n|
Samen|seed|n|
Kern|pip|n|
Schale|peel|n|
Stiel|stalk|n|
Krume|crumb|n|
Scheibe|slice|n|
Stück|piece|n|
Bissen|bite|n|
Schluck|sip|n|
Durst|thirst|n|
Appetit|appetite|n|
Geschmack|taste|n|
Duft|scent|n|
Gewürz|spice|n|
Minze|mint|n|Kraut
Kamille|camomile|n|Kraut
Salbei|sage|n|Kraut
Thymian|thyme|n|Kraut
Lavendel|lavender|n|Kraut
Brennnessel|nettle|n|Kraut
Löwenzahn|dandelion|n|Kraut
Petersilie|parsley|n|Kraut
# Natur
Baum|tree|n|
Busch|bush|n|
Strauch|shrub|n|
Hecke|hedge|n|
Wald|forest|n|
Hain|grove|n|
Ast|branch|n|
Zweig|twig|n|
Blatt|leaf|n|Kraut
Laub|foliage|n|
Rinde|bark|n|
Stamm|trunk|n|
Knospe|bud|n|
Blüte|blossom|n|
Blume|flower|n|
Rose|rose|n|
Tulpe|tulip|n|
Gänseblümchen|daisy|n|
Mohn|poppy|n|
Sonnenblume|sunflower|n|
Gras|grass|n|
Halm|blade|n|
Moos|moss|n|
Farn|fern|n|
Schilf|reed|n|
Rohrkolben|cattail|n|
Efeu|ivy|n|
Dorn|thorn|n|
Eiche|oak|n|
Buche|beech|n|
Birke|birch|n|
Tanne|fir|n|
Kiefer|pine|n|
Weide|willow|n|
Linde|lime|n|
Ahorn|maple|n|
Erde|earth|n|
Boden|ground|n|
Sand|sand|n|
Lehm|clay|n|
Schlamm|mud|n|
Staub|dust|n|
Stein|stone|n|
Fels|rock|n|
Kiesel|pebble|n|
Kies|gravel|n|
Berg|mountain|n|
Hügel|hill|n|
Tal|valley|n|
Klippe|cliff|n|
Abhang|slope|n|
Ufer|shore|n|
Strand|beach|n|
Meer|sea|n|
See|lake|n|
Teich|pond|n|
Fluss|river|n|
Bach|stream|n|
Quelle|spring|n|
Welle|wave|n|
Tropfen|drop|n|
Pfütze|puddle|n|
Eis|ice|n|
Schnee|snow|n|
Frost|frost|n|
Tau|dew|n|
Nebel|fog|n|
Wolke|cloud|n|
Himmel|sky|n|
Sonne|sun|n|Sonne
Mond|moon|n|Mond
Stern|star|n|
Licht|light|n|
Schatten|shadow|n|
Dunkelheit|darkness|n|
Luft|air|n|
Wind|wind|n|
Sturm|storm|n|
Regen|rain|n|
Donner|thunder|n|
Blitz|lightning|n|
Regenbogen|rainbow|n|
Rauch|smoke|n|
Asche|ash|n|
Glut|ember|n|
Funke|spark|n|
Holz|wood|n|
Feuerholz|firewood|n|
Kohle|coal|n|
Natur|nature|n|
Pflanze|plant|n|
Keim|sprout|n|
Ernte|harvest|n|
Feld|field|n|
Wiese|meadow|n|
Beet|bed|n|
Pfad|path|n|
Spur|track|n|
Loch|hole|n|
Grube|pit|n|
Tunnel|tunnel|n|
# Tiere
Maus|mouse|n|Wühler
Ratte|rat|n|Wühler
Maulwurf|mole|n|Wühler
Hamster|hamster|n|Wühler
Kaninchen|rabbit|n|Wühler
Hase|hare|n|Wühler
Eichhörnchen|squirrel|n|Eichhörnchen
Igel|hedgehog|n|Wühler
Vogel|bird|n|
Spatz|sparrow|n|
Amsel|blackbird|n|
Meise|tit|n|
Rabe|raven|n|
Krähe|crow|n|
Eule|owl|n|Eule
Uhu|eagle owl|n|Eule
Falke|falcon|n|Falke
Greifvogel|bird of prey|n|Falke
Taube|dove|n|
Ente|duck|n|
Gans|goose|n|
Schwan|swan|n|
Huhn|hen|n|
Hahn|rooster|n|
Küken|chick|n|
Feder|feather|n|
Flügel|wing|n|
Schnabel|beak|n|
Fisch|fish|n|
Frosch|frog|n|
Kröte|toad|n|
Schnecke|snail|n|
Wurm|worm|n|
Käfer|beetle|n|
Ameise|ant|n|
Biene|bee|n|Biene
Honigbiene|honeybee|n|Biene
Bienenkorb|skep|n|Bienenkorb
Bienenstock|beehive|n|Bienenkorb
Hummel|bumblebee|n|
Wespe|wasp|n|
Fliege|fly|n|
Mücke|midge|n|
Schmetterling|butterfly|n|Schmetterling
Falter|moth|n|Schmetterling
Glühwürmchen|firefly|n|Glühwürmchen
Leuchtkäfer|glow-worm|n|Glühwürmchen
Raupe|caterpillar|n|
Spinne|spider|n|
Netz|web|n|
Grille|cricket|n|
Libelle|dragonfly|n|
Hund|dog|n|
Katze|cat|n|
Pferd|horse|n|
Kuh|cow|n|
Schaf|sheep|n|
Ziege|goat|n|
Schwein|pig|n|
Esel|donkey|n|
Fuchs|fox|n|Fuchs
Rotfuchs|red fox|n|Fuchs
Wolf|wolf|n|
Bär|bear|n|
Hirsch|deer|n|
Reh|roe|n|
Dachs|badger|n|
Otter|otter|n|
Biber|beaver|n|
Fledermaus|bat|n|
Schlange|snake|n|
Eidechse|lizard|n|
Schildkröte|turtle|n|
Pelz|fur|n|
Fell|pelt|n|
Schwanz|tail|n|
Pfote|paw|n|
Kralle|claw|n|
Tatze|forepaw|n|
Haut|hide|n|
Schuppe|scale|n|
Horn|horn|n|
Zahn|tooth|n|
Herde|herd|n|
Schwarm|swarm|n|
Wabe|honeycomb|n|
Imker|beekeeper|n|
Nektar|nectar|n|
Pollen|pollen|n|
Wachs|wax|n|
Königin|queen|n|
Beute|prey|n|
Jäger|hunter|n|
Winterschlaf|hibernation|n|
Specht|woodpecker|n|
Marder|marten|n|
Vorratskammer|store chamber|n|
zirpen|chirp|v|
# Himmel und Sterne
Vollmond|full moon|n|Mond
Neumond|new moon|n|Mond
Halbmond|half moon|n|Mond
Mondphase|moon phase|n|
Krater|crater|n|
Sternfarbe|star colour|n|
Doppelstern|double star|n|
Sternhaufen|star cluster|n|
Sternbild|constellation|n|
Sternschnuppe|shooting star|n|
Nordstern|north star|n|
Planet|planet|n|
Monde|moons|n|
Ringe|rings|n|
Komet|comet|n|
Meteorit|meteorite|n|
Galaxie|galaxy|n|
Milchstraße|Milky Way|n|
Weltall|outer space|n|
Umlaufbahn|orbit|n|
Schwerkraft|gravity|n|
Finsternis|eclipse|n|
Merkur|Mercury|n|
Venus|Venus|n|
Mars|Mars|n|
Jupiter|Jupiter|n|
Saturn|Saturn|n|
Uranus|Uranus|n|
Neptun|Neptune|n|
Astronomie|astronomy|n|
Astronom|astronomer|n|
Sternwarte|observatory|n|
Okular|eyepiece|n|Teleskop
Horizont|horizon|n|
Morgenröte|dawn glow|n|
Abendrot|sunset glow|n|
leuchten|shine|v|
kreisen|circle|v|
# Sinne und Denken
Sinn|sense|n|
Geruch|smell|n|
Stille|silence|n|
Gedanke|thought|n|
Erinnerung|memory|n|
merken|keep in mind|v|
beobachten|observe|v|
entdecken|discover|v|
Akkord|chord|n|
Bass|bass|n|
# Körper
Körper|body|n|
Kopf|head|n|
Gesicht|face|n|
Auge|eye|n|
Ohr|ear|n|
Nase|nose|n|
Mund|mouth|n|
Lippe|lip|n|
Zunge|tongue|n|
Kinn|chin|n|
Wange|cheek|n|
Stirn|forehead|n|
Haar|hair|n|
Hals|neck|n|
Kehle|throat|n|
Schulter|shoulder|n|
Arm|arm|n|
Ellbogen|elbow|n|
Finger|finger|n|Hand
Daumen|thumb|n|Hand
Faust|fist|n|Hand
Bein|leg|n|
Knie|knee|n|
Fuß|foot|n|
Zeh|toe|n|
Ferse|heel|n|
Rücken|back|n|
Bauch|belly|n|
Brust|chest|n|
Herz|heart|n|
Lunge|lung|n|
Magen|stomach|n|
Blut|blood|n|
Knochen|bone|n|
Muskel|muscle|n|
Atem|breath|n|
Stimme|voice|n|
Wunde|wound|n|
Narbe|scar|n|
Beule|bump|n|
Fieber|fever|n|
Schnupfen|sniffles|n|
Krankheit|illness|n|
Schmerz|pain|n|
Hunger|hunger|n|
Müdigkeit|tiredness|n|
Schlaf|sleep|n|
Traum|dream|n|
Kraft|strength|n|
Gesundheit|health|n|
Alter|age|n|
# Familie und Leute
Familie|family|n|Wesen
Mutter|mother|n|Wesen
Vater|father|n|Wesen
Mama|mum|n|Wesen
Papa|dad|n|Wesen
Kind|child|n|Wesen
Baby|baby|n|Wesen
Säugling|infant|n|Wesen
Sohn|son|n|Wesen
Tochter|daughter|n|Wesen
Bruder|brother|n|Wesen
Schwester|sister|n|Wesen
Geschwister|sibling|n|Wesen
Oma|grandma|n|Wesen
Opa|grandpa|n|Wesen
Großmutter|grandmother|n|Wesen
Großvater|grandfather|n|Wesen
Enkel|grandchild|n|Wesen
Tante|aunt|n|Wesen
Onkel|uncle|n|Wesen
Freund|friend|n|Wesen
Freundin|girlfriend|n|Wesen
Partner|partner|n|Wesen
Gefährte|companion|n|Wesen
Nachbar|neighbour|n|Wesen
Gast|guest|n|Wesen
Fremder|stranger|n|Wesen
Junge|boy|n|Wesen
Mädchen|girl|n|Wesen
Mann|man|n|Wesen
Frau|woman|n|Wesen
Leute|people|n|Wesen
Volk|folk|n|Wesen
Sippe|clan|n|Wesen
Gruppe|group|n|Wesen
Paar|couple|n|Wesen
Zwilling|twin|n|Wesen
Jungtier|youngster|n|Wesen
Alte|elder|n|Wesen
Liebling|darling|n|Wesen
Schatz|sweetheart|n|Wesen
Held|hero|n|Wesen
Lehrer|teacher|n|
Schüler|pupil|n|
Name|name|n|
Geburt|birth|n|
Hochzeit|wedding|n|
Tod|death|n|
# Gefühle
Gefühl|feeling|n|
Freude|joy|n|
Glück|happiness|n|
Liebe|love|n|
Trauer|grief|n|
Träne|tear|n|
Angst|fear|n|
Furcht|dread|n|
Schreck|fright|n|
Wut|anger|n|
Zorn|wrath|n|
Ärger|annoyance|n|
Mut|courage|n|
Hoffnung|hope|n|
Sehnsucht|longing|n|
Einsamkeit|loneliness|n|
Langeweile|boredom|n|
Neugier|curiosity|n|
Staunen|wonder|n|
Ruhe|calm|n|
Frieden|peace|n|
Streit|quarrel|n|
Scham|shame|n|
Dank|gratitude|n|
Trost|comfort|n|
Sorge|worry|n|
Mitleid|pity|n|
Vertrauen|trust|n|
froh|glad|a|
glücklich|happy|a|
fröhlich|cheerful|a|
lustig|funny|a|
traurig|sad|a|
einsam|lonely|a|
ängstlich|anxious|a|
mutig|brave|a|
wütend|angry|a|
böse|evil|a|
lieb|kind|a|
freundlich|friendly|a|
sanft|gentle|a|
zärtlich|tender|a|
neugierig|curious|a|
gelangweilt|bored|a|
müde|tired|a|
wach|awake|a|
hungrig|hungry|a|
durstig|thirsty|a|
satt|full|a|
krank|sick|a|
gesund|healthy|a|
verletzt|hurt|a|
schwach|weak|a|
stark|strong|a|
ruhig|calm|a|
aufgeregt|excited|a|
nervös|nervous|a|
entspannt|relaxed|a|
zufrieden|content|a|
stolz|proud|a|
schüchtern|shy|a|
frech|cheeky|a|
brav|well-behaved|a|
artig|obedient|a|
wild|wild|a|
zahm|tame|a|
treu|loyal|a|
eifersüchtig|jealous|a|
verliebt|in love|a|
dankbar|grateful|a|
geduldig|patient|a|
ungeduldig|impatient|a|
faul|lazy|a|
fleißig|diligent|a|
klug|clever|a|
dumm|stupid|a|
weise|wise|a|
albern|silly|a|
# Haus und Dinge
Ding|thing|n|
Sache|stuff|n|
Zimmer|room|n|
Raum|space|n|
Dach|roof|n|
Wand|wall|n|
Mauer|stonewall|n|
Tür|door|n|
Fenster|window|n|
Treppe|stairs|n|
Stufe|step|n|
Ecke|corner|n|
Keller|cellar|n|
Speicher|attic|n|
Küche|kitchen|n|
Stube|parlour|n|
Hütte|hut|n|
Zelt|tent|n|
Stuhl|chair|n|
Hocker|stool|n|
Bank|bench|n|
Regal|shelf|n|
Kiste|crate|n|
Truhe|chest|n|
Kasten|box|n|
Sack|sack|n|
Beutel|pouch|n|
Tasche|bag|n|
Decke|blanket|n|Ruhestatt
Kissen|pillow|n|Ruhestatt
Polster|cushion|n|Ruhestatt
Stroh|straw|n|Ruhestatt
Heu|hay|n|Ruhestatt
Teppich|rug|n|
Vorhang|curtain|n|
Kerze|candle|n|
Laterne|lantern|n|
Spiegel|mirror|n|
Uhr|clock|n|
Bild|picture|n|
Buch|book|n|
Seite|page|n|
Brief|letter|n|
Karte|card|n|
Teller|plate|n|
Tasse|cup|n|
Becher|mug|n|
Glas|glass|n|
Flasche|bottle|n|
Löffel|spoon|n|
Gabel|fork|n|
Messer|knife|n|
Kelle|ladle|n|
Pfanne|pan|n|
Deckel|lid|n|
Eimer|bucket|n|
Fass|barrel|n|
Kanne|can|n|
Lappen|rag|n|
Tuch|towel|n|
Seife|soap|n|
Bürste|brush|n|
Besen|broom|n|
Kamm|comb|n|
Kleid|dress|n|
Hemd|shirt|n|
Hose|trousers|n|
Mantel|coat|n|
Mütze|cap|n|
Hut|hat|n|
Schuh|shoe|n|
Stiefel|boot|n|
Socke|sock|n|
Handschuh|glove|n|
Schal|scarf|n|
Gürtel|belt|n|
Knopf|button|n|
Faden|thread|n|
Nadel|needle|n|
Wolle|wool|n|
Leder|leather|n|
Schlüssel|key|n|
Kette|chain|n|
Ring|ring|n|
Perle|pearl|n|
Schmuck|jewel|n|
Geschenk|gift|n|
Schatztruhe|treasure|n|
Puppe|doll|n|Klangkugel
Kreisel|spinning top|n|Klangkugel
Murmel|marble|n|Klangkugel
Rassel|rattle|n|Klangkugel
# Handwerk
Werkzeug|tool|n|
Axt|axe|n|
Beil|hatchet|n|
Säge|saw|n|
Hammer|hammer|n|
Nagel|nail|n|
Zange|pliers|n|
Schaufel|shovel|n|
Spaten|spade|n|
Hacke|hoe|n|
Rechen|rake|n|
Sichel|sickle|n|
Schere|scissors|n|
Seil|rope|n|
Schnur|string|n|
Knoten|knot|n|
Brett|board|n|
Balken|beam|n|
Pfosten|post|n|
Latte|lath|n|
Stange|pole|n|
Stock|stick|n|
Keil|wedge|n|
Rad|wheel|n|
Karren|cart|n|
Kelch|goblet|n|
Tonklumpen|lump|n|
Ziegel|brick|n|
Mörtel|plaster|n|
Klebstoff|glue|n|
Farbe|paint|n|
Pinsel|paintbrush|n|
Leim|paste|n|
Metall|metal|n|
Eisen|iron|n|
Kupfer|copper|n|
Gold|gold|n|
Silber|silver|n|
Muster|pattern|n|
Naht|seam|n|
Gewebe|fabric|n|
Spindel|spindle|n|
Garn|yarn|n|
Schnitt|cut|n|
Splitter|splinter|n|
Span|chip|n|
Scheit|log|n|
Hobel|plane|n|
Feile|file|n|
Bohrer|drill|n|
Schraube|screw|n|
Plan|plan|n|
Aufgabe|task|n|
Mühe|effort|n|
Pause|break|n|
Fehler|mistake|n|
# Zeit und Wetter
Zeit|time|n|
Tag|day|n|
Nacht|night|n|
Morgen|morning|n|
Mittag|noon|n|
Nachmittag|afternoon|n|
Abend|evening|n|
Mitternacht|midnight|n|
Dämmerung|dusk|n|
Sonnenaufgang|sunrise|n|
Sonnenuntergang|sunset|n|
Stunde|hour|n|
Minute|minute|n|
Augenblick|moment|n|
Woche|week|n|
Monat|month|n|
Jahr|year|n|
Frühling|spring|n|
Sommer|summer|n|
Herbst|autumn|n|
Winter|winter|n|
Wetter|weather|n|
Hitze|heat|n|
Kälte|cold|n|
Wärme|warmth|n|
Gewitter|thunderstorm|n|
Hagel|hail|n|
Brise|breeze|n|
heute|today|w|
gestern|yesterday|w|
bald|soon|w|
später|later|w|
früh|early|a|
spät|late|a|
jetzt|now|w|
sofort|immediately|w|
immer|always|w|
nie|never|w|
oft|often|w|
manchmal|sometimes|w|
selten|rarely|w|
wieder|again|w|
noch|still|w|
schon|already|w|
dann|then|w|
vorher|before|w|
nachher|afterwards|w|
lange|long|w|
kurz|short|a|
neu|new|a|
alt|old|a|
jung|young|a|
sonnig|sunny|a|
regnerisch|rainy|a|
windig|windy|a|
neblig|foggy|a|
stürmisch|stormy|a|
frostig|frosty|a|
# Farben und Formen
Farbton|colour|n|
rot|red|a|
gelb|yellow|a|
grün|green|a|
blau|blue|a|
lila|purple|a|
rosa|pink|a|
braun|brown|a|
grau|grey|a|
schwarz|black|a|
weiß|white|a|
golden|golden|a|
silbern|silvery|a|
bunt|colourful|a|
hell|bright|a|
dunkel|dark|a|
blass|pale|a|
Form|shape|n|
Kreis|circle|n|
Viereck|square|n|
Dreieck|triangle|n|
Linie|line|n|
Punkt|dot|n|
Streifen|stripe|n|
Fleck|spot|n|
rund|round|a|
eckig|angular|a|
spitz|pointed|a|
flach|flat|a|
gerade|straight|a|
krumm|crooked|a|
Größe|size|n|
Länge|length|n|
Höhe|height|n|
Breite|width|n|
# Zahlen
null|zero|w|
eins|one|w|
zwei|two|w|
drei|three|w|
vier|four|w|
fünf|five|w|
sechs|six|w|
sieben|seven|w|
acht|eight|w|
neun|nine|w|
zehn|ten|w|
elf|eleven|w|
zwölf|twelve|w|
zwanzig|twenty|w|
hundert|hundred|w|
tausend|thousand|w|
erste|first|w|
zweite|second|w|
dritte|third|w|
letzte|last|w|
halb|half|w|
viel|much|w|
viele|many|w|
wenig|little|w|
alle|all|w|
keiner|none|w|
einige|some|w|
mehr|more|w|
weniger|less|w|
genug|enough|w|
jeder|every|w|
beide|both|w|
Zahl|number|n|
Dutzend|dozen|w|
# Orte und Richtungen
Ort|place|n|
Platz|place|n|
Heim|home|n|Ruhestatt
Zuhause|homestead|n|Ruhestatt
Welt|world|n|
Land|land|n|
Dorf|village|n|
Straße|road|n|
Mitte|middle|n|
Rand|edge|n|
Ende|end|n|
Anfang|beginning|n|
Seitenrand|side|n|
Norden|north|n|
Süden|south|n|
Osten|east|n|
Westen|west|n|
hier|here|w|
dort|there|w|
da|yonder|w|
oben|up|w|
unten|down|w|
links|left|w|
rechts|right|w|
vorne|front|w|
hinten|behind|w|
innen|inside|w|
außen|outside|w|
drinnen|indoors|w|
draußen|outdoors|w|
nah|near|a|
fern|far|a|
weit|wide|a|
überall|everywhere|w|
nirgends|nowhere|w|
irgendwo|somewhere|w|
zurück|back|w|
vorwärts|forward|w|
hinauf|upward|w|
hinunter|downward|w|
herum|around|w|
neben|beside|w|
zwischen|between|w|
über|over|w|
unter|under|w|
auf|on|w|
in|in|w|
an|at|w|
bei|by|w|
nach|to|w|
von|from|w|
mit|with|w|
ohne|without|w|
für|for|w|
gegen|against|w|
# Tätigkeiten
warten|wait|v|warten
bleiben|stay|v|warten
stehen|stand|v|warten
halt|halt|w|warten
stopp|stop|w|warten
sitzen|sit|v|warten
umhergehen|wander|v|umhergehen
gehen|go|v|umhergehen
laufen|walk|v|umhergehen
wandern|roam|v|umhergehen
spazieren|stroll|v|umhergehen
erkunden|explore|v|umhergehen
suchen|search|v|umhergehen
schauen|look|v|umhergehen
essen|eat|v|essen
fressen|devour|v|essen
mampfen|munch|v|essen
kauen|chew|v|essen
beißen|bite|v|essen
naschen|nibble|v|essen
schmecken|taste|v|essen
trinken|drink|v|essen
schlucken|swallow|v|essen
nutzen|use|v|nutzen
benutzen|utilise|v|nutzen
spielen|play|v|nutzen
arbeiten|labour|v|nutzen
machen|make|v|nutzen
bauen|build|v|nutzen
basteln|craft|v|nutzen
werken|tinker|v|nutzen
kochen|cook|v|nutzen
backen|bake|v|nutzen
mahlen|grind|v|nutzen
kneten|knead|v|nutzen
hacken|chop|v|nutzen
spalten|split|v|nutzen
sägen|saw|v|nutzen
gießen|water|v|nutzen
pflanzen|plant|v|nutzen
säen|sow|v|nutzen
ernten|reap|v|nutzen
pflücken|pick|v|nutzen
sammeln|gather|v|nutzen
weben|weave|v|nutzen
nähen|sew|v|nutzen
flicken|mend|v|nutzen
stricken|knit|v|nutzen
waschen|wash|v|nutzen
putzen|clean|v|nutzen
heizen|heat|v|nutzen
trommeln|drum|v|nutzen
läuten|ring|v|nutzen
werfen|throw|v|nutzen
fangen|catch|v|nutzen
rollen|roll|v|nutzen
schieben|push|v|nutzen
ziehen|pull|v|nutzen
heben|lift|v|nutzen
tragen|carry|v|nutzen
holen|fetch|v|nutzen
bringen|bring|v|nutzen
geben|give|v|nutzen
nehmen|take|v|nutzen
teilen|share|v|nutzen
heilen|heal|v|nutzen
pflegen|nurse|v|nutzen
füttern|feed|v|nutzen
ruhen|rest|v|ruhen
schlafen|sleep|v|ruhen
liegen|lie|v|ruhen
dösen|doze|v|ruhen
träumen|dream|v|ruhen
schnarchen|snore|v|ruhen
ausruhen|relax|v|ruhen
gähnen|yawn|v|ruhen
weggehen|leave|v|weggehen
weg|away|w|weggehen
fliehen|flee|v|weggehen
rennen|run|v|weggehen
flüchten|escape|v|weggehen
verstecken|hide|v|weggehen
fort|off|w|weggehen
binden|bond|v|binden
kuscheln|cuddle|v|binden
schmusen|snuggle|v|binden
umarmen|hug|v|binden
küssen|kiss|v|binden
lieben|love|v|binden
streicheln|stroke|v|binden
trösten|console|v|binden
mögen|like|v|
sein|be|v|
haben|have|v|
werden|become|v|
können|can|v|
wollen|want|v|
sollen|should|v|
müssen|must|v|
dürfen|may|v|
kommen|come|v|
springen|jump|v|
hüpfen|hop|v|
klettern|climb|v|
kriechen|crawl|v|
schwimmen|swim|v|
fliegen|fly|v|
fallen|fall|v|
stolpern|stumble|v|
tanzen|dance|v|
singen|sing|v|
summen|hum|v|
pfeifen|whistle|v|
rufen|call|v|
schreien|shout|v|
flüstern|whisper|v|
sprechen|speak|v|
sagen|say|v|
reden|talk|v|
erzählen|tell|v|
fragen|ask|v|
antworten|answer|v|
hören|hear|v|
lauschen|listen|v|
sehen|see|v|
riechen|smell|v|
schnuppern|sniff|v|
fühlen|feel|v|
tasten|touch|v|
denken|think|v|
wissen|know|v|
lernen|learn|v|
lehren|teach|v|
zeigen|show|v|
verstehen|understand|v|
vergessen|forget|v|
erinnern|remember|v|
glauben|believe|v|
hoffen|hope|v|
wünschen|wish|v|
brauchen|need|v|
helfen|help|v|
danken|thank|v|
lachen|laugh|v|
lächeln|smile|v|
weinen|cry|v|
seufzen|sigh|v|
husten|cough|v|
niesen|sneeze|v|
atmen|breathe|v|
wachsen|grow|v|
leben|live|v|
sterben|die|v|
öffnen|open|v|
schließen|close|v|
finden|find|v|
verlieren|lose|v|
gewinnen|win|v|
zählen|count|v|
malen|draw|v|
schreiben|write|v|
lesen|read|v|
graben|dig|v|
buddeln|burrow|v|
kratzen|scratch|v|
schütteln|shake|v|
drehen|turn|v|
winken|wave|v|
nicken|nod|v|
klatschen|clap|v|
klopfen|knock|v|
treten|kick|v|
schlagen|hit|v|
kämpfen|fight|v|
jagen|chase|v|
verjagen|chase off|v|
schützen|protect|v|
warnen|warn|v|
begraben|bury|v|
besuchen|visit|v|
folgen|follow|v|
führen|lead|v|
legen|lay|v|
stellen|put|v|
setzen|seat|v|
hängen|hang|v|
füllen|fill|v|
leeren|empty|v|
anzünden|kindle|v|
löschen|extinguish|v|
frieren|freeze|v|
schwitzen|sweat|v|
# Eigenschaften
gut|good|a|
schlecht|bad|a|
schön|beautiful|a|
hübsch|pretty|a|
hässlich|ugly|a|
groß|big|a|
klein|small|a|
winzig|tiny|a|
riesig|huge|a|
lang|long|a|
dick|thick|a|
dünn|thin|a|
schwer|heavy|a|
leicht|light|a|
hart|hard|a|
weich|soft|a|
glatt|smooth|a|
rau|rough|a|
nass|wet|a|
trocken|dry|a|
heiß|hot|a|
warm|warm|a|
kühl|cool|a|
kalt|cold|a|
frisch|fresh|a|
reif|ripe|a|
unreif|unripe|a|
faulig|rotten|a|
süß|sweet|a|
sauer|sour|a|
bitter|bitter|a|
salzig|salty|a|
scharf|sharp|a|
lecker|tasty|a|
eklig|yucky|a|
sauber|clean|a|
schmutzig|dirty|a|
voll|filled|a|
leer|empty|a|
offen|open|a|
zu|shut|a|
ganz|whole|a|
kaputt|broken|a|
heil|intact|a|
schnell|fast|a|
langsam|slow|a|
laut|loud|a|
leise|quiet|a|
still|silent|a|
richtig|correct|a|
falsch|wrong|a|
wahr|true|a|
echt|real|a|
gleich|same|a|
anders|different|a|
einfach|easy|a|
schwierig|difficult|a|
wichtig|important|a|
gefährlich|dangerous|a|
sicher|safe|a|
fest|firm|a|
locker|loose|a|
eng|narrow|a|
tief|deep|a|
hoch|high|a|
niedrig|low|a|
reich|rich|a|
fein|fine|a|
grob|coarse|a|
klar|clear|a|
trüb|murky|a|
zart|delicate|a|
kräftig|sturdy|a|
lebendig|alive|a|
tot|dead|a|
frei|free|a|
fertig|ready|a|
bereit|prepared|a|
besetzt|taken|a|
eigen|own|a|
fremd|strange|a|
bekannt|known|a|
seltsam|odd|a|
verspielt|playful|a|
herrlich|lovely|a|
prima|great|a|
toll|awesome|a|
super|super|a|
schade|what a pity|w|
# Kleinwörter
ja|yes|w|
nein|no|w|
nicht|not|w|
bitte|please|w|
danke|thank you|w|
hallo|hello|w|
tschüss|bye|w|
gute Nacht|good night|w|
guten Morgen|good morning|w|
willkommen|welcome|w|
entschuldigung|sorry|w|
achtung|attention|w|
vorsicht|careful|w|
hilfe|help|w|
komm|come here|w|
los|go on|w|
schau|look there|w|
hör|hark|w|
pst|shh|w|
oh|oh|w|
ah|ah|w|
au|ouch|w|
hurra|hooray|w|
juhu|yay|w|
igitt|ugh|w|
hm|hmm|w|
ich|i|w|
du|you|w|
er|he|w|
sie|she|w|
es|it|w|
wir|we|w|
ihr|you all|w|
mein|my|w|
dein|your|w|
seine|his|w|
unser|our|w|
das|that|w|
dies|this|w|
wer|who|w|
was|what|w|
wo|where|w|
wann|when|w|
warum|why|w|
wie|how|w|
welche|which|w|
und|and|w|
oder|or|w|
aber|but|w|
weil|because|w|
wenn|if|w|
auch|also|w|
nur|only|w|
sehr|very|w|
ziemlich|quite|w|
fast|almost|w|
vielleicht|maybe|w|
sicherlich|surely|w|
zusammen|together|w|
allein|alone|w|
etwas|something|w|
nichts|nothing|w|
alles|everything|w|
jemand|someone|w|
niemand|nobody|w|
so|so|w|
weiter|further|w|
erneut|anew|w|
# Musik und Spiel
Musik|music|n|
Lied|song|n|
Melodie|melody|n|
Klang|sound|n|
Geräusch|noise|n|
Takt|beat|n|
Rhythmus|rhythm|n|
Flöte|flute|n|
Harfe|harp|n|
Pfeife|pipe|n|
Tanz|dance|n|
Spiel|game|n|
Rätsel|riddle|n|
Geschichte|story|n|
Festmahl|feast|n|
Märchen|fairytale|n|
Witz|joke|n|
Feier|party|n|
Spaß|fun|n|
Ziel|goal|n|
Sieg|victory|n|
Wettlauf|race|n|
Versteck|hideout|n|
Schaukel|swing|n|
Rutsche|slide|n|
Seifenblase|bubble|n|
Drachen|kite|n|
"""

static var _eintraege: Array = []  # [de, en, kind, concept, topic]
static var _index := {}  # normalised spelling (de or en) -> entry numbers
static var _schluessel := {}  # German key (lower case) -> entry number
static var _laengste := 1  # longest entry in words ("good night" = 2)


static func _laden() -> void:
	if not _eintraege.is_empty():
		return
	var thema := ""
	for zeile in LISTE.split("\n", false):
		zeile = zeile.strip_edges()
		if zeile.begins_with("#"):
			thema = zeile.substr(1).strip_edges()
			continue
		var t := zeile.split("|")
		if t.size() < 4:
			continue
		var i := _eintraege.size()
		_eintraege.append([t[0], t[1], t[2], t[3], thema])
		_schluessel[t[0].to_lower()] = i
		for form in [_norm(t[0]), _norm(t[1])]:
			if not _index.has(form):
				_index[form] = []
			if not _index[form].has(i):
				_index[form].append(i)
			_laengste = maxi(_laengste, form.split(" ").size())


## Lower case, ä→ae etc., so typing without umlauts still matches.
static func _norm(s: String) -> String:
	return s.strip_edges().to_lower().replace("ä", "ae").replace("ö", "oe").replace("ü", "ue").replace("ß", "ss")


static func anzahl() -> int:
	_laden()
	return _eintraege.size()


static func eintrag(i: int) -> Array:
	_laden()
	return _eintraege[i]


## Entry number for a typed word or phrase (either language), -1 if not in the list.
## When a spelling has several meanings ("sleep": Schlaf, schlafen), the one fitting the shown
## concept wins, then the wanted kind (n, v), then the first.
static func finde(wort: String, konzept := "", art := "") -> int:
	_laden()
	var treffer: Array = _index.get(_norm(wort), [])
	if treffer.is_empty():
		return -1
	if konzept != "":
		for i in treffer:
			if _eintraege[i][3] == konzept:
				return i
	if art != "":
		for i in treffer:
			if _eintraege[i][2] == art:
				return i
	return treffer[0]


## The German key for a typed word (either language), or the word itself (lower case) for own names.
static func schluessel(wort: String, konzept := "", art := "") -> String:
	var i := finde(wort, konzept, art)
	return _eintraege[i][0].to_lower() if i >= 0 else wort.strip_edges().to_lower()


## All keys a typed word could be stored under ("sleep": schlaf, schlafen; own names as typed).
static func alle_schluessel(wort: String) -> PackedStringArray:
	_laden()
	var aus := PackedStringArray([wort.strip_edges().to_lower()])
	for i in _index.get(_norm(wort), []):
		var schl: String = _eintraege[i][0].to_lower()
		if not aus.has(schl):
			aus.append(schl)
	return aus


## Splits what the player typed into words; list phrases ("good night", "tea table") stay together.
static func zerlegen(text: String) -> PackedStringArray:
	_laden()
	var t := text.strip_edges().to_lower().split(" ", false)
	var aus := PackedStringArray()
	var i := 0
	while i < t.size():
		var n := mini(_laengste, t.size() - i)
		while n > 1 and not _index.has(_norm(" ".join(t.slice(i, i + n)))):
			n -= 1
		aus.append(" ".join(t.slice(i, i + n)))
		i += n
	return aus


## How a stored word appears in the current game language (own names stay as taught).
static func zeige(schl: String) -> String:
	_laden()
	if not _schluessel.has(schl):
		return schl
	var e: Array = _eintraege[_schluessel[schl]]
	return e[1] if _englisch() else e[0]


## The other language's form ("Apfel" -> "apple"), empty for own names.
static func uebersetzung(schl: String) -> String:
	_laden()
	if not _schluessel.has(schl):
		return ""
	var e: Array = _eintraege[_schluessel[schl]]
	return e[0] if _englisch() else e[1]


static func _englisch() -> bool:
	return TranslationServer.get_locale().begins_with("en")


## Up to `n` suggestions (entry numbers) for the typed beginning; words for the shown concept come first.
static func vorschlaege(anfang: String, konzept: String, n := 6) -> Array:
	_laden()
	var a := _norm(anfang)
	var passend := []
	var eigen := []  # begins like the typed text in the game's language
	var andere := []  # only in the other language
	var en := _englisch()
	for i in _eintraege.size():
		var e: Array = _eintraege[i]
		var hier := a == "" or _norm(e[1] if en else e[0]).begins_with(a)
		if not hier and not _norm(e[0] if en else e[1]).begins_with(a):
			continue
		if konzept != "" and e[3] == konzept:
			passend.append(i)
		elif a != "":
			(eigen if hier else andere).append(i)
	return (passend + eigen + andere).slice(0, n)


## The concept a list word stands for ("" if none).
static func konzept(schl: String) -> String:
	_laden()
	return _eintraege[_schluessel[schl]][3] if _schluessel.has(schl) else ""


static func kat_konzept(k: int) -> String:
	if k >= C.SCHAU_AB: return C.SCHAU[k - C.SCHAU_AB] if k - C.SCHAU_AB < C.SCHAU.size() else ""
	return C.KAT_NAMEN[k] if k >= 0 and k < C.KAT_NAMEN.size() else ""


static func akt_konzept(a: int) -> String:
	return C.AKT_NAMEN[a] if a >= 0 and a < C.AKT_NAMEN.size() else ""
