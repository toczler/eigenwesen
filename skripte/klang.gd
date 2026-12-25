extends Node2D
## Sounds and songs, all synthesized in code at start-up (no audio files).
## World sounds are positional (AudioStreamPlayer2D, heard around the camera); the songs are a
## small sequencer over a plucked tone in D major pentatonic that follows the time of day.
## Call through the static helpers, e.g. `Klang.ton("glocke", position)`; they do nothing when
## no instance exists (tests, headless runs).
const C = preload("res://skripte/konst.gd")
const Sinne = preload("res://skripte/sinne.gd")
const S = preload("res://skripte/stimmung.gd")
const Tageslicht = preload("res://skripte/tageslicht.gd")

const RATE := 22050
const EINSTELLUNGEN := "user://einstellungen.cfg"
## D major pentatonic, semitones above D4 for scale steps 0..4; other steps wrap by octave.
const PENTA := [0, 2, 4, 7, 9]
const D4 := 293.66

## Original tunes: [scale step, beats]; step -99 = rest; `akkorde` = one chord per bar of four beats.
## Two per part of the day, taken in turn. Melodies stay pentatonic, the chords add colour below.
const LIEDER := {
	"Tag": {"bpm": 96.0, "akkorde": ["D", "Bm", "D", "G", "D", "Bm", "A", "D"], "noten": [[2, 1], [3, 1], [4, 1], [3, 1], [2, 1], [1, 1], [0, 2], [2, 1], [3, 1], [4, 1], [5, 1], [4, 3], [-99, 1],
		[5, 1], [4, 1], [3, 1], [2, 1], [3, 1], [2, 1], [1, 1], [0, 1], [1, 1], [2, 1], [0, 2], [-99, 4]]},
	"Tag2": {"bpm": 104.0, "akkorde": ["Bm", "D", "A", "D", "Bm", "G", "A", "D"], "noten": [[4, 1], [5, 1], [4, 1], [2, 1], [3, 2], [2, 2], [1, 1], [2, 1], [3, 1], [1, 1], [2, 3], [-99, 1],
		[4, 1], [5, 1], [7, 1], [5, 1], [4, 2], [3, 2], [2, 1], [1, 1], [0, 1], [1, 1], [0, 4]]},
	"Abend": {"bpm": 74.0, "akkorde": ["Bm", "D", "Bm", "A", "G", "D", "G", "D"], "noten": [[4, 2], [3, 1], [2, 1], [3, 3], [1, 1], [2, 2], [1, 1], [0, 1], [1, 4],
		[0, 1], [1, 1], [2, 1], [4, 1], [3, 2], [2, 2], [1, 1], [0, 1], [-1, 1], [0, 1], [-99, 4]]},
	"Abend2": {"bpm": 68.0, "akkorde": ["D", "G", "A", "Bm", "A", "D", "G", "D"], "noten": [[2, 3], [3, 1], [4, 2], [3, 2], [2, 2], [1, 2], [0, 4],
		[1, 3], [2, 1], [3, 2], [1, 2], [0, 1], [-1, 1], [0, 2], [-99, 4]]},
	"Nacht": {"bpm": 56.0, "akkorde": ["D", "A", "G", "D", "D", "Bm", "G", "D"], "noten": [[0, 3], [2, 1], [1, 4], [-1, 2], [0, 2], [-99, 4],
		[2, 2], [1, 2], [0, 3], [-2, 1], [-1, 4], [-99, 4]]},
	"Nacht2": {"bpm": 52.0, "akkorde": ["Bm", "D", "Bm", "A", "G", "D", "D", "D"], "noten": [[4, 2], [2, 2], [3, 4], [2, 2], [0, 2], [1, 4],
		[-1, 3], [0, 1], [2, 2], [1, 2], [0, 4], [-99, 4]]},
	"Morgen": {"bpm": 84.0, "akkorde": ["D", "G", "G", "D", "Bm", "D", "D"], "noten": [[0, 1], [1, 1], [2, 1], [3, 1], [4, 2], [5, 2], [6, 1], [5, 1], [4, 2], [3, 4],
		[4, 1], [3, 1], [2, 1], [1, 1], [2, 2], [0, 2], [-99, 4]]},
	"Morgen2": {"bpm": 90.0, "akkorde": ["D", "G", "Bm", "D", "G", "A", "D", "D"], "noten": [[0, 1], [2, 1], [3, 1], [2, 1], [4, 3], [3, 1], [5, 1], [4, 1], [3, 1], [2, 1], [3, 4],
		[4, 1], [3, 1], [2, 1], [0, 1], [1, 2], [2, 2], [0, 4], [-99, 4]]},
}
## Chord tones in semitones from D4: the bass note, then the broken chord above it.
const AKKORDE := {"D": [-12, -5, 0, 4], "Bm": [-15, -3, 0, 4], "G": [-7, -5, -1, 2], "A": [-17, -5, -1, 2]}

static var ich: Node2D = null

var spiel: Node
var proben := {}  # name -> AudioStreamWAV
var welt_spieler: Array[AudioStreamPlayer2D] = []
var musik_spieler: Array[AudioStreamPlayer] = []
var naechster_spieler := 0
var naechster_musik := 0
var zuletzt := {}  # name -> real time of the last start, to thin out bursts at high game speed
var musik_lautst := 0.6
var klang_lautst := 0.8
var _uhr := 0.0

# sequencer state
var _lied: Dictionary = {}
var _lied_name := ""
var _note := 0
var _durchgang := 0
var _bis_note := 0.0
var _stille := 6.0  # first song after a few seconds
var _summ_pause := 45.0
var _summ: Array = []  # pending hummed notes: [time, pitch, creature]
var koerbe: Array = []  # the hum of the two skeps
var _plan: Array = []  # pending music notes: [time, sample, semitones, volume, length or 0]
var _takt := 0.0  # beats since the song started, for the chords
# 13.12.2026 ambience: wind and crickets follow the time of day, birds call now and then by day,
# fires crackle and the pond laps where they are
var umgebung := {}  # name -> AudioStreamPlayer (loops)
var feuer := {}  # hearth node -> AudioStreamPlayer2D
var teich: AudioStreamPlayer2D
var _vogel_in := 5.0
var _feuer_takt := 0.0


# ---------------------------------------------------------------- public helpers

static func ton(name: String, wo: Vector2, hoehe := 1.0, lautst := 1.0) -> void:
	Sinne.geraeusch(name, wo)
	if ich != null and is_instance_valid(ich):
		ich._spiele(name, wo, hoehe, lautst)


## A short coo when a creature speaks; pitch follows its size.
static func stimme(w: Node2D) -> void:
	if ich == null or not is_instance_valid(ich) or not S.im_bild(w, 120.0): return
	var g: float = w.groesse() if w.has_method("groesse") else 1.0
	var frage := randf() < 0.3
	ich._spiele("frage" if frage else "stimme", w.position + Vector2(0, -20), clampf(1.25 / maxf(g, 0.4), 0.7, 1.9) * randf_range(0.94, 1.06), 0.55)


# ---------------------------------------------------------------- set-up

func _ready() -> void:
	ich = self
	_busse()
	_laden()
	_proben()
	for i in 10:
		var p := AudioStreamPlayer2D.new()
		p.bus = "Klang"
		p.max_distance = 1500.0
		p.attenuation = 1.6
		add_child(p)
		welt_spieler.append(p)
	for i in 18:  # melody, chords and bass overlap; eight voices cut ringing notes off
		var p := AudioStreamPlayer.new()
		p.bus = "Musik"
		add_child(p)
		musik_spieler.append(p)
	for name in ["wind", "grillen", "regen"]:
		var p := AudioStreamPlayer.new()
		p.bus = "Klang"
		p.stream = proben[name]
		p.volume_db = -60.0
		add_child(p)
		umgebung[name] = p
	teich = AudioStreamPlayer2D.new()
	teich.bus = "Klang"
	teich.stream = proben["teich"]
	teich.max_distance = 700.0
	teich.attenuation = 2.0
	teich.volume_db = linear_to_db(0.35)
	add_child(teich)
	for i in 2:
		var p := AudioStreamPlayer2D.new()
		p.bus = "Klang"
		p.stream = proben["bienen"]
		p.max_distance = 420.0
		p.attenuation = 2.0
		p.volume_db = -60.0
		add_child(p)
		koerbe.append(p)


func _exit_tree() -> void:
	if ich == self: ich = null


func _busse() -> void:
	for name in ["Musik", "Klang"]:
		if AudioServer.get_bus_index(name) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, name)
			AudioServer.set_bus_send(i, "Master")
	var hall := AudioEffectReverb.new()  # a little room, so the bell and the songs are not dry
	hall.room_size = 0.55
	hall.wet = 0.18
	hall.dry = 0.9
	var m := AudioServer.get_bus_index("Musik")
	if AudioServer.get_bus_effect_count(m) == 0: AudioServer.add_bus_effect(m, hall)
	var k := AudioServer.get_bus_index("Klang")
	if AudioServer.get_bus_effect_count(k) == 0: AudioServer.add_bus_effect(k, hall.duplicate())


func setze_lautstaerke(musik: float, klaenge: float, sichern := true) -> void:
	musik_lautst = clampf(musik, 0.0, 1.0)
	klang_lautst = clampf(klaenge, 0.0, 1.0)
	_bus_pegel("Musik", musik_lautst * 0.55)
	_bus_pegel("Klang", klang_lautst)
	if sichern and spiel and spiel.speichern_an:
		var cfg := ConfigFile.new()
		cfg.load(EINSTELLUNGEN)
		cfg.set_value("ton", "musik", musik_lautst)
		cfg.set_value("ton", "klang", klang_lautst)
		cfg.save(EINSTELLUNGEN)


func _bus_pegel(name: String, linear: float) -> void:
	var i := AudioServer.get_bus_index(name)
	AudioServer.set_bus_mute(i, linear <= 0.001)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(linear, 0.001)))


func _laden() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(EINSTELLUNGEN) == OK:
		musik_lautst = float(cfg.get_value("ton", "musik", musik_lautst))
		klang_lautst = float(cfg.get_value("ton", "klang", klang_lautst))
	setze_lautstaerke(musik_lautst, klang_lautst, false)


# ---------------------------------------------------------------- playback

func _spiele(name: String, wo: Vector2, hoehe: float, lautst: float) -> void:
	if not proben.has(name) or klang_lautst <= 0.0: return
	var jetzt := Time.get_ticks_msec() / 1000.0
	if jetzt - float(zuletzt.get(name, -9.0)) < 0.07: return  # fast-forward bursts
	zuletzt[name] = jetzt
	var p := welt_spieler[naechster_spieler]
	naechster_spieler = (naechster_spieler + 1) % welt_spieler.size()
	p.stream = proben[name]
	p.position = wo
	p.pitch_scale = hoehe
	p.volume_db = linear_to_db(maxf(lautst, 0.001))
	p.play()


## `halbtoene` from D4. The samples are tuned to A4: without that factor the songs sounded in A,
## a fifth above the creatures humming along (25.12.2026). `laenge` > 0 fades a held note out.
func _musik(name: String, halbtoene: float, lautst: float, laenge := 0.0) -> void:
	var p := musik_spieler[naechster_musik]
	naechster_musik = (naechster_musik + 1) % musik_spieler.size()
	if p.has_meta("blende") and is_instance_valid(p.get_meta("blende")): p.get_meta("blende").kill()
	p.stream = proben[name]
	p.pitch_scale = pow(2.0, halbtoene / 12.0) * D4 / 440.0
	p.volume_db = linear_to_db(maxf(lautst, 0.001))
	p.play()
	if laenge > 0.0:
		var blende := create_tween()
		blende.tween_interval(laenge)
		blende.tween_property(p, "volume_db", -60.0, 0.35)
		blende.tween_callback(p.stop)
		p.set_meta("blende", blende)


static func halbtoene(stufe: int) -> int:
	var okt := floori(stufe / 5.0)
	return PENTA[stufe - okt * 5] + okt * 12


func _process(delta: float) -> void:
	_uhr += delta
	_summen_spielen()
	_plan_spielen()
	_umgebung(delta)
	if musik_lautst <= 0.0 or spiel == null: return
	if _lied.is_empty():
		_stille -= delta
		if _stille <= 0.0: _lied_waehlen()
		return
	_bis_note -= delta
	while _bis_note <= 0.0 and not _lied.is_empty():
		_note_spielen()
	_summen_planen(delta)


## 25.12.2026: crickets are a quiet accent now. They sing for a while, then the night is still
## again; rain and frost silence them.
func _grillenchor(nacht: float) -> float:
	if nacht < 0.5 or spiel.kaelte > 0.15 or (spiel.wetter and spiel.wetter.staerke() > 0.1): return 0.0
	return 0.085 * nacht * smoothstep(0.35, 0.8, sin(Time.get_ticks_msec() / 1000.0 * TAU / 75.0))


func _umgebung(delta: float) -> void:
	if spiel == null or spiel.welt == null: return
	var nacht := Tageslicht.nacht(spiel.zeit)
	var ziele := {"wind": lerpf(0.22, 0.12, nacht), "grillen": _grillenchor(nacht), "regen": spiel.wetter.staerke() * 0.42 if spiel.wetter else 0.0}
	for name in umgebung:
		var p: AudioStreamPlayer = umgebung[name]
		if not p.playing: p.play(randf() * 3.0)
		p.volume_db = move_toward(p.volume_db, linear_to_db(maxf(float(ziele[name]), 0.001)), delta * 20.0)
	if not teich.playing:
		teich.position = Vector2((spiel.welt.TEICH_A + spiel.welt.TEICH_B) * 0.5, spiel.welt.boden_y(spiel.welt.TEICH_A) + 10.0)
		teich.play()
	for i in mini(koerbe.size(), spiel.bienen.stoecke.size() if spiel.bienen else 0):
		var p: AudioStreamPlayer2D = koerbe[i]
		p.position = spiel.bienen.tor(spiel.bienen.stoecke[i])
		if not p.playing: p.play(i * 1.3)
		p.volume_db = move_toward(p.volume_db, linear_to_db(maxf(0.22 * spiel.bienen.flugwetter(), 0.001)), delta * 20.0)
	# birds by day, from a bush or the tree near the camera
	_vogel_in -= delta
	if _vogel_in <= 0.0:
		_vogel_in = randf_range(4.0, 13.0)
		if nacht < 0.3 and not spiel.pause and float(ziele["regen"]) < 0.05:
			var orte: Array = [Vector2(spiel.welt.BAUM_X, spiel.welt.boden_y(spiel.welt.BAUM_X) - 120.0)]
			for pf in spiel.pflanzen: orte.append(pf.position + Vector2(0, -30))
			var mitte: Vector2 = spiel.kamera.get_screen_center_position()
			orte = orte.filter(func(o): return absf(o.x - mitte.x) < 900.0)
			if not orte.is_empty():
				var wo: Vector2 = orte.pick_random()
				zuletzt.erase("vogel")
				_spiele("vogel", wo, randf_range(0.85, 1.25), 0.35)
				if randf() < 0.5:  # an answer from elsewhere
					_summ_vogel.append([_uhr + randf_range(0.6, 1.4), orte.pick_random()])
	var i := 0
	while i < _summ_vogel.size():
		if _uhr >= float(_summ_vogel[i][0]):
			zuletzt.erase("vogel")
			_spiele("vogel", _summ_vogel[i][1], randf_range(0.9, 1.3), 0.28)
			_summ_vogel.remove_at(i)
		else: i += 1
	# crackling hearths
	_feuer_takt -= delta
	if _feuer_takt <= 0.0:
		_feuer_takt = 0.5
		for m in spiel.moebel:
			if m.kat != C.K_HERD: continue
			var brennt: bool = m.aktiv and m.brennstoff > 0
			if brennt and not feuer.has(m):
				var p := AudioStreamPlayer2D.new()
				p.bus = "Klang"
				p.stream = proben["feuer"]
				p.max_distance = 650.0
				p.attenuation = 2.0
				p.volume_db = linear_to_db(0.45)
				p.position = m.position + Vector2(0, -20)
				add_child(p)
				p.play(randf() * 3.0)
				feuer[m] = p
			elif not brennt and feuer.has(m):
				feuer[m].queue_free()
				feuer.erase(m)
		for m in feuer.keys():
			if not is_instance_valid(m):
				feuer[m].queue_free()
				feuer.erase(m)


var _summ_vogel: Array = []


var _zweites := false  # the two songs of a part of the day take turns

func _lied_waehlen() -> void:
	_lied_name = Tageslicht.phase_name(spiel.zeit)
	_zweites = not _zweites
	if not _zweites: _lied_name += "2"
	_lied = LIEDER[_lied_name]
	_note = 0
	_takt = 0.0
	_durchgang = 0
	_bis_note = 0.0


## Plucked melody first, then a flute takes it over; a broken chord and a bass note carry each bar.
func _note_spielen() -> void:
	var noten: Array = _lied.noten
	var schlag := 60.0 / float(_lied.bpm)
	var n: Array = noten[_note]
	var stufe: int = n[0]
	if is_zero_approx(fmod(_takt, 4.0)): _begleitung(int(_takt / 4.0), schlag)
	if stufe != -99:
		var betont := 1.0 if is_zero_approx(fmod(_takt, 2.0)) else 0.85
		if _durchgang == 0:
			_musik("zupf", halbtoene(stufe), randf_range(0.52, 0.6) * betont)
		else:
			_musik("floete", halbtoene(stufe), randf_range(0.36, 0.42) * betont, schlag * float(n[1]) * 0.92)
			if n[1] >= 2 and randf() < 0.4:  # an answering grace note from the plucked voice
				_plan.append([_uhr + schlag, "zupf", halbtoene(stufe + 1), 0.26, 0.0])
	_bis_note += schlag * float(n[1])
	_takt += float(n[1])
	_note += 1
	if _note >= noten.size():
		_note = 0
		_takt = 0.0
		_durchgang += 1
		if _durchgang >= 2:
			_musik("zupf", AKKORDE["D"][0], 0.4)
			_lied = {}
			_stille = randf_range(25.0, 55.0)


func _begleitung(takt: int, schlag: float) -> void:
	var akkorde: Array = _lied.akkorde
	var toene: Array = AKKORDE[akkorde[takt % akkorde.size()]]
	_musik("zupf", toene[0], 0.42)
	# calm songs leave more room between the chord notes
	var muster: Array = [[1.0, 1], [2.0, 2], [3.0, 3]] if float(_lied.bpm) > 70.0 else [[1.0, 1], [2.5, 3]]
	for m in muster:
		_plan.append([_uhr + schlag * float(m[0]) + randf_range(0.0, 0.012), "zupf", toene[m[1]], randf_range(0.17, 0.23), 0.0])


func _plan_spielen() -> void:
	var i := 0
	while i < _plan.size():
		var p: Array = _plan[i]
		if _uhr >= float(p[0]):
			_musik(p[1], p[2], p[3], p[4])
			_plan.remove_at(i)
		else: i += 1


## Now and then a contented creature on screen hums the start of the current song.
func _summen_planen(delta: float) -> void:
	_summ_pause -= delta
	if _summ_pause > 0.0: return
	_summ_pause = randf_range(40.0, 90.0)
	var kandidaten := []
	for w in spiel.alle_wesen:
		if w.tot or w.aktion == C.A_RUHEN or not S.im_bild(w, 0.0): continue
		if float(w.stoffe[C.GLUECK]) > 0.15 or float(w.triebe[C.LANGEWEILE]) < 0.3:
			kandidaten.append(w)
	if kandidaten.is_empty(): return
	var w: Node2D = kandidaten.pick_random()
	var okt := 12 if w.groesse() < 0.8 else 0
	var t := _uhr + 0.3
	var noten: Array = _lied.noten
	var schlag := 60.0 / float(_lied.bpm)
	for i in mini(6, noten.size()):
		var n: Array = noten[(_note + i) % noten.size()]
		if n[0] != -99: _summ.append([t, halbtoene(n[0]) + okt, w])
		t += schlag * float(n[1])
	w._sagen("~ ♪ ~")


func _summen_spielen() -> void:
	var i := 0
	while i < _summ.size():
		var s: Array = _summ[i]
		if _uhr >= float(s[0]):
			var wer = s[2]
			if is_instance_valid(wer) and not wer.tot:
				_spiele_frei("summen", wer.position + Vector2(0, -24), pow(2.0, float(s[1]) / 12.0) * D4 / 440.0, 0.5)
			_summ.remove_at(i)
		else:
			i += 1


func _spiele_frei(name: String, wo: Vector2, hoehe: float, lautst: float) -> void:
	zuletzt.erase(name)  # hummed notes follow each other closely on purpose
	_spiele(name, wo, hoehe, lautst)


# ---------------------------------------------------------------- synthesis

func _proben() -> void:
	proben["glocke"] = _glocke()
	proben["trommel"] = _trommel()
	proben["hacken"] = _hacken()
	proben["tock"] = _tock()
	proben["tropfen"] = _tropfen()
	proben["kugel"] = _kugel()
	proben["zupf"] = _zupf()
	proben["floete"] = _floete()
	proben["regen"] = _regen()
	proben["bienen"] = _bienen()
	proben["eule"] = _eule()
	proben["falke"] = _falke()
	proben["stimme"] = _stimme(false)
	proben["frage"] = _stimme(true)
	proben["summen"] = _summ_ton()
	proben["grummel"] = _grummel()
	proben["wind"] = _wind()
	proben["grillen"] = _grillen()
	proben["feuer"] = _feuer()
	proben["teich"] = _teich()
	proben["vogel"] = _vogel()
	proben["schritt"] = _schritt()


func _wav(s: PackedFloat32Array) -> AudioStreamWAV:
	var n := s.size()
	for i in mini(22, n): s[i] *= float(i) / 22.0  # 1 ms in, 30 ms out: no clicks
	var aus := mini(int(0.03 * RATE), n)
	for i in aus: s[n - 1 - i] *= float(i) / aus
	var spitze := 0.001
	for v in s: spitze = maxf(spitze, absf(v))
	var f := 0.85 / spitze
	var d := PackedByteArray()
	d.resize(s.size() * 2)
	for i in s.size():
		d.encode_s16(i * 2, int(clampf(s[i] * f, -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = d
	return w


## Sum of decaying sine partials: [ratio, amplitude, decay seconds].
func _teiltoene(f0: float, teile: Array, dauer: float, anschlag := 0.004, rauschen := 0.0) -> PackedFloat32Array:
	var n := int(dauer * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	for t in teile:
		var w: float = TAU * f0 * float(t[0]) / RATE
		var a: float = t[1]
		var k := exp(-1.0 / (float(t[2]) * RATE))
		var ph := randf() * TAU
		for i in n:
			s[i] += sin(ph) * a
			ph += w
			a *= k
	var an := int(anschlag * RATE)
	for i in mini(an, n): s[i] *= float(i) / an
	if rauschen > 0.0:
		var e := rauschen
		var k := exp(-1.0 / (0.006 * RATE))
		for i in mini(n, 600):
			s[i] += randf_range(-1.0, 1.0) * e
			e *= k
	return s


func _glocke() -> AudioStreamWAV:
	# bronze bell: hum, prime, minor third (tierce), fifth, nominal and a few upper partials
	return _wav(_teiltoene(392.0, [[0.5, 0.45, 1.9], [1.0, 0.8, 1.3], [1.003, 0.4, 1.3], [1.19, 0.5, 0.95], [1.5, 0.3, 0.7],
		[2.0, 0.6, 0.6], [2.51, 0.22, 0.38], [2.66, 0.16, 0.3], [3.01, 0.13, 0.22], [4.1, 0.08, 0.12]], 3.4, 0.002, 0.25))


func _kugel() -> AudioStreamWAV:
	# sound ball: glassy chime with inharmonic overtones
	return _wav(_teiltoene(880.0, [[1.0, 1.0, 0.8], [2.76, 0.35, 0.3], [5.4, 0.14, 0.12]], 1.4, 0.002))


func _zupf() -> AudioStreamWAV:
	# the song instrument: a soft plucked tone around A4 (pitched per note)
	return _wav(_teiltoene(440.0, [[1.0, 1.0, 1.2], [2.0, 0.3, 0.5], [3.0, 0.1, 0.25], [4.02, 0.04, 0.12]], 2.2, 0.006))


## A soft wooden flute at A4: few overtones, a breath of noise, vibrato that sets in late.
func _floete() -> AudioStreamWAV:
	var n := int(4.4 * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var ph := 0.0
	var hauch := 0.0
	for i in n:
		var t := float(i) / RATE
		var vib := 0.006 * smoothstep(0.35, 0.9, t) * sin(TAU * 4.9 * t)
		ph += TAU * 440.0 * (1.0 + vib - 0.012 * exp(-t / 0.03)) / RATE
		hauch = lerpf(hauch, randf_range(-1.0, 1.0), 0.22)
		var huelle := smoothstep(0.0, 0.07, t) * (0.82 + 0.18 * exp(-t / 0.5)) * (1.0 - smoothstep(3.6, 4.4, t))
		s[i] = (sin(ph) + 0.16 * sin(ph * 2.0) + 0.07 * sin(ph * 3.0) + hauch * (0.05 + 0.18 * exp(-t / 0.04))) * huelle
	return _wav(s)


func _tock() -> AudioStreamWAV:
	# light tap of wood on stone / hammer on a nail
	return _wav(_teiltoene(1250.0, [[1.0, 0.8, 0.05], [2.47, 0.4, 0.025], [0.5, 0.3, 0.04]], 0.22, 0.001, 0.4))


func _trommel() -> AudioStreamWAV:
	var n := int(0.7 * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var ph := 0.0
	var tief := 0.0
	for i in n:
		var t := float(i) / RATE
		ph += TAU * (68.0 + 70.0 * exp(-t / 0.035)) / RATE
		tief = lerpf(tief, randf_range(-1.0, 1.0), 0.12)
		s[i] = sin(ph) * exp(-t / 0.3) + tief * 1.6 * exp(-t / 0.035)
	for i in 40: s[i] *= i / 40.0
	return _wav(s)


func _hacken() -> AudioStreamWAV:
	# an axe biting into wood: a dull thump with a short splintery crack
	var n := int(0.3 * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var ph := 0.0
	var tief := 0.0
	for i in n:
		var t := float(i) / RATE
		ph += TAU * (110.0 + 120.0 * exp(-t / 0.02)) / RATE
		tief = lerpf(tief, randf_range(-1.0, 1.0), 0.35)
		s[i] = sin(ph) * exp(-t / 0.07) + tief * 0.9 * exp(-t / 0.018)
	for i in 20: s[i] *= i / 20.0
	return _wav(s)


func _tropfen() -> AudioStreamWAV:
	# two water drops: quick upward sweeps
	var n := int(0.4 * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	for tropf in [[0.0, 1.0, 520.0], [0.13, 0.55, 700.0]]:
		var ph := 0.0
		var start := int(float(tropf[0]) * RATE)
		for i in range(start, n):
			var t := float(i - start) / RATE
			ph += TAU * (float(tropf[2]) + 1400.0 * minf(t / 0.05, 1.0)) / RATE
			s[i] += sin(ph) * float(tropf[1]) * exp(-t / 0.045) * minf(t / 0.002, 1.0)
	return _wav(s)


## A soft vowel-like coo; `frage` rises at the end.
func _stimme(frage: bool) -> AudioStreamWAV:
	var dauer := 0.3
	var n := int(dauer * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / n
		var kontur := (1.0 + 0.35 * t * t) if frage else (1.0 + 0.2 * sin(t * PI) - 0.15 * t)
		ph += TAU * 420.0 * kontur * (1.0 + 0.02 * sin(float(i) / RATE * TAU * 7.0)) / RATE
		var huelle := sin(t * PI) * (0.6 + 0.4 * sin(minf(t * 3.0, 1.0) * PI * 0.5))
		s[i] = (sin(ph) + 0.35 * sin(ph * 2.0) + 0.12 * sin(ph * 3.0)) * huelle
	return _wav(s)


## Hummed note at A4 (pitched per note), steady with a gentle vibrato.
func _summ_ton() -> AudioStreamWAV:
	var n := int(0.5 * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / n
		ph += TAU * 440.0 * (1.0 + 0.012 * sin(float(i) / RATE * TAU * 5.5)) / RATE
		s[i] = (sin(ph) + 0.25 * sin(ph * 2.0) + 0.06 * sin(ph * 3.0)) * minf(t * 8.0, 1.0) * minf((1.0 - t) * 4.0, 1.0)
	return _wav(s)


## Low rumbling growl when a Grummel arrives.
func _grummel() -> AudioStreamWAV:
	var n := int(1.4 * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var ph := 0.0
	var tief := 0.0
	for i in n:
		var t := float(i) / RATE
		ph += TAU * (62.0 - 10.0 * t + 4.0 * sin(t * TAU * 3.0)) / RATE
		tief = lerpf(tief, randf_range(-1.0, 1.0), 0.05)
		var huelle := minf(t / 0.25, 1.0) * minf((1.4 - t) / 0.5, 1.0) * (0.75 + 0.25 * sin(t * TAU * 9.0))
		s[i] = (sin(ph) + 0.5 * sin(ph * 2.0) + 0.3 * sin(ph * 3.0) + tief * 1.5) * huelle
	return _wav(s)


# ---------------------------------------------------------------- ambience (13.12.2026)

## Seamless loop: the last `ueber` seconds are blended into the start, then cut off.
func _schleife(s: PackedFloat32Array, ueber: float) -> AudioStreamWAV:
	var u := int(ueber * RATE)
	var n := s.size() - u
	for i in u:
		var t := float(i) / u
		s[i] = s[i] * t + s[n + i] * (1.0 - t)
	s.resize(n)
	var spitze := 0.001
	for v in s: spitze = maxf(spitze, absf(v))
	var d := PackedByteArray()
	d.resize(n * 2)
	for i in n: d.encode_s16(i * 2, int(clampf(s[i] * 0.85 / spitze, -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = d
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	return w


## Soft wind: low-passed noise with slowly wandering brightness and strength.
func _wind() -> AudioStreamWAV:
	var n := int(8.6 * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var a := 0.0
	var b := 0.0
	for i in n:
		var t := float(i) / RATE
		var hell := 0.012 + 0.01 * (0.5 + 0.5 * sin(t * 0.9) * sin(t * 0.37 + 1.0))
		a = lerpf(a, randf_range(-1.0, 1.0), hell)
		b = lerpf(b, a, 0.08)
		s[i] = b * (0.55 + 0.45 * sin(t * 0.61 + 0.4) * sin(t * 0.23))
	return _schleife(s, 0.6)


## Tawny call: a long "hoo", a pause, then a short stammer into a trembling end.
func _eule() -> AudioStreamWAV:
	var s := PackedFloat32Array()
	s.resize(int(2.7 * RATE))
	for ruf in [[0.0, 0.55, 0.0], [1.15, 0.12, 0.0], [1.42, 1.0, 1.0]]:
		var n := int(float(ruf[1]) * RATE)
		var ph := 0.0
		for i in n:
			var t := float(i) / RATE
			var u := float(i) / n
			ph += TAU * (372.0 + 26.0 * sin(PI * u)) / RATE
			var laut := sin(PI * minf(1.0, u * 1.15 + 0.02)) * (1.0 - 0.45 * float(ruf[2]) * (0.5 + 0.5 * sin(TAU * 11.0 * t)))
			s[int(float(ruf[0]) * RATE) + i] += (sin(ph) + 0.12 * sin(ph * 2.0) + randf_range(-0.03, 0.03)) * maxf(0.0, laut)
	return _wav(s)


## A few thin falling cries.
func _falke() -> AudioStreamWAV:
	var s := PackedFloat32Array()
	s.resize(int(1.5 * RATE))
	for k in 4:
		var n := int(0.24 * RATE)
		var ph := 0.0
		for i in n:
			var u := float(i) / n
			ph += TAU * (2350.0 - 620.0 * u + 60.0 * sin(TAU * 38.0 * u * 0.24)) / RATE
			s[int(k * 0.31 * RATE) + i] += (sin(ph) + 0.3 * sin(ph * 2.0)) * sin(PI * pow(u, 0.6)) * (0.7 + 0.1 * k)
	return _wav(s)


## A skep from outside: several low wing tones that drift against each other.
func _bienen() -> AudioStreamWAV:
	var n := int(4.0 * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	for k in 5:
		var ph := randf() * TAU
		var f := 196.0 + k * 11.0
		for i in n:
			var t := float(i) / RATE
			ph += TAU * f * (1.0 + 0.025 * sin(TAU * (0.4 + k * 0.17) * t + k)) / RATE
			s[i] += (sin(ph) + 0.4 * sin(ph * 2.0) + 0.15 * sin(ph * 3.0)) * (0.6 + 0.4 * sin(TAU * (0.23 + k * 0.11) * t + k * 2.0))
	return _schleife(s, 0.6)


## Rain on leaves: a soft rush with many small separate drops.
func _regen() -> AudioStreamWAV:
	var n := int(5.0 * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var a := 0.0
	var b := 0.0
	for i in n:
		var r := randf_range(-1.0, 1.0)
		a = lerpf(a, r, 0.30)
		b = lerpf(b, r, 0.03)
		s[i] = (a - b) * 0.34
	for k in 260:
		var start := randi_range(0, n - 500)
		var f0 := randf_range(900.0, 2600.0)
		var laut := randf_range(0.08, 0.4)
		var ph := 0.0
		for j in 420:
			ph += TAU * f0 * (1.0 + j * 0.0006) / RATE
			s[start + j] += sin(ph) * laut * exp(-j / 90.0) * minf(j / 12.0, 1.0)
	return _schleife(s, 0.5)


## A cricket close by and a fainter one far off; a few chirps, then a pause.
func _grillen() -> AudioStreamWAV:
	var n := int(6.4 * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	for g in [[3500.0, 0.62, 1.0, 0.2, 3.0], [3150.0, 0.8, 0.35, 3.4, 5.6]]:
		var t0: float = g[3]
		while t0 < float(g[4]):
			for puls in 3:
				var start := int((t0 + puls * 0.035) * RATE)
				for k in int(0.018 * RATE):
					if start + k >= n: break
					var t := float(k) / RATE
					s[start + k] += sin(TAU * float(g[0]) * t) * sin(PI * t / 0.018) * float(g[2])
			t0 += float(g[1]) * randf_range(0.9, 1.1)
	return _schleife(s, 0.3)


## A small fire: a low rustle with random crackles.
func _feuer() -> AudioStreamWAV:
	var n := int(4.5 * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var a := 0.0
	for i in n:
		a = lerpf(a, randf_range(-1.0, 1.0), 0.03)
		s[i] = a * 1.1
	for k in 55:
		var start := randi_range(0, n - 400)
		var laut := randf_range(0.3, 1.0) * (2.0 if randf() < 0.15 else 1.0)
		var z := randf_range(0.0015, 0.004)
		var knack := 0.0
		for j in 300:  # a woody snap, not a hiss
			knack = lerpf(knack, randf_range(-1.0, 1.0), 0.45)
			s[start + j] += knack * laut * 1.6 * exp(-float(j) / (z * RATE))
	return _schleife(s, 0.4)


## Water lapping at the pond edge: soft noise and small rising bubbles.
func _teich() -> AudioStreamWAV:
	var n := int(5.5 * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var a := 0.0
	for i in n:
		var t := float(i) / RATE
		a = lerpf(a, randf_range(-1.0, 1.0), 0.05)
		s[i] = a * 0.35 * (0.6 + 0.4 * sin(t * 1.7))
	for k in 16:
		var start := randi_range(0, n - 2000)
		var f0 := randf_range(380.0, 820.0)
		var ph := 0.0
		for j in 1800:
			var t := float(j) / RATE
			ph += TAU * f0 * (1.0 + t * 6.0) / RATE
			s[start + j] += sin(ph) * 0.35 * exp(-t / 0.025) * minf(t / 0.002, 1.0)
	return _schleife(s, 0.5)


## A short song phrase of a small bird: quick rising and falling sweeps.
func _vogel() -> AudioStreamWAV:
	var n := int(0.75 * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var t0 := 0.0
	for k in 4:
		var dauer := randf_range(0.05, 0.09)
		var von := randf_range(2600.0, 3400.0)
		var bis := von + randf_range(-900.0, 1100.0)
		var ph := 0.0
		var start := int(t0 * RATE)
		for j in int(dauer * RATE):
			if start + j >= n: break
			var t := float(j) / (dauer * RATE)
			ph += TAU * lerpf(von, bis, t) / RATE
			s[start + j] += sin(ph) * sin(PI * t)
		t0 += dauer + randf_range(0.03, 0.09)
	return _wav(s)


## A soft footfall.
func _schritt() -> AudioStreamWAV:
	var n := int(0.12 * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var a := 0.0
	var ph := 0.0
	for i in n:
		var t := float(i) / RATE
		a = lerpf(a, randf_range(-1.0, 1.0), 0.06)
		ph += TAU * 85.0 / RATE
		s[i] = (a * 0.8 + sin(ph) * 0.7) * exp(-t / 0.025)
	return _wav(s)
