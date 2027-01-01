class_name Zeepkist
extends RefCounted
## De zeepkistenrace van Mount Puf (Spel.zeepkist). Monteur Moer heeft een schuurtje aan de voet van de bergweg: daar kies je een
## kist, wielen en een toeter, en dan brengt hij je naar de top. Zonder motor naar beneden, tegen twee teamgenoten en de Klunsbende.
## Een plek op de baan = `s` (meters vanaf de top, over het midden van de bergweg) en `kant` (meters naar rechts).
## Tekenen: zeepkist_3d.gd / zeepkist_2d.gd.

enum Rit {NIETS, KIES, IN, AF, RACE, UIT}

const LETTER := Color(0.75, 0.15, 0.2)
# Het schuurtje, in eigen meters vanaf MIDDEN: +y = naar de weg, +x = bergop.
const MIDDEN := Vector2(817.0, 556.0)
const HOEK := -1.91
const VLOER := 23.2
const TERREIN := Rect2(-6.5, -5.5, 13.0, 10.5)
const SCHUUR := Rect2(-5.5, -5.0, 6.0, 4.0)
const PODIUM := Vector2(2.6, 0.2)
const BAAS := Vector2(-1.6, 1.6)

const START := 36.0
const FINISH := 796.0
const HALF := 4.4                           ## hier staat het lint
const SPRONG := 0.9                         ## zo hoog is een schans
const STEP := 7.0                           ## tot deze snelheid (m/s) helpt steppen met je voeten
const ZWAAR := 1.7                         ## zoveel keer de echte zwaartekracht: lekker snel
const SPLAT := 2.6                          ## zo lang zit de slagroom op je gezicht
## [naam, wat Moer zegt, luchtweerstand, grip, hoeveel vaart je houdt na een hooibaal]
const KISTEN := [
	["Badkuip", "Glad en gewoon goed. De kraan doet het nog.", 1.0, 1.0, 0.5],
	["Bed op wielen", "Stuurt fijn en is lekker zacht. Niet in slaap vallen!", 1.12, 1.2, 0.72],
	["Winkelwagen", "Licht en snel. Een wieltje doet raar. Dat hoort zo.", 0.92, 0.87, 0.42],
	["Reuzenfrikandel", "De snelste van allemaal! Maar hij glibbert. Van het vet.", 0.86, 0.8, 0.6]]
## [naam, wat Moer zegt, rolweerstand, grip, last van modder]
const WIELEN := [
	["Kinderwagenwielen", "De baby loopt nu. Ongeveer.", 0.35, 1.0, 1.0],
	["Skatewieltjes", "Rollen als een gek, maar glijden in de bocht.", 0.12, 0.88, 1.3],
	["Trekkerbanden", "Lomp en traag, maar modder? Welke modder?", 0.6, 1.18, 0.15]]
## [naam, geluid, zo ver hoort iedereen hem]
const TOETERS := [["Deurbel", "dingdong", 9.0], ["Koe in een doosje", "boe", 11.0], ["Stoomfluit", "stoomfluit", 14.0]]
## [naam, tempo van de anderen, prijs, prijs voor thuis]
const KLASSEN := [["Houten Hamer", 0.76, 2500, "zeep1"], ["Blikken Bel", 0.84, 6000, "zeep2"], ["Gouden Badeend", 0.89, 15000, "zeep3"]]
# Wat er op de weg ligt: (s, kant).
const BALEN: Array[Vector2] = [Vector2(112, -1.6), Vector2(146, 1.7), Vector2(258, 0.2), Vector2(306, -2.0), Vector2(325, 1.8), Vector2(428, 1.4), Vector2(506, -1.7), Vector2(618, 1.9), Vector2(646, -1.9), Vector2(672, 0.3)]
const SCHANSEN: Array[Vector2] = [Vector2(164, -1.0), Vector2(475, 1.0), Vector2(600, -1.2), Vector2(688, 1.0)]
const MODDER: Array[Vector2] = [Vector2(128, 1.4), Vector2(276, -1.3), Vector2(408, -1.4), Vector2(584, 1.6), Vector2(658, 2.0)]
const SNACKS: Array[Vector2] = [Vector2(70, -1.5), Vector2(238, 0.8), Vector2(292, 1.6), Vector2(338, -1.0), Vector2(398, 0.6), Vector2(560, 0.0), Vector2(576, -1.5), Vector2(634, 1.2)]
const KOEIEN: Array[float] = [452.0, 630.0]
const PRAAT := ["Monteur Moer: \"Remmen? Daar heb je toch voeten voor?\"", "Monteur Moer: \"Mijn oma reed vroeger in een wasmachine. Ze won. En ze was schoon.\"",
	"Monteur Moer: \"Er zit geen motor in. Dus die kan ook niet kapot!\"", "Monteur Moer: \"Pas op voor de Klunsbende. Die neemt taart mee.\""]
const BAAL := ["BOINK! Hooi in je oren", "BOINK! De koe had dat nog willen eten", "BOINK! Je niest. Hooikoorts!"]
const KOE := ["De koe kijkt je heel lang aan", "BOE! Zij had voorrang", "De koe beweegt niet. Jij wel. Achteruit."]
const TAART := ["SPLAT! Slagroom. Wel lekker", "SPLAT! Aardbei in je neus", "SPLAT! Het was ook nog taart van gisteren"]


class Rijder:
	var naam := ""
	var pop: Poppetje
	var kist := 0
	var wielen := 0
	var totaal := 0.0                 ## meters vanaf de top
	var kant := 0.0
	var wil := 0.0
	var v := 0.0
	var z := 0.0                      ## hoogte boven de weg
	var vz := 0.0
	var pos := Vector2.ZERO
	var hoogte := 0.0
	var hoek := 0.0
	var stuur := 0.0
	var klaar := 0.0                  ## zijn tijd (0 = rijdt nog)
	var boos := 0.0
	var klunst := false               ## gooit taarten


class Taart:
	var s := 0.0
	var kant := 0.0
	var vlucht := 1.0                 ## 1 = net gegooid, 0 = ligt op de weg
	var van := Vector3.ZERO
	var op := false

var rit := Rit.NIETS
var tijd := 0.0
var klok := 0.0
var kist := 0                         ## bewaard, net als wielen en toeter
var wielen := 0
var toeter := 0
var keuze := 0                        ## 0 = kist, 1 = wielen, 2 = toeter
var s := 0.0
var kant := 0.0
var z := 0.0
var vz := 0.0
var richting := 0.0
var vaart := Vector2.ZERO
var stuur := 0.0
var plat := false                     ## ligt plat in de kist: sneller, maar stuurt minder
var stept := false
var slagroom := 0.0
var klasse := 0
var donker := 0.0
var tegen: Array[Rijder] = []
var taarten: Array[Taart] = []
var koeien: Array[Dieren.Dier] = []
var balen: Array[float] = []          ## > 0 = omver, nog zoveel seconden
var snacks: Array[float] = []
var gewonnen := 0                     ## bekers, bewaard
var races := 0                        ## gewonnen races, bewaard
var beste := 0.0                      ## bewaard
var baas: Baas
var _toet := 0.0
var _tel := 0
var _bots := 0.0
var _gooi := 5.0
var _koe_boos := 0.0
var _in_modder := false
var _laatst := Vector2.INF
var _was_knop := 0.0
var _spel: Spel
var _rng := RandomNumberGenerator.new()
static var _lijn := PackedVector2Array()    ## een punt per meter
static var _naar := PackedFloat32Array()
static var _snel := PackedFloat32Array()    ## zo hard kun je hier (m/s)


func _init(spel: Spel) -> void:
	_spel = spel
	_rng.randomize()
	balen.resize(BALEN.size())
	snacks.resize(SNACKS.size())
	baas = Baas.new(spel, plek(BAAS), Color(0.2, 0.35, 0.65), PRAAT, [plek(BAAS) - Vector2.from_angle(HOEK).orthogonal() * 5.0, HOEK])
	_bouw(spel.gebouwen)


# ---------------------------------------------------------------- het schuurtje

static func plek(p: Vector2) -> Vector2:
	return MIDDEN + p.rotated(HOEK)


static func op_terrein(p: Vector2, marge := 0.0) -> bool:
	return p.distance_squared_to(MIDDEN) < 400.0 and TERREIN.grow(marge).has_point((p - MIDDEN).rotated(-HOEK))


static func vlak(p: Vector2, h: float) -> float:
	if p.distance_squared_to(MIDDEN) > 300.0:
		return h
	return lerpf(VLOER, h, smoothstep(0.0, 4.5, Vliegveld.buiten(TERREIN, (p - MIDDEN).rotated(-HOEK))))


func _bouw(g: Gebouwen) -> void:
	g._in_rooster(g._laag(plek(SCHUUR.get_center()), HOEK, SCHUUR.size, false, VLOER - 1.0, VLOER + 2.8))
	g._in_rooster(g._laag(plek(PODIUM), HOEK, Vector2(3.4, 2.4), false, VLOER - 1.0, VLOER + 0.25))


# ---------------------------------------------------------------- de baan

## De bergweg, van de top naar de voet.
func _maak_baan() -> void:
	if not _lijn.is_empty():
		return
	for w: Wegen.Weg in _spel.wegen.wegen:
		if w.soort != Wegen.Soort.BERGWEG:
			continue
		var d := w.punten.duplicate()
		d.reverse()
		var i := 0
		var rest := 0.0
		_lijn.append(d[0])
		while i < d.size() - 1:
			var l := d[i].distance_to(d[i + 1])
			if rest + 1.0 <= l:
				rest += 1.0
				_lijn.append(d[i].lerp(d[i + 1], rest / l))
			else:
				rest -= l
				i += 1
		break
	var n := _lijn.size()
	for i in n:
		_naar.append((_lijn[mini(i + 2, n - 1)] - _lijn[maxi(i - 2, 0)]).angle())
	for i in n:
		var draai := absf(angle_difference(_naar[maxi(i - 3, 0)], _naar[mini(i + 3, n - 1)])) / 6.0
		_snel.append(minf(19.0, sqrt(11.5 / maxf(draai, 0.001))))
	for i in range(n - 2, -1, -1):             # op tijd remmen voor de bocht
		_snel[i] = minf(_snel[i], sqrt(_snel[i + 1] * _snel[i + 1] + 2.0 * 4.5))


static func lengte() -> float:
	return _lijn.size() - 1.0


static func richting_op(m: float) -> float:
	var i := clampi(int(m), 0, _naar.size() - 2)
	return lerp_angle(_naar[i], _naar[i + 1], clampf(m - i, 0.0, 1.0))


static func op(m: float, k := 0.0) -> Vector2:
	var i := clampi(int(m), 0, _lijn.size() - 2)
	return _lijn[i].lerp(_lijn[i + 1], clampf(m - i, 0.0, 1.0)) + Vector2.from_angle(richting_op(m) + PI * 0.5) * k


## Waar op de baan is p? (s, kant), alleen gezocht in de buurt van `rond`.
static func zoek(p: Vector2, rond: float) -> Vector2:
	var beste_d := INF
	var i0 := clampi(int(rond) - 10, 0, _lijn.size() - 2)
	var uit := Vector2(rond, 0.0)
	for i in range(i0, mini(i0 + 24, _lijn.size() - 1)):
		var ab := _lijn[i + 1] - _lijn[i]
		var t := clampf((p - _lijn[i]).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		var d := p.distance_squared_to(_lijn[i] + ab * t)
		if d < beste_d:
			beste_d = d
			uit.x = i + t
	var opzij := p - op(uit.x)
	uit.y = opzij.length() * (1.0 if opzij.dot(Vector2.from_angle(richting_op(uit.x) + PI * 0.5)) >= 0.0 else -1.0)
	return uit


# ---------------------------------------------------------------- opslag

func bewaar() -> Dictionary:
	return {"kist": kist, "wielen": wielen, "toeter": toeter, "gewonnen": gewonnen, "races": races, "beste": beste}


func begin(d: Dictionary) -> void:
	_los()
	kist = clampi(int(d.get("kist", 0)), 0, KISTEN.size() - 1)
	wielen = clampi(int(d.get("wielen", 0)), 0, WIELEN.size() - 1)
	toeter = clampi(int(d.get("toeter", 0)), 0, TOETERS.size() - 1)
	gewonnen = clampi(int(d.get("gewonnen", 0)), 0, KLASSEN.size())
	races = int(d.get("races", 0))
	beste = float(d.get("beste", 0.0))


## Wie nu opslaat, staat straks weer bij Moer.
static func veilig() -> Vector3:
	var p := plek(Vector2(0.0, 3.6))
	return Vector3(p.x, p.y, VLOER)


func bezig() -> bool:
	return rit != Rit.NIETS


## Zit de speler in zijn kist?
func in_kist() -> bool:
	return rit in [Rit.AF, Rit.RACE, Rit.UIT]


func snelheid() -> float:
	return vaart.length()


# ---------------------------------------------------------------- de knop E

func hint() -> String:
	match rit:
		Rit.KIES:
			return "Links en rechts = %s kiezen   E = %s" % [["kist", "wielen", "toeter"][keuze], "verder" if keuze < 2 else "naar de top!"]
		Rit.AF:
			return "Vooruit = plat liggen of steppen, achteruit = remmen"
		Rit.RACE:
			if _wil_stoppen():
				return "E = opgeven"
			return "E = toeteren" if tijd < 12.0 else ""
		Rit.IN, Rit.UIT:
			return ""
	return "E = zeepkistenrace (%s)" % KLASSEN[mini(gewonnen, KLASSEN.size() - 1)][0] if baas.naast() else ""


func _wil_stoppen() -> bool:
	return rit == Rit.RACE and snelheid() < 1.0 and tijd > 4.0 and _spel.mag_sturen() and Input.is_action_pressed("loop_achteruit")


func doe() -> bool:
	match rit:
		Rit.KIES:
			keuze += 1
			_spel.geluid.emit("klik", _spel.speler.pos, 0.8)
			if keuze == 3:
				keuze = 2
				_zet_rit(Rit.IN)
			else:
				_zeg_keuze()
			return true
		Rit.RACE:
			if _wil_stoppen():
				_los()
				_naar_moer()
				_spel.melding.emit("Monteur Moer: \"Opgeven mag. De berg loopt niet weg.\"", true)
			else:
				_toeter()
			return true
		Rit.IN, Rit.AF, Rit.UIT:
			return true
	if not baas.naast():
		return false
	if _spel.politie.sterren() > 0:
		_spel.melding.emit("Monteur Moer: \"Eerst die sterren kwijt. Een badkuip wint het niet van de politie.\"", true)
	elif _spel.klimaat.sneeuw_dek > 0.5:
		_spel.melding.emit("Monteur Moer: \"Er ligt sneeuw op de berg. Dan glijdt alles weg, ook ik. Kom later terug!\"", true)
	else:
		keuze = 0
		var sp := _spel.speler
		sp.pos = plek(Vector2(-0.4, 2.9))
		sp.hoogte = VLOER
		sp.hoek = (plek(PODIUM) - sp.pos).angle()
		sp.snelheid = 0.0
		_zet_rit(Rit.KIES)
		_zeg_keuze()
	return true


func _zeg_keuze() -> void:
	match keuze:
		0: _spel.melding.emit("Monteur Moer: \"%s\"" % KISTEN[kist][1], true)
		1: _spel.melding.emit("Monteur Moer: \"%s\"" % WIELEN[wielen][1], true)
		2:
			_spel.melding.emit("Monteur Moer: \"Luister! Mooi he?\"", true)
			_spel.geluid.emit(TOETERS[toeter][1], _spel.speler.pos, 0.8)


func _zet_rit(r: Rit) -> void:
	rit = r
	tijd = 0.0
	_laatst = _spel.speler.pos


func _toeter() -> void:
	if _toet > 0.0:
		return
	_toet = 2.5
	_spel.geluid.emit(TOETERS[toeter][1], _spel.speler.pos, 1.0)
	var ver: float = TOETERS[toeter][2]
	for t in tegen:                                    # wie voor je rijdt, schrikt en gaat opzij
		if t.totaal > s and t.totaal < s + ver:
			t.wil = clampf(t.kant + (2.6 if t.kant > kant else -2.6), -3.2, 3.2)
			t.v *= 0.9
			t.boos = 1.5
	for i in koeien.size():
		if KOEIEN[i] > s and KOEIEN[i] < s + ver * 3.0:      # de koe loopt wat sneller door
			_haast[i] = 3.0

var _haast := [0.0, 0.0]
var _koe_kant := [0.0, 0.0]
var _koe_naar := [1.0, -1.0]


## Alles los: de speler staat weer op zijn eigen benen.
func _los() -> void:
	if rit == Rit.NIETS:
		return
	rit = Rit.NIETS
	donker = 0.0
	var sp := _spel.speler
	sp.in_stoel = false
	sp.zit = false
	sp.stuurt = false
	sp.juicht = false
	sp.snelheid = 0.0
	sp.vz = 0.0
	sp.in_lucht = false
	sp.hoogte = _spel.grond_onder(sp.pos, sp.hoogte + 0.5)
	vaart = Vector2.ZERO
	slagroom = 0.0
	tegen.clear()
	taarten.clear()
	for k in koeien:
		_spel.dieren.lijst.erase(k)
	koeien.clear()


func _naar_moer() -> void:
	var q := veilig()
	_spel.speler.pos = Vector2(q.x, q.y)
	_spel.speler.hoogte = q.z


# ---------------------------------------------------------------- elke tik

func tik(dt: float) -> void:
	baas.tik(dt, false)
	if baas.v and baas.v.naam != "Monteur Moer":
		baas.v.naam = "Monteur Moer"
	if rit == Rit.NIETS:
		return
	tijd += dt
	var sp := _spel.speler
	if not _spel.te_voet or _spel.binnen.kamer or _spel.zit_vast() or _spel.missies.actief or sp.pos.distance_to(_laatst) > 0.6:
		var hier := Vector3(sp.pos.x, sp.pos.y, sp.hoogte)      # iemand anders heeft hem verplaatst
		_los()
		sp.pos = Vector2(hier.x, hier.y)
		sp.hoogte = hier.z
		return
	match rit:
		Rit.KIES:
			_tik_kies()
		Rit.IN:
			donker = clampf(tijd * 1.6, 0.0, 1.0)
			if tijd > 1.0:
				_zet_op()
		Rit.AF:
			donker = clampf(1.8 - tijd * 1.2, 0.0, 1.0)
			_tik_aftellen(dt)
		Rit.RACE:
			klok += dt
			_tik_kist(dt, Input.get_axis("loop_achteruit", "loop_vooruit") if _spel.mag_sturen() else 0.0)
			_tik_tegen(dt)
			_tik_spullen(dt)
			_tik_taarten(dt)
			_tik_koeien(dt)
			if s >= FINISH:
				_finish()
		Rit.UIT:
			_tik_kist(dt, -0.7)
			_tik_tegen(dt)
			_tik_taarten(dt)
			_tik_koeien(dt)
			if tijd > 4.5 and snelheid() < 0.5:
				_los()
	_laatst = sp.pos


func _tik_kies() -> void:
	var sp := _spel.speler
	var knop := Input.get_axis("links", "rechts") if _spel.mag_sturen() else 0.0
	var stap := 0
	if absf(knop) > 0.5 and absf(_was_knop) <= 0.5:
		stap = signi(int(signf(knop)))
	_was_knop = knop
	if _spel.mag_sturen() and Input.is_action_pressed("loop_achteruit") and tijd > 0.5:      # weglopen
		_los()
		_naar_moer()
		return
	if stap == 0:
		return
	match keuze:
		0: kist = posmod(kist + stap, KISTEN.size())
		1: wielen = posmod(wielen + stap, WIELEN.size())
		2: toeter = posmod(toeter + stap, TOETERS.size())
	_spel.geluid.emit("klik", sp.pos, 0.4)
	_zeg_keuze()


## In het donker: iedereen naar de top.
func _zet_op() -> void:
	_maak_baan()
	klasse = mini(gewonnen, KLASSEN.size() - 1)
	klok = 0.0
	s = START - 5.0
	kant = 1.5
	z = 0.0
	vz = 0.0
	stuur = 0.0
	vaart = Vector2.ZERO
	slagroom = 0.0
	_tel = 0
	_toet = 0.0
	_gooi = 5.0
	balen.fill(0.0)
	snacks.fill(0.0)
	taarten.clear()
	for b: Verkeer.Bestuurder in _spel.verkeer.bestuurders.duplicate():      # de berg is afgezet
		if b.haast == 0.0 and not b.blijft and b.auto.pos.distance_to(Vector2(925.0, 455.0)) < 200.0:
			_spel.verkeer.weg_ermee(b)
	_ruim_op()
	tegen.clear()
	var namen: Array = Team.LEDEN.keys().filter(func(w): return w != _spel.team.wie)
	namen.shuffle()
	var kisten := range(KISTEN.size()).filter(func(k): return k != kist)
	kisten.shuffle()
	for i in 3:
		var t := Rijder.new()
		if i < 2:
			t.pop = _spel.team.maak(namen[i])
			t.naam = t.pop.naam
		else:
			t.klunst = true
			t.naam = "De Klunsbende"
			t.pop = Poppetje.new()
			t.pop.zet_uiterlijk({"haar": "26180f", "shirt": "333338", "broek": "1f1f24", "kapsel": 0})
			t.pop.extra = "masker"
			t.pop.boevenpak = true
		t.pop.zit = true
		t.pop.stuurt = true
		t.pop.in_stoel = true
		t.kist = kisten[i]
		t.wielen = _rng.randi() % WIELEN.size()
		t.totaal = START - (0.0 if i < 2 else 5.0)
		t.kant = [-1.5, 1.5, -1.5][i]
		t.wil = t.kant
		tegen.append(t)
	for i in KOEIEN.size():
		var k := _spel.dieren.maak(Dieren.Soort.KOE, op(KOEIEN[i]))
		k.blok = true
		k.vast = true
		k.staat = Dieren.Staat.LOOP
		koeien.append(k)
		_spel.dieren.lijst.append(k)
		_koe_kant[i] = -2.5 if i == 0 else 2.5
	var sp := _spel.speler
	sp.pos = op(s, kant)
	richting = richting_op(s)
	sp.zit = true
	sp.stuurt = true
	sp.in_stoel = true
	sp.in_lucht = false
	_zet_neer()
	_zet_tegen(0.0)
	_tik_koeien(0.0)
	_spel.zoek_zichtbare()
	_zet_rit(Rit.AF)


## Staat er een auto op de baan? Moer zet hem netjes opzij.
func _ruim_op() -> void:
	for m in range(4, int(lengte()), 8):
		for a in _spel.wagenpark.rond(op(m), 9.0).duplicate():
			var q := zoek(a.pos, m)
			if absf(q.y) < HALF + 1.6 and a.pos.distance_to(op(q.x, q.y)) < 1.0:
				var d := 7.5 if q.y >= 0.0 else -7.5
				if _spel.gebouwen.botsing(op(q.x, d), 2.5, _spel.terrein.hoogte(op(q.x, d))) != Vector2.ZERO:
					d = -d
				a.pos = op(q.x, d)
				a.hoek = richting_op(q.x)
				a.snelheid = 0.0
				if not is_nan(a.hoogte):
					a.hoogte = _spel.terrein.hoogte(a.pos)
				_spel.wagenpark.verplaatst(a)


func _tik_aftellen(dt: float) -> void:
	_tik_koeien(dt)
	_zet_neer()
	_zet_tegen(dt)
	var n := ceili(4.8 - tijd)
	if n != _tel and n > 0 and n <= 3:
		_tel = n
		_spel.geluid.emit("startpiep", _spel.speler.pos, 0.7)
		_spel.melding.emit(str(n), true)
	if tijd >= 4.8:
		_zet_rit(Rit.RACE)
		donker = 0.0
		vaart = Vector2.from_angle(richting) * 4.0
		_spel.geluid.emit("startpiep", _spel.speler.pos, 1.0)
		_spel.melding.emit("ROLLEN MAAR!", true)


func _helling(p: Vector2, kijk: Vector2) -> float:      ## meer dan nul = naar beneden
	return (_spel.terrein.hoogte(p - kijk) - _spel.terrein.hoogte(p + kijk)) * 0.5


## Rollen, sturen en remmen. gas: 1 = plat liggen of steppen, onder nul = remmen.
func _tik_kist(dt: float, gas: float) -> void:
	var sp := _spel.speler
	var k: Array = KISTEN[kist]
	var w: Array = WIELEN[wielen]
	_toet -= dt
	_bots -= dt
	slagroom = maxf(0.0, slagroom - dt)
	stuur = lerpf(stuur, Input.get_axis("links", "rechts") if _spel.mag_sturen() and rit == Rit.RACE else 0.0, minf(1.0, dt * 9.0))
	var kijk := Vector2.from_angle(richting)
	var voor := vaart.dot(kijk)
	var opzij := vaart - kijk * voor
	var grip: float = k[3] * w[3] * (1.0 - 0.15 * _spel.klimaat.nat)
	stept = false
	plat = false
	if z <= 0.0:
		stept = gas > 0.1 and voor < STEP
		plat = gas > 0.1 and not stept
		var draai := minf(1.75, 13.0 * grip / maxf(absf(voor), 1.0)) * (0.8 if plat else 1.0) * clampf(absf(voor) / 3.0, 0.3, 1.0)
		richting += stuur * draai * dt
		if absf(stuur) < 0.15 and voor > 1.0:            # laat je los, dan volgt hij de weg een beetje
			richting = lerp_angle(richting, richting_op(s) - signf(kant) * 0.22 * clampf(absf(kant) - 2.6, 0.0, 1.0), minf(1.0, dt * 1.4))
		kijk = Vector2.from_angle(richting)
		voor = vaart.dot(kijk)
		opzij = vaart - kijk * voor
		opzij *= exp(-5.0 * grip * dt)
		var a: float = 9.8 * ZWAAR * _helling(sp.pos, kijk) - w[2] * signf(voor)
		if stept:
			a += 3.4
		if gas < -0.1:
			voor = move_toward(voor, 0.0, 8.5 * absf(gas) * dt)
			a = maxf(a - 4.0, 0.0) if voor < 1.0 else a      # op de rem blijf je staan
		if _in_modder:
			a -= 6.0 * w[4] * clampf((voor - 4.0) / 4.0, 0.0, 1.0)
		voor += a * dt
	voor -= 0.0052 * k[2] * (0.72 if plat else 1.0) * voor * absf(voor) * dt
	voor = clampf(voor, -3.0, 27.0)
	vaart = kijk * voor + opzij
	sp.pos += vaart * dt
	var q := zoek(sp.pos, s)
	if absf(q.y) > HALF - 0.6:                          # in het lint met de strobalen
		var midden := op(q.x)                          # recht naar het midden duwen: in een scherpe bocht is dat niet precies opzij
		var muur := (sp.pos - midden).normalized()
		var langs := muur.angle() - PI * 0.5 * signf(q.y)
		sp.pos = midden + muur * (HALF - 0.6)
		q.y = signf(q.y) * (HALF - 0.6)
		var hard := vaart.dot(muur)
		if hard > 0.0:
			vaart -= muur * hard * 1.35
			vaart *= exp(-0.7 * dt) if hard < 2.0 else 0.82
			richting = lerp_angle(richting, langs, 0.25 if hard > 2.0 else 0.06)
			if hard > 3.0 and _bots <= 0.0:
				_bots = 0.7
				_spel.geluid.emit("plof", sp.pos, 0.7)
	if q.x <= 2.0 or q.x >= lengte() - 2.0:
		vaart *= exp(-6.0 * dt)
	s = q.x
	kant = q.y
	_spring(dt)
	_zet_neer()


func _spring(dt: float) -> void:
	if z > 0.0 or vz > 0.0:
		vz -= 9.8 * dt
		z += vz * dt
		if z <= 0.0:
			z = 0.0
			vz = 0.0
			_spel.geluid.emit("klap", _spel.speler.pos, 0.4)
	elif snelheid() > 5.0:
		for q in SCHANSEN:
			if s > q.x and s < q.x + 1.0 and absf(kant - q.y) < 1.4:
				z = SPRONG
				vz = minf(1.0 + snelheid() * 0.2, 5.0)
				_spel.geluid.emit("zoef", _spel.speler.pos, 0.7)
				if _spel.speler.pos.distance_to(_laatst) > 0.0:
					_spel.melding.emit(["WIEEEE!", "JIHAAA!", "Kijk mam, zonder wielen!"][_rng.randi() % 3], true)


## Waar een kist staat en hoe hij helt.
func stand(p: Vector2, hoek: float, hoog: float, leun: float) -> Transform3D:
	var voor := Vector2.from_angle(hoek)
	var a := _spel.terrein.hoogte(p + voor * 0.9)
	var b := _spel.terrein.hoogte(p - voor * 0.9)
	return Transform3D(Basis(Vector3.UP, -hoek) * Basis(Vector3.BACK, atan2(a - b, 1.8) + (0.12 if hoog > 0.3 else 0.0)) * Basis(Vector3.RIGHT, leun), Vector3(p.x, (a + b) * 0.5 + hoog, p.y))


func _zet_neer() -> void:
	var sp := _spel.speler
	var t := stand(sp.pos, richting, _op_schans(s, kant) if z <= 0.0 else z, stuur * 0.09 * clampf(snelheid() / 10.0, 0.0, 1.0))
	sp.hoogte = t.origin.y
	sp.hoek = richting
	sp.snelheid = 0.0
	sp.in_lucht = false
	sp.juicht = z > 0.6
	sp.stoel = t * Transform3D(Basis.IDENTITY, zitplek(kist, plat))


static func zitplek(k: int, plat_nu := false) -> Vector3:
	return [Vector3(-0.25, 0.62, 0), Vector3(-0.3, 0.84, 0), Vector3(-0.1, 0.86, 0), Vector3(-0.2, 0.98, 0)][k] - (Vector3(0, 0.16, 0) if plat_nu else Vector3.ZERO)


## Rijdt hij net de schans op?
func _op_schans(m: float, k: float) -> float:
	for q in SCHANSEN:
		if m > q.x - 3.0 and m <= q.x and absf(k - q.y) < 1.4:
			return SPRONG * (m - q.x + 3.0) / 3.0
	return 0.0


# ---------------------------------------------------------------- wat er op de weg ligt

func _tik_spullen(dt: float) -> void:
	var sp := _spel.speler
	for i in balen.size():
		balen[i] -= dt
		if balen[i] <= 0.0 and z < 0.7 and absf(BALEN[i].x - s - 0.7) < 1.1 and absf(BALEN[i].y - kant) < 1.25:
			balen[i] = 15.0
			vaart *= KISTEN[kist][4]
			_spel.geluid.emit("plof", sp.pos, 0.9)
			_spel.melding.emit(BAAL[_rng.randi() % BAAL.size()], true)
	for i in snacks.size():
		snacks[i] -= dt
		if snacks[i] <= 0.0 and z < 1.2 and absf(SNACKS[i].x - s) < 1.2 and absf(SNACKS[i].y - kant) < 1.3:
			snacks[i] = 15.0
			vaart += Vector2.from_angle(richting) * 5.0
			_spel.geluid.emit("hap", sp.pos, 0.8)
			_spel.geluid.emit("zoef", sp.pos, 0.6)
	var was := _in_modder
	_in_modder = false
	if z <= 0.0:
		for q in MODDER:
			_in_modder = _in_modder or absf(q.x - s) < 3.0 and absf(q.y - kant) < 1.6
	if _in_modder and not was:
		_spel.geluid.emit("plons", sp.pos, 0.5)


func _tik_koeien(dt: float) -> void:
	_koe_boos -= dt
	for i in koeien.size():
		var k := koeien[i]
		if not _spel.dieren.lijst.has(k):
			_spel.dieren.lijst.append(k)
		_haast[i] = maxf(0.0, _haast[i] - dt)
		var v := 2.8 if _haast[i] > 0.0 else 0.8
		_koe_kant[i] += _koe_naar[i] * v * dt
		if absf(_koe_kant[i]) > 3.4:
			_koe_kant[i] = signf(_koe_kant[i]) * 3.4
			if _haast[i] <= 0.0:                       # schrikt hij van de toeter, dan blijft hij even aan de kant
				_koe_naar[i] = -signf(_koe_kant[i])
			v = 0.0
		k.pos = op(KOEIEN[i], _koe_kant[i])
		k.hoek = richting_op(KOEIEN[i]) + PI * 0.5 * _koe_naar[i]
		k.grond = _spel.terrein.hoogte(k.pos)
		k.hoogte = k.grond
		k.staat = Dieren.Staat.LOOP
		k.snelheid = v
		k.stap += v * dt * 0.9
		k.rol = 0.0
		k.roep_tijd -= dt
		if k.roep_tijd <= 0.0:
			k.roep = ""
		if rit == Rit.RACE and z < 1.4 and _koe_boos <= 0.0 and absf(KOEIEN[i] - s - 0.8) < 1.3 and absf(_koe_kant[i] - kant) < 1.7:
			_koe_boos = 2.5
			_haast[i] = 2.5
			vaart *= -0.25                             # de koe wint altijd
			k.roep = "BOE!"
			k.roep_tijd = 2.0
			_spel.geluid.emit("boe", k.pos, 1.0)
			_spel.geluid.emit("klap", k.pos, 0.5)
			_spel.melding.emit(KOE[_rng.randi() % KOE.size()], true)


## De Klunsbende gooit met taart: naar voren naar jou, of hij laat er eentje voor je vallen.
func _tik_taarten(dt: float) -> void:
	_gooi -= dt
	for t in tegen:
		if not t.klunst or _gooi > 0.0 or rit != Rit.RACE or t.klaar > 0.0:
			continue
		var ver := t.totaal - s
		if ver < -22.0 or ver > 28.0 or absf(ver) < 3.0:
			continue
		_gooi = _rng.randf_range(9.0, 13.0) - klasse
		var q := Taart.new()
		q.van = Vector3(t.pos.x, t.hoogte + 1.5, t.pos.y)
		q.s = clampf(s + snelheid() * 1.0 + 2.0 if ver < 0.0 else t.totaal - 3.0, 10.0, FINISH)
		q.kant = clampf(kant + _rng.randf_range(-2.3, 2.3), -3.4, 3.4)
		taarten.append(q)
		t.pop.gooit = 1.0
		_spel.geluid.emit("zoef", t.pos, 0.5)
	for i in range(taarten.size() - 1, -1, -1):
		var q := taarten[i]
		if q.vlucht > 0.0:
			q.vlucht = maxf(0.0, q.vlucht - dt)
			if q.vlucht <= 0.0:
				_spel.geluid.emit("kwak", op(q.s, q.kant), 0.4)
		elif q.s < s - 30.0:
			taarten.remove_at(i)
			continue
		if q.vlucht < 0.15 and z < 0.8 and rit == Rit.RACE and absf(q.s - s) < 1.4 and absf(q.kant - kant) < 1.15:
			taarten.remove_at(i)
			slagroom = SPLAT
			vaart *= 0.72
			_spel.geluid.emit("kwak", _spel.speler.pos, 1.0)
			_spel.melding.emit(TAART[_rng.randi() % TAART.size()], true)


# ---------------------------------------------------------------- de anderen

## Op welke plaats lig je?
func plaats() -> int:
	return 1 + tegen.filter(func(t): return t.klaar > 0.0 and rit == Rit.RACE or t.totaal > s).size()


func _tik_tegen(dt: float) -> void:
	var sp := _spel.speler
	for i in tegen.size():
		var t := tegen[i]
		t.boos -= dt
		t.pop.gooit = maxf(0.0, t.pop.gooit - dt * 2.5)
		var ver := clampf((s - t.totaal) * 0.0022, -0.07, 0.07)      # blijft een beetje in de buurt
		var m := clampi(int(t.totaal), 0, _snel.size() - 1)
		var wens: float = _snel[m] * (KLASSEN[klasse][1] - 0.025 * i) * (1.0 + ver)
		if t.totaal > FINISH:
			wens = 0.0
		# Hij rolt net als jij: bergop en op het vlakke gaat het langzamer.
		var a: float = 9.8 * ZWAAR * _helling(t.pos, Vector2.from_angle(t.hoek)) - 0.3 - 0.0048 * t.v * t.v - (1.0 - KLASSEN[klasse][1]) * 3.5 + (3.4 if t.v < STEP else 0.0)
		t.v = maxf(0.0, t.v - 8.0 * dt) if t.v > wens + 0.5 else minf(maxf(wens, t.v), t.v + maxf(a, -3.0) * dt)
		t.totaal = minf(t.totaal + t.v * dt, lengte() - 3.0 - i * 3.0)
		if _rng.randf() < dt * 0.35:
			t.wil = _rng.randf_range(-2.8, 2.8)
		for q in BALEN:                                  # om de balen heen
			if q.x > t.totaal and q.x < t.totaal + 16.0 and absf(t.wil - q.y) < 1.7:
				t.wil = q.y + (2.1 if q.y < 0.0 else -2.1)
		for j in KOEIEN.size():
			if KOEIEN[j] > t.totaal - 1.0 and KOEIEN[j] < t.totaal + 20.0 and absf(t.wil - _koe_kant[j]) < 2.3:
				t.wil = -3.3 if _koe_kant[j] > 0.0 else 3.3
		for q in SNACKS:
			if absf(q.x - t.totaal) < 0.3 and absf(q.y - t.kant) < 1.2:
				t.v = minf(t.v + 1.5, 20.0)
		for o in tegen:
			if o != t and absf(o.totaal - t.totaal) < 2.6 and absf(o.kant - t.kant) < 1.5:
				t.kant += (1.0 if t.kant > o.kant else -1.0) * dt * 2.0
		t.kant = clampf(move_toward(t.kant, t.wil, dt * minf(2.6, t.v * 0.3)), -3.6, 3.6)
		if t.z > 0.0 or t.vz > 0.0:
			t.vz -= 9.8 * dt
			t.z = maxf(0.0, t.z + t.vz * dt)
			if t.z <= 0.0:
				t.vz = 0.0
		else:
			for q in SCHANSEN:
				if t.v > 5.0 and t.totaal > q.x and t.totaal < q.x + 1.0 and absf(t.kant - q.y) < 1.4:
					t.z = SPRONG
					t.vz = minf(1.0 + t.v * 0.2, 5.0)
		if t.klaar <= 0.0 and rit == Rit.RACE and t.totaal >= FINISH:
			t.klaar = klok
	_zet_tegen(dt)
	for t in tegen:                                      # botsen met jou
		var ds := t.totaal - s
		var dk := t.kant - kant
		if absf(ds) > 2.1 or absf(dk) > 1.25 or absf(t.z - z) > 0.9:
			continue
		var opz := Vector2.from_angle(richting_op(s) + PI * 0.5)
		var duw := (1.25 - absf(dk)) * (1.0 if dk >= 0.0 else -1.0)
		t.kant = clampf(t.kant + duw * 0.5, -3.7, 3.7)
		sp.pos -= opz * duw * 0.25
		vaart -= opz * duw * 1.5
		if t.boos <= 0.0:
			t.boos = 1.2
			if ds > 0.8 and snelheid() > t.v:            # van achteren ertegenaan: hij krijgt een zetje
				t.v += 1.0
				vaart *= 0.92
			_spel.geluid.emit("klap", sp.pos, 0.45)
	_zet_neer()


func _zet_tegen(dt: float) -> void:
	for t in tegen:
		t.pos = op(t.totaal, t.kant)
		t.stuur = lerpf(t.stuur, clampf(angle_difference(richting_op(t.totaal), richting_op(t.totaal + 4.0)) * 3.0 + (t.wil - t.kant) * 0.15, -1.0, 1.0), minf(1.0, dt * 6.0))
		t.hoek = richting_op(t.totaal) + clampf(t.wil - t.kant, -1.0, 1.0) * 0.13 * minf(1.0, t.v * 0.15)
		var st := stand(t.pos, t.hoek, _op_schans(t.totaal, t.kant) if t.z <= 0.0 else t.z, t.stuur * 0.09)
		t.hoogte = st.origin.y
		t.pop.pos = t.pos
		t.pop.hoogte = t.hoogte
		t.pop.hoek = t.hoek
		t.pop.stoel = st * Transform3D(Basis.IDENTITY, zitplek(t.kist))
		t.pop.juicht = t.z > 0.6


func _finish() -> void:
	var p := plaats()
	_zet_rit(Rit.UIT)
	var record := beste <= 0.0 or klok < beste
	if record:
		beste = klok
	var kl: Array = KLASSEN[klasse]
	var tekst_u := "%s   Jouw tijd: %s" % [kl[0], Races.klok(klok)]
	_spel.geluid.emit("juich", _spel.speler.pos, 0.8)
	if p == 1:
		races += 1
		var eerst := klasse >= gewonnen
		gewonnen = maxi(gewonnen, klasse + 1)
		_spel.missies.uitslag.emit("GEWONNEN!", tekst_u, true)
		_spel.geluid.emit("fanfare", _spel.speler.pos, 0.7)
		_spel.verdien(kl[2] if eerst else kl[2] / 4, "voor de %s" % kl[0])
		if eerst:
			_spel.meubels.dozen.append(kl[3])
			_spel.melding.emit("De %s staat in een doos bij de deur van je huis" % kl[0] if _spel.bezit.huis_van(_spel.team.wie) else "De %s is van jou! Koop een huis (W op de kaart) om hem neer te zetten" % kl[0])
			_spel.melding.emit("Monteur Moer: \"%s\"" % ("De volgende race is sneller. Smeer je wielen alvast maar in!" if klasse < KLASSEN.size() - 1 else "De Gouden Badeend! Kwaak! Jij bent de baas van de berg!"))
	else:
		_spel.missies.uitslag.emit("%dE PLAATS" % p, tekst_u, false)
		_spel.verdien([600, 300, 100][p - 2], "troostprijs")
		_spel.melding.emit("Monteur Moer: \"%s\"" % ["Zo dichtbij! Plat liggen op het rechte stuk, dat helpt.", "Rem VOOR de bocht, niet erin.", "Je was wel de mooiste laatste ooit."][p - 2])
	if record:
		_spel.melding.emit("Nieuw record: %s!" % Races.klok(klok))


# ---------------------------------------------------------------- in beeld

func tekst() -> String:
	match rit:
		Rit.KIES:
			return "Kist: %s\nWielen: %s\nToeter: %s" % [_pijl(0, KISTEN[kist][0]), _pijl(1, WIELEN[wielen][0]), _pijl(2, TOETERS[toeter][0])]
		Rit.AF:
			return "%s: rol als eerste de berg af!" % KLASSEN[klasse][0]
		Rit.RACE:
			return "%de van %d   nog %d m   %s" % [plaats(), tegen.size() + 1, maxi(0, int(FINISH - s)), Races.klok(klok)]
	return ""


func _pijl(nr: int, naam: String) -> String:
	return "< %s >" % naam if keuze == nr else naam


## Extra balk voor Balken: hoe hard je gaat.
func balk() -> Array:
	return [clampf(snelheid() / 24.0, 0.0, 1.0), Color(0.95, 0.3, 0.2) if snelheid() > 17.0 else Color(0.35, 0.75, 0.95), "Vaart"] if in_kist() else []
