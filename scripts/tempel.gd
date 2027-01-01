class_name Tempel
extends RefCounted
## De geheime tempel op Palmpje (Spel.tempel). Nergens uitgelegd en op geen enkele kaart. In de deur zit een cijferslot
## (Cijferslot); de code staat als graffiti op een muur in de stad, bij een geverfde palm. Binnen (gewone kamers van Binnen):
## 1 STIL: de deur gaat open als je niets doet. 2 SPRONG: doe de stenen aap na. 3 SCHAT: de Gouden Kokosnoot.
## Plekken staan in "eigen" meters: het midden is (0, 0), de deur zit aan de +y-kant.

signal slot_in                              ## het cijferslot moet in beeld
signal code_veranderd                       ## andere code: de graffiti opnieuw maken

enum Zaal {STIL, SPRONG, SCHAT}

const MIDDEN := Eilanden.PALMPJE + Vector2(12.0, 78.0)
const VLOER := 4.3
const PLEIN := Rect2(-11.0, -10.0, 22.0, 24.0)
const TREDEN := [[8.0, 2.6], [6.0, 4.6], [4.0, 6.4], [2.2, 8.6]]      ## halve breedte en hoogte van elke laag
const DEUR := Vector2(0.0, 9.1)             ## hier sta je voor de deur
const STEEN := Color(0.45, 0.47, 0.38)
const MOS := Color(0.3, 0.45, 0.22)
const GOUD := Color(1.0, 0.8, 0.2)
const RAADSEL := "DE STAD WEET WAT IK NIET ZEG.\nZOEK DE PALM WAAR GEEN PALM GROEIT."
const STILSTAAN := 8.0                      ## zo lang moet je niets doen (s)
const SPRONGEN := 3
const BEURT := 5.5                          ## zo vaak doet de aap het voor (s)
const PRIJS := 15000
const GRAPPEN := ["BAS WAS HIER\n(EN IS ER NOG)", "1234 IS TE\nMAKKELIJK", "WIE DIT LEEST\nKAN LEZEN", "KLUNSBENDE 4 EVER\n(WIJ ZIJN MET 3)", "NIET OP DEZE\nMUUR SCHRIJVEN"]

class Muur:                                 ## een muur met graffiti
	var pos: Vector2                        ## op de muur
	var naar: Vector2                       ## van de muur af
	var hoogte: float                       ## van de grond ervoor
	var tekst := ""                         ## "" = hier staat de code, met de palm

var code := "0000"
var open := false                           ## de code is geraden, bewaard
var gehaald := false                        ## de kokosnoot is van jou, bewaard
var muren: Array[Muur] = []
var winkel := Winkels.Winkel.new()          ## staat niet in Winkels: dan zou hij op de kaart staan
var zaal := Zaal.STIL
var deur_open := false
var ogen := 0                               ## zoveel ogen van het beeld branden
var fout := 0
var aap: Binnen.Mens
var _stil := 0.0
var _oud := Vector2.INF
var _tijd := 0.0
var _gesprongen := 0
var _sprong_tijd := 0.0
var _lucht := false
var _gezien := false
var _spel: Spel
var _rng := RandomNumberGenerator.new()


func _init(spel: Spel) -> void:
	_spel = spel
	_rng.randomize()
	winkel.soort = Winkels.Soort.TEMPEL
	winkel.naam = "???"
	winkel.pos = plek(DEUR)
	_zoek_muren()
	_nieuwe_code()


static func plek(p: Vector2) -> Vector2:
	return MIDDEN + p


static func op_terrein(p: Vector2, marge := 0.0) -> bool:
	return PLEIN.grow(marge).has_point(p - MIDDEN)


static func vlak(p: Vector2, h: float) -> float:
	if p.distance_squared_to(MIDDEN) > 900.0:
		return h
	return lerpf(VLOER, h, smoothstep(0.0, 8.0, Vliegveld.buiten(PLEIN, p - MIDDEN)))


## De muren waar je tegenaan loopt (vanuit Gebouwen, tijdens het maken).
static func bouw(g: Gebouwen) -> void:
	for t: Array in TREDEN:
		g._in_rooster(g._laag(MIDDEN, 0.0, Vector2(t[0], t[0]) * 2.0, false, VLOER - 0.8, VLOER + t[1]))
	for x: float in [-3.4, 3.4]:               # de twee apen naast de deur
		g._in_rooster(g._laag(plek(Vector2(x, 9.6)), 0.0, Vector2(1.4, 1.4), false, VLOER - 0.8, VLOER + 2.4))


func bewaar() -> Dictionary:
	return {"code": code, "open": open, "gehaald": gehaald}


func begin(d: Dictionary) -> void:
	code = str(d.get("code", ""))
	if code.length() != 4 or not code.is_valid_int():
		_nieuwe_code()
	open = bool(d.get("open", false))
	gehaald = bool(d.get("gehaald", false))
	fout = 0
	_opnieuw()
	code_veranderd.emit()


func _nieuwe_code() -> void:
	code = ""
	while code.length() < 4:                    # vier verschillende cijfers: dan is er geen twijfel over
		var c := str(_rng.randi_range(0, 9))
		if not code.contains(c):
			code += c
	if code == "1234":
		code = "4321"


# ---------------------------------------------------------------- de graffiti

## Zes blinde muren van flats, ver uit elkaar en niet aan de straat. De plekken zijn altijd hetzelfde, de code niet.
func _zoek_muren() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 106
	var kan: Array[Muur] = []
	for g in _spel.gebouwen.gebouwen:
		if g.soort != Gebouwen.Soort.FLAT or g.vorm != Gebouwen.Vorm.BLOK:
			continue
		var l := g.lagen[0]
		for i in 4:
			var naar := Vector2.from_angle(l.hoek + i * PI * 0.5)
			var half := (l.maat.x if i % 2 == 0 else l.maat.y) * 0.5
			var breed := l.maat.y if i % 2 == 0 else l.maat.x
			if breed < 8.0 or g.deur and g.deur.naar.dot(naar) > 0.7:
				continue
			var m := Muur.new()
			m.pos = l.pos + naar * half
			m.naar = naar
			var ruim := true
			for ver: float in [1.5, 4.0, 7.0, 10.0, 13.0]:      # ook achter je, voor de camera
				var p := m.pos + naar * ver
				if not _spel.gebouwen.vrij(p, 1.0) or _spel.natuur.botsing(p, 1.0, _spel.terrein.hoogte(p)) != Vector2.ZERO:
					ruim = false
			if not ruim or _spel.winkels.winkels.any(func(w): return w.pos.distance_to(m.pos) < 9.0):
				continue
			m.hoogte = _spel.terrein.hoogte(m.pos + naar * 1.0)
			kan.append(m)
	for i in range(kan.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var a := kan[i]
		kan[i] = kan[j]
		kan[j] = a
	for m in kan:
		if muren.size() > GRAPPEN.size():
			break
		if muren.all(func(q): return q.pos.distance_to(m.pos) > 55.0):
			if not muren.is_empty():
				m.tekst = GRAPPEN[muren.size() - 1]
			muren.append(m)


# ---------------------------------------------------------------- de deur

func bij_deur() -> bool:
	return _spel.te_voet and not _spel.reist() and _spel.binnen.kamer == null and not _spel.speler.in_lucht \
			and _spel.speler.pos.distance_to(winkel.pos) < 2.2 and absf(_spel.speler.hoogte - VLOER) < 1.5


func doe() -> bool:
	if not bij_deur() or _spel.missies.actief:
		return false
	if _spel.politie.sterren() > 0:
		_spel.melding.emit("Eerst de politie afschudden!")
	elif open:
		_spel.binnen.ga(winkel)
	else:
		slot_in.emit()
	return true


func hint() -> String:
	return "" if not bij_deur() or _spel.missies.actief else "E = naar binnen" if open else "E = ???"


## Vanuit Cijferslot. True = open.
func probeer(getal: String) -> bool:
	if getal == code:
		open = true
		_spel.geluid.emit("kluis", _spel.speler.pos, 1.0)
		_spel.melding.emit("KRRRRRR... De deur schuift open. Er komt een geur van kokos uit")
		return true
	fout += 1
	_spel.geluid.emit("boing", _spel.speler.pos, 0.9)
	if fout % 3 == 0:
		_spel.melding.emit("BONK! Een kokosnoot op je hoofd. Er lacht iets in de bomen")
		_spel.gezond.pijn(4.0)
	return false


# ---------------------------------------------------------------- binnen

func binnen() -> bool:
	return _spel.binnen.kamer != null and _spel.binnen.winkel == winkel


func _opnieuw() -> void:
	zaal = Zaal.STIL
	deur_open = false
	ogen = 0
	aap = null
	_stil = 0.0
	_tijd = 0.0
	_gesprongen = 0


## Weer buiten (vanuit Binnen.uit).
func buiten() -> void:
	_opnieuw()


func richt_in(b: Binnen) -> void:
	aap = null
	match zaal:
		Zaal.STIL: _maak_stil(b)
		Zaal.SPRONG: _maak_sprong(b)
		Zaal.SCHAT: _maak_schat(b)
	b.kamer.fakkels = true
	b.kamer.naam = "???"
	b.kamer.uit_bord = "Daglicht"


func _zaal(b: Binnen, maat: Vector2) -> void:
	b._ruimte(maat, STEEN.lightened(0.12), STEEN)
	for k: float in [-1.0, 1.0]:                # lianen en mos
		for i in 4:
			var p := Vector2(k * (maat.x * 0.5 - 0.12), -maat.y * 0.5 + (i + 0.6) * maat.y / 4.0)
			b._blok(p, Vector2(0.12, 0.5), 2.75, MOS.lightened(0.1 * (i % 2)), 0.9 + 0.3 * (i % 3)).botst = false
			b._kleed(p - Vector2(k * 0.5, 0.3), Vector2(1.1, 0.8), MOS)


func _achterdeur(b: Binnen) -> void:
	var y := -b.kamer.maat.y * 0.5
	b._blok(Vector2(0, y + 0.1), Vector2(2.6, 0.2), 2.75, STEEN.darkened(0.3)).botst = false
	b._blok(Vector2(0, y + 0.22), Vector2(2.0, 0.1), 2.4, Color(0.03, 0.03, 0.02) if deur_open else STEEN.lightened(0.2)).botst = false
	if deur_open:
		b._punt(Vector2(0, y + 1.1), "verder", "tempel:verder")
	else:
		b._ton(Vector2(0, y + 0.3), 0.5, 1.5, Color(0.42, 0.27, 0.15), 1.0).botst = false
	for k: float in [-1.0, 1.0]:
		_spel.piramide._fakkel(b, Vector2(k * 2.0, y + 0.2))


func _maak_stil(b: Binnen) -> void:
	_zaal(b, Vector2(11, 12))
	_achterdeur(b)
	b._bord("HAAST IS VOOR TOERISTEN", Vector2(0, -5.98), 2.95, 0.36, Color(1.0, 0.9, 0.6))
	for k: float in [-1.0, 1.0]:                # twee grote apenkoppen, met twee ogen elk
		b._blok(Vector2(k * 3.7, -4.6), Vector2(1.9, 1.5), 2.1, STEEN.darkened(0.15))
		b._ton(Vector2(k * 3.7 - 1.05, -4.6), 0.6, 1.8, STEEN.darkened(0.25), 1.2).botst = false
		b._ton(Vector2(k * 3.7 + 1.05, -4.6), 0.6, 1.8, STEEN.darkened(0.25), 1.2).botst = false
		b._blok(Vector2(k * 3.7, -3.8), Vector2(1.1, 0.3), 1.0, STEEN.lightened(0.15), 0.4).botst = false
		for z: float in [-0.42, 0.42]:
			var nr := (0 if k < 0.0 else 2) + (0 if z < 0.0 else 1)
			b._blok(Vector2(k * 3.7 + z, -3.84), Vector2(0.4, 0.14), 1.75, Color(0.4, 1.0, 0.45) if nr < ogen else Color(0.1, 0.1, 0.09), 1.35).botst = false


func _maak_sprong(b: Binnen) -> void:
	_zaal(b, Vector2(11, 12))
	_achterdeur(b)
	b._bord("DE AAP GROET JOU. WEES BELEEFD", Vector2(0, -5.98), 2.95, 0.36, Color(1.0, 0.9, 0.6))
	b._blok(Vector2(0, -2.8), Vector2(2.0, 2.0), 0.35, STEEN.darkened(0.2))
	aap = b._mens(Vector2(0, -2.8), PI * 0.5, [])
	_verf_aap(aap.pop, STEEN.lightened(0.1))
	aap.pop.hoogte = 0.35
	b._kleed(Vector2(0, 1.4), Vector2(2.4, 2.4), MOS.lightened(0.15))


func _verf_aap(p: Poppetje, kleur: Color) -> void:
	p.huid = kleur.lightened(0.25)
	p.shirt = kleur
	p.broek = kleur.darkened(0.1)
	p.haar = kleur.darkened(0.15)
	p.extra = ""


func _maak_schat(b: Binnen) -> void:
	_zaal(b, Vector2(12, 10))
	for i in 12:                                # bergen kokosnoten, en een paar van goud
		var hoek := i * 2.1
		var p := Vector2(5.1 if i % 2 else -5.1, -4.0 + (i / 2) * 1.3) + Vector2.from_angle(hoek) * 0.2
		b._ton(p, 0.7 + 0.2 * sin(hoek), 0.55, GOUD if i % 4 == 1 else Color(0.42, 0.27, 0.15)).botst = false
	b._blok(Vector2(0, -2.6), Vector2(1.7, 1.7), 0.5, STEEN.darkened(0.2))
	b._blok(Vector2(0, -2.6), Vector2(1.1, 1.1), 1.0, STEEN.lightened(0.1), 0.5)
	if gehaald:
		b._punt(Vector2(0, -1.1), "het briefje lezen", "tempel:briefje")
		b._blok(Vector2(0, -2.6), Vector2(0.4, 0.3), 1.03, Color(0.98, 0.96, 0.88), 1.0)
	else:
		b._ton(Vector2(0, -2.6), 0.5, 1.15, GOUD, 1.0)
		b._ton(Vector2(0, -2.6), 0.72, 1.55, GOUD.lightened(0.15), 1.15)
		b._ton(Vector2(0, -2.6), 0.46, 1.7, GOUD, 1.55)
		b._punt(Vector2(0, -1.1), "de Gouden Kokosnoot pakken", "tempel:schat")
	aap = b._mens(Vector2(3.1, -2.6), PI * 0.75, ["Koning Kokos: \"Oe oe. Dat is aaps voor: veeg je voeten.\"", "Koning Kokos: \"Ik gooi al jaren noten naar Bert. Hij raadt het nooit.\"",
			"Koning Kokos: \"Die code? Ik schreef hem op een muur. Anders vergeet ik hem.\""] if not gehaald else ["Koning Kokos: \"Jij weer! Kopje kokos?\"", "Koning Kokos: \"Niks tegen Bert zeggen, hè.\""])
	_verf_aap(aap.pop, Color(0.4, 0.26, 0.15))
	aap.pop.extra = ""
	b._bord("HIER WOONT KONING KOKOS. NIET KLOPPEN", Vector2(0, -4.98), 2.7, 0.3, Color(1.0, 0.9, 0.6))
	for k: float in [-1.0, 1.0]:
		_spel.piramide._fakkel(b, Vector2(k * 2.4, -4.8))


func verder() -> void:
	zaal = (zaal + 1) as Zaal
	deur_open = false
	_tijd = 0.0
	_gesprongen = 0
	_lucht = false
	var b := _spel.binnen
	b.vernieuw()
	b.loper.pos = Vector2(0, b.kamer.maat.y * 0.5 - 1.0)
	b.loper.hoek = -PI * 0.5
	if _spel.huisdier.binnen:
		_spel.huisdier.binnen.pos = b.loper.pos + Vector2(0.7, 0.4)
	b.veranderd.emit()


## E bij een punt (vanuit Binnen.doe).
func actie(wat: String) -> void:
	match wat:
		"verder":
			_spel.geluid.emit("deur", _spel.speler.pos, 0.7)
			verder()
		"briefje":
			_spel.melding.emit("Op het briefje: \"Was jij hier niet al? Groetjes, de aap\"")
		"schat":
			gehaald = true
			_spel.geluid.emit("fanfare", _spel.speler.pos, 0.8)
			_spel.missies.uitslag.emit("DE GOUDEN KOKOSNOOT!", "Je hebt het geheim van Palmpje ontdekt. Helemaal zelf", true)
			_spel.verdien(PRIJS, "van Koning Kokos")
			_spel.meubels.dozen.append("kokosnoot")
			_spel.melding.emit("Koning Kokos: \"Neem maar mee. Ik heb er nog veertig.\" Hij zit in een doos voor in je huis")
			_spel.binnen.vernieuw()


func _gaat_open() -> void:
	deur_open = true
	_spel.geluid.emit("kluis", _spel.speler.pos, 0.9)
	_spel.binnen.vernieuw()


## Buiten: de eerste keer dat je hem ziet staan.
func tik() -> void:
	if not _gezien and not open and _spel.te_voet and _spel.speler.pos.distance_to(MIDDEN) < 24.0 and _spel.mag_sturen():
		_gezien = true
		_spel.melding.emit("Huh? Wat is dát nou weer?")


## Vanuit Binnen.tik.
func tik_binnen(dt: float) -> void:
	_tijd += dt
	var l := _spel.binnen.loper
	if zaal == Zaal.STIL and not deur_open:
		if _oud.distance_to(l.pos) > 0.01 or l.in_lucht:
			_stil = 0.0
		_oud = l.pos
		_stil += dt
		var n := mini(4, floori(_stil / STILSTAAN * 4.0))
		if n != ogen:
			if n > ogen:
				_spel.geluid.emit("startpiep", _spel.speler.pos, 0.3 + n * 0.12)
			ogen = n
			if n == 4:
				_gaat_open()
			else:
				_spel.binnen.vernieuw()
	elif zaal == Zaal.SPRONG:
		_tik_aap()
		if deur_open:
			return
		_sprong_tijd += dt
		if l.in_lucht and not _lucht:
			_gesprongen = _gesprongen + 1 if _sprong_tijd < 2.5 else 1
			_sprong_tijd = 0.0
		_lucht = l.in_lucht
		if _gesprongen >= SPRONGEN and not l.in_lucht:
			_gaat_open()


## De stenen aap springt drie keer, en wacht dan weer even.
func _tik_aap() -> void:
	var t := fmod(_tijd, BEURT)
	var h := 0.0
	if t < SPRONGEN * 0.7:
		var f := fmod(t, 0.7) / 0.7
		h = 4.0 * f * (1.0 - f) * 0.75
	if aap.pop.hoogte > 0.45 and h <= 0.1:
		_spel.geluid.emit("plof", _spel.speler.pos, 0.35)
	aap.pop.hoogte = 0.35 + h
