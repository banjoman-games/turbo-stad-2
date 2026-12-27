class_name Havendienst
extends Werkdienst
## De havendienst: Havenmeester Hijs staat op de kade naast zijn helikopter (M op de kaart).
## Elke klus: hang de magneet boven de aangewezen container en zet hem in het gele vak. Dat vak ligt op de kade,
## op het schip, naast een fabriek of boven op een fabrieksdak. Een container in zee is een misser.

const LOON := 5000
const ERBIJ := 1000
const MEEST := 15000
const PRECIES := 2000                ## bonus als hij netjes in het vak staat
const KRAP := 3.0                    ## elke klus zoveel seconden minder...
const KRAPST := 35.0                 ## ...maar nooit minder dan dit, plus de vliegtijd
const TEMPO := 12.0                  ## m/s
const STRAAL := 4.5                  ## zo ver mag hij van het midden van het vak staan
const KLUSSEN := ["kade", "fabriek", "schip", "dak"]
const NAMEN := ["rode", "blauwe", "groene", "oranje", "witte", "paarse"]      ## bij Gebouwen.BAK_KLEUREN
const INHOUD := ["40.000 linkerschoenen", "een pratende papegaai (hij zegt stoute dingen)", "alleen maar badeendjes", "een heel boze geit",
	"de kerstversiering van vorig jaar", "opblaaskrokodillen", "sokken met gaten. Nieuw!", "een container. Met daarin nog een container"]
const PRAAT := ["Hijsen, dat is pas leven!", "Zin om te hijsen? Mijn heli staat klaar.", "Niet in zee laten vallen, hè? De vissen klagen al.", "Mijn hijskraan heeft hoogtevrees."]
const BLAUW := Color(0.1, 0.25, 0.55)

var baas: Baas                       ## Havenmeester Hijs
var vlak := {}                       ## {pos, hoek, hoogte}: hier moet hij komen; leeg = geen vak te zien
var geleverd: Array[Magneet.Bak] = []
var _bak: Magneet.Bak
var _gezegd := false
var _raak := false


func _init(spel: Spel) -> void:
	super(spel)
	baas = Baas.new(spel, Haven.HELI, BLAUW, PRAAT, [Haven.HELI, PI])


func begin() -> void:
	if _spel.missies.actief:
		_spel.melding.emit("Havenmeester Hijs: \"Maak eerst af waar je mee bezig bent!\"")
		return
	for b in geleverd:                             # wat je de vorige keer hebt weggebracht, is alweer terug
		if not _spel.magneet.beweegt.has(b) and b.laag.pos.distance_to(_spel.speler_pos()) > 60.0:
			_spel.magneet.naar_huis(b)
	geleverd.clear()
	_start("havendienst", "Havendienst", "Havenmeester Hijs", "Zet containers met de magneet op de goede plek. Bij drie missers is je dienst voorbij.",
		{"tekst": "Stap in de helikopter", "soort": Auto.Soort.HELI, "wijs": Haven.HELI, "klaarzet": _heli(), "klaar": "\"Stijg op en druk op G voor de magneet!\""})


func _heli() -> Dictionary:
	return {"soort": Auto.Soort.HELI, "kleur": BLAUW, "plek": Haven.HELI, "hoek": PI}


func afgelopen() -> void:
	vlak = {}
	super()


func _telling() -> String:
	return "%d %s goed gezet" % [ritten, "container" if ritten == 1 else "containers"]


## Twee stappen erbij: de container pakken en hem in het vak zetten.
func _nieuwe_rit() -> void:
	vlak = {}
	_gezegd = false
	var klus: String = _volgende(KLUSSEN.map(func(k): return [k]))[0]
	_bak = _zoek_bak()
	var doel := _zoek_vlak(klus)
	if doel.is_empty():
		klus = "kade"
		doel = _zoek_vlak(klus)
	var kop := "Klus %d: " % (ritten + 1)
	var kleur := Gebouwen.BAK_KLEUREN.find(_bak.laag.kleur)
	var naam := "de %s container" % NAMEN[kleur] if kleur >= 0 else "de container"
	var heeft_heli := not _spel.te_voet and _spel.auto.soort == Auto.Soort.HELI and not _spel.auto.is_kapot()
	var vanaf := _spel.auto.pos if heeft_heli else Haven.HELI
	var extra := maxf(KRAPST, 75.0 - KRAP * ritten)
	var pak := {"tekst": kop + "pak %s bij de lichtzuil" % naam, "soort": Auto.Soort.HELI, "bak": _bak.nr, "begin": true,
		"tijd": vanaf.distance_to(_bak.laag.pos) / TEMPO + extra + (20.0 if ritten == 0 else 0.0), "op": "Te laat! Hijs heeft hem zelf maar gedragen",
		"klaar": "Er zit in: %s" % INHOUD[_rng.randi() % INHOUD.size()]}
	if not heeft_heli and ritten + missers > 0:    # kapot of kwijt: Hijs heeft er nog een
		pak["klaarzet"] = _heli()
	missie.stappen.append(pak)
	missie.stappen.append({"tekst": kop + "zet hem in het gele vak %s" % {"kade": "op de kade", "schip": "op het schip", "fabriek": "naast de fabriek", "dak": "op het dak van de fabriek"}[klus],
		"soort": Auto.Soort.HELI, "bak": _bak.nr, "zet": doel, "straal": STRAAL, "boven": doel.hoogte, "rit": true,
		"tijd": _bak.laag.pos.distance_to(doel.pos) / TEMPO + extra + 10.0, "op": "Te laat! De klant heeft zijn spullen al ergens anders gekocht"})


## Missies: waar moet je nu heen?
func wijs(s: Dictionary) -> Vector2:
	if not s.has("bak"):
		return Vector2.INF
	if not _spel.missies.in_goede_auto():
		return _spel.auto.pos if _spel.auto.soort == Auto.Soort.HELI and not _spel.auto.is_kapot() else Haven.HELI
	return s.zet.pos if s.has("zet") and _spel.magneet.vast == _bak else _bak.laag.pos


func mag_door(s: Dictionary, _dt: float) -> bool:
	if not s.has("bak"):
		return true
	var g := _spel.magneet
	if not s.has("zet"):
		if g.vast and g.vast != _bak and not _gezegd:
			_gezegd = true
			_spel.melding.emit("Dat is de verkeerde! Zoek de lichtzuil")
		elif g.vast == null:
			_gezegd = false
		return g.vast == _bak
	vlak = s.zet
	if g.vast == _bak:
		_gezegd = false
		return false
	if _bak.zinkt > 0.0:
		_spel.missies._fout("de container ligt in zee", "Daar drijft de lading. De vissen zijn er blij mee")
		return false
	if g.beweegt.has(_bak):
		return false
	var l := _bak.laag
	var mis: float = l.pos.distance_to(vlak.pos)
	if mis < STRAAL and l.bodem > vlak.hoogte - 0.8:
		_raak = mis < 1.2 and absf(sin(l.hoek - vlak.hoek)) < 0.2
		return true
	if not _gezegd:
		_gezegd = true
		_spel.melding.emit("Net ernaast! Pak hem nog een keer op")
	return false


func stap_klaar(s: Dictionary) -> void:
	if s.has("rit"):
		geleverd.append(_bak)
		_betaal(mini(LOON + ERBIJ * ritten, MEEST) + _fooi(_spel.missies.tijd_over) + (PRECIES if _raak else 0),
			"PRECIES in het vak! Hijs doet een dansje" if _raak else "Hij staat! \"Mooi werk!\"")
		_nieuwe_rit()


# ---------------------------------------------------------------- plekken

## Een container op de kade waar niets op staat; als die op zijn, een andere in de haven.
func _zoek_bak() -> Magneet.Bak:
	var g := _spel.magneet
	var vrij := g.bakken.filter(func(b): return b != _bak and not g.beweegt.has(b) and Haven.KADE.has_point(b.laag.pos) and not g._staat_iets_op(b))
	if vrij.is_empty():
		vrij = g.bakken.filter(func(b): return b != _bak and not g.beweegt.has(b) and b.laag.pos.distance_to(Haven.HELI) < 400.0 and not g._staat_iets_op(b))
	return vrij[_rng.randi() % vrij.size()]


## Een vrij vak voor een container: {pos, hoek, hoogte}. Leeg = niets gevonden.
func _zoek_vlak(klus: String) -> Dictionary:
	var fabrieken := _spel.gebouwen.gebouwen.filter(func(x): return x.soort == Gebouwen.Soort.FABRIEK and x.pos.distance_to(Haven.HELI) < 330.0)
	var proef := Gebouwen.Laag.new()
	proef.maat = Vector2(Gebouwen.CONTAINER.x, Gebouwen.CONTAINER.y)
	for poging in 200:
		var goed := false
		match klus:
			"kade":
				var r := Haven.KADE.grow(-9.0)
				proef.pos = r.position + Vector2(_rng.randf(), _rng.randf()) * r.size
				goed = proef.pos.distance_to(Haven.HELI) > 16.0 and proef.pos.distance_to(_bak.laag.pos) > 30.0 and _vrij(proef.pos)
			"schip":
				proef.pos = Haven.SCHIP + Vector2(-23.0 + _rng.randi_range(1, 3) * 13.0, -4.1 + _rng.randi() % 4 * 2.7)
				goed = true
			"fabriek":
				var f: Gebouwen.Gebouw = fabrieken[_rng.randi() % fabrieken.size()]
				proef.hoek = f.hoek
				proef.pos = f.pos + Vector2.from_angle(_rng.randf() * TAU) * (f.lagen[0].maat.length() * 0.5 + _rng.randf_range(2.0, 22.0))
				goed = _vrij(proef.pos)
			"dak":
				var f: Gebouwen.Gebouw = fabrieken[_rng.randi() % fabrieken.size()]
				proef.hoek = f.hoek
				proef.pos = f.pos + Vector2(0, f.lagen[0].maat.y * 0.17).rotated(f.hoek)
				goed = true
		if not goed:
			continue
		var hoog := _spel.terrein.bereken(proef.pos.x, proef.pos.y)
		for x in _spel.gebouwen.rondom(proef.pos, 6.5):
			if x != _bak.laag and Gebouwen.duw_blok(proef, x).length() > 0.1:
				hoog = maxf(hoog, x.top)
		if klus == "schip" and hoog > 14.0:            # hoger dan drie op elkaar wordt eng
			continue
		if klus == "dak" and hoog > 17.0:              # er staat al een container of een schoorsteen
			continue
		return {"pos": proef.pos, "hoek": proef.hoek, "hoogte": hoog}
	return {}


## Past hier een container op de grond, met wat ruimte eromheen?
func _vrij(p: Vector2) -> bool:
	var h := _spel.terrein.bereken(p.x, p.y)
	if h < 1.0 or _spel.wegen.afstand_tot_weg(p) < 7.5 or not _spel.gebouwen.vrij(p, 8.0) or _spel.natuur.botsing(p, 7.0, h) != Vector2.ZERO:
		return false
	if _spel.gebouwen.los.any(func(l): return l.pos.distance_to(p) < 14.0) or not _spel.wagenpark.rond(p, 9.0).is_empty():
		return false
	for i in 8:
		var q := p + Vector2.from_angle(i * TAU / 8.0) * 6.0
		if absf(_spel.terrein.bereken(q.x, q.y) - h) > 0.8:
			return false
	return true
