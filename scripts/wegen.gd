class_name Wegen
extends RefCounted
## Het wegennet: kronkelstraten in de stad, een kustweg rond het eiland, verbindingswegen
## (zelf gezocht met A* om steile hellingen heen) en een bergweg met haarspeldbochten.
##
## Een weg is een rij punten om de ~2 m met per punt een hoogte. Die hoogtes zijn "glad gestreken":
## nooit steiler dan MAX_HELLING. Terrein past het landschap onder en naast de weg daarop aan.
## Alles wordt uit een vaste seed gemaakt: elke keer hetzelfde wegennet.

enum Soort { STRAAT, HOOFDWEG, BERGWEG }
const BREEDTE := {Soort.STRAAT: 7.0, Soort.HOOFDWEG: 10.0, Soort.BERGWEG: 6.5}
const MAX_HELLING := {Soort.STRAAT: 0.10, Soort.HOOFDWEG: 0.12, Soort.BERGWEG: 0.15}
const STAP := 2.0          ## afstand tussen de punten van een weg (m)
const TALUD := 14.0        ## zo ver naast de weg loopt het landschap terug naar zijn eigen hoogte...
const TALUD_BERG := 34.0   ## ...maar bij een groot hoogteverschil (bergweg) breder, anders worden het muren
const CEL := 16.0          ## celgrootte van het opzoekrooster
const ZOEK_STAP := 2       ## voor het opzoeken: elk 2e punt (stukjes van 4 m) is nauwkeurig genoeg
const MIN_HOOGTE := 1.4    ## wegen blijven boven het water (bij water wordt het een dijkje)

class Weg:
	var punten := PackedVector2Array()
	var hoogtes := PackedFloat32Array()
	var soort: int = Soort.STRAAT
	var breedte := 7.0

class Kruispunt:
	var pos := Vector2.ZERO
	var straal := 6.0
	var hoogte := 0.0

var wegen: Array[Weg] = []
var kruispunten: Array[Kruispunt] = []
var start_pos := Vector2.ZERO
var start_hoek := 0.0

var _terrein: Terrein
var _rng := RandomNumberGenerator.new()
var _rooster := {}        ## Vector2i -> PackedInt32Array met indexen in de zoek-lijsten hieronder
# Zoek-lijsten (compact, dus snel): per stukje begin, eind, hoogtes en halve breedte.
# Een kruispunt is een stukje met begin = eind en halve breedte = straal.
var _za := PackedVector2Array()
var _zb := PackedVector2Array()
var _zh := PackedVector2Array()
var _zw := PackedFloat32Array()
var _zt := PackedFloat32Array()     ## maximale talud-breedte van dit stukje
var _zweg := PackedInt32Array()     ## bij welke weg (of -1 voor een kruispunt), voor segmenten_in()
var _zseg := PackedInt32Array()     ## eerste fijne segment van dit stukje
var _kust_index := -1


func _init(terrein: Terrein, seed_getal := 7) -> void:
	_terrein = terrein
	_rng.seed = seed_getal
	var stad := _maak_stad()
	_maak_kustweg()
	_maak_verbindingen(stad)
	_maak_bergweg()
	_maak_havenstad()          # nieuwe wegen altijd achteraan: dan blijft al het oude op zijn plek
	_maak_verre_landen()
	_maak_rooster()


# ---------------------------------------------------------------- opzoeken

## Hoe het landschap op (x, y) moet worden: ruwe hoogte h, aangepast voor wegen in de buurt.
##
## Elke weg in de buurt telt mee met een gewicht (hoe dichterbij, hoe zwaarder). Zo loopt het
## landschap tussen twee wegen op verschillende hoogtes (haarspeldbochten!) vloeiend van de ene naar
## de andere, in plaats van een muur halverwege. Op een weg zelf telt (bijna) alleen die weg.
func pas_aan(x: float, y: float, h: float) -> float:
	var p := Vector2(x, y)
	var lijst: PackedInt32Array = _rooster.get(Vector2i(floori(x / CEL), floori(y / CEL)), PackedInt32Array())
	if lijst.is_empty():
		return h
	var som_w := 0.0
	var som_h := 0.0
	var max_f := 0.0
	# De stukjes van één weg staan achter elkaar in de lijst: per aaneengesloten stuk weg zoeken we
	# het dichtstbijzijnde punt. Een sprong in de nummering = een ander stuk (bv. het volgende
	# been van een haarspeldbocht), dus een nieuwe groep.
	var groep := -2147483648
	var vorige_seg := -100
	var g_e := INF
	var g_h := 0.0
	var g_t := TALUD
	var n := lijst.size()
	for idx in n + 1:
		var z := lijst[idx] if idx < n else -1
		var id := -2147483647 if idx == n else (_zweg[z] if _zweg[z] >= 0 else -1 - z)
		var seg := 0 if idx == n else _zseg[z]
		var nieuw := id != groep or (id >= 0 and seg != vorige_seg + ZOEK_STAP)
		vorige_seg = seg
		if nieuw:
			if g_e < INF:
				var talud := clampf(absf(g_h - h) * 1.6, TALUD * 0.7, g_t)
				var f := 1.0 if g_e < 1.0 else 1.0 - smoothstep(1.0, talud, g_e)
				if f > 0.0:
					var f2 := f * f
					var wf := f2 * f2 * f2 * f2        # f^8: de dichtstbijzijnde weg wint ruim
					som_w += wf
					som_h += wf * g_h
					max_f = maxf(max_f, f)
			if idx == n:
				break
			groep = id
			g_e = INF
		var a := _za[z]
		var ab := _zb[z] - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		var e := p.distance_to(a + ab * t) - _zw[z]
		if e < g_e:
			g_e = e
			var hz := _zh[z]
			g_h = lerpf(hz.x, hz.y, t)
			g_t = _zt[z]
	if som_w <= 0.0:
		return h
	return lerpf(h, som_h / som_w, max_f)


## Afstand tot de rand van de dichtstbijzijnde weg (negatief = op de weg).
func afstand_tot_weg(p: Vector2) -> float:
	return _dichtstbij(p).x


## Ligt er een weg (of de helling ernaast) in deze rechthoek?
func raakt(r: Rect2) -> bool:
	for cy in range(floori(r.position.y / CEL), floori(r.end.y / CEL) + 1):
		for cx in range(floori(r.position.x / CEL), floori(r.end.x / CEL) + 1):
			if _rooster.has(Vector2i(cx, cy)):
				return true
	return false


## Geeft Vector3(afstand tot de rand, hoogte van de weg daar, talud van dat stukje).
func _dichtstbij(p: Vector2) -> Vector3:
	var lijst: PackedInt32Array = _rooster.get(Vector2i(floori(p.x / CEL), floori(p.y / CEL)), PackedInt32Array())
	var beste_e := INF
	var beste_h := 0.0
	var beste_t := TALUD
	for z in lijst:
		var a := _za[z]
		var ab := _zb[z] - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		var e := p.distance_to(a + ab * t) - _zw[z]
		if e < beste_e:
			beste_e = e
			var h := _zh[z]
			beste_h = lerpf(h.x, h.y, t)
			beste_t = _zt[z]
	return Vector3(beste_e, beste_h, beste_t)


## Alle segmenten die (bijna) in een rechthoek liggen: weg-index -> gesorteerde segment-indexen.
func segmenten_in(r: Rect2) -> Dictionary:
	var uit := {}
	var cx0 := floori(r.position.x / CEL)
	var cy0 := floori(r.position.y / CEL)
	for cy in range(cy0, floori(r.end.y / CEL) + 1):
		for cx in range(cx0, floori(r.end.x / CEL) + 1):
			for z in _rooster.get(Vector2i(cx, cy), PackedInt32Array()):
				var wi := _zweg[z]
				if wi < 0:
					continue
				if not uit.has(wi):
					uit[wi] = {}
				for i in range(_zseg[z], mini(_zseg[z] + ZOEK_STAP, wegen[wi].punten.size() - 1)):
					uit[wi][i] = true
	for wi in uit:
		var lijst: Array = uit[wi].keys()
		lijst.sort()
		uit[wi] = lijst
	return uit


func kruispunten_in(r: Rect2) -> Array[Kruispunt]:
	var uit: Array[Kruispunt] = []
	for k in kruispunten:
		if r.grow(k.straal).has_point(k.pos):
			uit.append(k)
	return uit


func _maak_rooster() -> void:
	for wi in wegen.size():
		var weg := wegen[wi]
		var talud := TALUD_BERG if weg.soort == Soort.BERGWEG else TALUD
		var n := weg.punten.size()
		for i in range(0, n - 1, ZOEK_STAP):
			var j := mini(i + ZOEK_STAP, n - 1)
			_voeg_zoekstuk_toe(weg.punten[i], weg.punten[j], Vector2(weg.hoogtes[i], weg.hoogtes[j]), weg.breedte * 0.5, wi, i, talud)
	for k in kruispunten:
		_voeg_zoekstuk_toe(k.pos, k.pos, Vector2(k.hoogte, k.hoogte), k.straal, -1, 0, TALUD_BERG)


func _voeg_zoekstuk_toe(a: Vector2, b: Vector2, h: Vector2, half: float, weg: int, seg: int, talud: float) -> void:
	var z := _za.size()
	var marge := talud + 2.0
	_za.append(a)
	_zb.append(b)
	_zh.append(h)
	_zw.append(half)
	_zt.append(talud)
	_zweg.append(weg)
	_zseg.append(seg)
	_in_rooster(Rect2(a, Vector2.ZERO).expand(b).grow(half + marge), z)


func _in_rooster(r: Rect2, z: int) -> void:
	for cy in range(floori(r.position.y / CEL), floori(r.end.y / CEL) + 1):
		for cx in range(floori(r.position.x / CEL), floori(r.end.x / CEL) + 1):
			var c := Vector2i(cx, cy)
			if not _rooster.has(c):
				_rooster[c] = PackedInt32Array()
			_rooster[c].append(z)


# ---------------------------------------------------------------- bouwen

## Maakt een weg van een paar stuurpunten: vloeiende bocht (Catmull-Rom), punten om de 2 m,
## hoogtes glad gestreken. vast_begin/vast_eind: hoogte waar de weg moet beginnen/eindigen (NAN = vrij).
func _voeg_weg_toe(stuur: PackedVector2Array, soort: int, rond := false,
		vast_begin := NAN, vast_eind := NAN) -> Weg:
	var weg := Weg.new()
	weg.soort = soort
	weg.breedte = BREEDTE[soort]
	weg.punten = _vloeiend(stuur, rond)
	var n := weg.punten.size()
	weg.hoogtes.resize(n)
	for i in n:
		weg.hoogtes[i] = maxf(_terrein.ruw(weg.punten[i]), MIN_HOOGTE)
	# Gladstrijken: een paar keer middelen over ~16 m, dan de helling begrenzen (heen en terug).
	for keer in 3:
		var kopie := weg.hoogtes.duplicate()
		for i in n:
			var som := 0.0
			var tel := 0
			for d in range(-4, 5):
				var j := i + d
				if rond:
					j = posmod(j, n)
				elif j < 0 or j >= n:
					continue
				som += kopie[j]
				tel += 1
			weg.hoogtes[i] = maxf(som / tel, MIN_HOOGTE)
		_zet_vast(weg, vast_begin, vast_eind)
	var max_stap: float = MAX_HELLING[soort] * STAP
	for i in range(1, n):
		weg.hoogtes[i] = clampf(weg.hoogtes[i], weg.hoogtes[i - 1] - max_stap, weg.hoogtes[i - 1] + max_stap)
	for i in range(n - 2, -1, -1):
		weg.hoogtes[i] = clampf(weg.hoogtes[i], weg.hoogtes[i + 1] - max_stap, weg.hoogtes[i + 1] + max_stap)
	if rond:
		weg.punten.append(weg.punten[0])
		weg.hoogtes.append(weg.hoogtes[0])
	wegen.append(weg)
	return weg


func _zet_vast(weg: Weg, begin: float, eind: float) -> void:
	var n := weg.hoogtes.size()
	var lengte := mini(12, n / 2)
	for i in lengte:
		var w := 1.0 - float(i) / lengte
		if not is_nan(begin):
			weg.hoogtes[i] = lerpf(weg.hoogtes[i], begin, w)
		if not is_nan(eind):
			weg.hoogtes[n - 1 - i] = lerpf(weg.hoogtes[n - 1 - i], eind, w)


## Catmull-Rom door de stuurpunten, daarna opnieuw verdeeld in stukjes van STAP meter.
func _vloeiend(stuur: PackedVector2Array, rond: bool) -> PackedVector2Array:
	var fijn := PackedVector2Array()
	var n := stuur.size()
	var stukken := n if rond else n - 1
	for s in stukken:
		var p0 := stuur[posmod(s - 1, n)] if (rond or s > 0) else stuur[0]
		var p1 := stuur[s]
		var p2 := stuur[(s + 1) % n]
		var p3 := stuur[(s + 2) % n] if (rond or s + 2 < n) else stuur[n - 1]
		var deel := maxi(2, int(p1.distance_to(p2) / 1.0))
		for t in deel:
			fijn.append(_catmull(p0, p1, p2, p3, float(t) / deel))
	if not rond:
		fijn.append(stuur[n - 1])
	# Opnieuw verdelen op gelijke afstanden.
	var uit := PackedVector2Array([fijn[0]])
	var over := 0.0
	for i in range(1, fijn.size()):
		var a := fijn[i - 1]
		var b := fijn[i]
		var d := a.distance_to(b)
		while over + d >= STAP:
			var t := (STAP - over) / d
			a = a.lerp(b, t)
			d = a.distance_to(b)
			uit.append(a)
			over = 0.0
		over += d
	if not rond and uit[uit.size() - 1].distance_to(stuur[n - 1]) > 0.5:
		uit.append(stuur[n - 1])
	return uit


static func _catmull(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)


func _kruispunt(p: Vector2, straal: float, h := NAN) -> Kruispunt:
	var k := Kruispunt.new()
	k.pos = p
	k.straal = straal
	k.hoogte = maxf(_terrein.ruw(p), MIN_HOOGTE) if is_nan(h) else h
	kruispunten.append(k)
	return k


# ---------------------------------------------------------------- de stad

## Een raster van kruispunten, flink verschoven, met bochtige straten ertussen.
## Geeft de kruispunten aan de rand terug (om de verbindingswegen op aan te sluiten).
func _maak_stad() -> Array[Kruispunt]:
	var afstand := 72.0
	var straal := 270.0
	var punten := {}   # Vector2i -> Kruispunt
	var n := int(straal / afstand) + 1
	for gy in range(-n, n + 1):
		for gx in range(-n, n + 1):
			var p := Terrein.STAD_MIDDEN + Vector2(gx, gy) * afstand
			p += Vector2(_rng.randf_range(-18, 18), _rng.randf_range(-18, 18))
			if p.distance_to(Terrein.STAD_MIDDEN) < straal:
				punten[Vector2i(gx, gy)] = _kruispunt(p, 9.0)
	for g: Vector2i in punten:
		for buur in [Vector2i(1, 0), Vector2i(0, 1)]:
			var g2: Vector2i = g + buur
			if not punten.has(g2) or _rng.randf() < 0.07:
				continue
			var a: Kruispunt = punten[g]
			var b: Kruispunt = punten[g2]
			# Twee tussenpunten opzij geschoven: zo wordt de straat kronkelig.
			var richting := (b.pos - a.pos)
			var opzij := richting.orthogonal().normalized()
			var stuur := PackedVector2Array([a.pos,
				a.pos + richting * 0.33 + opzij * _rng.randf_range(-13, 13),
				a.pos + richting * 0.66 + opzij * _rng.randf_range(-13, 13),
				b.pos])
			var soort := Soort.HOOFDWEG if (g.x == 0 or g.y == 0) else Soort.STRAAT
			_voeg_weg_toe(stuur, soort, false, a.hoogte, b.hoogte)
	# Begin op de eerste hoofdstraat, bij het midden.
	var midden: Kruispunt = punten.get(Vector2i(0, 0), kruispunten[0])
	start_pos = midden.pos
	var noord: Kruispunt = punten.get(Vector2i(0, -1), null)
	start_hoek = (noord.pos - midden.pos).angle() if noord else -PI / 2.0
	# Randpunten: het verst van het midden in elke richting.
	var rand: Array[Kruispunt] = []
	for g: Vector2i in punten:
		var aan_rand := false
		for buur in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if not punten.has(g + buur):
				aan_rand = true
		if aan_rand:
			rand.append(punten[g])
	return rand


# ---------------------------------------------------------------- Containerdam

## De havenstad: rechte, brede blokken (voor vrachtwagens), een rondweg langs de kades en de dam naar
## het hoofdeiland.
func _maak_havenstad() -> void:
	var rng := RandomNumberGenerator.new()      # eigen toeval, zodat de oude stad niet verandert
	rng.seed = 31
	var maat := Vector2(104.0, 84.0)
	var punten := {}
	for gy in range(-3, 4):
		for gx in range(-3, 4):
			var p := Terrein.HAVENSTAD + Vector2(gx, gy) * maat + Vector2(rng.randf_range(-6, 6), rng.randf_range(-6, 6))
			if p.distance_to(Terrein.HAVENSTAD) < Terrein.HAVENSTAD_STRAAL - 10.0 and _terrein.ruw(p) > 2.0:
				punten[Vector2i(gx, gy)] = _kruispunt(p, 9.0)
	for g: Vector2i in punten:
		for buur in [Vector2i(1, 0), Vector2i(0, 1)]:
			if not punten.has(g + buur):
				continue
			var a: Kruispunt = punten[g]
			var b: Kruispunt = punten[g + buur]
			var opzij := (b.pos - a.pos).orthogonal().normalized()
			_voeg_weg_toe(PackedVector2Array([a.pos, a.pos.lerp(b.pos, 0.5) + opzij * rng.randf_range(-5, 5), b.pos]),
					Soort.HOOFDWEG if g.y == 0 and buur.x == 1 else Soort.STRAAT, false, a.hoogte, b.hoogte)

	# De dam: van het kruispunt aan de oostkust van het hoofdeiland naar de rand van de havenstad.
	var kust := _dichtste_kruispunt(Vector2(1400, 890), kruispunten)
	var stad: Array[Kruispunt] = []
	stad.assign(punten.values())
	var poort := _dichtste_kruispunt(kust.pos, stad)
	_voeg_weg_toe(PackedVector2Array([kust.pos, kust.pos.lerp(poort.pos, 0.33) + Vector2(0, -10),
			kust.pos.lerp(poort.pos, 0.66) + Vector2(0, 8), poort.pos]), Soort.HOOFDWEG, false, kust.hoogte, poort.hoogte)

	# Een lus door het oosten (hier komt later het vliegveld).
	var noord := _dichtste_kruispunt(Terrein.HAVENSTAD + Vector2(400, -200), stad)
	var zuid := _dichtste_kruispunt(Terrein.HAVENSTAD + Vector2(400, 200), stad)
	var m := Terrein.HAVEN_MIDDEN
	_voeg_weg_toe(PackedVector2Array([noord.pos, m + Vector2(170, -230), m + Vector2(310, -170), m + Vector2(355, 0),
			m + Vector2(300, 180), m + Vector2(150, 260), zuid.pos]), Soort.HOOFDWEG, false, noord.hoogte, zuid.hoogte)

	# Naar de kade.
	var bij_kade := _dichtste_kruispunt(Vector2(1840, 1200), stad)
	var kade := _kruispunt(Vector2(1845, 1350), 12.0)
	_voeg_weg_toe(PackedVector2Array([bij_kade.pos, bij_kade.pos.lerp(kade.pos, 0.5) + Vector2(5, 0), kade.pos]),
			Soort.HOOFDWEG, false, bij_kade.hoogte, kade.hoogte)


## Brrrland en Zandbak: een rondweg met zes kruispunten, en binnenin een dorp met vier straten.
func _maak_verre_landen() -> void:
	for land in VerreLanden.LANDEN:
		var rng := RandomNumberGenerator.new()
		rng.seed = 190 + land
		var k: Array[Kruispunt] = []
		for q: Vector2 in [Vector2(-212, 15), Vector2(-150, -170), Vector2(-20, -250), Vector2(290, 0), Vector2(210, 210), Vector2(-150, 200),
				Vector2(-75, 20), Vector2(25, 15), Vector2(30, 112), Vector2(-75, 118)]:
			if q.x > -200.0:
				q += Vector2(rng.randf_range(-7, 7), rng.randf_range(-7, 7))
			k.append(_kruispunt(VerreLanden.plek(land, q), 9.0, VerreLanden.HOOGTE if q.x < -200.0 else NAN))
		var m := VerreLanden.midden(land)
		for i in 6:
			var a := k[i]
			var b := k[(i + 1) % 6]
			var half := (a.pos + b.pos) * 0.5
			var buiten := (half - m).normalized() * a.pos.distance_to(b.pos) * 0.16      # de rondweg bolt naar buiten
			_sluit_aan(_voeg_weg_toe(PackedVector2Array([a.pos, a.pos.lerp(b.pos, 0.28) + buiten * 0.8, half + buiten, a.pos.lerp(b.pos, 0.72) + buiten * 0.8, b.pos]),
					Soort.HOOFDWEG, false, a.hoogte, b.hoogte), a.hoogte, b.hoogte)
		for paar in [[6, 7], [7, 8], [8, 9], [9, 6], [6, 0], [6, 1], [8, 4], [9, 5]]:
			var a := k[paar[0]]
			var b := k[paar[1]]
			var opzij := (b.pos - a.pos).orthogonal().normalized()
			_sluit_aan(_voeg_weg_toe(PackedVector2Array([a.pos, a.pos.lerp(b.pos, 0.33) + opzij * rng.randf_range(-7, 7),
					a.pos.lerp(b.pos, 0.66) + opzij * rng.randf_range(-7, 7), b.pos]), Soort.STRAAT, false, a.hoogte, b.hoogte), a.hoogte, b.hoogte)


## In steile duinen kan het gladstrijken de uiteinden van een weg optillen. Hier liggen ze weer precies
## op de hoogte van het kruispunt, zonder dat de weg ergens te steil wordt.
func _sluit_aan(weg: Weg, begin: float, eind: float) -> void:
	var stap: float = MAX_HELLING[weg.soort] * STAP
	var n := weg.hoogtes.size() - 1
	for i in n + 1:
		weg.hoogtes[i] = clampf(weg.hoogtes[i], maxf(begin - i * stap, eind - (n - i) * stap), minf(begin + i * stap, eind + (n - i) * stap))


static func _dichtste_kruispunt(p: Vector2, uit: Array[Kruispunt]) -> Kruispunt:
	var beste := uit[0]
	for k in uit:
		if k.pos.distance_squared_to(p) < beste.pos.distance_squared_to(p):
			beste = k
	return beste


# ---------------------------------------------------------------- kustweg

func _maak_kustweg() -> void:
	var midden := Vector2(Terrein.EILAND, Terrein.EILAND) * 0.5
	var stralen := 120
	var stuur := PackedVector2Array()
	var richtingen: Array[Vector2] = []
	for i in stralen:
		var r := Vector2.from_angle(i * TAU / stralen)
		# Van buiten naar binnen lopen tot we land boven 2,5 m vinden, dan nog 12 m landinwaarts.
		var d := Terrein.EILAND * 0.5
		while d > 100.0 and _terrein.ruw(midden + r * d) < 2.5:
			d -= 4.0
		stuur.append(midden + r * (d - 12.0))
		richtingen.append(r)
	# Iets gladmaken, zodat de weg niet elke inham volgt...
	for keer in 2:
		var kopie := stuur.duplicate()
		for i in stralen:
			stuur[i] = (kopie[i - 1] + kopie[i] * 2.0 + kopie[(i + 1) % stralen]) * 0.25
	# ...maar nooit hoog het land in: dan schuift het punt terug naar de kust.
	for i in stralen:
		var stappen := 0
		while _terrein.ruw(stuur[i]) > 9.0 and stappen < 60:
			stuur[i] += richtingen[i] * 4.0
			stappen += 1
	_kust_index = wegen.size()
	_voeg_weg_toe(stuur, Soort.HOOFDWEG, true)


## Het punt op de kustweg dat het dichtst bij p ligt.
func _op_kustweg(p: Vector2) -> int:
	var kust := wegen[_kust_index]
	var beste := 0
	for i in range(0, kust.punten.size(), 2):
		if kust.punten[i].distance_squared_to(p) < kust.punten[beste].distance_squared_to(p):
			beste = i
	return beste


# ---------------------------------------------------------------- verbindingen

## Wegen van de rand van de stad naar de kust (west, zuid, oost), het meer en de voet van de berg.
## De route zoekt A* zelf: steile stukken kosten veel, water kan niet.
func _maak_verbindingen(stad_rand: Array[Kruispunt]) -> void:
	var cel := 16
	var n := int(Terrein.EILAND) / cel
	var astar := AStarGrid2D.new()
	astar.region = Rect2i(0, 0, n, n)
	astar.cell_size = Vector2(cel, cel)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	for y in n:
		for x in n:
			var p := Vector2(x + 0.5, y + 0.5) * cel
			var h := _terrein.ruw(p)
			if h < 1.0:
				astar.set_point_solid(Vector2i(x, y))
				continue
			var hellig := (absf(_terrein.ruw(p + Vector2(cel, 0)) - h) + absf(_terrein.ruw(p + Vector2(0, cel)) - h)) / cel
			astar.set_point_weight_scale(Vector2i(x, y), 1.0 + hellig * 40.0 + hellig * hellig * 400.0)

	var kust := wegen[_kust_index]
	var doelen := []   # [doelpunt, hoogte of NAN]
	for richting in [Vector2.LEFT, Vector2.DOWN, Vector2.RIGHT]:
		var i := _op_kustweg(Terrein.STAD_MIDDEN + richting * 900.0)
		var k := _kruispunt(kust.punten[i], 8.0, kust.hoogtes[i])
		doelen.append([k.pos, k.hoogte])
	var naar_meer := (Terrein.STAD_MIDDEN - Terrein.MEER_MIDDEN).normalized()
	doelen.append([Terrein.MEER_MIDDEN + naar_meer * Terrein.MEER_STRAAL * 1.9, NAN])
	doelen.append([_bergvoet(), NAN])

	for doel in doelen:
		var doelpunt: Vector2 = doel[0]
		var van: Kruispunt = stad_rand[0]
		for k in stad_rand:
			if k.pos.distance_squared_to(doelpunt) < van.pos.distance_squared_to(doelpunt):
				van = k
		var pad := astar.get_point_path(_cel_van(van.pos, cel, n), _cel_van(doelpunt, cel, n))
		if pad.size() < 2:
			continue
		# Elk 4e punt als stuurpunt; begin en eind precies op het kruispunt/doel.
		var stuur := PackedVector2Array([van.pos])
		for i in range(4, pad.size() - 3, 4):
			stuur.append(pad[i] + Vector2(cel, cel) * 0.5)
		stuur.append(doelpunt)
		var eind: float = doel[1]
		if is_nan(eind):
			eind = _kruispunt(doelpunt, 7.0).hoogte
		_voeg_weg_toe(stuur, Soort.HOOFDWEG, false, van.hoogte, eind)


static func _cel_van(p: Vector2, cel: int, n: int) -> Vector2i:
	return Vector2i(clampi(int(p.x / cel), 0, n - 1), clampi(int(p.y / cel), 0, n - 1))


# ---------------------------------------------------------------- bergweg

var _top := Vector2.ZERO

## De top van de berg: het hoogste punt rond BERG_MIDDEN.
func _berg_top() -> Vector2:
	if _top != Vector2.ZERO:
		return _top
	var beste := Terrein.BERG_MIDDEN
	var hoogste := -INF
	for y in range(-260, 261, 8):
		for x in range(-260, 261, 8):
			var p := Terrein.BERG_MIDDEN + Vector2(x, y)
			var h := _terrein.ruw(p)
			if h > hoogste:
				hoogste = h
				beste = p
	_top = beste
	return beste


## De voet van de bergweg: vanaf de top richting de stad, waar het land lager dan 25 m wordt.
func _bergvoet() -> Vector2:
	var top := _berg_top()
	var r := (Terrein.STAD_MIDDEN - top).normalized()
	var d := 80.0
	while d < 600.0 and _terrein.ruw(top + r * d) > 25.0:
		d += 8.0
	return top + r * d


## Slingert met haarspeldbochten van de voet naar de top. Boven: een uitzichtpunt.
## De weg volgt de berg zo goed als de maximale helling toelaat; is hij te kort om de top
## te halen, dan komen er haarspeldbochten bij.
func _maak_bergweg() -> void:
	var voet := _bergvoet()
	var top := _berg_top()
	var lijn := top - voet
	var richting := lijn.normalized()
	var opzij := lijn.orthogonal().normalized()
	var voet_k := kruispunten[-1] if kruispunten.size() > 0 and kruispunten[-1].pos.distance_to(voet) < 1.0 else _kruispunt(voet, 7.0)
	var top_h := _terrein.ruw(top)
	var klim := top_h - voet_k.hoogte
	var max_helling: float = MAX_HELLING[Soort.BERGWEG] * 0.85
	var weg: Weg
	for benen in range(4, 14, 2):
		var stuur := PackedVector2Array([voet])
		for b in range(1, benen):
			var t := float(b) / benen
			var breed := lerpf(80.0, 40.0, t) * (1.0 if b % 2 == 1 else -1.0)
			var bocht := voet + lijn * t + opzij * breed
			# Twee punten per haarspeldbocht, dan wordt de bocht strak en rond.
			stuur.append(bocht - richting * 9.0)
			stuur.append(bocht + richting * 9.0 + opzij * signf(breed) * 5.0)
		stuur.append(top)
		var punten := _vloeiend(stuur, false)
		if punten.size() * STAP * max_helling >= klim or benen >= 12:
			weg = _voeg_weg_toe(stuur, Soort.BERGWEG, false, voet_k.hoogte, top_h)
			break
	_kruispunt(top, 14.0, weg.hoogtes[-1])
