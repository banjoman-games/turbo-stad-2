class_name Winkels
extends RefCounted
## De winkels en het geld dat op straat ligt.

enum Soort {KLEDING, KAPPER, SPORTSCHOOL}
const BIJ_DE_DEUR := 1.8            ## zo dichtbij moet je staan om naar binnen te gaan (m)
const AANTAL_BRIEFJES := 70
const TERUG_NA := 240.0             ## een opgeraapt briefje ligt er na zoveel seconden weer
const MAX_CONDITIE := 5

class Winkel:
	var soort: Soort
	var naam: String
	var letter: String
	var kleur: Color
	var pos: Vector2                ## voor de deur

class Briefje:
	var pos: Vector2
	var hoogte: float
	var waarde: int
	var weg := 0.0                  ## > 0: opgeraapt, komt over zoveel seconden terug

var winkels: Array[Winkel] = []
var briefjes: Array[Briefje] = []
var stand := 0                      ## verandert als er een briefje bij komt of weggaat (voor de weergaven)
var _spel: Spel


func _init(spel: Spel) -> void:
	_spel = spel
	var g := spel.gebouwen
	var langs := g.bord_richting.orthogonal()
	var deur := g.bord_pos + g.bord_richting * 1.3
	_nieuw(Soort.KLEDING, "Broek op Maat", "K", Color(0.85, 0.3, 0.6), deur + langs * 7.5)
	_nieuw(Soort.KAPPER, "Knip en Weg", "H", Color(0.2, 0.6, 0.65), deur - langs * 7.5)
	# De sportschool zit in een flat, een eindje van het centrum.
	var beste: Gebouwen.Gebouw
	for f in g.gebouwen:
		if f.soort == Gebouwen.Soort.FLAT and f.vorm == Gebouwen.Vorm.BLOK and f != spel.politie.bureau:
			var fout := absf(f.pos.distance_to(g.winkelcentrum.pos) - 150.0)
			if beste == null or fout < absf(beste.pos.distance_to(g.winkelcentrum.pos) - 150.0):
				beste = f
	_nieuw(Soort.SPORTSCHOOL, "Bas Biceps Gym", "S", Color(0.9, 0.5, 0.1), spel.voordeur(beste))
	_leg_briefjes()


func _nieuw(soort: Soort, naam: String, letter: String, kleur: Color, pos: Vector2) -> void:
	var w := Winkel.new()
	w.soort = soort
	w.naam = naam
	w.letter = letter
	w.kleur = kleur
	w.pos = pos
	winkels.append(w)
	for a in _spel.wagenpark.rond(pos, 5.0):        # niet voor de deur parkeren
		_spel.wagenpark.verwijder(a)


## De winkel waar p voor de deur staat, of null.
func bij(p: Vector2) -> Winkel:
	for w in winkels:
		if w.pos.distance_to(p) < BIJ_DE_DEUR:
			return w
	return null


## Briefjes liggen naast de straat, op plekken waar je kunt komen.
func _leg_briefjes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 50
	for poging in 6000:
		if briefjes.size() >= AANTAL_BRIEFJES:
			return
		var p := Terrein.STAD_MIDDEN + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * (Terrein.STAD_STRAAL + 60.0)
		var d := _spel.wegen.afstand_tot_weg(p)
		if d < 1.5 or d > 25.0 or not _spel.gebouwen.vrij(p, 1.2):
			continue
		if not _spel.wagenpark.rond(p, 4.5).is_empty():
			continue                                # daar staat een auto geparkeerd
		var h := _spel.terrein.bereken(p.x, p.y)
		if h < 1.0 or _spel.natuur.botsing(p, 1.0, h) != Vector2.ZERO:
			continue
		if briefjes.any(func(b): return b.pos.distance_to(p) < 18.0):
			continue
		var b := Briefje.new()
		b.pos = p
		b.hoogte = h
		b.waarde = [5, 10, 10, 20, 50][rng.randi() % 5]
		briefjes.append(b)


func tik(dt: float) -> void:
	var p := _spel.speler_pos()
	var h := _spel.speler.hoogte if _spel.te_voet else _spel.auto.hoogte
	var bereik := 1.2 if _spel.te_voet else _spel.auto.lengte * 0.5 + 0.4
	for b in briefjes:
		if b.weg > 0.0:
			b.weg -= dt
			if b.weg <= 0.0:
				stand += 1
		elif _spel.bediening and b.pos.distance_squared_to(p) < bereik * bereik and absf(h - b.hoogte) < 2.0:
			b.weg = TERUG_NA
			stand += 1
			_spel.verdien(b.waarde, "gevonden")


static func training_prijs(conditie: int) -> int:
	return 50 * (conditie + 1)
