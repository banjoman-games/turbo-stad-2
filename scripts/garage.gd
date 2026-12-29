class_name Garage
extends RefCounted
## De parkeergarage van Shitea (Gebouwen.garage), zoals bij IKEA Utrecht: drie parkeerlagen en daarbovenop twee
## voetbalvelden met een kantine. Je kunt er helemaal doorheen rijden: elke helling gaat van zuid naar noord omhoog,
## daarna rijd je over de verdieping terug naar het begin van de volgende.
## Plekken staan in de "eigen" meters van Shitea. Alles staat alleen in het botsrooster; tekenen: garage_3d/2d.gd.

const VLAK := Rect2(32.0, -30.0, 34.0, 48.0)
const ETAGE := 3.2                   ## hoogte van een verdieping (m)
const LAGEN := 3                     ## parkeerlagen; daarboven het dak
const DAK := ETAGE * LAGEN
const DIK := 0.3                     ## vloer
const HELLING := Rect2(59.6, -8.0, 5.4, 16.0)
const RAND := 1.1                    ## hoogte van de muurtjes
const INRIT := Vector2(5.5, 17.0)    ## van y tot y open aan de westkant, op de begane grond
const VELDEN: Array[Rect2] = [Rect2(33.2, -29.0, 24.8, 21.5), Rect2(33.2, -4.5, 24.8, 21.5)]
const HEK_OPEN := 4.0                ## opening in het hek (aan de kant van de helling)
const KANTINE := Rect2(59.6, 10.2, 5.8, 7.0)
const NET := 2.0                     ## het hek om de velden is zoveel keer zo hoog als een gewoon hek
const WAND := 4.2                    ## de blauwe wand achter de doelen, aan de kant van de winkel
const DOEL := Vector2(5.0, 2.2)      ## breed, hoog
const BETON := Color(0.68, 0.68, 0.66)
const AUTOS := 7                     ## per verdieping

class Bal:
	var pos: Vector2                 ## eigen meters
	var hoogte := 0.0                ## boven het dak
	var v := Vector2.ZERO
	var vz := 0.0
	var wacht := 0.0                 ## na een doelpunt: zolang ligt hij in het doel
	var rol := 0.0                   ## gerolde meters (voor het tekenen)
	var veld: Rect2

var ballen: Array[Bal] = []
var goals := 0
var hellingen: Array[Gebouwen.Laag] = []


func _init(g: Gebouwen) -> void:
	for d in vloeren():
		_laag(g, d[0], d[1] - DIK, d[1]).vloer = true
	for d in muren():
		_laag(g, d[0], d[1], d[2])
	for i in LAGEN:
		var l := _laag(g, HELLING, i * ETAGE - DIK, i * ETAGE)
		l.vloer = true
		l.schuin = ETAGE
		hellingen.append(l)
	for l in hek_lijnen():
		var r := Rect2(l[0], Vector2.ZERO).expand(l[1]).grow(0.06)
		_laag(g, r, DAK, DAK + Hekken.HOOG * NET).klim = true
	for v in VELDEN:
		var b := Bal.new()
		b.veld = v
		b.pos = v.get_center()
		ballen.append(b)


func _laag(g: Gebouwen, r: Rect2, onder: float, boven: float) -> Gebouwen.Laag:
	var l := g._laag(Shitea.plek(r.get_center()), Shitea.HOEK, r.size, false, Shitea.VLOER + onder, Shitea.VLOER + boven)
	g._in_rooster(l)
	return l


## De vloeren van laag 1, 2 en het dak, met een gat voor de helling: [Rect2, hoogte].
static func vloeren() -> Array:
	var uit := []
	var v := VLAK
	var h := HELLING
	for i in range(1, LAGEN + 1):
		for r: Rect2 in [Rect2(v.position, Vector2(h.position.x - v.position.x, v.size.y)),
				Rect2(h.position.x, v.position.y, v.end.x - h.position.x, h.position.y - v.position.y),
				Rect2(h.position.x, h.end.y, v.end.x - h.position.x, v.end.y - h.end.y),
				Rect2(h.end.x, h.position.y, v.end.x - h.end.x, h.size.y)]:
			uit.append([r, i * ETAGE])
	return uit


## Muurtjes, pilaren en de wand langs de helling: [Rect2, onder, boven, soort] (0 = beton, 1 = lichte rand, 2 = golfplaat, 3 = donker rooster).
static func muren() -> Array:
	var uit := []
	var v := VLAK
	var h := HELLING
	for i in LAGEN + 1:
		var y := i * ETAGE
		var top := y + (RAND if i > 0 else ETAGE - DIK)              # beneden donkere roosters tot het plafond
		var soort := 1 if i > 0 else 3
		uit.append([Rect2(v.position.x, v.position.y, v.size.x, 0.25), y, top, soort])
		uit.append([Rect2(v.position.x, v.end.y - 0.25, v.size.x, 0.25), y, top, soort])
		uit.append([Rect2(v.end.x - 0.25, v.position.y + 0.25, 0.25, v.size.y - 0.5), y, top, soort])
		if i == 2:                                                   # opening voor de loopbrug naar Shitea
			var b := Shitea.BRUG
			uit.append([Rect2(v.position.x, v.position.y + 0.25, 0.25, b.position.y - v.position.y - 0.25), y, top, soort])
			uit.append([Rect2(v.position.x, b.end.y, 0.25, v.end.y - 0.25 - b.end.y), y, top, soort])
			continue
		uit.append([Rect2(v.position.x, v.position.y + 0.25, 0.25, (INRIT.x - v.position.y if i == 0 else v.size.y - 0.25) - 0.25), y, top, soort])
	uit.append([Rect2(h.position.x - 0.2, h.position.y, 0.2, h.size.y), 0.0, DAK + RAND, 0])
	uit.append([Rect2(h.end.x, h.position.y, 0.2, h.size.y), 0.0, DAK + RAND, 0])
	uit.append([Rect2(h.position.x, h.position.y, h.size.x, 0.2), 0.0, ETAGE - 0.55, 0])       # onder de eerste helling is het dicht
	uit.append([Rect2(h.position.x, h.end.y, h.size.x, 0.2), DAK, DAK + RAND, 0])              # op het dak: niet in het gat vallen
	for x: float in [v.position.x + 0.3, 48.5]:
		for y in pilaren():
			uit.append([Rect2(x - 0.25, y - 0.25, 0.5, 0.5), 0.0, DAK - DIK, 0])
	uit.append([Rect2(v.position.x, v.position.y, 0.3, v.size.y), DAK, DAK + WAND, 2])
	uit.append([KANTINE, DAK, DAK + 3.0, 1])
	return uit


static func pilaren() -> Array[float]:
	return [-29.6, -18.0, -6.0, 5.0, 17.6]


## Het gaas om de velden: [van, tot].
static func hek_lijnen() -> Array:
	var uit := []
	for r in VELDEN:
		var a := r.position
		var b := r.end
		uit.append_array([[a, Vector2(b.x, a.y)], [Vector2(a.x, b.y), b], [a, Vector2(a.x, b.y)]])
		uit.append([Vector2(b.x, a.y + HEK_OPEN), b])                 # de opening zit in de noordoosthoek
	return uit


static func op_vloer(p: Vector2) -> bool:
	return VLAK.has_point(Shitea.eigen(p))


## Sta je onder het dak? (Niet erop, en ook niet ernaast.)
static func binnen(p: Vector2, h: float) -> bool:
	return h > Shitea.VLOER - 1.0 and h < Shitea.VLOER + DAK - 1.0 and op_vloer(p)


static func op_dak(p: Vector2, h: float) -> bool:
	return absf(h - Shitea.VLOER - DAK) < 1.0 and op_vloer(p)


## Zo schuin staat een auto op de helling; op de rest van de garage recht.
static func normaal(p: Vector2) -> Vector3:
	if not HELLING.has_point(Shitea.eigen(p)):
		return Vector3.UP
	var af := Vector2.DOWN.rotated(Shitea.HOEK) * ETAGE / HELLING.size.y
	return Vector3(af.x, 1.0, af.y).normalized()


## Een paar geparkeerde auto's op elke verdieping: [plek in eigen meters, hoek, verdieping].
static func plekken() -> Array:
	var uit := []
	for i in LAGEN * AUTOS:
		var laag := i % LAGEN
		var y := -27.5 + i * 2.15
		var midden := i % 2 == 1
		if laag == 0 and not midden and y > INRIT.x - 2.0 or midden and pilaren().any(func(q: float) -> bool: return absf(q - y) < 1.8):
			continue
		if laag == 2 and not midden and absf(y - Shitea.BRUGDEUR.y) < 3.2:        # daar is het looppad naar de brug
			continue
		uit.append([Vector2(51.6 if midden else 35.4, y), 0.0 if midden else PI, laag])
	return uit


func vul_autos(spel: Spel) -> void:
	var nr := 0
	for q: Array in plekken():
		nr += 1
		var p := Shitea.plek(q[0])
		if not spel.wagenpark.rond(p, 1.9).is_empty():
			continue
		var busje: bool = q[2] == 0 and q[1] == 0.0      # de gele huurbusjes van Shitea
		var a := Auto.new(Auto.Soort.BESTEL if busje else [Auto.Soort.GEWOON, Auto.Soort.SPORT, Auto.Soort.GEWOON][nr % 3],
				Shitea.GEEL if busje else Color.from_hsv(fmod(nr * 0.31, 1.0), 0.6, 0.8))
		a.pos = p
		a.hoek = Shitea.HOEK + q[1]
		a.hoogte = Shitea.VLOER + q[2] * ETAGE
		spel.wagenpark.voeg_toe(a)


# ---------------------------------------------------------------- voetballen

func tik(spel: Spel, dt: float) -> void:
	var p := spel.speler_pos()
	if p.distance_squared_to(Shitea.MIDDEN) > 14400.0:
		return
	var h := (spel.speler.hoogte if spel.te_voet else spel.auto.hoogte) - Shitea.VLOER - DAK
	var q := Shitea.eigen(p)
	var v := (spel.speler.vooruit() * spel.speler.snelheid if spel.te_voet else spel.auto.vooruit() * spel.auto.snelheid).rotated(-Shitea.HOEK)
	for b in ballen:
		_tik_bal(b, dt)
		if b.wacht > 0.0 or absf(h - b.hoogte) > 1.4 or spel.reist():
			continue
		var weg := b.pos - q
		if not spel.te_voet:                       # de bumper in plaats van het midden van de auto
			var a := spel.auto
			var r := weg.rotated(Shitea.HOEK - a.hoek)
			weg = (r - r.clamp(-Vector2(a.lengte, a.breedte) * 0.5, Vector2(a.lengte, a.breedte) * 0.5)).rotated(a.hoek - Shitea.HOEK)
		if weg.length() > 0.62 or b.v.length() > v.length() + 2.0:
			continue
		var kant := weg.normalized() if weg.length() > 0.01 else Vector2.RIGHT
		var hard := minf(v.length(), 16.0)
		b.v = (kant + v.normalized()).normalized() * (hard * 1.5 + 1.5)
		b.vz = 0.8 + hard * 0.42
		spel.geluid.emit("boing", p, 0.25 + hard * 0.03)


func _tik_bal(b: Bal, dt: float) -> void:
	if b.wacht > 0.0:
		b.wacht -= dt
		if b.wacht <= 0.0:                         # weer op de middenstip
			b.pos = b.veld.get_center()
			b.v = Vector2.ZERO
			b.hoogte = 0.0
			b.vz = 0.0
		return
	if b.v == Vector2.ZERO and b.hoogte <= 0.0:
		return
	b.pos += b.v * dt
	b.rol += b.v.length() * dt
	b.vz -= 9.8 * dt
	b.hoogte += b.vz * dt
	if b.hoogte <= 0.0:
		b.hoogte = 0.0
		b.vz = -b.vz * 0.6 if b.vz < -1.0 else 0.0
	b.v = b.v.move_toward(Vector2.ZERO, (2.2 if b.hoogte <= 0.0 else 0.4) * dt)
	var r := b.veld.grow(-0.3)
	if (b.pos.x < r.position.x or b.pos.x > r.end.x) and absf(b.pos.y - r.get_center().y) < DOEL.x * 0.5 and b.hoogte < DOEL.y:
		goals += 1
		b.wacht = 2.5
		doelpunt.emit(goals)
		return
	for as_nr in 2:                                # het hek kaatst terug
		if b.pos[as_nr] < r.position[as_nr]:
			b.pos[as_nr] = r.position[as_nr]
			b.v[as_nr] = absf(b.v[as_nr]) * 0.65
		elif b.pos[as_nr] > r.end[as_nr]:
			b.pos[as_nr] = r.end[as_nr]
			b.v[as_nr] = -absf(b.v[as_nr]) * 0.65

signal doelpunt(aantal: int)


## De witte lijnen en het gras: [Rect2, kleur, laag], zoals Vliegveld.vlakken().
static func lijnen() -> Array:
	var uit := [[VLAK.grow(-0.25), Color(0.5, 0.5, 0.52), 0]]
	var wit := Color(0.95, 0.95, 0.95)
	for r in VELDEN:
		for i in 6:
			uit.append([Rect2(r.position.x + i * r.size.x / 6.0, r.position.y, r.size.x / 6.0, r.size.y), Color(0.2, 0.55, 0.22) if i % 2 else Color(0.24, 0.62, 0.26), 1])
		var v := r.grow(-0.7)
		uit.append_array([[Rect2(v.position, Vector2(v.size.x, 0.12)), wit, 2], [Rect2(v.position.x, v.end.y, v.size.x, 0.12), wit, 2],
			[Rect2(v.position, Vector2(0.12, v.size.y)), wit, 2], [Rect2(v.end.x, v.position.y, 0.12, v.size.y), wit, 2],
			[Rect2(v.get_center().x - 0.06, v.position.y, 0.12, v.size.y), wit, 2], [Rect2(v.get_center() - Vector2(0.25, 0.25), Vector2(0.5, 0.5)), wit, 3]])
		for x: float in [v.position.x, v.end.x - 3.5]:              # strafschopgebieden
			for d: Rect2 in [Rect2(x, v.get_center().y - 5.0, 3.6, 0.12), Rect2(x, v.get_center().y + 5.0, 3.6, 0.12), Rect2(x + (3.5 if x == v.position.x else 0.0), v.get_center().y - 5.0, 0.12, 10.0)]:
				uit.append([d, wit, 2])
	return uit


## Strepen op een parkeerlaag. Op laag 2 ook een zebrapad naar de loopbrug.
static func strepen(laag := 0) -> Array:
	var uit := []
	if laag == 2:
		uit.append([Rect2(32.3, -13.4, 5.6, 2.8), Color(0.4, 0.41, 0.43), 2])
		for i in 5:
			uit.append([Rect2(32.6 + i * 1.1, -13.2, 0.55, 2.4), Shitea.GEEL if i % 2 else Shitea.WIT, 3])
	for i in 21:
		var y := -28.6 + i * 2.15
		for x: float in [32.6, 49.0]:
			uit.append([Rect2(x, y, 5.2, 0.1), Color(0.9, 0.9, 0.88), 1])
	return uit
