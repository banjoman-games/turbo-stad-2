class_name Shitea
extends RefCounted
## De grote blauwe meubelhal van Shitea met zijn parkeerplaats, langs de weg bij Rijtjesdorp (Gebouwen.shitea).
## Plekken staan in "eigen" meters: het midden van het terrein is (0, 0) en de weg ligt aan de +y-kant.
## Vanbinnen: ShiteaBinnen. Tekenen: shitea_3d.gd en shitea_2d.gd (de muren doet Gebouwen3D).

const MIDDEN := Vector2(273.2, 742.3)
const HOEK := -0.2608
const VLOER := 6.1
const TERREIN := Rect2(-29.5, -32.0, 59.0, 58.0)     ## hier is de grond vlak en groeit niets
const TERREIN_OOST := Rect2(29.0, -32.0, 38.5, 51.5) ## daarnaast: de parkeergarage (Garage)
const HAL := Rect2(-26.0, -31.0, 52.0, 25.0)
const INGANG := Rect2(-8.0, -6.5, 16.0, 4.5)
const HOOG := 11.0
const INGANG_HOOG := 12.2
const BOMEN: Array[float] = [-23.5, -18.5, -13.5, 18.5, 23.5]      ## voor de gevel, met heggen ertussen
const BOOM_Y := -4.0
const ZUIL := Vector2(24.5, 23.5)                    ## de hoge reclamezuil
const OPRIT := Rect2(10.0, 25.5, 8.0, 9.0)
const BLAUW := Color(0.05, 0.3, 0.7)
const GOLF := Color(0.05, 0.2, 0.5)                   ## de golfplaat van de gevel: donkerder dan het logo
const GOUD := Color(0.86, 0.68, 0.26)                 ## de panelen om de ingang
const MAST := 2.4                                    ## breedte van de reclamemast
const GEEL := Color(1.0, 0.82, 0.05)
const ASFALT := Color(0.27, 0.28, 0.31)
const WIT := Color(0.9, 0.9, 0.88)
const VAK := Vector2(3.0, 5.2)

var gebouw: Gebouwen.Gebouw


func _init(g: Gebouwen) -> void:
	gebouw = g._vast(plek(INGANG.get_center()), Gebouwen.Ramen.GEEN, GOUD, GOUD.darkened(0.15))
	gebouw.soort = Gebouwen.Soort.HAVEN
	gebouw.hoek = HOEK
	gebouw.basis = VLOER - 0.6
	_laag(g, INGANG, VLOER + INGANG_HOOG, Color(0, 0, 0, 0))
	_laag(g, HAL, VLOER + HOOG, GOLF)
	g._in_rooster(g._laag(plek(ZUIL), HOEK, Vector2.ONE * MAST, false, VLOER - 0.6, VLOER + 17.0))      # Shitea3D tekent hem
	for x in BOMEN:
		g._in_rooster(g._laag(plek(Vector2(x, BOOM_Y)), HOEK, Vector2(0.4, 0.4), false, VLOER - 0.6, VLOER + 3.0))
	for h in heggen():
		g._in_rooster(g._laag(plek(h.get_center()), HOEK, h.size, false, VLOER - 0.6, VLOER + 0.9))
	for p in masten():
		_laag(g, Rect2(p - Vector2(0.1, 0.1), Vector2(0.2, 0.2)), VLOER + 9.0, Color(0.9, 0.9, 0.92))
	var d := Gebouwen.Deur.new()
	d.naar = Vector2.DOWN.rotated(HOEK)
	d.pos = plek(Vector2(0.0, INGANG.end.y))
	d.hoogte = VLOER
	d.maat = Vector2(2.6, 2.6)
	gebouw.deur = d
	g._zet_erbij(gebouw)


func _laag(g: Gebouwen, r: Rect2, top: float, kleur: Color) -> void:
	var l := g._laag(plek(r.get_center()), HOEK, r.size, false, VLOER - 0.6, top)
	l.kleur = kleur
	gebouw.lagen.append(l)


static func masten() -> Array[Vector2]:
	return [Vector2(-26, 24.8), Vector2(-21, 24.8), Vector2(-16, 24.8), Vector2(-11, 24.8), Vector2(-6, 24.8)]


static func heggen() -> Array[Rect2]:
	return [Rect2(-25.5, -4.4, 6.0, 0.9), Rect2(-17.5, -4.4, 6.5, 0.9), Rect2(19.3, -4.4, 6.0, 0.9)]


static func plek(p: Vector2) -> Vector2:
	return MIDDEN + p.rotated(HOEK)


static func eigen(p: Vector2) -> Vector2:
	return (p - MIDDEN).rotated(-HOEK)


static func op_terrein(p: Vector2, marge := 0.0) -> bool:
	return TERREIN.grow(marge).has_point(eigen(p)) or TERREIN_OOST.grow(marge).has_point(eigen(p))


## De grond onder Shitea is vlak en loopt eromheen vloeiend over in het landschap (vanuit Terrein.bereken).
static func vlak(p: Vector2, h: float) -> float:
	if p.distance_squared_to(MIDDEN) > 8100.0:
		return h
	var q := eigen(p)
	return lerpf(VLOER, h, smoothstep(0.0, 8.0, minf(Vliegveld.buiten(TERREIN, q), Vliegveld.buiten(TERREIN_OOST, q))))


## De linkerbovenhoek van elk parkeervak: twee rijen, met een looppad in het midden.
static func vakken() -> Array[Vector2]:
	var uit: Array[Vector2] = []
	for y: float in [1.5, 16.5]:
		for i in 8:
			for x: float in [-28.0 + i * VAK.x, 4.0 + i * VAK.x]:
				if not (y > 10.0 and x > 21.0):              # daar staat de zuil
					uit.append(Vector2(x, y))
	return uit


## Asfalt en strepen, zoals Vliegveld.vlakken(): [Rect2, kleur, laag].
static func vlakken() -> Array:
	var uit := [[Rect2(-29.0, -7.0, 58.0, 30.5), ASFALT, 0]]
	for v in vakken():
		uit.append([Rect2(v.x - 0.06, v.y, 0.12, VAK.y), WIT, 1])
		uit.append([Rect2(v.x + VAK.x - 0.06, v.y, 0.12, VAK.y), WIT, 1])
	for i in 13:                                             # zebra naar de ingang
		uit.append([Rect2(-1.7, -1.4 + i * 1.9, 3.4, 0.9), GEEL if i % 2 else WIT, 1])
	return uit


## Op een paar vakken staat een auto van een klant (die al uren binnen is).
static func vul_autos(spel: Spel) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 75
	for v in vakken():
		var kans := rng.randf()
		var kleur := Color.from_hsv(rng.randf(), 0.55, 0.8)
		var p := plek(v + VAK * 0.5)
		if kans > 0.4 or not spel.wagenpark.rond(p, 2.7).is_empty():
			continue
		var a := Auto.new([Auto.Soort.GEWOON, Auto.Soort.GEWOON, Auto.Soort.BESTEL][rng.randi() % 3], kleur)
		a.pos = p
		a.hoek = HOEK + PI * (0.5 if v.y > 10.0 else -0.5)
		a.hoogte = NAN
		spel.wagenpark.voeg_toe(a)
	spel.gebouwen.garage.vul_autos(spel)
