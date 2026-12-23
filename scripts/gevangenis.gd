class_name Gevangenis
extends RefCounted
## Gevangenis De Kromme Tralie, op het haveneiland. Gepakt = de cel in. Eruit kan op drie manieren:
## je straf uitzitten, borg betalen (E), of de tralies en de poort openwrikken en vluchten.
## Plekken staan hier in "eigen" meters: het midden is (0, 0) en de poort zit aan de +y-kant.

const MIDDEN := Vector2(1692, 1180)
const MAAT := Vector2(42, 34)
const TERREIN := Rect2(MIDDEN - MAAT * 0.5, MAAT)     ## hier is de grond vlak en groeit niets
const VLOER := Terrein.HAVEN_HOOGTE + 0.1
const MUUR := 5.0
const CELLEN := 4
const CEL := 6.0                    ## een cel is zo breed en zo diep
const POORT := 5.0
const WRIK_TIJD := 8.0              ## zo lang moet je tegen een deur duwen (s)

class Deur:
	var laag: Gebouwen.Laag         ## hiermee bots je zolang hij dicht is
	var open := 0.0                 ## 0 = dicht .. 1 = open, voor de weergaven
	var gaat_open := false
	var gewrikt := 0.0

var deuren: Array[Deur] = []        ## de vier cellen, en als laatste de poort
var straf := 0.0                    ## zo lang moet je nog (s)
var zit := false
var vlucht := false                 ## de celdeur is opengewrikt
var cel := 0
var sterren := 1
var _spel: Spel


func _init(spel: Spel) -> void:
	_spel = spel
	for i in CELLEN + 1:
		var d := Deur.new()
		var poort := i == CELLEN
		var p := Vector2(0, MAAT.y * 0.5 - 0.4) if poort else cel_midden(i) + Vector2(0, CEL * 0.5)
		d.laag = Gebouwen.Laag.new()
		d.laag.pos = plek(p)
		d.laag.maat = Vector2(POORT if poort else CEL - 0.6, 0.5)
		d.laag.bodem = VLOER
		spel.gebouwen._in_rooster(d.laag)
		deuren.append(d)
	_alles_dicht()


## Van eigen meters naar de wereld. De poort kijkt naar het zuiden.
static func plek(p: Vector2) -> Vector2:
	return MIDDEN + p


static func cel_midden(i: int) -> Vector2:
	return Vector2((i - (CELLEN - 1) * 0.5) * CEL, -MAAT.y * 0.5 + 0.8 + CEL * 0.5)


func borg() -> int:
	return 15 + 20 * sterren


## Gepakt met zoveel sterren.
func opsluiten(aantal: int) -> void:
	sterren = clampi(aantal, 1, Politie.MAX_STERREN)
	straf = 15.0 + 9.0 * sterren
	cel = randi() % CELLEN
	zit = true
	vlucht = false
	_alles_dicht()
	_spel.zet_neer(plek(cel_midden(cel)), PI * 0.5)
	_spel.melding.emit("Cel %d. Hier blijf je nog even zitten!" % (cel + 1))


func _alles_dicht() -> void:
	for d in deuren:
		d.gaat_open = false
		d.gewrikt = 0.0
		d.open = 0.0
		d.laag.top = VLOER + (4.0 if d == deuren[-1] else 3.0)


func betaal_borg() -> void:
	if vlucht:
		return
	if _spel.betaal(borg()):
		_laat_gaan("Borg betaald. Tot nooit meer ziens!")
	else:
		_spel.melding.emit("Zoveel geld heb je niet. Zitten blijven, of wrikken...")


## Netjes vrij: je staat voor de poort, met je auto erbij.
func _laat_gaan(tekst: String) -> void:
	weg()
	_spel.zet_neer(plek(Vector2(0, MAAT.y * 0.5 + 4.0)), PI * 0.5)
	var a := _spel.auto
	if not (a.vliegt or a.vaart):
		for b in _spel.wagenpark.rond(plek(Vector2(7, MAAT.y * 0.5 + 6.0)), 4.0):
			if b != a:
				_spel.wagenpark.verwijder(b)
		a.pos = plek(Vector2(7, MAAT.y * 0.5 + 6.0))
		a.hoek = PI * 0.5
		a.hoogte = _spel.terrein.hoogte(a.pos)
		_spel.wagenpark.verplaatst(a)
		_spel.zoek_zichtbare()
		tekst += " Je %s staat klaar." % a.naam()
	_spel.melding.emit(tekst)


## Je bent geen gevangene meer.
func weg() -> void:
	zit = false
	vlucht = false
	straf = 0.0


func tik(dt: float) -> void:
	for d in deuren:
		if d.gaat_open and d.open < 1.0:
			d.open = minf(1.0, d.open + dt * 1.2)
			if d.open > 0.6:
				d.laag.top = d.laag.bodem          # nu kun je erdoor
	if not zit or not _spel.mag_sturen():
		return
	var p := _spel.speler_pos() - MIDDEN
	if absf(p.x) > MAAT.x * 0.5 + 3.0 or absf(p.y) > MAAT.y * 0.5 + 2.0 or not _spel.te_voet:
		if vlucht:
			_spel.melding.emit("Ontsnapt! Nu wegwezen!")
		weg()
		return
	if not vlucht:
		straf -= dt
		if straf <= 0.0:
			_laat_gaan("Je straf zit erop!")
			return
	_wrik(deuren[-1] if vlucht else deuren[cel], dt)


## Tegen de deur aan lopen = wrikken. Bas en Sanne zijn er veel sneller mee.
func _wrik(d: Deur, dt: float) -> void:
	var s := _spel.speler
	var naar := d.laag.pos - s.pos
	if d.gaat_open or absf(naar.x) > d.laag.maat.x * 0.5 or absf(naar.y) > 1.1 or absf(s.snelheid) < 0.3 or s.vooruit().y < 0.5:
		return
	if d.gewrikt == 0.0:
		_spel.melding.emit("Krrr... de tralies bewegen. Blijf duwen!")
	d.gewrikt += dt * (3.0 if _spel.team.is_sterk() or _spel.team.steelt_stil() else 1.0)
	if d.gewrikt < WRIK_TIJD:
		return
	d.gaat_open = true
	_spel.geluid.emit("krak", s.pos, 0.8)
	if not vlucht:
		vlucht = true
		_spel.melding.emit("De deur is los! Nu de poort nog")
	else:
		_spel.politie.hitte = maxf(_spel.politie.hitte, 2.0)
		_spel.politie.laatst_gezien = s.pos


## Regel bovenin beeld, of "".
func tekst() -> String:
	if not zit:
		return ""
	var d := deuren[-1] if vlucht else deuren[cel]
	var wrik := "  (%d%%)" % roundi(100.0 * d.gewrikt / WRIK_TIJD) if d.gewrikt > 0.0 and not d.gaat_open else ""
	if vlucht:
		return "Ontsnappen! Duw tegen de poort" + wrik if not d.gaat_open else "Rennen!"
	return "In de cel: nog %d seconden\nOf duw tegen de tralies om te ontsnappen%s" % [ceili(straf), wrik]


func bewaar() -> Dictionary:
	return {"straf": straf, "sterren": sterren, "cel": cel} if zit else {}


## Na het laden staat de speler al in zijn cel; op de vlucht opslaan = terug achter slot en grendel.
func begin(d: Dictionary) -> void:
	weg()
	_alles_dicht()
	if d.is_empty():
		return
	opsluiten(int(d.get("sterren", 1)))
	straf = clampf(d.get("straf", 15.0), 1.0, 60.0)


## De muren, torens en bedden; Gebouwen maakt er een gebouw van.
static func lagen() -> Array:
	var uit := []                               # [plek, maat, rond, bodem, top, kleur]
	var beton := Color(0.6, 0.6, 0.58)
	var steen := Color(0.66, 0.6, 0.52)
	var h := MAAT * 0.5
	uit.append([Vector2.ZERO, MAAT, false, -2.0, 0.0, beton])
	uit.append([Vector2(0, -h.y + 0.4), Vector2(MAAT.x, 0.8), false, -1.0, MUUR, steen])
	for kant: float in [-1.0, 1.0]:
		uit.append([Vector2(kant * (h.x - 0.4), 0), Vector2(0.8, MAAT.y), false, -1.0, MUUR, steen])
		var breed := h.x - POORT * 0.5
		uit.append([Vector2(kant * (POORT * 0.5 + breed * 0.5), h.y - 0.4), Vector2(breed, 0.8), false, -1.0, MUUR, steen])
		for y: float in [-h.y, h.y]:
			uit.append([Vector2(kant * h.x, y), Vector2(4.0, 4.0), true, -1.0, MUUR + 2.5, steen.darkened(0.15)])
			uit.append([Vector2(kant * h.x, y), Vector2(5.0, 5.0), true, MUUR + 2.5, MUUR + 3.0, Color(0.45, 0.2, 0.16)])
	for i in CELLEN + 1:                        # muren tussen de cellen
		uit.append([Vector2((i - CELLEN * 0.5) * CEL, -h.y + 0.8 + CEL * 0.5), Vector2(0.5, CEL), false, -0.5, 3.0, beton.darkened(0.2)])
	for i in CELLEN:                            # een hard bed
		uit.append([cel_midden(i) + Vector2(-1.9, -1.4), Vector2(1.0, 2.2), false, -0.5, 0.5, Color(0.35, 0.42, 0.6)])
	return uit
