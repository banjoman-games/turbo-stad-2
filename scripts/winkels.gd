class_name Winkels
extends RefCounted
## De winkels en het geld dat op straat ligt.

enum Soort {KLEDING, KAPPER, SPORTSCHOOL, HUIS, AUTOZAAK, WERKPLAATS, VLIEGZAAK, BOTENZAAK, TICKETS, GADGETS, INBRAAK, MEUBELS, ASIEL, PIRAMIDE, TEMPEL}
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
	var id := ""                    ## alleen huizen: hieronder wordt je bezit bewaard
	var prijs := 0
	var garage := 0                 ## zoveel auto's passen er in de garage
	var parkeer: Array = []         ## [plek, hoek]: hier komen je voertuigen klaar te staan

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
	_maak_huizen()
	_nieuw(Soort.AUTOZAAK, "Blik op Wielen", "D", Color(0.8, 0.2, 0.15), spel.voordeur(_gebouw_bij(Vector2(745, 840), [Gebouwen.Soort.FLAT])))
	winkels[-1].parkeer = _zoek_parkeer(winkels[-1].pos, 4)
	var soorten := [Gebouwen.Soort.FLAT, Gebouwen.Soort.LOODS, Gebouwen.Soort.FABRIEK]
	for plek: Vector2 in [Vector2(520, 700), Vector2(1760, 1090)]:
		_nieuw(Soort.WERKPLAATS, "Sleutel & Zoon", "G", Color(0.85, 0.5, 0.1), spel.voordeur(_gebouw_bij(plek, soorten)))
	# Aan de straatkant van de terminal (buiten het hek), en op de kade. Eigen vliegtuigen, heli's en boten hebben daar hun plek.
	var a := Auto.Soort
	_nieuw(Soort.VLIEGZAAK, "Vleugels van Wim", "V", Color(0.1, 0.45, 0.55), Vliegveld.TERMINAL + Vector2(10.6, 12))
	winkels[-1].parkeer = [[Vector2(2226, 1052), PI, 0.0, [a.VLIEGTUIG]], [Vector2(2222, 945), PI, 0.0, [a.HELI]], [Vector2(2250, 1110), PI, 0.0, [a.HELI]]]
	_nieuw(Soort.BOTENZAAK, "Boten van Bonnie", "H", Color(0.1, 0.25, 0.5), Vector2(1821, 1398))
	var boten := winkels[-1]
	var s: Haven.Steiger = g.steigers[0]
	boten.parkeer = [[s.begin + Vector2(4.2, 14), PI * 0.5 - 0.35, 0.0, [a.BOOT]], [s.begin + Vector2(-4.2, 14), PI * 0.5 + 0.35, 0.0, [a.BOOT]]]
	_maak_balies()
	# Gekke Gerrit zit in de stad en op het vliegveld (handig, vlak voor je gaat springen).
	for deur_g: Vector2 in [spel.voordeur(_gebouw_bij(Vector2(700, 700), [Gebouwen.Soort.FLAT])), Vliegveld.TERMINAL + Vector2(10.6, 0)]:
		_nieuw(Soort.GADGETS, "Gekke Gerrits Gadgets", "X", Color(0.45, 0.2, 0.75), deur_g)
	_maak_inbraakhuizen()
	_nieuw(Soort.PIRAMIDE, "De piramide van Toetanjaap", "P", Piramide.KLEUR, Kamelenbaan.voor_de_poort())
	_nieuw(Soort.MEUBELS, "Shitea", "Å", Shitea.BLAUW, spel.voordeur(g.shitea.gebouw))


func _maak_balies() -> void:
	for land in VerreLanden.NAMEN.size():
		_nieuw(Soort.TICKETS, "Krappe Stoel Airlines", "V", Color(0.1, 0.45, 0.55), VerreLanden.balie(land))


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


## Het gebouw van zo'n soort dat het dichtst bij p staat. Elk gebouw krijgt hoogstens één winkel of huis.
func _gebouw_bij(p: Vector2, soorten: Array) -> Gebouwen.Gebouw:
	var beste: Gebouwen.Gebouw
	for g in _spel.gebouwen.gebouwen:
		if g.soort in soorten and g != _spel.politie.bureau and (beste == null or g.pos.distance_to(p) < beste.pos.distance_to(p)):
			if winkels.all(func(w): return w.pos.distance_to(g.pos) > g.lagen[0].maat.length() * 0.5 + 4.0):
				beste = g
	return beste


func _maak_huizen() -> void:
	var s := Gebouwen.Soort
	for h in [["flat", "Flatje Drie-hoog-achter", 169000, 1, Vector2(680, 830), [s.FLAT]],
			["rijtjeshuis", "Rijtjeshuis nummer 13", 315000, 2, Vector2(400, 760), [s.HUIS]],
			["villa", "Villa Vervelend", 1450000, 4, Vector2(850, 890), [s.HUIS]],
			["boerderij", "Boerderij De Lege Koe", 595000, 3, Vector2(1180, 800), [s.BOERDERIJ, s.HUIS]],
			["loods", "Loft in een loods", 425000, 3, Vector2(1840, 960), [s.LOODS]],
			["hut", "Strandhut Zand in je Broek", 95000, 0, Eilanden.PALMPJE + Vector2(0, -118), [s.VLIEGVELD]]]:
		_nieuw(Soort.HUIS, h[1], "W", Bezit.TE_KOOP_KLEUR, _spel.voordeur(_gebouw_bij(h[4], h[5])))
		var w := winkels[-1]
		w.id = h[0]
		w.prijs = h[2]
		w.garage = h[3]
		w.parkeer = _zoek_parkeer(w.pos, maxi(1, w.garage))


## Tien gewone huizen, verspreid over de stad, waar je kunt inbreken.
func _maak_inbraakhuizen() -> void:
	var kan := _spel.gebouwen.gebouwen.filter(func(g): return g.soort == Gebouwen.Soort.HUIS and g.deur != null and g != _spel.politie.bureau and Terrein.in_stad(g.pos))
	kan.sort_custom(func(a, b): return hash(a.pos) < hash(b.pos))
	var nr := 0
	for ruim: float in [110.0, 60.0]:                  # het liefst ver uit elkaar
		for g: Gebouwen.Gebouw in kan:
			if nr >= Inbraak.AANTAL:
				return
			var p := g.deur.pos + g.deur.naar * 1.1
			var ver := winkels.all(func(w): return w.pos.distance_to(p) > (ruim if w.soort == Soort.INBRAAK else 14.0))
			if not ver or _spel.natuur.botsing(p, 0.6, g.deur.hoogte) != Vector2.ZERO or not _spel.gebouwen.vrij(p, 0.5):
				continue
			_nieuw(Soort.INBRAAK, "familie " + Inbraak.NAMEN[nr], "I", Inbraak.KLEUR, p)
			winkels[-1].id = "inbraak%d" % nr
			nr += 1


## Vrije plekken langs de weg, zo dicht mogelijk bij de deur.
func _zoek_parkeer(deur: Vector2, aantal: int) -> Array:
	var kan := []
	for weg in _spel.wegen.wegen:
		for i in range(4, weg.punten.size() - 4, 2):
			if weg.punten[i].distance_squared_to(deur) > 6400.0:
				continue
			var voor := (weg.punten[i + 1] - weg.punten[i - 1]).normalized()
			for kant: float in [-1.0, 1.0]:
				var p := weg.punten[i] - voor.orthogonal() * kant * (weg.breedte * 0.5 + 1.5)
				kan.append([p, wrapf(voor.angle() + (0.0 if kant > 0.0 else PI), -PI, PI), p.distance_to(deur)])
	kan.sort_custom(func(a, b): return a[2] < b[2])
	var uit := []
	for k in kan:
		if uit.size() >= aantal:
			break
		if k[2] < 5.0 or uit.any(func(u): return u[0].distance_to(k[0]) < 6.5) or winkels.any(func(w): return w.pos.distance_to(k[0]) < 4.0):
			continue
		var past := true
		for d: float in [-2.4, 0.0, 2.4]:
			var q: Vector2 = k[0] + Vector2.from_angle(k[1]) * d
			past = past and _spel.wegen.afstand_tot_weg(q) > 0.9 and _spel.gebouwen.vrij(q, 1.2) \
					and _spel.natuur.botsing(q, 1.2, _spel.terrein.bereken(q.x, q.y)) == Vector2.ZERO
		if past:
			for a in _spel.wagenpark.rond(k[0], 6.0):
				_spel.wagenpark.verwijder(a)
			uit.append([k[0], k[1]])
	return uit


## De winkel waar p voor de deur staat, of null.
## h = de hoogte waarop je staat: Shitea heeft ook een deur op verdieping 2.
func bij(p: Vector2, h := -INF) -> Winkel:
	var brug := Shitea.bij_brugdeur(p, h)
	for w in winkels:
		if w.pos.distance_to(p) < BIJ_DE_DEUR or brug and w.soort == Soort.MEUBELS:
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


## 1250000 -> "€ 1.250.000"
static func euro(bedrag: int) -> String:
	var s := str(absi(bedrag))
	for i in range(s.length() - 3, 0, -3):
		s = s.insert(i, ".")
	return "€ " + ("-" if bedrag < 0 else "") + s


static func training_prijs(conditie: int) -> int:
	return 35 * (conditie + 1)
