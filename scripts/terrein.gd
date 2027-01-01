class_name Terrein
extends RefCounted
## Het landschap: hoe hoog de grond is op elk punt (in meters, water = onder 0).
## De hoogte wordt per chunk één keer uitgerekend op een raster van 1 meter en bewaard.
## Wereld3D (grond-mesh), Wereld2D (kaart met schaduw) en Spel (auto op de grond) gebruiken allemaal deze gegevens.

const GROOTTE := 2560.0         ## de hele kaart is een vierkant van 2560 x 2560 meter
const EILAND := 1536.0          ## het hoofdeiland past in de linkerbovenhoek (1536 x 1536)
## Containerdam: het haveneiland in het oosten, met een dam aan het hoofdeiland vast.
const HAVEN_MIDDEN := Vector2(1960, 1000)
const HAVEN_STRAAL := 520.0
const HAVENSTAD := Vector2(1840, 1010)     ## midden van de havenstad
const HAVENSTAD_STRAAL := 260.0
const HAVEN_HOOGTE := 3.2
const CHUNK := 64               ## meters per chunk
const CHUNKS := int(GROOTTE) / CHUNK   ## 40 x 40 chunks
const BREED := 4224.0           ## tot hier lopen de coördinaten naar het oosten: daar liggen de VerreLanden
const CHUNKS_X := int(BREED) / CHUNK   ## chunks van west naar oost (van noord naar zuid: CHUNKS)
const WATER := 0.0              ## waterhoogte
const ZEEBODEM := -10.0

## Het vlakke stuk waar later de stad komt.
const STAD_MIDDEN := Vector2(620, 800)
const STAD_STRAAL := 300.0
const STAD_HOOGTE := 4.0
## Het berggebied (noordoosten).
const BERG_MIDDEN := Vector2(1020, 360)
const BERG_STRAAL := 420.0
## Een meer aan de voet van de bergen.
const MEER_MIDDEN := Vector2(1160, 610)
const MEER_STRAAL := 90.0


var _heuvels := FastNoiseLite.new()
var _detail := FastNoiseLite.new()
var _kust := FastNoiseLite.new()
var _bergen := FastNoiseLite.new()
var _cache := {}   ## Vector2i(cx, cy) -> PackedFloat32Array van (CHUNK+1)^2 hoogtes
var _slot := Mutex.new()   ## chunks worden ook in achtergrond-threads berekend
var wegen: Wegen           ## als die er is, wordt het landschap onder en naast de wegen aangepast


func _init(seed_getal := 2026) -> void:
	Skipiste.maak()
	_heuvels.seed = seed_getal
	_heuvels.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_heuvels.frequency = 1.0 / 420.0
	_heuvels.fractal_octaves = 4
	_detail.seed = seed_getal + 1
	_detail.frequency = 1.0 / 60.0
	_detail.fractal_octaves = 2
	_kust.seed = seed_getal + 2
	_kust.frequency = 1.0 / 330.0
	_kust.fractal_octaves = 3
	_bergen.seed = seed_getal + 3
	_bergen.frequency = 1.0 / 650.0


## De hoogte uit de formule, met de wegen erin verwerkt. Liever hoogte() gebruiken: die is sneller (cache).
func bereken(x: float, y: float) -> float:
	var p := Vector2(x, y)
	var h := Skipiste.vlak(p, _formule(x, y)) if p.x > 2880.0 else Kraam.vlak(p, Zeepkist.vlak(p, Boomhut.vlak(p, Tempel.vlak(p, Knalplein.vlak(p, Camping.vlak(p, Hondenschool.vlak(p, Hondenshow.vlak(p, Achtbaan.vlak(p, Zwembad.vlak(p, Circuit.vlak(p, Dierentuin.vlak(p, Kermis.vlak(p, Shitea.vlak(p, _formule(x, y)))))))))))))))
	return wegen.pas_aan(x, y, h) if wegen else h


## De "ruwe" hoogte van het landschap, zonder wegen. Gebruikt om de wegen te ontwerpen.
func ruw(p: Vector2) -> float:
	return _formule(p.x, p.y)


func _formule(x: float, y: float) -> float:
	if x > GROOTTE + 320.0:
		return VerreLanden.hoogte(Vector2(x, y), _kust.get_noise_2d(x, y), _heuvels.get_noise_2d(x * 1.8, y * 1.8), _detail.get_noise_2d(x, y))
	var h := ZEEBODEM
	if x < EILAND and y < EILAND:
		h = _hoofdeiland(x, y)
	if Vector2(x, y).distance_squared_to(HAVEN_MIDDEN) < HAVEN_STRAAL * HAVEN_STRAAL * 1.7:
		h = maxf(h, _haveneiland(x, y))
	if y > EILAND:
		h = maxf(h, Eilanden.hoogte(Vector2(x, y), _kust.get_noise_2d(x, y), _detail.get_noise_2d(x, y)))
	return h


## Laag en vlak, met in het noordoosten een paar duinen.
func _haveneiland(x: float, y: float) -> float:
	var p := Vector2(x, y)
	var d := p.distance_to(HAVEN_MIDDEN) / HAVEN_STRAAL + _kust.get_noise_2d(x, y) * 0.2
	var land := 1.0 - smoothstep(0.84, 0.98, d)
	if land <= 0.0:
		return ZEEBODEM
	var duin := smoothstep(150.0, 420.0, (p - HAVEN_MIDDEN).dot(Vector2(0.6, -0.8)))
	var h := HAVEN_HOOGTE + _detail.get_noise_2d(x, y) * 0.4 + duin * (_heuvels.get_noise_2d(x * 2.0, y * 2.0) + 1.0) * 9.0
	h = lerpf(h, 1.2, smoothstep(0.74, 0.86, d))
	h = lerpf(HAVEN_HOOGTE, h, smoothstep(0.0, 45.0, Vliegveld.buiten(Vliegveld.VLAK, p)))   # het vliegveld: vlak
	h = lerpf(HAVEN_HOOGTE, h, smoothstep(0.0, 9.0, Vliegveld.buiten(Gevangenis.TERREIN, p)))
	return Haven.hoogte(p, lerpf(ZEEBODEM, h, land))


## Stad of havenstad? (Verkeer, mensen, lantaarns.)
static func in_stad(p: Vector2, marge := 0.0) -> bool:
	return p.distance_to(STAD_MIDDEN) < STAD_STRAAL + marge or p.distance_to(HAVENSTAD) < HAVENSTAD_STRAAL + marge or VerreLanden.in_dorp(p, marge)


func _hoofdeiland(x: float, y: float) -> float:
	# Eiland: hoe verder van het midden, hoe lager. De kust golft flink, zodat het eiland niet rond is.
	var midden := Vector2(EILAND, EILAND) * 0.5
	var d := Vector2(x, y).distance_to(midden) / (EILAND * 0.5) + _kust.get_noise_2d(x, y) * 0.22
	var land := 1.0 - smoothstep(0.8, 0.97, d)

	# Glooiende heuvels overal, en in het berggebied echte bergen.
	var n := (_heuvels.get_noise_2d(x, y) + 1.0) * 0.5
	var d_berg := Vector2(x, y).distance_to(BERG_MIDDEN)
	var berg := maxf(1.0 - smoothstep(BERG_STRAAL * 0.3, BERG_STRAAL, d_berg),
		smoothstep(0.55, 0.8, (_bergen.get_noise_2d(x, y) + 1.0) * 0.5) * 0.6)
	# Bergkammen, maar niet vlak bij de top: daar komt een gladde kegel voor de bergweg.
	var kr := _bergen.get_noise_2d(x * 3.0, y * 3.0)
	var kam := (1.0 - kr * kr * 1.6) * smoothstep(170.0, 330.0, d_berg)   # ronde kammen, geen messcherpe
	var kegel := pow(maxf(0.0, 1.0 - d_berg / 330.0), 1.4) * 70.0
	var h := 3.0 + pow(n, 2.0) * 35.0 + berg * (n * 35.0 + maxf(kam, 0.0) * 26.0) + kegel + _detail.get_noise_2d(x, y) * 2.5

	# De stad wordt (bijna) vlak.
	var vlak := 1.0 - smoothstep(STAD_STRAAL * 0.75, STAD_STRAAL * 1.3, Vector2(x, y).distance_to(STAD_MIDDEN))
	h = lerpf(h, STAD_HOOGTE + _detail.get_noise_2d(x, y) * 0.3, vlak)

	# Het meer: een kom met een grillige rand.
	var m := Vector2(x, y).distance_to(MEER_MIDDEN) / (MEER_STRAAL * (1.0 + _kust.get_noise_2d(x * 3.0, y * 3.0) * 0.45))
	if m < 1.8:
		h = lerpf(-4.0, h, smoothstep(0.7, 1.8, m))

	# Langs de kust loopt het land af naar een breed strand.
	h = lerpf(h, 1.0, smoothstep(0.66, 0.8, d))

	return lerpf(ZEEBODEM, h, land)


## Hoogtes van één chunk op een raster van 1 meter, (CHUNK+1) x (CHUNK+1) punten.
## De formule wordt maar om de 2 meter uitgerekend; de punten ertussen worden ingevuld (4x zo snel).
func chunk_hoogtes(c: Vector2i) -> PackedFloat32Array:
	_slot.lock()
	var klaar: PackedFloat32Array = _cache.get(c, PackedFloat32Array())
	_slot.unlock()
	if not klaar.is_empty():
		return klaar
	var x0 := c.x * CHUNK
	var y0 := c.y * CHUNK
	var g := CHUNK / 2 + 1
	var grof := PackedFloat32Array()
	grof.resize(g * g)
	for j in g:
		for i in g:
			grof[j * g + i] = bereken(x0 + i * 2, y0 + j * 2)
	var n := CHUNK + 1
	var uit := PackedFloat32Array()
	uit.resize(n * n)
	for j in n:
		var gj := j >> 1
		var fy := 0.5 if j & 1 else 0.0
		for i in n:
			var gi := i >> 1
			if i & 1 == 0 and fy == 0.0:
				uit[j * n + i] = grof[gj * g + gi]
				continue
			var fx := 0.5 if i & 1 else 0.0
			var gi2 := mini(gi + 1, g - 1)
			var gj2 := mini(gj + 1, g - 1)
			var a := lerpf(grof[gj * g + gi], grof[gj * g + gi2], fx)
			var b := lerpf(grof[gj2 * g + gi], grof[gj2 * g + gi2], fx)
			uit[j * n + i] = lerpf(a, b, fy)
	_slot.lock()
	_cache[c] = uit
	_slot.unlock()
	return uit


## Is het landschap rond p al uitgerekend? (Zo niet, dan duurt hoogte() de eerste keer even.)
func is_klaar(p: Vector2) -> bool:
	_slot.lock()
	var klaar := _cache.has(Vector2i(p / CHUNK))
	_slot.unlock()
	return klaar


## Hoogte op een willekeurig punt (tussen de rasterpunten in wordt geïnterpoleerd).
func hoogte(p: Vector2) -> float:
	var x := clampf(p.x, 0.0, BREED - 0.001)
	var y := clampf(p.y, 0.0, GROOTTE - 0.001)
	var c := Vector2i(int(x) / CHUNK, int(y) / CHUNK)
	var h := chunk_hoogtes(c)
	var lx := x - c.x * CHUNK
	var ly := y - c.y * CHUNK
	var i := int(lx)
	var j := int(ly)
	var fx := lx - i
	var fy := ly - j
	var n := CHUNK + 1
	var a := lerpf(h[j * n + i], h[j * n + i + 1], fx)
	var b := lerpf(h[(j + 1) * n + i], h[(j + 1) * n + i + 1], fx)
	return lerpf(a, b, fy)


## Normaal (richting loodrecht op de grond) als 3D-vector, voor het kantelen van de auto.
func normaal(p: Vector2) -> Vector3:
	var dx := hoogte(p + Vector2(1, 0)) - hoogte(p - Vector2(1, 0))
	var dy := hoogte(p + Vector2(0, 1)) - hoogte(p - Vector2(0, 1))
	return Vector3(-dx, 2.0, -dy).normalized()


const BETON := Color(0.55, 0.55, 0.53)

## 1 = betonnen haventerrein, 0 = gewoon gras. (Staat ook in de shader van Grond2D.)
static func beton(p: Vector2) -> float:
	return maxf(1.0 - smoothstep(HAVENSTAD_STRAAL - 20.0, HAVENSTAD_STRAAL + 5.0, p.distance_to(HAVENSTAD)), maxf(Vliegveld.beton(p), Haven.beton(p)))


const GESTEENTE := Color(0.23, 0.2, 0.2)

## Bijzondere grond op p: x = beton, y = vulkaangesteente (0..1). Voor kleur().
static func grondsoort(p: Vector2) -> Vector2:
	return Vector2(beton(p), Eilanden.gesteente(p))


## De kleur van de grond op p, in welk land dan ook.
static func kleur_op(p: Vector2, h: float, steilheid: float) -> Color:
	if VerreLanden.van(p) != VerreLanden.Land.THUIS:
		return VerreLanden.kleur(p, h, steilheid)
	return kleur(h, steilheid, grondsoort(p))


static func is_water(h: float) -> bool:
	return h < WATER


## Kleur van de grond, voor 3D (vertex colors). 2D rekent hetzelfde uit in een shader.
static func kleur(h: float, steilheid: float, soort := Vector2.ZERO) -> Color:
	if h < WATER:
		return Color(0.76, 0.7, 0.5).lerp(Color(0.45, 0.42, 0.33), clampf(-h / 4.0, 0.0, 1.0))  # bodem
	var c: Color
	if h < 1.8:
		c = Color(0.86, 0.8, 0.58)                                    # strand
	else:
		c = Color(0.36, 0.58, 0.26).lerp(Color(0.24, 0.42, 0.2), clampf((h - 10.0) / 50.0, 0.0, 1.0))
	c = c.lerp(BETON, soort.x * smoothstep(1.6, 2.2, h))
	if steilheid > 0.75:
		c = c.lerp(Color(0.5, 0.47, 0.42), clampf((steilheid - 0.75) * 2.5, 0.0, 1.0))  # rots
	if h > 70.0:
		c = c.lerp(Color(0.62, 0.62, 0.6), clampf((h - 70.0) / 15.0, 0.0, 1.0))          # kale top
	c = c.lerp(GESTEENTE, soort.y)
	return c
