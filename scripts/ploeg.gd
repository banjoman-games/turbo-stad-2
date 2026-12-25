class_name Ploeg
extends RefCounted
## De drie brandweermannen van de kazerne. Ze poetsen en kletsen, tot de bel gaat (alarm()): dan rennen ze naar de wagen,
## gaat de roldeur open en rijdt hij weg over een `uitrit`: een Rijbanen.Pad van de parkeerplek tot het eind van de rijstrook.
## Na het blussen rijdt hij terug en steekt hij over diezelfde uitrit achteruit de kazerne weer in.
## Ze staan niet in Voetgangers.mensen; de weergaven tekenen ze erbij (net als Bewakers). Plekken: eigen meters van Kazerne.

enum Staat {BINNEN, RENT, DEUR, WEG, TERUG, ACHTERUIT}

const BIJ := 130.0                   ## ze bestaan alleen als jij in de buurt bent
const LOOP := 1.4
const REN := 4.6
const JAS := Color(0.75, 0.6, 0.15)
const PUNTEN: Array[Vector2] = [Vector2(-3.4, -9.0), Vector2(1.7, -9.0), Vector2(6.9, -8.2), Vector2(-3.4, 1.9), Vector2(1.7, 1.9), Vector2(6.9, 1.9),
	Vector2(-3.3, -2.6), Vector2(0.6, -2.6), Vector2(-1.4, 1.9), Vector2(-1.4, 6.3), Vector2(4.8, 1.9), Vector2(4.8, 6.3), Vector2(-6.2, 7.4), Vector2(7.0, 8.2),
	Vector2(2.6, -6.05), Vector2(2.6, -7.4), Vector2(6.75, -8.3), Vector2(-3.3, -7.8), Vector2(-1.3, -7.8), Vector2(0.7, -7.8), Vector2(-2.0, -4.8)]
const LIJNEN := [[0, 1], [1, 2], [0, 6], [6, 3], [1, 7], [7, 4], [2, 5], [3, 8], [8, 4], [4, 10], [10, 5], [8, 9], [10, 11], [9, 11], [9, 12], [11, 13],
	[7, 14], [15, 16], [15, 17], [15, 18], [15, 19], [17, 18], [18, 19], [17, 20], [18, 20], [19, 16]]
const LADDER_OP := [14, 15]          ## alleen omhoog
const PAAL_AF := [16, 2]             ## alleen omlaag
const EERSTE_BOVEN := 15             ## vanaf dit punt is het de slaapkamer
const EERSTE_BED := 17
## Wat je op een punt kunt doen: punt -> [kant op kijken, wat hij zegt]
const WERK := {
	0: [Vector2.UP, ["Wie heeft mijn helm op?", "Deze laarzen ruiken naar soep."]],
	1: [Vector2.UP, ["Jas netjes ophangen, hoor.", "Er zit een boterham in mijn helm!", "Het gele bed boven is voor jou!"]],
	2: [Vector2.UP, ["Ik durf niet van die paal.", "Paal gepoetst. Extra glad!"]],
	5: [Vector2.RIGHT, ["Slang oprollen, slang uitrollen...", "Deze slang heeft een knoop."]],
	6: [Vector2.RIGHT, ["Glimmen moet hij!", "Nog een keertje wassen."]],
	7: [Vector2.LEFT, ["Banden: hard genoeg.", "Tatu, tata, lalala."]],
	12: [Vector2.DOWN, ["Lekker zonnetje.", "Rustig vandaag. Te rustig."]],
	13: [Vector2.DOWN, ["Kat in de boom? Bel ons!", "Hoi! Niet met vuur spelen, hè?"]],
	17: [Vector2.UP, ["Wie heeft er kruimels in mijn bed gemorst?", "Bed opmaken? Morgen weer rommel."]],
	19: [Vector2.UP, ["Heel even gaan liggen... nee!", "Mijn teddybeer heet Blusje."]],
	20: [Vector2.DOWN, ["Ik zie rook! O nee, een barbecue.", "Mooi uitzicht op de file."]]}
const INSTAP: Array[int] = [6, 7, 6]
const BLIJFT_WEG := 40.0             ## gestolen of verdwaald: na zoveel seconden staat er een nieuwe wagen (als je niet kijkt)

class Man:
	var v: Voetganger
	var punt := 0                    ## hier is hij, of net vandaan
	var pad: Array[int] = []         ## de punten die nog komen
	var tijd := 0.0                  ## zo lang nog bezig
	var vast := 0.0
	var ingestapt := false

var mannen: Array[Man] = []
var mensen: Array[Voetganger] = []   ## dezelfde mannen, voor de weergaven (zonder wie in de wagen zit)
var staat := Staat.BINNEN
var wagen: Auto
var _doel := Vector2.INF
var _vuur: Noodklus.Vuur
var _tijd := 0.0
var _uitritten: Array[Rijbanen.Pad] = []
var _stroken: Array[Rijbanen.Pad] = []   ## de rijstrook waar uitrit i op uitkomt
var _invoeg: Array[float] = []       ## hier komt hij op de rijstrook (meters op de strook)
var _bocht: Array[float] = []        ## ...en op de uitrit
var _kant := 0
var _s := 0.0                        ## bij het achteruit insteken: meters op de uitrit
var _spel: Spel
var _voorrang := 0.0                 ## op de terugweg vastgelopen: even met zwaailicht voorgaan (s)
var _negeer := 0.0                   ## bij het insteken: even niet op het verkeer wachten (s)
var _blok := 0.0                     ## zo lang staat er al iets achter de wagen
var _rng := RandomNumberGenerator.new()


func _init(spel: Spel) -> void:
	_spel = spel
	_rng.seed = 44
	_maak_uitritten()


func opnieuw() -> void:
	if staat == Staat.ACHTERUIT and wagen and wagen != _spel.auto:
		_spel.wagenpark.verwijder(wagen)
	staat = Staat.BINNEN
	mannen.clear()
	mensen.clear()
	_vuur = null
	_doel = Vector2.INF
	wagen = null


# ---------------------------------------------------------------- de uitrit

func _maak_uitritten() -> void:
	var banen := _spel.verkeer.banen
	var begin: Array = Kazerne.wagenplek(0)
	var x := Kazerne.DEUR_X[0]
	var eerste := banen.dichtstbij(Kazerne.plek(Vector2(x, 12.0)), Vector2.ZERO)
	for strook: Rijbanen.Pad in [eerste, eerste.tegen]:
		var bij := strook.dichtstbij(Kazerne.plek(Vector2(x, 12.0)))
		var opzij := Kazerne.eigen(strook.op(bij)).y - 6.0           # zo ver is de rijstrook van het eind van de oprit
		var invoeg := bij + opzij * 1.15
		if invoeg > strook.lengte - 6.0:
			continue
		var p := Rijbanen.Pad.new()
		p.op_vloer = true
		p.van = strook.van
		p.naar = strook.naar
		p.weg = strook.weg
		p.tegen = strook.tegen
		for i in 11:                                                    # recht de deur uit...
			p.punten.append(begin[0].lerp(Kazerne.plek(Vector2(x, 6.0)), i / 10.0))
		var a := p.punten[-1]
		var d := strook.op(invoeg)
		var voor := (strook.op(invoeg + 1.0) - strook.op(invoeg - 1.0)).normalized()
		for i in range(1, 15):                                          # ...een bocht...
			p.punten.append(a.bezier_interpolate(a + Vector2.DOWN.rotated(Kazerne.HOEK) * opzij * 0.6, d - voor * opzij * 0.65, d, i / 14.0))
		var tot := p.punten.size() - 1
		for i in strook.punten.size():                                  # ...en verder over de rijstrook
			if strook.meters[i] > invoeg + 1.0:
				p.punten.append(strook.punten[i])
		p.reken(9.0, 7.0)
		_uitritten.append(p)
		_stroken.append(strook)
		_invoeg.append(invoeg)
		_bocht.append(p.meters[tot])


# ---------------------------------------------------------------- alarm

## Er is brand bij `doel`. False = de ploeg kan niet (weg, wagen gestolen, te ver): dan komt er een andere wagen.
func alarm(doel: Vector2, vuur: Noodklus.Vuur = null) -> bool:
	if staat != Staat.BINNEN or mannen.is_empty() or not _wagen_staat_er() or _rit(doel).is_empty():
		return false
	staat = Staat.RENT
	_doel = doel
	_vuur = vuur
	_tijd = 0.0
	_spel.geluid.emit("brandbel", Kazerne.MIDDEN, 1.0)
	for i in mannen.size():
		var m := mannen[i]
		m.tijd = 0.0
		m.pad = _weg(_dichtste_punt(m), INSTAP[i])
		m.v.zeg(["Brand! Rennen!", "Mijn laars! Waar is mijn laars?", "Wacht op mij!"][i])
	return true


## Bezig met uitrukken? Dan hoeft er geen andere wagen te komen.
func rukt_uit() -> bool:
	return staat == Staat.RENT or staat == Staat.DEUR


## Gaat deze auto zo achteruit de kazerne in? Dan houdt het verkeer extra afstand.
func steekt_in(a: Auto) -> bool:
	return a == wagen and (staat == Staat.TERUG or staat == Staat.ACHTERUIT) and a.pos.distance_to(Kazerne.MIDDEN) < 45.0


func _wagen_staat_er() -> bool:
	var p: Vector2 = Kazerne.wagenplek(0)[0]
	wagen = null
	for a in _spel.wagenpark.rond(p, 1.5):
		if a.soort == Auto.Soort.BRANDWEER and a != _spel.auto and not a.van_speler and absf(a.snelheid) < 0.1:
			wagen = a
	return wagen != null


## De kortste rit naar het vuur: [meters, nummer van de uitrit, route, pad waar hij stopt, meters op dat pad], of leeg.
func _rit(doel: Vector2) -> Array:
	var banen := _spel.verkeer.banen
	var bij := banen.dichtstbij(doel, Vector2.ZERO)
	if bij.op(bij.dichtstbij(doel)).distance_to(doel) > 40.0:
		return []
	var beste := []
	for i in _uitritten.size():
		for naar: Rijbanen.Pad in [bij, bij.tegen]:
			var tot := naar.dichtstbij(doel)
			var route := []
			var stop := naar
			var m := tot - _invoeg[i]
			if naar == _stroken[i]:
				if m < 14.0:
					continue
				stop = _uitritten[i]
				tot = _bocht[i] + m
			else:
				route = banen.zoek(_stroken[i], -1, naar, false, true)
				if route.is_empty():
					continue
				m = _stroken[i].lengte - _invoeg[i] + tot
				for q: Rijbanen.Pad in route.slice(0, -1):
					m += q.lengte + 12.0
			if m < 700.0 and (beste.is_empty() or m < beste[0]):
				beste = [m, i, route, stop, clampf(tot - 8.0, 3.0, stop.lengte - 3.0)]
	return beste


func _vertrek() -> void:
	var rit := _rit(_doel)
	if rit.is_empty() or not _wagen_staat_er():
		_terug_binnen()
		return
	_kant = rit[1]
	_spel.wagenpark.verwijder(wagen)                       # maak() zet hem er weer in, met een bestuurder
	var b := _spel.verkeer.maak(_uitritten[_kant], 0.0, wagen, null, 0, rit[2])
	wagen.hoogte = Kazerne.VLOER
	wagen.snelheid = 0.0
	_spel.hulp.rijd_uit(Auto.Soort.BRANDWEER, b, _doel, rit[3], rit[4], _vuur)
	mannen.clear()
	staat = Staat.WEG
	_tijd = 0.0


## Klaar met blussen (Hulpdiensten). True = hij rijdt terug naar de kazerne.
func naar_huis(b: Verkeer.Bestuurder) -> bool:
	if staat != Staat.WEG or b.auto != wagen:
		return false
	var pad := b.paden[0]
	var nr := _uitritten.find(pad)
	if nr >= 0:                                            # het vuur was in de straat van de kazerne
		pad = _stroken[nr]
		b.s = pad.dichtstbij(b.auto.pos)
		b.paden[0] = pad
	if pad.is_kruising:
		return false
	var beste := []
	for i in _stroken.size():
		var route := []
		var m := _invoeg[i] - b.s
		if _stroken[i] != pad or m < 15.0:
			route = _spel.verkeer.banen.zoek(pad, -1, _stroken[i], true, true) if _stroken[i] != pad else []
			if route.is_empty():
				continue
			m = pad.lengte - b.s + _invoeg[i]
			for q: Rijbanen.Pad in route.slice(0, -1):
				m += q.lengte + 12.0
		if beste.is_empty() or m < beste[0]:
			beste = [m, i, route]
	if beste.is_empty():
		return false
	_kant = beste[1]
	b.paden = [pad]
	b.route = beste[2].duplicate()
	b.laatste = _stroken[_kant]
	b.eind_s = _invoeg[_kant]
	b.rem_pad = _stroken[_kant]
	b.rem_s = b.eind_s + 0.5
	b.blijft = true
	_spel.verkeer._plan(b)
	staat = Staat.TERUG
	_voorrang = 0.0
	return true


# ---------------------------------------------------------------- elke tik

func tik(dt: float) -> void:
	var ver := _spel.speler_pos().distance_to(Kazerne.MIDDEN)
	_tijd += dt
	match staat:
		Staat.BINNEN:
			if ver > BIJ:
				mannen.clear()
			elif mannen.is_empty():
				_kom_binnen()
			if ver > 90.0 and _tijd > 2.0:
				_tijd = 0.0
				_vul_wagen()
			_kijk_dief()
		Staat.RENT:
			if ver > BIJ + 40.0 or mannen.all(func(m): return m.ingestapt) or _tijd > 20.0:
				staat = Staat.DEUR
				_tijd = 0.0
			elif not _wagen_staat_er():
				_terug_binnen()                            # jij was sneller
		Staat.DEUR:
			if not _wagen_staat_er():
				_terug_binnen()
			elif _spel.hulp.dienst.wacht_op_jou():
				pass                                       # de speler doet mee en is nog onderweg
			elif _spel.gebouwen.kazerne.deuren[0].open > 0.95 or _tijd > 5.0:
				_vertrek()
		Staat.WEG, Staat.TERUG:
			var b := _spel.verkeer.van(wagen)
			if b == null:                                  # gestolen of uit het zicht verdwenen
				if _tijd > BLIJFT_WEG and ver > 60.0:
					_vul_wagen()
					_terug_binnen()
			elif staat == Staat.TERUG and b.aangekomen:
				_ga_achteruit(b)
			else:
				_tijd = 0.0
				if staat == Staat.TERUG:
					_voorrang -= dt
					if b.wacht > 10.0 and _voorrang <= 0.0:
						_voorrang = 8.0
					b.haast = 1.0 if _voorrang > 0.0 else 0.0
					wagen.zwaailicht = _voorrang > 0.0
		Staat.ACHTERUIT:
			_steek_in(dt)
	for m in mannen:
		_tik_man(m, dt)
	mensen.clear()
	for m in mannen:
		if not m.ingestapt and _te_zien(m.v):
			mensen.append(m.v)


static func _vloer(punt: int) -> float:
	return Kazerne.VLOER + (Kazerne.ETAGE if punt >= EERSTE_BOVEN else 0.0)


func _slaaptijd() -> bool:
	return _spel.klimaat.uur >= 22.0 or _spel.klimaat.uur < 6.5


## Wie op een andere verdieping is dan jij, zie je niet (anders zweven ze in beeld als het dak even weg is).
func _te_zien(v: Voetganger) -> bool:
	if not Kazerne.BOVEN.has_point(Kazerne.eigen(v.pos)):
		return true
	var h := _spel.speler.hoogte if _spel.te_voet else _spel.auto.hoogte
	return v.in_lucht or v.klimt != null or (v.hoogte > Kazerne.VLOER + 5.0) == Kazerne.boven(_spel.speler_pos(), h)


func _vul_wagen() -> void:
	var plek: Array = Kazerne.wagenplek(0)
	_spel.wagenpark.vul_bureau(plek[0], plek[1], Auto.Soort.BRANDWEER, Kazerne.VLOER)


func _terug_binnen() -> void:
	staat = Staat.BINNEN
	_tijd = 0.0
	for m in mannen:
		m.ingestapt = false
		m.pad.clear()
		m.tijd = _rng.randf_range(0.5, 2.0)


## Iedereen op een eigen plek neerzetten.
func _kom_binnen() -> void:
	for nr: int in [17, 18, 19] if _slaaptijd() else [0, 7, 13]:
		_nieuwe_man(nr)


func _nieuwe_man(nr: int) -> void:
	var m := Man.new()
	var v := Voetganger.new(_rng)
	v.naam = "Brandweerman"
	v.shirt = JAS
	v.broek_nr = 1
	v.helm = true
	v.heeft_paraplu = false
	v.staat = Voetganger.Staat.HULP
	v.pos = Kazerne.plek(PUNTEN[nr])
	v.hoogte = _vloer(nr)
	v.hoek = Kazerne.HOEK + _rng.randf() * TAU
	m.v = v
	m.punt = nr
	m.tijd = _rng.randf_range(1.0, 4.0)
	mannen.append(m)


## Rijdt er iemand met hun wagen weg? (Bij een missie mag het: dan is hij van de speler.)
func _kijk_dief() -> void:
	if wagen and _spel.auto == wagen and not _spel.te_voet:
		for i in mannen.size():
			mannen[i].v.zeg(["Hé! Dat is onze wagen!", "Breng je hem wel terug?", "En nu? Met de fiets blussen?"][i])
	_wagen_staat_er()


# ---------------------------------------------------------------- achteruit de kazerne in

func _ga_achteruit(b: Verkeer.Bestuurder) -> void:
	_spel.verkeer._laat_los(b)
	var vrij := _spel.wagenpark.rond(Kazerne.wagenplek(0)[0], 4.0).is_empty()
	if not vrij:                                           # er staat al iets: dan maar een rondje rijden
		_spel.hulp.rij_door(b)
		staat = Staat.WEG
		wagen = null
		return
	_spel.verkeer.bestuurders.erase(b)
	staat = Staat.ACHTERUIT
	_tijd = 0.0
	_s = _bocht[_kant]
	_blok = 0.0
	_negeer = 0.0
	wagen.zwaailicht = true                                # let op: groot en achteruit


func _steek_in(dt: float) -> void:
	if _spel.auto == wagen or not _spel.wagenpark.autos.has(wagen):
		staat = Staat.WEG                                  # ingepikt tijdens het parkeren
		_tijd = 0.0
		return
	if wagen.glij != Vector2.ZERO:
		return
	var pad := _uitritten[_kant]
	var blok := _staat_in_de_weg()
	_blok = _blok + dt if blok else 0.0
	_negeer -= dt
	if _blok > 8.0:
		_negeer = 6.0
	var wens := 0.0 if blok else 2.6
	if _spel.gebouwen.kazerne.deuren[0].open < 0.95 and Kazerne.eigen(wagen.pos).y < 8.5:
		wens = 0.0
	var tempo := move_toward(absf(wagen.snelheid), minf(wens, 0.4 + _s), 3.0 * dt)
	_s = maxf(0.0, _s - tempo * dt)
	wagen.snelheid = -tempo
	var naar := pad.op(_s)
	wagen.pos = wagen.pos.move_toward(naar, maxf(tempo * 1.5, 1.0) * dt)
	wagen.hoek = rotate_toward(wagen.hoek, (pad.op(_s + 0.8) - pad.op(maxf(_s - 0.8, 0.0))).angle(), 1.2 * dt)
	wagen.hoogte = _spel.grond_onder(wagen.pos, wagen.hoogte)
	_spel.wagenpark.verplaatst(wagen)
	if _s <= 0.02:
		wagen.snelheid = 0.0
		wagen.zwaailicht = false
		_terug_binnen()
		for nr in INSTAP.slice(0, 3):
			_nieuwe_man(nr)
		mannen[0].v.zeg("Weer een vuurtje minder!")
	elif _tijd > 60.0:                                     # het lukt niet: laat hem maar rijden
		_spel.verkeer.neem_over(wagen)
		staat = Staat.WEG
		wagen = null


## Staat er iets achter de wagen, waar hij heen moet?
func _staat_in_de_weg() -> bool:
	for d: float in [2.0, 4.0, 5.2]:
		var q := wagen.pos - wagen.vooruit() * d
		if _spel.te_voet and not _spel.reist() and _spel.speler.pos.distance_to(q) < 1.8 and absf(_spel.speler.hoogte - wagen.hoogte) < 3.0:
			return true
		for a in _spel.wagenpark.rond(q, 6.0):
			if _negeer > 0.0 and _spel.verkeer.van(a):     # die wacht op ons en wij op hem: voorzichtig door
				continue
			if a != wagen and Spel._van_auto_af(a, q).length() < 1.3:
				return true
	return false


## De roldeur: open voor de wagen, en voor wie naar buiten of naar binnen loopt.
func wil_deur(i: int) -> bool:
	if i == 0:
		if staat == Staat.DEUR or (staat == Staat.ACHTERUIT and Kazerne.eigen(wagen.pos).y < 13.0):
			return true
		if staat == Staat.WEG and wagen and _tijd < 0.5 and Kazerne.eigen(wagen.pos).y < 7.0 and Kazerne.eigen(wagen.pos).length() < 12.0:
			return true
	var binnen := 8 if i == 0 else 10
	var buiten := 9 if i == 0 else 11
	for m in mannen:
		if m.ingestapt or m.pad.is_empty():
			continue
		if (m.punt == binnen and m.pad[0] == buiten) or (m.punt == buiten and m.pad[0] == binnen):
			return true
	return false


# ---------------------------------------------------------------- een brandweerman

func _tik_man(m: Man, dt: float) -> void:
	if m.ingestapt:
		return
	var v := m.v
	v.roep_tijd -= dt
	if v.roep_tijd <= 0.0:
		v.roep = ""
	var haast := staat == Staat.RENT
	if v.staat == Voetganger.Staat.LIGT:
		if staat == Staat.BINNEN and _slaaptijd():
			if v.roep == "" and _rng.randf() < dt * 0.15:
				v.zeg(["Zzzz...", "Snurk...", "Tatu... tata... zzz", "Mama, nog vijf minuutjes..."][_rng.randi() % 4])
			return
		v.staat = Voetganger.Staat.HULP                    # wakker!
		v.pos = Kazerne.plek(PUNTEN[m.punt])
		v.hoogte = _vloer(m.punt)
		m.tijd = 0.5
	if _paal_of_ladder(m, dt):
		return
	if m.pad.is_empty():
		v.snelheid = 0.0
		if haast or staat == Staat.DEUR:
			m.ingestapt = true
			return
		var bed := EERSTE_BED + mannen.find(m)
		if _slaaptijd() and staat == Staat.BINNEN:
			if m.punt == bed:
				v.staat = Voetganger.Staat.LIGT
				v.hoek = Kazerne.HOEK + PI * 0.5           # hoofd op het kussen
				v.pos = Kazerne.plek(Vector2(PUNTEN[bed].x, -8.45))
				v.hoogte = _vloer(bed) + 0.47
			else:
				m.pad = _weg(m.punt, bed)
			return
		var werk: Array = WERK.get(m.punt, [Vector2.DOWN, []])
		v.hoek = rotate_toward(v.hoek, (werk[0] as Vector2).angle() + Kazerne.HOEK, 5.0 * dt)
		m.tijd -= dt
		if m.tijd <= 0.0:
			m.tijd = _rng.randf_range(4.0, 9.0)
			var kan: Array = WERK.keys().filter(func(k): return mannen.all(func(x): return x.punt != k and (x.pad.is_empty() or x.pad[-1] != k)))
			m.pad = _weg(m.punt, kan[_rng.randi() % kan.size()])
		_uit_de_weg(m)
		return
	var doel := Kazerne.plek(PUNTEN[m.pad[0]])
	var naar := doel - v.pos
	var tempo := REN if haast else LOOP
	# Voor een dichte roldeur even wachten.
	for i in 2:
		var d := _spel.gebouwen.kazerne.deuren[i]
		var y := Kazerne.eigen(v.pos).y - Kazerne.HAL.end.y
		if d.open < 0.6 and wil_deur(i) and absf(Kazerne.eigen(v.pos).x - Kazerne.DEUR_X[i]) < 2.0 and absf(y) < 1.3 and signf(y) != signf(Kazerne.eigen(doel).y - Kazerne.HAL.end.y):
			tempo = 0.0
	v.snelheid = tempo
	v.stap += tempo * dt
	if naar.length() > 0.05:
		v.hoek = rotate_toward(v.hoek, naar.angle(), 9.0 * dt)
	var oud := v.pos
	v.pos += naar.limit_length(tempo * dt)
	_uit_de_weg(m)
	m.vast = m.vast + dt if tempo > 0.0 and v.pos.distance_to(oud) < tempo * dt * 0.4 else 0.0
	if naar.length() < 0.25 or m.vast > 1.5:               # er, of er staat iets op de plek: doorlopen
		m.vast = 0.0
		m.punt = m.pad.pop_front()
		if m.pad.is_empty() and staat == Staat.BINNEN and WERK.has(m.punt) and _rng.randf() < 0.5 and v.pos.distance_to(_spel.speler_pos()) < 30.0:
			var zinnen: Array = WERK[m.punt][1]
			v.zeg(zinnen[_rng.randi() % zinnen.size()])


## Omhoog over de ladder of omlaag langs de paal. True = daar is hij nu mee bezig.
func _paal_of_ladder(m: Man, dt: float) -> bool:
	var v := m.v
	v.in_lucht = false
	v.klimt = null
	if m.pad.is_empty():
		return false
	var stuk := [m.punt, m.pad[0]]
	var haast := staat == Staat.RENT
	if stuk == LADDER_OP and v.hoogte < _vloer(15) - 0.01:
		v.klimt = _spel.gebouwen.kazerne.ladder
		v.hoek = Kazerne.HOEK - PI * 0.5
		v.snelheid = 1.2
		v.stap += dt * 2.0
		v.hoogte = minf(v.hoogte + (2.4 if haast else 1.5) * dt, _vloer(15))
		return true
	if stuk == PAAL_AF and v.hoogte > Kazerne.VLOER + 0.01:
		var paal := Kazerne.plek(Kazerne.PAAL + Vector2(0.0, 0.28))
		v.hoek = rotate_toward(v.hoek, Kazerne.HOEK - PI * 0.5, 9.0 * dt)
		if v.pos.distance_to(paal) > 0.05:
			v.snelheid = REN if haast else LOOP
			v.stap += v.snelheid * dt
			v.pos = v.pos.move_toward(paal, v.snelheid * dt)
			return true
		if v.hoogte > _vloer(16) - 0.01 and not haast:
			v.zeg(["Wieeee!", "Van onderen!", "Eindelijk, de paal!"][_rng.randi() % 3])
		v.in_lucht = true
		v.snelheid = 0.0
		v.hoogte = maxf(v.hoogte - Kazerne.GLIJ * dt, Kazerne.VLOER)
		return true
	return false


## Opzij voor auto's en voor jou.
func _uit_de_weg(m: Man) -> void:
	var v := m.v
	for a in _spel.wagenpark.rond(v.pos, 6.0):
		if absf(a.hoogte - v.hoogte) > 1.5:
			continue
		var weg := Spel._van_auto_af(a, v.pos)
		var d := weg.length()
		if d < 0.001:
			v.pos += a.rechts() * 0.1
		elif d < 0.4:
			v.pos += weg / d * (0.4 - d)
	if _spel.te_voet and not _spel.reist():
		var weg := v.pos - _spel.speler.pos
		var d := weg.length()
		if d < 0.75 and d > 0.001 and absf(_spel.speler.hoogte - v.hoogte) < 1.5:
			v.pos += weg / d * (0.75 - d)


func _dichtste_punt(m: Man) -> int:
	if m.v.hoogte > Kazerne.VLOER + 0.1 and m.v.hoogte < _vloer(15) - 0.1:
		return m.pad[0]                                    # hangt aan de ladder of de paal
	return m.punt if m.pad.is_empty() or m.v.pos.distance_to(Kazerne.plek(PUNTEN[m.punt])) < m.v.pos.distance_to(Kazerne.plek(PUNTEN[m.pad[0]])) else m.pad[0]


## De punten van `van` naar `naar`, over de lijnen.
static func _weg(van: int, naar: int) -> Array[int]:
	var vorige := {van: -1}
	var rij: Array[int] = [van]
	while not rij.is_empty() and not vorige.has(naar):
		var p: int = rij.pop_front()
		for l: Array in LIJNEN + [LADDER_OP, PAAL_AF]:
			for q: Array in [l] if l == LADDER_OP or l == PAAL_AF else [l, [l[1], l[0]]]:
				if q[0] == p and not vorige.has(q[1]):
					vorige[q[1]] = p
					rij.append(q[1])
	var uit: Array[int] = []
	var p := naar
	while p != -1:
		uit.push_front(p)
		p = vorige.get(p, -1)
	return uit
