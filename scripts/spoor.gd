class_name Spoor
extends RefCounted
## De treinbaan: een viaduct van de stad naar het vliegveld, met vier stations en twee treinen.
## Alles volgt uit `tijd`, net als bij de stoplichten: er is geen toestand om op te slaan. (Behalve een trein die met de
## magneet is opgetild; na het laden rijdt die gewoon weer.)
## Een plek op het spoor = s (meters vanaf de stad) en y (meters opzij; + = rechts als je van de stad af kijkt).

const ROUTE: Array[Vector2] = [Vector2(850, 935), Vector2(895, 908), Vector2(960, 885), Vector2(1040, 872), Vector2(1120, 880), Vector2(1200, 904),
	Vector2(1300, 922), Vector2(1400, 915), Vector2(1480, 890), Vector2(1545, 840), Vector2(1620, 795), Vector2(1710, 778),
	Vector2(1800, 776), Vector2(1900, 778), Vector2(2010, 790), Vector2(2080, 845), Vector2(2112, 925), Vector2(2116, 1000), Vector2(2116, 1070)]
const STATIONS := [["Hoogbouwhausen Oost", Vector2(886, 913)], ["Niksveld Centraal", Vector2(1195, 902)],
	["Containerdam Noord", Vector2(1820, 776)], ["Havermouth Airport", Vector2(2116, 1010)]]
const STAP := 2.0
const RUIMTE := 6.6              ## zo hoog ligt het spoor minstens boven de grond (m)
const HELLING := 0.045
const HALF := 4.7                ## halve breedte van het viaduct
const DIK := 0.9
const SPOOR := 2.2               ## elk spoor ligt zo ver van het midden
const PERRON := 4.2              ## het perron begint hier...
const PERRON_EIND := 8.2         ## ...en eindigt hier
const PERRON_HOOGTE := 0.28      ## boven het viaduct: laag genoeg om op te stappen
const PERRON_HALF := 29.0        ## halve lengte van het perron
const VLOER := 1.0               ## van de trein, boven het viaduct
const WAGEN := Vector3(16.0, 2.7, 3.4)   ## lang, breed, hoog
const WAGENS := 3
const TREINEN := 2
const TOP := 24.0                ## m/s
const TREK := 2.0                ## optrekken en remmen (m/s2)
const STOP_TIJD := 11.0
const PRIJS := 6
const AFSTAND := 45.0            ## zoveel seconden blijven treinen minstens achter elkaar

class Station:
	var naam: String
	var s: float

class Trein:
	var s := 0.0                 ## midden van de trein
	var v := 0.0
	var richting := 1            ## +1 = van de stad af
	var station := -1            ## staat stil bij dit station, of -1
	var doel := 0                ## het volgende station
	var vertrek := 0.0           ## over zoveel seconden (als hij stilstaat)
	var lagen: Array[Gebouwen.Laag] = []   ## de wagons, om tegenaan te botsen
	var knopen := PackedVector3Array()     ## niet leeg = van het spoor getild, zie Treinkraan
	var later := 0.0             ## zoveel seconden vertraging daardoor
	var tempo := 1.0             ## 0..1: trekt weer op
	var hand := false            ## de speler rijdt hem (Treindienst)

var punten := PackedVector2Array()
var hoogtes := PackedFloat32Array()   ## bovenkant van het viaduct
var stations: Array[Station] = []
var treinen: Array[Trein] = []
var dichtbij: Array[Trein] = []       ## alleen hiermee kun je botsen
var lagen: Array[Gebouwen.Laag] = []  ## viaduct, pijlers, perrons en trappen (om op te staan en tegen te botsen)
var station_lagen: Array[Gebouwen.Laag] = []   ## daarvan: alles van de stations, voor de weergaven
var pijlers: Array[Gebouwen.Laag] = []
var tijd := 0.0
var _ritten := []                     ## [begin, duur, van, naar] voor een heel rondje
var _rondje := 0.0
var _terrein: Terrein
var _wegen: Wegen


func _init(terrein: Terrein, wegen: Wegen) -> void:
	_terrein = terrein
	_wegen = wegen
	_maak_lijn()
	for d in STATIONS:
		var st := Station.new()
		st.naam = d[0]
		var beste := 0
		for i in punten.size():
			if punten[i].distance_to(d[1]) < punten[beste].distance_to(d[1]):
				beste = i
		st.s = beste * STAP
		stations.append(st)
	_maak_hoogtes()
	_maak_lagen()
	_maak_dienstregeling()
	for i in TREINEN:
		var t := Trein.new()
		for k in WAGENS:
			t.lagen.append(_laag(Vector2.ZERO, 0.0, Vector2(WAGEN.x, WAGEN.y), 0.0, 0.0))
		treinen.append(t)
	tik(0.0)


# ---------------------------------------------------------------- de lijn

func lengte() -> float:
	return (punten.size() - 1) * STAP


func pos(s: float, y := 0.0) -> Vector2:
	var f := clampf(s / STAP, 0.0, punten.size() - 1.001)
	var i := int(f)
	return punten[i].lerp(punten[i + 1], f - i) + Vector2.from_angle(hoek(s)).orthogonal() * -y


func hoek(s: float) -> float:
	var i := clampi(roundi(s / STAP), 1, punten.size() - 2)
	return (punten[i + 1] - punten[i - 1]).angle()


func hoogte(s: float) -> float:
	var f := clampf(s / STAP, 0.0, punten.size() - 1.001)
	return lerpf(hoogtes[int(f)], hoogtes[int(f) + 1], f - int(f))


func _maak_lijn() -> void:
	# Hoeken afsnijden (Chaikin), dan punten om precies STAP meter.
	var p := PackedVector2Array(ROUTE)
	for keer in 5:
		var q := PackedVector2Array([p[0]])
		for i in p.size() - 1:
			q.append(p[i].lerp(p[i + 1], 0.25))
			q.append(p[i].lerp(p[i + 1], 0.75))
		q.append(p[-1])
		p = q
	var over := 0.0
	for i in p.size() - 1:
		var d := p[i].distance_to(p[i + 1])
		while over <= d:
			punten.append(p[i].lerp(p[i + 1], over / d))
			over += STAP
		over -= d


## Hoog genoeg boven alles wat eronder ligt, nergens steil, en bij de stations vlak.
func _maak_hoogtes() -> void:
	var n := punten.size()
	var nodig := PackedFloat32Array()
	nodig.resize(n)
	for i in n:
		for y: float in [-HALF, 0.0, HALF]:
			var p := pos(i * STAP, y)
			nodig[i] = maxf(nodig[i], maxf(0.0, _terrein.bereken(p.x, p.y)) + RUIMTE)
	var vlak := int((PERRON_HALF + 17.0) / STAP)
	for keer in 2:                                # de tweede keer met vlakke stations
		hoogtes = nodig.duplicate()
		for i in range(1, n):
			hoogtes[i] = maxf(hoogtes[i], hoogtes[i - 1] - HELLING * STAP)
		for i in range(n - 2, -1, -1):
			hoogtes[i] = maxf(hoogtes[i], hoogtes[i + 1] - HELLING * STAP)
		for st in stations:
			var m := int(st.s / STAP)
			var top := 0.0
			for i in range(maxi(0, m - vlak), mini(n, m + vlak + 1)):
				top = maxf(top, hoogtes[i])
			for i in range(maxi(0, m - vlak), mini(n, m + vlak + 1)):
				nodig[i] = top
	var ruw := hoogtes.duplicate()
	for i in n:                                   # knikken eruit
		var som := 0.0
		for d in range(-8, 9):
			som += ruw[clampi(i + d, 0, n - 1)]
		hoogtes[i] = som / 17.0


# ---------------------------------------------------------------- bouwen

func _laag(p: Vector2, h: float, maat: Vector2, bodem: float, top: float) -> Gebouwen.Laag:
	var l := Gebouwen.Laag.new()
	l.pos = p
	l.hoek = h
	l.maat = maat
	l.bodem = bodem
	l.top = top
	return l


func _maak_lagen() -> void:
	var s := 0.0
	while s < lengte():                           # het wegdek: blokken van 6 m
		var h := hoogte(s + 3.0)
		lagen.append(_laag(pos(s + 3.0), hoek(s + 3.0), Vector2(6.5, HALF * 2.0), h - DIK, h))
		s += 6.0
	s = 6.0
	while s < lengte():                           # pijlers, maar niet op een weg
		for d: float in [0.0, 3.0, -3.0, 6.0, -6.0, 9.0, -9.0]:
			var p := pos(s + d)
			if _wegen.afstand_tot_weg(p) > 2.5:
				pijlers.append(_laag(p, hoek(s + d), Vector2(1.6, 3.0), _terrein.bereken(p.x, p.y) - 1.5, hoogte(s + d) - DIK + 0.1))
				break
		s += 24.0
	lagen.append_array(pijlers)
	for st in stations:
		_maak_station(st)
	lagen.append_array(station_lagen)


func _maak_station(st: Station) -> void:
	var top := hoogte(st.s) + PERRON_HOOGTE
	var tegel := Color(0.72, 0.7, 0.66)
	for kant: float in [-1.0, 1.0]:
		var d := -PERRON_HALF
		while d < PERRON_HALF - 0.1:
			var m := st.s + d + PERRON_HALF / 6.0
			_bij(m, kant * (PERRON + PERRON_EIND) * 0.5, Vector2(PERRON_HALF / 3.0 + 0.25, PERRON_EIND - PERRON), top - 1.1, top, tegel)
			_bij(m, kant * (PERRON + 0.3), Vector2(PERRON_HALF / 3.0 + 0.25, 0.25), top - 0.5, top + 0.02, Color(0.95, 0.95, 0.9))   # witte lijn
			d += PERRON_HALF / 3.0
		for i in 2:                               # poten onder het perron
			_bij(st.s + (i * 2 - 1) * 20.0, kant * 7.4, Vector2(0.8, 0.8), top - 12.0, top - 1.0, tegel.darkened(0.25))
		# Een afdak op palen.
		_bij(st.s - 9.0, kant * 6.6, Vector2(24.0, 3.4), top + 3.0, top + 3.2, Color(0.12, 0.3, 0.6))
		for i in 3:
			_bij(st.s - 19.0 + i * 10.0, kant * 7.8, Vector2(0.22, 0.22), top, top + 3.0, Color(0.3, 0.32, 0.36))
		for i in 2:
			_bij(st.s - 14.0 + i * 10.0, kant * 7.3, Vector2(2.4, 0.5), top, top + 0.45, Color(0.5, 0.36, 0.22))   # bankje
		# De trap, langs het perron naar beneden. Lage treden, dan loop je er zo op.
		_bij(st.s + 6.0, kant * (PERRON_EIND + 1.2), Vector2(4.0, 2.6), top - 1.0, top, tegel)                    # bordes
		_bij(st.s + 4.1, kant * (PERRON_EIND + 1.2), Vector2(0.2, 2.6), top, top + 1.0, Color(0.3, 0.32, 0.36))   # hekje
		var h := top
		var basis := hoek(st.s + 8.0)
		var begin := pos(st.s + 8.2, kant * (PERRON_EIND + 1.2))
		for i in 80:
			var p := begin + Vector2.from_angle(basis) * (i * 0.5)
			var grond := _terrein.bereken(p.x, p.y)
			h -= PERRON_HOOGTE
			if h < grond:
				break
			var l := _laag(p, basis, Vector2(0.52, 2.4), minf(grond - 1.0, h - 0.5), h)
			l.kleur = tegel if i % 2 == 0 else tegel.darkened(0.1)
			station_lagen.append(l)


func _bij(s: float, y: float, maat: Vector2, bodem: float, top: float, kleur: Color) -> void:
	var l := _laag(pos(s, y), hoek(s), maat, bodem, top)
	l.kleur = kleur
	station_lagen.append(l)


# ---------------------------------------------------------------- rijden

func _maak_dienstregeling() -> void:
	var rij: Array[int] = []
	for i in stations.size():
		rij.append(i)
	for i in range(stations.size() - 2, 0, -1):
		rij.append(i)
	for k in rij.size():
		var van := rij[k]
		var naar := rij[(k + 1) % rij.size()]
		var duur := absf(stations[naar].s - stations[van].s) / TOP + TOP / TREK
		_ritten.append([_rondje, duur, van, naar])
		_rondje += STOP_TIJD + duur


## Op welk spoor rijdt een wagon? Rechts, en na een eindstation wisselt hij van spoor.
func opzij(s: float, richting: int) -> float:
	var over := stations[-1].s - s if richting < 0 else s - stations[0].s
	return SPOOR * richting * lerpf(-1.0, 1.0, smoothstep(45.0, 120.0, over))


func tik(dt: float, bij := Vector2.INF) -> void:
	tijd += dt
	dichtbij.clear()
	for i in treinen.size():
		var t := treinen[i]
		if not t.knopen.is_empty():                  # aan de magneet, of daarna ergens neergelegd (Treinkraan)
			continue
		if t.hand:
			plaats(t)
			dichtbij.append(t)
			continue
		if t.tempo < 1.0 or _iemand_voor(t):         # net terug op het spoor: rustig optrekken, en afstand houden
			t.tempo = clampf(t.tempo + (-dt if _iemand_voor(t) else dt) * 0.4, 0.0, 1.0)
			t.later += dt * (1.0 - t.tempo)
		_zet_op(t, _f(i))
		if t.lagen[1].pos.distance_squared_to(bij) < 40000.0:
			dichtbij.append(t)


## Waar in het rondje (s) is deze trein?
func _f(i: int) -> float:
	return fposmod(tijd - treinen[i].later + _rondje * i / treinen.size(), _rondje)


## Alleen als er een trein vertraging heeft, kunnen ze te dicht op elkaar komen.
func _iemand_voor(t: Trein) -> bool:
	for i in treinen.size():
		var x := treinen[i]
		if x.hand and x != t and _speler_voor(t, x):
			return true
		if x != t and not x.hand and x.knopen.is_empty() and x.later != t.later and fposmod(_f(i) - _f(treinen.find(t)), _rondje) < AFSTAND:
			return true
	return false


## Rijdt de speler vlak voor deze trein, of staat hij op het enkele spoor bij het eindpunt waar deze heen gaat?
func _speler_voor(t: Trein, x: Trein) -> bool:
	var voor := (x.s - t.s) * t.richting
	if t.richting == x.richting and voor > 0.0 and voor < 140.0:
		return true
	var eind := stations[-1 if t.richting > 0 else 0].s
	var ver := absf(eind - t.s)
	return absf(eind - x.s) < Treindienst.EIND and ver > Treindienst.EIND and ver < Treindienst.EIND + 70.0


## Zet een trein zo dat hij een half rondje van het begin af is.
func zet_op_half(t: Trein) -> void:
	zet_terug(t, _rondje * 0.5)
	t.tempo = 1.0


func _zet_op(t: Trein, f: float) -> void:
	var rit: Array = _ritten[0]
	for r in _ritten:
		if r[0] <= f:
			rit = r
	f -= rit[0]
	var van: float = stations[rit[2]].s
	var naar: float = stations[rit[3]].s
	t.richting = 1 if naar > van else -1
	t.doel = rit[3]
	t.station = rit[2] if f < STOP_TIJD else -1
	t.vertrek = maxf(0.0, STOP_TIJD - f)
	f = maxf(0.0, f - STOP_TIJD)
	# Optrekken, doorrijden en remmen.
	var d: float
	var duur: float = rit[1]
	var ramp := TOP / TREK
	if f < ramp:
		d = 0.5 * TREK * f * f
		t.v = TREK * f
	elif f < duur - ramp:
		d = 0.5 * TREK * ramp * ramp + TOP * (f - ramp)
		t.v = TOP
	else:
		t.v = TREK * maxf(0.0, duur - f)
		d = absf(naar - van) - 0.5 * TREK * (duur - f) * (duur - f)
	t.v *= t.tempo
	t.s = van + d * t.richting
	plaats(t)


## De wagons horen bij waar de trein nu is.
func plaats(t: Trein) -> void:
	for k in WAGENS:
		var s := wagon_s(t, k)
		var l := t.lagen[k]
		l.pos = pos(s, opzij(s, t.richting))
		l.hoek = hoek(s)
		l.maat = Vector2(WAGEN.x, WAGEN.y)
		l.bodem = hoogte(s) + 0.3
		l.top = hoogte(s) + WAGEN.z


# ---------------------------------------------------------------- van het spoor getild (Treinkraan)

## De uiteinden en koppelingen van een trein die op het spoor staat: (x, hoogte, y).
func _knopen(t: Trein) -> PackedVector3Array:
	var uit := PackedVector3Array()
	for i in WAGENS + 1:
		var s := t.s + (i - WAGENS * 0.5) * (WAGEN.x + 0.6)
		var p := pos(s, opzij(s, t.richting))
		uit.append(Vector3(p.x, hoogte(s), p.y))
	return uit


func haal_weg(t: Trein) -> void:
	if t.knopen.is_empty():
		t.knopen = _knopen(t)
	t.v = 0.0
	t.station = -1
	dichtbij.erase(t)


## Het moment in het rondje waarop de trein bij s is. Dat zijn er twee (heen en terug): neem de rustigste.
func vind_f(t: Trein, s: float) -> float:
	s = clampf(s, stations[0].s, stations[-1].s)
	var proef := _proef()
	var beste := 0.0
	var beste_d := INF
	var f := 0.0
	while f < _rondje:
		_zet_op(proef, f)
		var d := absf(proef.s - s)
		if d < 3.0:
			for i in treinen.size():
				if treinen[i] != t and treinen[i].knopen.is_empty():
					var ruimte := fposmod(_f(i) - f, _rondje)
					d += maxf(0.0, 60.0 - minf(ruimte, _rondje - ruimte)) * 10.0
		else:
			d += 10000.0
		if d < beste_d:
			beste_d = d
			beste = f
		f += 0.1
	return beste


func knopen_bij(f: float) -> PackedVector3Array:
	var proef := _proef()
	_zet_op(proef, f)
	return _knopen(proef)


func _proef() -> Trein:
	var t := Trein.new()
	for k in WAGENS:
		t.lagen.append(Gebouwen.Laag.new())
	return t


## Weer rijden, vanaf moment f in het rondje (-1 = gewoon volgens de dienstregeling).
func zet_terug(t: Trein, f: float) -> void:
	var i := treinen.find(t)
	t.knopen = PackedVector3Array()
	t.later = 0.0
	t.tempo = 1.0
	if f >= 0.0:
		t.later = fposmod(_f(i) - f, _rondje)
		t.tempo = 0.0
	_zet_op(t, _f(i))


func wagon_s(t: Trein, k: int) -> float:
	return t.s + (k - (WAGENS - 1) * 0.5) * (WAGEN.x + 0.6)


## Over hoeveel seconden vertrekt er weer een trein van dit station? (INF = alle treinen zijn van het spoor getild)
func wachttijd(station: int) -> float:
	var beste := INF
	for i in treinen.size():
		if not treinen[i].knopen.is_empty() or treinen[i].hand:
			continue
		var f := _f(i)
		for r in _ritten:
			if r[2] == station:
				beste = minf(beste, fposmod(r[0] + STOP_TIJD - f, _rondje))
	return beste


## Bij welk station sta je op het perron (of op het spoor)? -1 = nergens.
func station_bij(p: Vector2, h: float) -> int:
	for i in stations.size():
		var q := (p - pos(stations[i].s)).rotated(-hoek(stations[i].s))
		if absf(q.x) < PERRON_HALF + 1.0 and absf(q.y) < PERRON_EIND + 1.0 and absf(h - hoogte(stations[i].s)) < 1.5:
			return i
	return -1


## De trein waar je nu in kunt stappen, of null.
func instap(p: Vector2, h: float) -> Trein:
	for t in treinen:
		if t.station < 0 or absf(h - hoogte(t.s)) > 1.5:
			continue
		for l in t.lagen:
			if Gebouwen._binnen(l, p, 2.6):
				return t
	return null


## Waar stap je uit bij dit station? Vector3(x, y, hoogte).
func perron(station: int, kant: float, s_erbij := 0.0) -> Vector3:
	var p := pos(stations[station].s + s_erbij, signf(kant) * (PERRON + 1.2))
	return Vector3(p.x, p.y, hoogte(stations[station].s) + PERRON_HOOGTE)


func dichtste_station(s: float) -> int:
	var beste := 0
	for i in stations.size():
		if absf(stations[i].s - s) < absf(stations[beste].s - s):
			beste = i
	return beste


## Het punt op de lijn dat het dichtst bij p ligt (grof zoeken, dan fijn: snel genoeg voor elk beeld).
func dichtste_s(p: Vector2) -> float:
	var beste := 0
	for stap: int in [16, 1]:
		var van := 0 if stap == 16 else maxi(0, beste - 16)
		var tot := punten.size() if stap == 16 else mini(punten.size(), beste + 17)
		for i in range(van, tot, stap):
			if punten[i].distance_squared_to(p) < punten[beste].distance_squared_to(p):
				beste = i
	return beste * STAP
