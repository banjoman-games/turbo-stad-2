class_name Circuit
extends RefCounted
## Circuit Bochtvoort bij Niksveld: de vorm van de baan, de pitstraat en wat er omheen staat (Gebouwen.circuit).
## Plekken staan in "eigen" meters: het midden is (0, 0), de weg ligt aan de -y-kant en het rechte stuk loopt naar +x.
## De race zelf: Races. Tekenen: circuit_3d.gd en circuit_2d.gd.
## Een plek op de baan = `s` (meters vanaf de startstreep) en `kant` (meters naar rechts van het midden).

const MIDDEN := Vector2(1181.1, 1051.6)
const HOEK := TAU / 3.0
const VLOER := 7.0
const TERREIN := Rect2(-110, -62, 220, 125)
const PAD := Rect2(50, -114, 8, 52)                  ## van de weg naar het rennerskwartier
const RAND := 16.0                                   ## zo breed is de overgang naar het landschap
const BREED := 11.0
const PIT := -14.0                                   ## de pitstraat ligt zoveel naast het rechte stuk
const PITBREED := 7.0
const START_X := 10.0
const RECHT_Y := -32.0
const GEBOUW := Rect2(-60, -61, 92, 8)               ## de pitboxen
const TRIBUNE := Rect2(-40, -21, 74, 8)
const TERRAS := Rect2(34, -61, 66, 14)               ## asfalt van het rennerskwartier
const PODIUM := [[Vector2(84, -57), 1.2], [Vector2(81.2, -57), 0.8], [Vector2(86.8, -57), 0.5]]      ## plek 1, 2 en 3, met de hoogte
const VERA := Vector2(46, -54)
const LEEN := [Vector2(64, -57), Vector2(70, -57)]   ## hier staan twee raceauto's om te oefenen
const LETTER := Color(0.12, 0.12, 0.14)              ## de Q op de kaart
const KLEUREN := [Color(0.9, 0.12, 0.12), Color(0.1, 0.4, 0.9), Color(1.0, 0.75, 0.1), Color(0.15, 0.65, 0.3), Color(0.6, 0.2, 0.75), Color(0.95, 0.5, 0.75)]    ## 0 = jij
const ASFALT := Color(0.24, 0.24, 0.27)
const WIT := Color(0.93, 0.93, 0.9)
const ROOD := Color(0.85, 0.12, 0.12)

const BOCHTEN: Array[Vector2] = [Vector2(-36, -32), Vector2(0, -32), Vector2(36, -32), Vector2(70, -32), Vector2(94, -20), Vector2(99, 6), Vector2(84, 25), Vector2(60, 22), Vector2(44, 34),
	Vector2(22, 50), Vector2(-6, 47), Vector2(-24, 28), Vector2(-46, 18), Vector2(-62, 34), Vector2(-80, 47), Vector2(-98, 32), Vector2(-100, 4), Vector2(-91, -22), Vector2(-70, -32)]

static var lijn := PackedVector2Array()              ## het midden van de baan, om de `stap` meter
static var naar := PackedVector2Array()              ## de rijrichting op elk punt
static var bocht := PackedFloat32Array()             ## 1 / straal; + = naar rechts
static var snel := PackedFloat32Array()              ## zo hard kan het daar hoogstens (m/s)
static var stap := 2.0
static var lengte := 0.0
static var banden: Array = []                        ## stapels banden: [plek, hoek]


func _init(g: Gebouwen) -> void:
	if lijn.is_empty():
		_maak_lijn()
	_muur(g, GEBOUW.get_center(), GEBOUW.size, 5.0)
	_muur(g, Vector2(-5, -40.4), Vector2(90, 0.5), 0.9)                      # tussen de baan en de pitstraat
	for i in 5:                                                                # de rijen van de tribune: je kunt erop klimmen
		_muur(g, Vector2(TRIBUNE.get_center().x, TRIBUNE.position.y + 0.8 + i * 1.6), Vector2(TRIBUNE.size.x, 1.6), 0.5 + i * 0.5)
	for x: float in [TRIBUNE.position.x, TRIBUNE.get_center().x, TRIBUNE.end.x]:
		_muur(g, Vector2(x, TRIBUNE.end.y + 0.3), Vector2(0.4, 0.4), 6.5)
	for y: float in [-40.4, -23.6]:
		_muur(g, Vector2(START_X, y), Vector2(0.6, 0.6), 7.0)
	for p: Array in PODIUM:
		_muur(g, p[0], Vector2(2.7, 2.2), p[1])
	for r: Array in vangrails():
		_muur(g, (r[0] + r[1]) * 0.5, (r[1] - r[0]).abs().max(Vector2(0.4, 0.4)), 0.9)
	for b: Array in banden:
		g._in_rooster(g._laag(plek(b[0]), HOEK + b[1], Vector2(3.0, 1.1), false, VLOER - 0.8, VLOER + 1.0))


func _muur(g: Gebouwen, m: Vector2, maat: Vector2, hoog: float) -> void:
	var n := maxi(1, ceili(maxf(maat.x, maat.y) / 16.0))                      # korte stukken: dat zoekt sneller
	var lang := Vector2(1, 0) if maat.x > maat.y else Vector2(0, 1)
	for i in n:
		var stuk := maat / Vector2(lang.x * (n - 1) + 1.0, lang.y * (n - 1) + 1.0)
		g._in_rooster(g._laag(plek(m + lang * maat * ((i + 0.5) / n - 0.5)), HOEK, stuk, false, VLOER - 0.8, VLOER + hoog))


## Om het hele terrein, met een opening bij het pad: [van, naar].
static func vangrails() -> Array:
	var a := TERREIN.position + Vector2(0.5, 0.5)
	var b := TERREIN.end - Vector2(0.5, 0.5)
	return [[a, Vector2(PAD.position.x - 1.0, a.y)], [Vector2(PAD.end.x + 1.0, a.y), Vector2(b.x, a.y)], [Vector2(b.x, a.y), b], [Vector2(a.x, b.y), b], [a, Vector2(a.x, b.y)]]


static func _maak_lijn() -> void:
	var ruw := PackedVector2Array()
	var n := BOCHTEN.size()
	for i in n:
		for k in 24:
			ruw.append(BOCHTEN[i].cubic_interpolate(BOCHTEN[(i + 1) % n], BOCHTEN[posmod(i - 1, n)], BOCHTEN[(i + 2) % n], k / 24.0))
	# De hoekjes gladstrijken, en daarna op gelijke afstanden leggen, te beginnen bij de startstreep.
	for keer in 40:
		var glad := ruw.duplicate()
		for i in ruw.size():
			glad[i] = (ruw[posmod(i - 1, ruw.size())] + ruw[i] * 2.0 + ruw[(i + 1) % ruw.size()]) * 0.25
		ruw = glad
	var begin := 0
	for i in ruw.size():
		if ruw[i].distance_to(Vector2(START_X, RECHT_Y)) < ruw[begin].distance_to(Vector2(START_X, RECHT_Y)):
			begin = i
	var c := Curve2D.new()
	for i in ruw.size() + 1:
		c.add_point(ruw[(begin + i) % ruw.size()])
	lengte = c.get_baked_length()
	var aantal := roundi(lengte / 2.0)
	stap = lengte / aantal
	for i in aantal:
		lijn.append(c.sample_baked(i * stap))
	for i in aantal:
		naar.append((lijn[(i + 1) % aantal] - lijn[posmod(i - 1, aantal)]).normalized())
	for i in aantal:
		var draai := naar[posmod(i - 3, aantal)].angle_to(naar[(i + 3) % aantal])
		bocht.append(draai / (6.0 * stap))
		snel.append(minf(60.0, 1.35 / maxf(absf(bocht[i]), 0.001)))
	for keer in 2:                                 # op tijd remmen voor de bocht
		for i in range(aantal - 1, -1, -1):
			snel[i] = minf(snel[i], sqrt(snel[(i + 1) % aantal] ** 2 + 2.0 * 20.0 * stap))
	var vorige := -10
	for i in aantal:                               # banden aan de buitenkant van de scherpe bochten
		if absf(bocht[i]) > 0.03 and i - vorige >= 2:
			var p := lijn[i] + naar[i].orthogonal() * signf(bocht[i]) * (BREED * 0.5 + 6.5)
			if afstand(p) > BREED * 0.5 + 4.5 and TERREIN.grow(-3.0).has_point(p):
				banden.append([p, naar[i].angle()])
				vorige = i


static func plek(p: Vector2) -> Vector2:
	return MIDDEN + p.rotated(HOEK)


static func eigen(p: Vector2) -> Vector2:
	return (p - MIDDEN).rotated(-HOEK)


static func op_terrein(p: Vector2, marge := 0.0) -> bool:
	if p.distance_squared_to(MIDDEN) > 26000.0:
		return false
	var q := eigen(p)
	return TERREIN.grow(marge).has_point(q) or PAD.grow(marge).has_point(q)


## De grond is vlak en loopt eromheen vloeiend over in het landschap (vanuit Terrein.bereken).
static func vlak(p: Vector2, h: float) -> float:
	if p.distance_squared_to(MIDDEN) > 26000.0:
		return h
	return lerpf(VLOER, h, smoothstep(0.0, RAND, Vliegveld.buiten(TERREIN, eigen(p))))


# ---------------------------------------------------------------- langs de baan (eigen meters)

## Het midden van de baan bij s, `kant` meter naar rechts.
static func op(s: float, kant := 0.0) -> Vector2:
	var f := fposmod(s, lengte) / stap
	var i := int(f) % lijn.size()
	var j := (i + 1) % lijn.size()
	return lijn[i].lerp(lijn[j], f - floorf(f)) - naar[i].orthogonal() * kant


static func richting(s: float) -> Vector2:
	return naar[int(fposmod(s, lengte) / stap) % lijn.size()]


static func hoogste(s: float) -> float:
	return snel[int(fposmod(s, lengte) / stap) % snel.size()]


## Waar op de baan is q? Alleen zoeken in de buurt van `rond` (m), zodat een stuk afsnijden niet telt.
static func zoek(q: Vector2, rond := -1.0) -> float:
	var n := lijn.size()
	var midden := int(fposmod(rond, lengte) / stap) if rond >= 0.0 else 0
	var ver := 14 if rond >= 0.0 else n / 2
	var beste := midden
	var d := INF
	for k in range(-ver, ver + 1):
		var i := posmod(midden + k, n)
		var nu := lijn[i].distance_squared_to(q)
		if nu < d:
			d = nu
			beste = i
	return fposmod(beste * stap + (q - lijn[beste]).dot(naar[beste]), lengte)


static func afstand(q: Vector2) -> float:
	var d := INF
	for p in lijn:
		d = minf(d, p.distance_squared_to(q))
	return sqrt(d)


## Hoeveel ligt de pitstraat hier naast de baan? 0 = er is hier geen pitstraat.
static func pit_kant(s: float) -> float:
	var p := op(s)
	if p.y > RECHT_Y + 4.0 or absf(p.x) > 74.0:
		return 0.0
	return PIT * smoothstep(-74.0, -52.0, p.x) * (1.0 - smoothstep(46.0, 70.0, p.x))


## Het pitvak van een rijder. Dat van jou (0) is het laatste: dan heb je de meeste ruimte om te remmen.
static func box(i: int) -> Vector2:
	return Vector2(-46.0 + posmod(i - 1, 6) * 13.0, RECHT_Y + PIT)


## Rijdt p (wereld) op asfalt?
static func op_asfalt(p: Vector2) -> bool:
	if not op_terrein(p):
		return false
	var q := eigen(p)
	if TERRAS.has_point(q) or PAD.has_point(q) or Rect2(-60, -53, 100, 11).has_point(q):
		return true
	var s := zoek(q)
	var opzij := (q - op(s)).length()
	return opzij < BREED * 0.5 + 1.0 or absf((op(s, pit_kant(s)) - q).length()) < PITBREED * 0.5 + 0.5
