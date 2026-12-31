class_name Piramide
extends RefCounted
## In de grote piramide van Zandbak (Spel.piramide): vijf zalen achter elkaar, gewone kamers van Binnen.
## 1 HAL: vier hendels in de goede volgorde. 2 VLOER: onthoud welke tegels blijven liggen. 3 DOOLHOF: zoek de sleutel, maar pas op
## voor de mummie. 4 SCHAT: pak wat je wilt, het masker als laatste. 5 GANG: ren voor de rots! De buit telt pas als je buiten bent.

enum Zaal {HAL, VLOER, DOOLHOF, SCHAT, GANG}

const KLEUR := Color(0.75, 0.55, 0.1)
const STEEN := Color(0.62, 0.5, 0.33)
const GOUD := Color(1.0, 0.8, 0.2)
const WEER_VOL := 1200.0              ## na zoveel seconden spelen ligt er weer iets
const TEKENS := [["ZON", "komt de ZON op", Color(1.0, 0.8, 0.2)], ["KAT", "wast de KAT zich", Color(0.8, 0.5, 0.35)], ["OOG", "knipoogt het OOG", Color(0.3, 0.6, 0.9)], ["SLANG", "danst de SLANG", Color(0.35, 0.7, 0.3)]]
const TEGEL := 1.6
const KOLOMMEN := 5
const RIJEN := 7
const ONTHOUD := 4.0                  ## zo lang zie je de goede tegels (s)
const CEL := 2.6                      ## van het doolhof (m)
const N := 7
const MUMMIE := 3.1                   ## m/s: sneller dan lopen, langzamer dan rennen
const GANG_LANG := 72.0
const BOL := 2.2
## [naam, waarde (€), plek, maat, hoogte, kleur]
const SCHATTEN := [
	["een zak gouden munten", 1500, Vector2(-4.6, -1.6), 0.7, 0.6, GOUD],
	["een gouden kat", 2500, Vector2(-3.4, -3.8), 0.45, 0.9, Color(1.0, 0.74, 0.12)],
	["de juwelen van zijn oma", 2000, Vector2(4.6, -1.6), 0.6, 0.4, Color(0.75, 0.2, 0.55)],
	["de gouden wc-bril van de farao", 3000, Vector2(3.4, -3.8), 0.7, 0.35, Color(1.0, 0.86, 0.35)]]
const MASKER := 10000

var zaal := Zaal.HAL
var zak := 0
var gehaald := 0                      ## zo vaak kwam je eruit met de schat, bewaard
var vol_op := 0.0                     ## speeltijd waarop er weer iets ligt, bewaard
var volgorde: Array = [0, 1, 2, 3]
var andersom := false
var gedrukt := 0
var open := false
var goede := {}                       ## Vector2i -> true: deze tegels blijven liggen
var gaten := {}
var toont := 0.0
var sleutel := false
var gepakt: Array[int] = []
var mummie: Binnen.Mens
var rots := 0.0                       ## y van de rots
var veilig := false                   ## je staat bij de uitgang van de gang
var _muren := {}                      ## "x,y,0/1" -> true: muur rechts/onder van deze cel
var _sleutelcel := Vector2i.ZERO
var _denk := 0.0
var _naar := Vector2.ZERO
var _tijd := 0.0
var _val := 0.0
var _spel: Spel
var _rng := RandomNumberGenerator.new()


func _init(spel: Spel) -> void:
	_spel = spel
	_rng.randomize()
	_opnieuw()


func bewaar() -> Dictionary:
	return {"gehaald": gehaald, "vol_op": vol_op}


func begin(d: Dictionary) -> void:
	gehaald = int(d.get("gehaald", 0))
	vol_op = float(d.get("vol_op", 0.0))
	_opnieuw()


func binnen() -> bool:
	return _spel.binnen.kamer != null and _spel.binnen.winkel != null and _spel.binnen.winkel.soort == Winkels.Soort.PIRAMIDE


## Een nieuwe tocht: andere volgorde, ander pad, ander doolhof.
func _opnieuw() -> void:
	zaal = Zaal.HAL
	zak = 0
	gedrukt = 0
	open = false
	sleutel = false
	veilig = false
	gepakt.clear()
	gaten.clear()
	mummie = null
	_val = 0.0
	for i in range(3, 0, -1):
		var j := _rng.randi() % (i + 1)
		var a: int = volgorde[i]
		volgorde[i] = volgorde[j]
		volgorde[j] = a
	andersom = _rng.randf() < 0.5
	goede.clear()
	var x := _rng.randi() % KOLOMMEN
	for y in range(RIJEN - 1, -1, -1):                 # van voor naar achter, met af en toe een stap opzij
		goede[Vector2i(x, y)] = true
		var naar := clampi(x + _rng.randi_range(-2, 2), 0, KOLOMMEN - 1)
		while x != naar and y > 0:
			x += signi(naar - x)
			goede[Vector2i(x, y)] = true
	_graaf_doolhof()


func raadsel() -> String:
	var t := volgorde.duplicate()
	if andersom:
		t.reverse()
		return "Als laatste %s,\ndaarvoor %s,\nen daarvoor %s.\nMaar eerst %s!" % t.map(func(i): return TEKENS[i][1])
	return "Eerst %s,\ndan %s,\ndaarna %s\nen als laatste %s." % t.map(func(i): return TEKENS[i][1])


# ---------------------------------------------------------------- het doolhof

func _graaf_doolhof() -> void:
	_muren.clear()
	for i in N:
		for j in N:
			_muren[Vector3i(i, j, 0)] = true
			_muren[Vector3i(i, j, 1)] = true
	var stapel: Array[Vector2i] = [Vector2i(N / 2, N - 1)]
	var gezien := {stapel[0]: true}
	while not stapel.is_empty():
		var c := stapel[-1]
		var kan := []
		for r: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			var q := c + r
			if q.x >= 0 and q.y >= 0 and q.x < N and q.y < N and not gezien.has(q):
				kan.append(q)
		if kan.is_empty():
			stapel.pop_back()
			continue
		var naar: Vector2i = kan[_rng.randi() % kan.size()]
		_muren.erase(_muur(c, naar))
		gezien[naar] = true
		stapel.append(naar)
	for i in 9:                                         # een paar extra gaten: dan kun je om de mummie heen
		_muren.erase(Vector3i(_rng.randi() % (N - 1), _rng.randi() % (N - 1), _rng.randi() % 2))
	_sleutelcel = Vector2i(0 if _rng.randf() < 0.5 else N - 1, _rng.randi() % 3)


static func _muur(a: Vector2i, b: Vector2i) -> Vector3i:
	var m := Vector2i(mini(a.x, b.x), mini(a.y, b.y))
	return Vector3i(m.x, m.y, 0 if a.y == b.y else 1)


static func _cel(p: Vector2) -> Vector2i:
	return Vector2i(clampi(floori(p.x / CEL + N * 0.5), 0, N - 1), clampi(floori(p.y / CEL + N * 0.5), 0, N - 1))


static func _midden(c: Vector2i) -> Vector2:
	return (Vector2(c) + Vector2(0.5, 0.5) - Vector2(N, N) * 0.5) * CEL


## De eerste cel op de kortste weg van a naar b.
func _stap_naar(a: Vector2i, b: Vector2i) -> Vector2i:
	if a == b:
		return b
	var van := {b: b}
	var rij: Array[Vector2i] = [b]
	while not rij.is_empty():
		var c: Vector2i = rij.pop_front()
		for r: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			var q := c + r
			if q.x < 0 or q.y < 0 or q.x >= N or q.y >= N or van.has(q) or _muren.has(_muur(c, q)):
				continue
			van[q] = c
			if q == a:
				return c
			rij.append(q)
	return a


# ---------------------------------------------------------------- de kamers (vanuit Binnen._maak)

func richt_in(b: Binnen) -> void:
	mummie = null
	match zaal:
		Zaal.HAL: _maak_hal(b)
		Zaal.VLOER: _maak_vloer(b)
		Zaal.DOOLHOF: _maak_doolhof(b)
		Zaal.SCHAT: _maak_schat(b)
		Zaal.GANG: _maak_gang(b)
	b.kamer.fakkels = true
	b.kamer.uit_bord = "Daglicht"


func _zaal(b: Binnen, maat: Vector2, naam: String, uitgang: bool) -> void:
	b._ruimte(maat, STEEN.lightened(0.08), STEEN)
	b.kamer.naam = naam
	b.kamer.uitgang = uitgang


func _fakkel(b: Binnen, p: Vector2) -> void:
	b._blok(p, Vector2(0.12, 0.12), 1.75, Color(0.3, 0.2, 0.12), 1.2).botst = false
	b._ton(p, 0.26, 2.05, Color(1.0, 0.55, 0.1), 1.75).botst = false
	b._ton(p, 0.14, 2.2, Color(1.0, 0.9, 0.4), 2.05).botst = false


## De stenen deur in de achterwand, met een punt ervoor als hij open is.
func _deur(b: Binnen, is_open: bool, tekst: String) -> void:
	var y := -b.kamer.maat.y * 0.5
	b._blok(Vector2(0, y + 0.1), Vector2(2.6, 0.2), 2.75, STEEN.darkened(0.3)).botst = false
	b._blok(Vector2(0, y + 0.22), Vector2(2.0, 0.1), 2.4, Color(0.03, 0.02, 0.02) if is_open else STEEN.lightened(0.25)).botst = false
	if is_open:
		b._punt(Vector2(0, y + 1.1), tekst, "piramide:verder")
	else:
		b._ton(Vector2(0, y + 0.3), 0.5, 1.5, GOUD, 1.0).botst = false


func _maak_hal(b: Binnen) -> void:
	_zaal(b, Vector2(13, 12), "De piramide van Toetanjaap", true)
	_deur(b, open, "de donkere gang in")
	for i in 4:
		var x: float = [-5.0, -2.6, 2.6, 5.0][i]
		b._blok(Vector2(x, -4.7), Vector2(0.8, 0.8), 0.9, STEEN.darkened(0.2))
		var om := volgorde.find(i) < gedrukt
		b._blok(Vector2(x, -4.7), Vector2(0.5, 0.5), 1.0 if om else 1.25, TEKENS[i][2].lightened(0.35) if om else TEKENS[i][2], 0.9)
		b._bord(TEKENS[i][0], Vector2(x, -5.98), 2.0, 0.34, TEKENS[i][2].lightened(0.3))
		if not open:
			b._punt(Vector2(x, -3.7), "op de %s drukken" % TEKENS[i][0], "piramide:knop%d" % i)
	b._bord(raadsel(), Vector2(-6.48, -0.4), 2.0, 0.3, Color(1.0, 0.9, 0.6), 0.0)
	b._punt(Vector2(-5.5, -0.4), "het raadsel lezen", "piramide:lees")
	for k: float in [-1.0, 1.0]:
		_fakkel(b, Vector2(k * 1.6, -5.8))
		b._blok(Vector2(k * 5.4, 4.0), Vector2(1.2, 1.2), 0.6, STEEN.darkened(0.25))
		b._ton(Vector2(k * 5.4, 4.0), 0.7, 1.7, Color(0.25, 0.22, 0.25), 0.6)      # twee stenen jakhalzen
		b._blok(Vector2(k * 5.4 - k * 0.15, 4.0), Vector2(0.7, 0.45), 2.1, Color(0.25, 0.22, 0.25), 1.7)
		for z: float in [-0.14, 0.14]:
			b._blok(Vector2(k * 5.4, 4.0 + z), Vector2(0.12, 0.12), 2.5, GOUD, 2.1)
	b._kleed(Vector2(0, 1.0), Vector2(2.0, 8.0), Color(0.55, 0.16, 0.14))
	var m := b._mens(Vector2(3.4, 1.2), PI, ["Schepje: \"Lees eerst het raadsel op de muur. Ik drukte zomaar wat. Kijk nu eens naar mijn haar.\"", "Schepje: \"Achter die deur? Tegels, een doolhof en iemand in wc-papier.\"",
			"Schepje: \"Ik zoek hier al twaalf jaar. Vooral naar de uitgang.\""], Color(0.75, 0.65, 0.4))
	m.pop.kapsel = 2
	m.pop.haar = Color(0.95, 0.95, 0.95)


func _tegel_midden(t: Vector2i) -> Vector2:
	return Vector2((t.x - (KOLOMMEN - 1) * 0.5) * TEGEL, (t.y - (RIJEN - 1) * 0.5) * TEGEL)


func _maak_vloer(b: Binnen) -> void:
	_zaal(b, Vector2(KOLOMMEN * TEGEL, 17.4), "De Vloer der Vergissingen", false)
	_deur(b, true, "verder, het doolhof in")
	for x in KOLOMMEN:
		for y in RIJEN:
			var t := Vector2i(x, y)
			var kleur := STEEN.darkened(0.12 if (x + y) % 2 else 0.02)
			if gaten.has(t):
				kleur = Color(0.02, 0.015, 0.02)
			elif toont > 0.0 and goede.has(t):
				kleur = Color(0.4, 0.85, 0.4)
			b._kleed(_tegel_midden(t), Vector2.ONE * (TEGEL - 0.1), kleur)
	for k: float in [-1.0, 1.0]:
		_fakkel(b, Vector2(k * 1.7, -8.5))
		_fakkel(b, Vector2(k * 3.9, 0.0))
	b._bord("ONTHOUD DE GROENE!", Vector2(0, -8.68), 3.0, 0.35, Color(0.6, 1.0, 0.6))


func _maak_doolhof(b: Binnen) -> void:
	_zaal(b, Vector2(N, N) * CEL, "Het Doolhof van de Mummie", false)
	_deur(b, sleutel, "de schatkamer in")
	var kleur := STEEN.darkened(0.12)
	for i in N:
		for j in N:
			var m := _midden(Vector2i(i, j))
			if i < N - 1 and _muren.has(Vector3i(i, j, 0)):
				b._blok(m + Vector2(CEL * 0.5, 0), Vector2(0.3, CEL + 0.3), 2.6, kleur).muur = true
			if j < N - 1 and _muren.has(Vector3i(i, j, 1)):
				b._blok(m + Vector2(0, CEL * 0.5), Vector2(CEL + 0.3, 0.3), 2.6, kleur).muur = true
	if not sleutel:
		var p := _midden(_sleutelcel)
		b._ton(p, 0.7, 0.7, STEEN.darkened(0.3))
		b._blok(p, Vector2(0.5, 0.12), 0.85, GOUD, 0.72)
		b._ton(p + Vector2(0.2, 0), 0.26, 0.86, GOUD, 0.72)
		b._punt(p + (Vector2(0.9, 0) if _sleutelcel.x == 0 else Vector2(-0.9, 0)), "de gouden sleutel pakken", "piramide:sleutel")
	mummie = b._mens(_midden(Vector2i(N - 1 - _sleutelcel.x, 0)), PI * 0.5, [])
	var pop := mummie.pop
	var papier := Color(0.93, 0.9, 0.8)
	pop.huid = papier.darkened(0.08)
	pop.shirt = papier
	pop.broek = papier.darkened(0.05)
	pop.haar = papier
	pop.kapsel = 5
	pop.extra = ""
	pop.houdt = true
	for c: Vector2i in [Vector2i(0, N - 1), Vector2i(N - 1, N - 1), Vector2i(0, 3), Vector2i(N - 1, 3)]:
		_fakkel(b, _midden(c) + Vector2(-1.15 if c.x == 0 else 1.15, 0))


func _is_vol() -> bool:
	return _spel.speeltijd >= vol_op


func _waarde(bedrag: int) -> int:
	return bedrag if gehaald == 0 else bedrag / 4


func _maak_schat(b: Binnen) -> void:
	_zaal(b, Vector2(12, 10), "De Schatkamer", false)
	b.kamer.vloer = Color(0.78, 0.62, 0.32)
	for i in 14:                                        # bergen goud langs de muren
		var hoek := i * 1.7
		var p := Vector2(5.2 if i % 2 else -5.2, -4.2 + (i / 2) * 1.25)
		b._ton(p + Vector2.from_angle(hoek) * 0.2, 1.1 + 0.3 * sin(hoek), 0.35 + 0.25 * absf(cos(hoek)), GOUD.darkened(0.1 * (i % 3))).botst = false
	b._blok(Vector2(0, 1.0), Vector2(1.3, 2.7), 0.8, Color(0.2, 0.35, 0.65))       # de sarcofaag
	b._blok(Vector2(0, 1.0), Vector2(1.1, 2.5), 1.0, GOUD, 0.8)
	b._blok(Vector2(0, 0.1), Vector2(0.5, 0.5), 1.15, Color(0.9, 0.7, 0.5), 1.0)
	b._blok(Vector2(0, -3.9), Vector2(1.4, 1.0), 1.0, STEEN.darkened(0.25))
	if not gepakt.has(9):
		b._blok(Vector2(0, -3.9), Vector2(0.5, 0.62), 1.75, GOUD, 1.0)                # het masker
		b._blok(Vector2(0, -3.64), Vector2(0.36, 0.1), 1.62, Color(0.9, 0.68, 0.4), 1.2)
		for k: float in [-0.3, 0.3]:
			b._blok(Vector2(k, -3.9), Vector2(0.14, 0.5), 1.6, Color(0.2, 0.35, 0.75), 1.0)
		b._punt(Vector2(0, -2.8), "het masker van Toetanjaap pakken" if gehaald == 0 else "het reservemasker pakken", "piramide:masker")
	for i in SCHATTEN.size():
		var q: Array = SCHATTEN[i]
		b._blok(q[2], Vector2(0.9, 0.9), 0.7, STEEN.darkened(0.2))
		if gepakt.has(i) or not _is_vol():
			continue
		b._ton(q[2], q[3], 0.7 + q[4], q[5], 0.7)
		if i == 1:
			for k: float in [-0.12, 0.12]:
				b._blok(q[2] + Vector2(k, 0), Vector2(0.1, 0.1), 1.8, q[5], 1.6)
		b._punt(q[2] * Vector2(0.78, 0.75), "%s pakken (%s)" % [q[0], Winkels.euro(_waarde(q[1]))], "piramide:schat%d" % i)
	for k: float in [-1.0, 1.0]:
		_fakkel(b, Vector2(k * 1.9, -4.8))
		_fakkel(b, Vector2(k * 5.8, 3.0))
	b._bord("HIER LIGT TOETANJAAP. NIET WAKKER MAKEN!", Vector2(0, -4.98), 2.7, 0.3, Color(1.0, 0.9, 0.6))


## De gaten in de gang: (y, lengte). Puin: (y, kant).
const GATEN := [-22.0, -9.0, 3.0, 13.0, 25.0]
const GAT := 1.9
const PUIN := [Vector2(-28.0, -1.0), Vector2(-16.0, 1.0), Vector2(-3.0, -1.0), Vector2(8.5, 1.0), Vector2(19.0, -1.0), Vector2(30.0, 1.0)]

func _maak_gang(b: Binnen) -> void:
	_zaal(b, Vector2(6, GANG_LANG), "RENNEN!", true)
	for y: float in GATEN:
		b._kleed(Vector2(0, y), Vector2(6, GAT), Color(0.02, 0.015, 0.02))
		for k: float in [-0.5, 0.5]:
			b._kleed(Vector2(0, y + k * (GAT + 0.2)), Vector2(6, 0.2), Color(0.95, 0.75, 0.25))
	for p: Vector2 in PUIN:
		b._blok(Vector2(p.y * 1.7, p.x), Vector2(2.4, 1.0), 1.1, STEEN.darkened(0.2))
		b._blok(Vector2(p.y * 2.1, p.x + 0.2), Vector2(1.3, 0.8), 1.8, STEEN.darkened(0.3), 1.1, 0.3)
	var y := -GANG_LANG * 0.5 + 4.0
	while y < GANG_LANG * 0.5:
		for k: float in [-1.0, 1.0]:
			_fakkel(b, Vector2(k * 2.9, y))
		y += 8.0
	b.kamer.bol = Vector3(0, rots, BOL)


# ---------------------------------------------------------------- spelen

func _ga_naar(z: Zaal) -> void:
	zaal = z
	var b := _spel.binnen
	b.vernieuw()
	var l := b.loper
	l.pos = Vector2(0, b.kamer.maat.y * 0.5 - 1.0)
	l.hoek = -PI * 0.5
	_tijd = 0.0
	_val = 0.0
	match z:
		Zaal.VLOER:
			_toon(ONTHOUD)
			_spel.melding.emit("Kijk goed! De groene tegels blijven liggen. De rest niet...", true)
		Zaal.DOOLHOF:
			_denk = 0.0
			_naar = mummie.pop.pos
			_spel.melding.emit("Zoek de gouden sleutel. En wat schuifelt daar?", true)
		Zaal.SCHAT:
			_spel.geluid.emit("kluis", _spel.speler.pos, 0.8)
			_spel.melding.emit("De schat van Toetanjaap! Pak wat je wilt, het masker als laatste" if _is_vol() else "Bijna alles is al weg. Alleen het reservemasker ligt er nog", true)
		Zaal.GANG:
			_naar_begin()
	_huisdier_mee()
	b.veranderd.emit()


## Je huisdier springt gewoon met je mee.
func _huisdier_mee() -> void:
	var d := _spel.huisdier.binnen
	if d:
		d.pos = _spel.binnen.loper.pos + Vector2(0.7, 0.4)


func _naar_begin() -> void:
	var l := _spel.binnen.loper
	l.pos = Vector2(0, -GANG_LANG * 0.5 + 4.5)
	l.hoek = PI * 0.5
	l.in_lucht = false
	l.hoogte = 0.0
	rots = -GANG_LANG * 0.5 - 1.5
	_tijd = 0.0
	_val = 0.0


func _toon(tijd: float) -> void:
	toont = tijd
	_spel.binnen.vernieuw()


## Pijn, maar nooit zoveel dat je knock-out gaat.
func _au(n: float) -> void:
	_spel.geluid.emit("oef", _spel.speler.pos, 0.8)
	if _spel.gezond.leven > n + 12.0:
		_spel.gezond.pijn(n)


## E bij een punt (vanuit Binnen.doe).
func doe(actie: String) -> void:
	var b := _spel.binnen
	if actie.begins_with("knop"):
		_druk(int(actie.trim_prefix("knop")))
	elif actie.begins_with("schat"):
		var i := int(actie.trim_prefix("schat"))
		gepakt.append(i)
		zak += _waarde(SCHATTEN[i][1])
		_spel.geluid.emit("geld", _spel.speler.pos, 0.7)
		_spel.melding.emit("In je zak: %s" % SCHATTEN[i][0])
		b.vernieuw()
	else:
		match actie:
			"lees":
				_spel.melding.emit("Op de muur: \"%s\"" % raadsel().replace("\n", " "))
			"verder":
				_ga_naar((zaal + 1) as Zaal)
			"sleutel":
				sleutel = true
				_spel.geluid.emit("klik", _spel.speler.pos, 1.0)
				_spel.melding.emit("De gouden sleutel! Nu naar de deur aan de overkant")
				var waar := mummie.pop.pos
				b.vernieuw()
				mummie.pop.pos = waar
				b.veranderd.emit()
			"masker":
				gepakt.append(9)
				zak += MASKER if gehaald == 0 else 1000
				_spel.geluid.emit("rommel", _spel.speler.pos, 0.9)
				_spel.geluid.emit("krak", _spel.speler.pos, 1.0)
				_ga_naar(Zaal.GANG)
				_spel.melding.emit("Klik. KLIK? De piramide trilt... er rolt iets aan. RENNEN!", true)


func _druk(i: int) -> void:
	if open:
		return
	if volgorde[gedrukt] == i:
		gedrukt += 1
		_spel.geluid.emit("startpiep", _spel.speler.pos, 0.4 + gedrukt * 0.1)
		if gedrukt == 4:
			open = true
			_spel.geluid.emit("kluis", _spel.speler.pos, 0.9)
			_spel.melding.emit("KRRRRR... de stenen deur schuift open!")
	else:
		gedrukt = 0
		_spel.geluid.emit("zoef", _spel.speler.pos, 0.9)
		_au(7.0)
		_spel.melding.emit(["PFFFT! Een pijltje in je bil. Lees het raadsel nog eens", "Fout! Er valt een emmer zand op je hoofd. Opnieuw", "TOET! De farao lacht je uit. Begin opnieuw"].pick_random())
	_spel.binnen.vernieuw()


func tik(dt: float) -> void:
	_tijd += dt
	match zaal:
		Zaal.VLOER: _tik_vloer(dt)
		Zaal.DOOLHOF: _tik_mummie(dt)
		Zaal.GANG: _tik_rots(dt)


func _tik_vloer(dt: float) -> void:
	var l := _spel.binnen.loper
	if toont > 0.0:
		toont -= dt
		if toont <= 0.0:
			_spel.binnen.vernieuw()
			return
	if l.in_lucht:
		return
	var t := Vector2i(floori(l.pos.x / TEGEL + KOLOMMEN * 0.5), floori(l.pos.y / TEGEL + RIJEN * 0.5))
	if t.x < 0 or t.y < 0 or t.x >= KOLOMMEN or t.y >= RIJEN or goede.has(t):
		return
	gaten[t] = true
	_au(9.0)
	_spel.geluid.emit("krak", _spel.speler.pos, 0.9)
	_spel.melding.emit(["KRAK! Weg tegel. Weg jij. Je klimt er weer uit", "AAAAH! Gelukkig lag er beneden een zachte krokodil", "Foute tegel! Je valt op de vorige schatzoeker"].pick_random(), true)
	l.pos = Vector2(0, _spel.binnen.kamer.maat.y * 0.5 - 1.0)
	l.hoek = -PI * 0.5
	l.snelheid = 0.0
	_huisdier_mee()
	_toon(2.5)


func _tik_mummie(dt: float) -> void:
	var l := _spel.binnen.loper
	var m := mummie.pop
	_denk -= dt
	if _tijd < 2.0:                                    # even de tijd om rond te kijken
		return
	if m.pos.distance_to(_naar) < 0.15 or _denk <= 0.0:
		_denk = 1.2
		var hier := _cel(m.pos)
		var doel := _cel(l.pos)
		_naar = l.pos if hier == doel else _midden(_stap_naar(hier, doel))
		if hier != doel and absf(m.pos.x - _midden(hier).x) > 0.3 and absf(m.pos.y - _midden(hier).y) > 0.3:
			_naar = _midden(hier)                      # eerst recht voor de opening gaan staan
	var weg := _naar - m.pos
	if weg.length() > 0.05:
		m.hoek = rotate_toward(m.hoek, weg.angle(), dt * 7.0)
		m.snelheid = MUMMIE
		m.stap += MUMMIE * dt
		m.pos = m.pos.move_toward(_naar, MUMMIE * dt)
	var ver := m.pos.distance_to(l.pos)
	if mummie.roep == "" and _tijd > 3.0 and fmod(_tijd, 5.0) < dt:
		mummie.roep = ["Mmmmmf!", "Wie heeft mijn wc-papier?", "Blijf eens staaaaan...", "Knuffel?"].pick_random()
		mummie.roep_tijd = 2.0
		_spel.geluid.emit("spook", _spel.speler.pos, clampf(1.0 - ver / 14.0, 0.1, 0.7))
	if ver < 0.85:
		_au(10.0)
		_spel.geluid.emit("boeh", _spel.speler.pos, 0.8)
		_spel.melding.emit("De mummie rolt je in wc-papier en zet je terug bij het begin", true)
		l.pos = _midden(Vector2i(N / 2, N - 1))
		l.hoek = -PI * 0.5
		l.snelheid = 0.0
		m.pos = _midden(Vector2i(N - 1 - _sleutelcel.x, 0))
		_naar = m.pos
		_tijd = 0.0
		_huisdier_mee()


func _tik_rots(dt: float) -> void:
	var b := _spel.binnen
	var l := b.loper
	if _tijd > 1.8:
		rots += l.ren_snelheid * 0.87 * minf(1.0, (_tijd - 1.8) * 0.8) * dt
	b.kamer.bol = Vector3(0, rots, BOL)
	veilig = l.pos.y > GANG_LANG * 0.5 - 2.0
	if _val > 0.0:                                     # je klimt uit een gat
		_val -= dt
		l.snelheid = 0.0
		l.pos = Vector2(l.pos.x, _val_y)
		l.hoogte = -0.8 * clampf(_val, 0.0, 1.0)
		if _val <= 0.0:
			l.hoogte = 0.0
			l.pos.y += GAT + 0.5
	elif not l.in_lucht:
		for y: float in GATEN:
			if absf(l.pos.y - y) < GAT * 0.5 - 0.15:
				_val = 0.8
				_val_y = y
				_spel.geluid.emit("oef", _spel.speler.pos, 0.8)
				_spel.melding.emit("Een gat! Klim eruit, snel!", true)
				break
	if veilig and l.pos.y > GANG_LANG * 0.5 - 1.0:
		b.uit()
	elif l.pos.y < rots + BOL:
		zak = int(zak * 0.75)
		_au(12.0)
		_spel.geluid.emit("plof", _spel.speler.pos, 1.0)
		_spel.melding.emit("PLETS! Zo plat als een pannenkoek. Een deel van de schat is kwijt. Nog een keer!", true)
		_naar_begin()
		_huisdier_mee()


var _val_y := 0.0


## Weer buiten (vanuit Binnen.uit, hoe je ook buiten kwam). Alleen via de gang houd je de schat.
func buiten() -> void:
	var gelukt := veilig and zaal == Zaal.GANG
	var n := zak
	_opnieuw()
	if not gelukt:
		return
	gehaald += 1
	vol_op = _spel.speeltijd + WEER_VOL
	_spel.geluid.emit("ontploffing", _spel.speler.pos, 0.5)
	_spel.geluid.emit("fanfare", _spel.speler.pos, 0.7)
	_spel.missies.uitslag.emit("DE SCHAT IS VAN JOU!", "Uit de piramide: %s" % Winkels.euro(n), true)
	_spel.verdien(n, "de schat van Toetanjaap")
	if gehaald == 1:
		_spel.meubels.dozen.append("masker")
		_spel.melding.emit("Het echte masker mag je houden! Zet het neer in je huis")


# ---------------------------------------------------------------- in beeld

func tekst() -> String:
	match zaal:
		Zaal.HAL:
			return "Zaal 1 van 5: open de stenen deur" if not open else "Zaal 1 van 5: de deur is open!"
		Zaal.VLOER:
			return "Zaal 2 van 5: loop over de goede tegels"
		Zaal.DOOLHOF:
			return "Zaal 3 van 5: %s" % ("naar de deur!" if sleutel else "zoek de gouden sleutel")
		Zaal.SCHAT:
			return "Zaal 4 van 5: de schat!   In je zak: %s" % Winkels.euro(zak)
	return "Zaal 5 van 5: REN!   In je zak: %s" % Winkels.euro(zak)


func hint() -> String:
	return "RENNEN en springen!" if zaal == Zaal.GANG else _spel.binnen.kamer.naam


## De extra balk rechtsonder: [hoe vol, kleur, tekst], of leeg.
func balk() -> Array:
	if not binnen():
		return []
	if zaal == Zaal.GANG:
		var ver := maxf(0.0, _spel.binnen.loper.pos.y - rots - BOL)
		return [clampf(ver / 12.0, 0.0, 1.0), Color(0.95, 0.3, 0.15) if ver < 4.0 else Color(0.95, 0.65, 0.15), "Rots"]
	if zaal == Zaal.DOOLHOF and mummie:
		var ver := mummie.pop.pos.distance_to(_spel.binnen.loper.pos)
		return [clampf(ver / 14.0, 0.0, 1.0), Color(0.95, 0.3, 0.15) if ver < 4.5 else Color(0.85, 0.8, 0.6), "Mummie"]
	return []
