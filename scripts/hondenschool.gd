class_name Hondenschool
extends RefCounted
## Hondenschool De Slimme Snuit in Rijtjesdorp: wat waar staat (Gebouwen.hondenschool). Plekken staan in "eigen" meters:
## het midden is (0, 0), de weg ligt aan de +y-kant (het noorden), achter het hek aan de -y-kant ligt de wei om te speuren.
## De lessen zelf: Hondenles (Spel.hondenles). Tekenen: hondenschool_3d.gd en hondenschool_2d.gd.

const MIDDEN := Vector2(604.0, 1066.0)
const HOEK := PI
const VLOER := 4.7
const TERREIN := Rect2(-27.0, -20.0, 54.0, 40.0)
const PAD := Rect2(-1.5, 20.0, 3.0, 28.0)            ## tussen de huizen door naar de weg
const POORT := Vector2(0.0, 19.4)
const POORT_BREED := 5.0
const ACHTER := Vector2(22.0, -19.4)                  ## achterpoort naar de wei
const HEK := 0.95

const GRAS := Color(0.34, 0.6, 0.27)
const GRAS2 := Color(0.39, 0.65, 0.31)
const TEGELS := Color(0.74, 0.68, 0.58)
const ZAND := Color(0.83, 0.72, 0.5)
const MODDERKLEUR := Color(0.33, 0.22, 0.13)
const SLOOTKLEUR := Color(0.22, 0.5, 0.78)
const WIT := Color(0.96, 0.95, 0.92)
const BLAUW := Color(0.16, 0.42, 0.78)
const GEEL := Color(1.0, 0.8, 0.22)
const ROOD := Color(0.88, 0.22, 0.2)
const PAARS := Color(0.72, 0.35, 0.95)                ## zo ruikt het goede spoor
const LETTER := Color(0.12, 0.42, 0.55)               ## de D op de kaart

const SCHOOL := Rect2(-25.0, 9.5, 8.0, 7.0)           ## een reusachtig hondenhok
const SCHOOL_HOOG := 3.4
const JUF := Vector2(-9.0, 17.0)
const TEGEL := [Vector2(-13.0, 13.0), Vector2(-9.0, 13.0), Vector2(-5.0, 13.0)]      ## hier begint een les
const KLAS := [Vector2(-22.5, 6.4), Vector2(-20.5, 6.4), Vector2(-18.5, 6.4)]        ## leerlingen in de buitenles
const KRIJTBORD := Vector2(-20.5, 2.6)
const BALLON := Vector2(-12.0, 4.5)
const DOEL := Vector2(17.0, 9.0)                      ## landingsplek van de parachute
const DOEL_RINGEN := [6.0, 4.0, 2.0]                  ## wit, blauw, rood

# De hindernisbaan: heen over RIJ_1 (+x), terug over RIJ_2 (-x).
const RIJ_1 := -4.0
const RIJ_2 := -14.0
const BAAN_IN := Vector2(-22.0, RIJ_1)
const FINISH := -22.0
const LAT := 0.5                                      ## zo hoog liggen de latten
const MODDER := Rect2(-3.5, RIJ_1 - 2.6, 4.0, 5.2)
const SLOOT := Rect2(11.5, RIJ_2 - 2.6, 3.0, 5.2)
const TUNNEL := Vector2(2.0, 7.0)                     ## van x tot x, op RIJ_2
enum Proef {LAT, MODDER, PAAL, SLOOT, TUNNEL, FINISH}
## [soort, x, welke kant van de paal (eigen y)]; eerst vijf keer heen en dan terug.
const PROEVEN := [[Proef.LAT, -15.0, 0], [Proef.LAT, -8.0, 0], [Proef.MODDER, 0.5, 0], [Proef.PAAL, 5.0, 1], [Proef.PAAL, 9.0, -1], [Proef.PAAL, 13.0, 1], [Proef.PAAL, 17.0, -1],
	[Proef.SLOOT, 11.5, 0], [Proef.TUNNEL, 2.0, 0], [Proef.LAT, -5.0, 0], [Proef.LAT, -13.0, 0], [Proef.FINISH, FINISH, 0]]
const HEEN := 7                                       ## zoveel proeven op RIJ_1


func _init(g: Gebouwen) -> void:
	for h: Array in hekken():
		_blok(g, (h[0] + h[1]) * 0.5, Vector2(absf(h[1].x - h[0].x) + 0.2, absf(h[1].y - h[0].y) + 0.2), HEK)
	_blok(g, SCHOOL.get_center(), SCHOOL.size, SCHOOL_HOOG)
	_blok(g, KRIJTBORD, Vector2(3.4, 0.3), 2.2)
	for p: Vector2 in KLAS:
		_blok(g, p - Vector2(0, 0.8), Vector2(1.2, 0.6), 0.7)
	for kant: float in [-1.0, 1.0]:
		_blok(g, Vector2((TUNNEL.x + TUNNEL.y) * 0.5, RIJ_2 + kant * 1.15), Vector2(TUNNEL.y - TUNNEL.x, 0.2), 1.6)
		_blok(g, POORT + Vector2(kant * POORT_BREED * 0.5, 0), Vector2(0.5, 0.5), 3.6)
	for i in PROEVEN.size():                       # de palen van de slalom
		if PROEVEN[i][0] == Proef.PAAL:
			_blok(g, plek_van(i), Vector2(0.15, 0.15), 1.2)


func _blok(g: Gebouwen, p: Vector2, maat: Vector2, hoog: float) -> void:
	g._in_rooster(g._laag(plek(p), HOEK, maat, false, VLOER - 0.8, VLOER + hoog))


## Waar een proef staat (eigen meters).
static func plek_van(i: int) -> Vector2:
	return Vector2(PROEVEN[i][1], RIJ_1 if i < HEEN else RIJ_2)


## Het hek, met een gat bij de twee poorten: [van, naar].
static func hekken() -> Array:
	var r := TERREIN.grow(-0.6)
	var o := r.position
	var e := r.end
	var half := POORT_BREED * 0.5
	return [[o, Vector2(ACHTER.x - half, o.y)], [Vector2(ACHTER.x + half, o.y), Vector2(e.x, o.y)], [Vector2(e.x, o.y), e], [o, Vector2(o.x, e.y)],
		[Vector2(o.x, e.y), Vector2(POORT.x - half, e.y)], [Vector2(POORT.x + half, e.y), e]]


static func plek(p: Vector2) -> Vector2:
	return MIDDEN + p.rotated(HOEK)


static func eigen(p: Vector2) -> Vector2:
	return (p - MIDDEN).rotated(-HOEK)


static func op_terrein(p: Vector2, marge := 0.0) -> bool:
	if p.distance_squared_to(MIDDEN) > 4200.0:
		return false
	var q := eigen(p)
	return TERREIN.grow(marge).has_point(q) or PAD.grow(minf(marge, 1.5)).has_point(q)


static func vlak(p: Vector2, h: float) -> float:
	if p.distance_squared_to(MIDDEN) > 2200.0:
		return h
	return lerpf(VLOER, h, smoothstep(0.0, 9.0, Vliegveld.buiten(TERREIN, eigen(p))))


## Gekleurde vlakken op de grond: [Rect2, kleur, laag].
static func vlakken() -> Array:
	var uit := []
	for i in 18:
		uit.append([Rect2(TERREIN.position + Vector2(i * 3.0, 0), Vector2(3.0, TERREIN.size.y)), GRAS if i % 2 == 0 else GRAS2, 0])
	uit.append([Rect2(-16.5, 11.0, 18.0, 9.0), TEGELS, 1])
	uit.append([Rect2(-24.0, RIJ_1 - 2.6, 46.0, 5.2), ZAND, 1])
	uit.append([Rect2(-24.0, RIJ_2 - 2.6, 46.0, 5.2), ZAND, 1])
	uit.append([Rect2(17.0, RIJ_2 + 2.6, 5.0, RIJ_1 - RIJ_2 - 5.2), ZAND, 1])
	uit.append([MODDER, MODDERKLEUR, 2])
	uit.append([SLOOT, SLOOTKLEUR, 2])
	for i in 3:
		uit.append([Rect2(TEGEL[i] - Vector2(1.1, 1.1), Vector2(2.2, 2.2)), [PAARS, ROOD, BLAUW][i], 2])
	for r: Array in [[-20.4, RIJ_1], [FINISH + 0.4, RIJ_2]]:      # start en finish: geblokt
		for i in 13:
			for j in 2:
				uit.append([Rect2(r[0] + j * 0.4 - 0.4, r[1] - 2.6 + i * 0.4, 0.4, 0.4), WIT if (i + j) % 2 == 0 else Color(0.1, 0.1, 0.12), 2])
	return uit
