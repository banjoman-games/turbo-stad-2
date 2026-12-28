class_name Bezit
extends RefCounted
## Wat van jou is: huizen (met garageplekken) en voertuigen. Een eigen voertuig wordt altijd bewaard,
## waar je het ook laat staan, en bij je huis kun je het weer klaar laten zetten.

signal veranderd
signal overgespoten(a: Auto)

const PRIJZEN := {Auto.Soort.FIETS: 650, Auto.Soort.SCOOTER: 2799, Auto.Soort.GEWOON: 23950, Auto.Soort.TAXI: 29500,
	Auto.Soort.BESTEL: 34500, Auto.Soort.SPORT: 129000, Auto.Soort.BUS: 285000, Auto.Soort.BUGGY: 17500, Auto.Soort.SNEEUWSCOOTER: 14900, Auto.Soort.POLITIE: 62000,
	Auto.Soort.BOOT: 48500, Auto.Soort.HELI: 465000, Auto.Soort.VLIEGTUIG: 349000, Auto.Soort.TRACTOR: 74500,
	Auto.Soort.AMBULANCE: 118000, Auto.Soort.BRANDWEER: 420000, Auto.Soort.VUILNIS: 260000, Auto.Soort.BOEVENBUS: 71000}
const UPGRADE_PRIJS := 1750          ## keer het nieuwe niveau
const SPUIT_PRIJS := 1850
const PAPIEREN := 0.5               ## een gestolen auto op jouw naam zetten kost dit deel van de prijs
const INRUIL := 0.4                 ## en dit krijg je als je hem verkoopt
const EIGEN_KLEUR := Color(0.15, 0.65, 0.25)
const TEAM_KLEUR := Color(0.2, 0.4, 0.8)
const HUIS_TERUG := 0.8            ## verhuizen: dit deel van de prijs krijg je terug
const TE_KOOP_KLEUR := Color(0.45, 0.45, 0.5)

var voertuigen: Array[Auto] = []
var huizen := {}                    ## id -> welk poppetje er woont. De garages zijn van het hele team
var _spel: Spel


func _init(spel: Spel) -> void:
	_spel = spel


func van_mij(w: Winkels.Winkel) -> bool:
	return huizen.get(w.id, "") == _spel.team.wie


func verkocht(w: Winkels.Winkel) -> bool:
	return huizen.has(w.id)


## Het huis van dit poppetje, of null.
func huis_van(wie: String) -> Winkels.Winkel:
	for w in _spel.winkels.winkels:
		if w.soort == Winkels.Soort.HUIS and huizen.get(w.id, "") == wie:
			return w
	return null


## Hier wil je weg: het huis staat weer te koop. Kan alleen als de auto's nog ergens passen.
func verkoop_huis(w: Winkels.Winkel) -> bool:
	if not kan_weg(w):
		return false
	huizen.erase(w.id)
	_spel.meubels.verhuis(w.id)
	_spel.verdien(roundi(w.prijs * HUIS_TERUG), "huis verkocht")
	kleur_huizen()
	return true


func kan_weg(w: Winkels.Winkel) -> bool:
	return van_mij(w) and bezet() <= plekken() - w.garage


func koop_huis(w: Winkels.Winkel) -> bool:
	if verkocht(w) or huis_van(_spel.team.wie) or not _spel.betaal(w.prijs):
		return false
	huizen[w.id] = _spel.team.wie
	kleur_huizen()
	return true


func kleur_huizen() -> void:
	for w in _spel.winkels.winkels:
		if w.soort == Winkels.Soort.HUIS:
			w.kleur = EIGEN_KLEUR if van_mij(w) else TEAM_KLEUR if verkocht(w) else TE_KOOP_KLEUR
	veranderd.emit()


# ---------------------------------------------------------------- voertuigen

## Fietsen en scooters passen altijd wel ergens; vliegtuigen en boten staan niet in een garage.
static func heeft_garage_nodig(a: Auto) -> bool:
	return not (a.tweewieler or a.vliegt or a.vaart)


func plekken() -> int:
	var som := 0
	for w in _spel.winkels.winkels:
		if w.soort == Winkels.Soort.HUIS and verkocht(w):
			som += w.garage
	return som


func bezet() -> int:
	return voertuigen.filter(heeft_garage_nodig).size()


func past(a: Auto) -> bool:
	return not heeft_garage_nodig(a) or bezet() < plekken()


func upgrade(a: Auto, wat: String) -> bool:
	if a.upgrades[wat] >= Auto.MAX_UPGRADE or not _spel.betaal(upgrade_prijs(a, wat)):
		return false
	var u := a.upgrades.duplicate()
	u[wat] += 1
	a.zet_upgrades(u)
	return true


static func upgrade_prijs(a: Auto, wat: String) -> int:
	return UPGRADE_PRIJS * (a.upgrades[wat] + 1)


## Een andere kleur; de weergaven horen het via `overgespoten`.
func spuit(a: Auto, kleur: Color) -> bool:
	if not _spel.betaal(SPUIT_PRIJS):
		return false
	a.kleur = kleur
	overgespoten.emit(a)
	return true


static func prijs(a: Auto) -> int:
	return PRIJZEN.get(a.soort, 0)


func neem(a: Auto) -> void:
	a.van_speler = true
	if not voertuigen.has(a):
		voertuigen.append(a)
	veranderd.emit()


## Koop een nieuw voertuig; het staat klaar op de eerste vrije plek bij de winkel.
func koop(a: Auto, w: Winkels.Winkel) -> bool:
	if not past(a) or not plek_vrij(a, w) or not _spel.betaal(prijs(a)):
		return false
	neem(a)
	return zet_klaar(a, w)


func verkoop(a: Auto) -> void:
	voertuigen.erase(a)
	if a != _spel.auto and _spel.wagenpark.autos.has(a):
		_spel.wagenpark.verwijder(a)
	_spel.verdien(roundi(prijs(a) * INRUIL), "%s verkocht" % a.naam())
	_spel.zoek_zichtbare()
	veranderd.emit()


func plek_vrij(a: Auto, w: Winkels.Winkel) -> bool:
	return not _vrije_plek(a, w).is_empty()


func _vrije_plek(a: Auto, w: Winkels.Winkel) -> Array:
	for p in w.parkeer:
		if p.size() > 3 and not a.soort in p[3]:       # het vliegveld heeft vaste plekken per soort
			continue
		# Een auto van een ander wordt weggesleept, een auto van jou niet.
		if _spel.wagenpark.rond(p[0], 3.5).all(func(b: Auto): return b == a or not (b.van_speler or _spel.verkeer.van(b) != null)):
			return p
	return []


## Zet een voertuig van jou bij deze winkel of dit huis neer, waar het ook stond.
func zet_klaar(a: Auto, w: Winkels.Winkel) -> bool:
	var p := _vrije_plek(a, w)
	if p.is_empty():
		return false
	for b in _spel.wagenpark.rond(p[0], 3.5):
		if b != a:
			_spel.wagenpark.verwijder(b)
	a.pos = p[0]
	a.hoek = p[1]
	a.hoogte = 0.0 if a.vaart else _spel.terrein.hoogte(a.pos)
	a.snelheid = 0.0
	a.zijslip = 0.0
	a.vz = 0.0
	a.in_lucht = false
	a.glij = Vector2.ZERO
	a.glij_draai = 0.0
	if _spel.wagenpark.autos.has(a):
		_spel.wagenpark.verplaatst(a)
	else:
		_spel.wagenpark.voeg_toe(a)
	_spel.zoek_zichtbare()
	return true


# ---------------------------------------------------------------- opslaan

static func auto_bewaar(a: Auto) -> Dictionary:
	return {"soort": a.soort, "kleur": a.kleur.to_html(false), "uitvoering": a.uitvoering, "schade": a.schade, "wrak": a.wrak,
		"upgrades": a.upgrades.duplicate(), "plek": [a.pos.x, a.pos.y, null if is_nan(a.hoogte) else a.hoogte, a.hoek]}


static func auto_laad(d: Dictionary) -> Auto:
	var a := Auto.new(clampi(int(d.get("soort", 0)), 0, Auto.Soort.size() - 1) as Auto.Soort,
			Color.from_string("#" + str(d.get("kleur", "d91f1a")), Color(0.85, 0.12, 0.1)))
	a.uitvoering = int(d.get("uitvoering", 0))
	a.zet_upgrades(d.get("upgrades", {}))
	a.schade = clampf(d.get("schade", 0.0), 0.0, Auto.KAPOT)
	a.wrak = a.is_kapot() and bool(d.get("wrak", false))
	a.van_speler = true
	return a


func bewaar() -> Dictionary:
	return {"huizen": huizen.duplicate(), "voertuigen": voertuigen.map(auto_bewaar), "auto": voertuigen.find(_spel.auto)}


## Spel.auto bestaat al; is dat een eigen auto, dan maken we hem niet nog een keer.
func begin(d: Dictionary) -> void:
	voertuigen.clear()
	var lijst: Array = d.get("voertuigen", [])
	for i in lijst.size():
		if i == int(d.get("auto", -1)):
			voertuigen.append(_spel.auto)
			continue
		var a := auto_laad(lijst[i])
		var plek: Array = lijst[i].get("plek", [])
		if plek.size() == 4:
			a.pos = Vector2(plek[0], plek[1])
			a.hoogte = NAN if plek[2] == null else 0.0 if a.vaart else maxf(0.0, _spel.grond_onder(a.pos, plek[2]))      # nooit in de lucht
			a.hoek = plek[3]
			for b in _spel.wagenpark.rond(a.pos, 3.5):
				if not b.van_speler:
					_spel.wagenpark.verwijder(b)
			_spel.wagenpark.voeg_toe(a)
		voertuigen.append(a)


## Wie woont waar? (Na Team.begin.) In oude vakken waren de huizen van iedereen: dan krijgt iedereen er een.
func begin_huizen(d: Dictionary) -> void:
	huizen.clear()
	var oud: Variant = d.get("huizen", {})
	if oud is Dictionary:
		for id: String in oud:
			huizen[id] = str(oud[id])
	else:
		var wachtrij: Array = [_spel.team.wie] + _spel.team.vrij.keys().filter(func(w): return w != _spel.team.wie)
		for id: String in oud:
			huizen[id] = _spel.team.wie if wachtrij.is_empty() else wachtrij.pop_front()
	kleur_huizen()
