# Eigenwesen (Kurzfassung)

Ein kleines Künstliches-Leben-Spiel mit Godot 4. Auf zwei schwebenden Inseln mit einem großen Haus (Herdraum, Ruhesaal,
Werkstube, Leiterschächte) leben Wesen mit Trieben, Körperchemie, Genen und einem lernenden Gehirn; im Hain wachsen
Beerenbüsche und leben Wühler. Man steuert es nicht direkt, sondern streichelt (Linksklick), klapst (Rechtsklick) und gibt ihm Dinge.
Die Welt nutzt warme Papierlasuren, Sepiakonturen, weiche organische Formen und verwitterten Stein; feine Linien werden ohne Pixelraster gezeichnet.
Die Wesen haben einen birnenförmigen Körper mit hellem Bauch, einen großen Kopf mit runden Augen, zwei Blattohren und einen kleinen Blatttrieb, der im Alter herbstlich wird. Hautfarbe, Größe, Ohrenform und Flecken sind erblich.
Taste B zeigt das Gehirn, K den Körper (Chemie, Gene), T den Stammbaum. Ausführliche Beschreibung auf Englisch: [README.md](README.md).

Verwitterte Leitern mit abgetretenen Holzsprossen, Eisenbändern, Steinlaibungen und kleinen Kerzennischen verbinden die Stockwerke. Beim Klettern greifen Hände und Füße abwechselnd auf die Sprossen.

Der Grummel ist ein schwerer, gekrümmter Aasfresser mit tiefem Gesicht und langen Greifarmen. Wesen äußern sich mit rauen Lauten und knappen Sätzen wie „Es zehrt.“ oder „Nicht näher.“, der Grummel mit „Meins.“ und „WEG.“. Selbst beigebrachte Wörter bleiben unverändert und werden weitergelernt; angeborene Rufe schenken kein zusätzliches Vokabular.

Die Nahrung besteht aus faserigen Fruchtkapseln, dunklen runzeligen Beeren, ledrigen Lamellenpilzen und Heilkraut. Nachwuchs liegt zusammengerollt und schlafend in einer durchscheinenden Fruchtblase (englisch „Translucent birth sac“). Die weiche Membran bewegt sich leicht, bevor das Junge seinen ersten Atemzug nimmt. „Neue Fruchtblase“ fügt Nachwuchs mit zufälligen Genen hinzu; die Wärmelampe beschleunigt die Entwicklung.

Die Karte reicht jetzt rund 2.000 Weltpixel weiter nach Osten: eine Zisterne mit Steinübergang und eine verfallene Zuflucht
mit Vorräten und Ruhestatt. Das Haus ist breiter und besitzt drei Liegen, Herd, Waschbecken, Vorratsschrank, Werkbank und Glocke.
Wesen können ihre Nutzung lernen: Nahrung nehmen, an Wärme ruhen, Gift abwaschen, Klangkugeln fertigen und gegen Einsamkeit läuten.
Möbel anklicken, um selbst einzugreifen; beim Zeigen erscheint ein Hinweis. Alte Namen/Befehle bleiben gültig.

Esc öffnet das pausierende Menü mit Fortsetzen, Speichern/Laden, Sprache, Musik- und Klanglautstärke, Nachwuchs, Neustart und Beenden.
Alle Klänge und Lieder entstehen im Code (Glocke, Trommel, Axt, Wasser, Klangkugel, Stimmen, acht eigene Lieder, je zwei für Tag, Abend, Nacht und Morgen, mit Akkorden, Bass und Flöte); zufriedene Wesen summen manchmal mit. Wind, Vögel, Grillen, knisternde Herde, der Teich und Schritte bilden die Umgebung.
**Wörter beibringen:** Mit der Maus auf etwas zeigen und Enter drücken – ein gestrichelter Ring markiert das Ding, das getippte Wort wird sein Name für die Wesen in der Nähe, das nächste spricht es nach („Ap…?“, später „Apfel!“). Über dem Eingabefeld stehen Vorschläge aus einer eingebauten Liste von rund 1320 deutsch-englischen Wörtern (Tab ergänzt, Klick lehrt sofort). Listenwörter versteht ein Wesen in beiden Sprachen und spricht sie in der Spielsprache; eigene Namen gehen weiterhin. Streicheln gleich nach einem gesagten Wort lobt es, ein Klaps berichtigt es. Die Statustafel zeigt die bekannten Wörter.
„Orte“ springt mit der Kamera zu Hain, Haus, Zisterne oder Ruinen; F folgt wieder dem Wesen.
Alte Spielstände erhalten die neue Einrichtung und behalten ihr gelerntes Wissen.

Neu in v0.7: Aus zwei Bienenkörben fliegen tagsüber bei trockenem, mildem Wetter Bienen zu Büschen, Fruchtbäumen und Wiesenblumen. Beeren reifen dadurch etwas früher, und volle Waben tragen vier Bienen zu einem hungrigen Wesen im Freien oder vor die Haustür. Ein Klick auf den Korb schickt Honig zum ausgewählten Wesen. Dazu kommen Sonnenauf- und -untergang, ein Mond mit wechselnder Gestalt, Regen (gießt die Beete), Schnee bei Frost, Schmetterlinge und Glühwürmchen.

**Sternkunde:** In den Ruinen steht ein Teleskop. In klaren Nächten lernen die Wesen dort in zwölf Schritten Astronomie; wer daneben steht, lernt mit.

![Die zwölf Entdeckungen im Okular](docs/v0.7/astronomy-de.png)

**Lokale KI als Geist der Wesen (freiwillig):** Läuft [Ollama](https://ollama.com) auf demselben Rechner, lässt sich im Menü unter „KI-Geist“ ein Modell wählen. Es ist dann reihum jeweils ein Wesen und erfährt nur, was dieses sieht, hört, riecht, fühlt, schmeckt und selbst erlebt oder bei anderen beobachtet hat. Unbekannte Dinge kennt es nur vom Aussehen; Nutzen und Wörter muss es lernen. Hunger, Schreck und Erschöpfung behalten Vorrang. Taste **N** zeigt die Sinne. Das Spiel fragt Ollama nach den installierten Modellen; ist die Liste leer, hilft zum Beispiel `ollama pull qwen3:8b`. Neben der Uhr stehen Laden, Denken und Token pro Sekunde. Das Modell teilt sich die Grafikkarte mit dem Spiel: etwa 3 GB frei lassen, sonst ruckelt es. Ohne Ollama läuft alles andere wie gewohnt. Standardmäßig aus, nur lokale Adressen, nichts geht ins Netz.

Außerdem neu: Eichhörnchen, Eule, Falke und Fuchs.

Neu in v0.6.0: Wühler graben ihre Baue in Stufen (Gang, Nest, Vorratskammer, Hinterausgang – im Erdschnitt sichtbar), schlafen eingerollt und horten überzählige Früchte; Brückengeländer liegt vor den Wesen, Möbel bekommen Gelände-Sockel. Grummel kommt beim Neustart frühestens nach 15 Spielminuten und frisst mit eigener Animation. Klangkugeln fallen durch Leiterschächte. Wesen auswählen, Kugel mit links halten, dann rechts klicken: gezielter Wurf auf derselben Etage mit Flugbahn-Vorschau.

Seit v0.6.0: **24 weitere Tätigkeiten** mit Vorräten, Arbeitsanimationen und lernbaren Zielen. Holz fällen/spalten/nachlegen; Wasser schöpfen/filtern/abkochen/trinken; Tee brühen/trinken; Korn ernten/mahlen, Teig kneten/Brot backen/essen; Wurzeln ernten/Suppe kochen/essen; Kräuter ernten/Salbe herstellen/auftragen; Fasern schneiden/Tuch weben/Liegen flicken; Trommeln mit Wirkung auf Nachbarn. **W** bzw. **Handwerk** zeigt Vorräte, Rezepte und fehlende Zutaten. Wesen auswählen und **Beauftragen** wählen; es geht selbst zum Arbeitsplatz. Feuer verbraucht Brennholz, Pflanzen wachsen nach, Lager und Arbeitsfortschritt werden gespeichert. Gehirnansicht: Bild ↑/↓ blättert durch die Kategorien.

Alle 24 Tätigkeiten haben passende Körper-/Handbewegungen und Werkzeuge: Axtschwung, Seilziehen, Gießen, Rühren, Kneten, Weben, Nähen, Trinken und Trommeln. Animationsübersicht in der englischen README. Axtschneide zeigt zum Holz und dreht beim Schlag mit.

Bei akutem Hunger unterbrechen Wesen unwichtige Tätigkeiten und suchen sichere Nahrung in Sichtweite; Essen geht dann vor erschöpftem Einschlafen. Flucht bleibt vorrangig. Lange Arbeitsaufträge werden auch bei Erschöpfung unterbrochen; Teilfortschritt bleibt erhalten. Filterwasser braucht im Kessel nur 2 statt 8 Sekunden Feuerzeit; Filtern bleibt freiwillige Vorarbeit. Beendet Tee eine Erkältung, folgt die normale Immunitätszeit. Krüge kippen beim Gießen/Trinken, Wasser beginnt am Ausguss; Arbeitsplätze stoppen ihre Bewegung sofort bei fehlendem Arbeiter, Zutaten oder Feuer.

Vorbeigehende Wesen schieben Arbeitende und Schlafende nicht mehr von ihrem Platz; die Abstandsregel bremst laufende Wesen nicht mehr gegeneinander aus. Alle festen Möbel benötigen Kontakt auf derselben Etage. Ein leerer Herd spendet auch direkt nach dem Laden keine Wärme. Die englische README enthält GIF und MP4-Link der Tätigkeiten.

Verschwundene Ziele (etwa eine von einem anderen Wesen gegessene Frucht) werden sicher verworfen, damit das Wesen weiterhandelt und erneut Nahrung wählen kann. Dieselbe Frucht kann vor dem tatsächlichen Löschen nicht mehrfach gegessen werden.

Ist bei akutem Hunger keine Mahlzeit verfügbar, suchen Wesen nahe sichtbare Nahrungsquellen am Boden auf, statt weiter Freizeit- oder Arbeitsziele zu verfolgen. Nahrung muss weiterhin tatsächlich wachsen, erreicht und gegessen werden.

Neuer lokaler Feldbuch-Entwurf: warmes Papier, feine Sepiakonturen und Schraffuren. Wesen sammeln bis zu fünf nahe Früchte im sichtbaren Korb; der Vorrat hat fünf Plätze. Das Familienbuch lässt sich scrollen, behält feste Kartenabstände und zeigt per Klick die direkte Verwandtschaft; „Alle“ und „Neueste“ erleichtern die Übersicht.


Unveröffentlichter Stand: automatischer Tag-/Nachtzyklus über30Spielminuten mit Dämmerung,
Mondlicht und warmen Lampen-/Herdlichtern. Pause hält die Phase an; Laden stellt sie wieder her.
Möbel, Fruchtwurzeln, Grabsteine und ausgewachsene Büsche haben mehr Abstand.
