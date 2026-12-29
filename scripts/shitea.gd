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
const TERREIN_NOORD := Rect2(8.0, -41.0, 24.5, 10.0) ## de weg achterlangs
const HAL := Rect2(-26.0, -31.0, 52.0, 25.0)
const INGANG := Rect2(-8.0, -6.5, 16.0, 4.5)
const HOOG := 17.5                                   ## vier verdiepingen
const INGANG_HOOG := 19.0
const ONDER := Rect2(9.0, -31.0, 17.0, 25.0)         ## hier staat de winkel op palen: je rijdt eronderdoor
const ONDER_HOOG := 3.6
const POORT := Vector2(9.5, 18.5)                    ## van x tot x open, aan de voor- en achterkant
const BRUG := Rect2(26.0, -13.5, 6.2, 3.0)           ## van parkeerlaag 2 naar verdieping 2
const BRUG_HOOG := 6.4
const BRUGDEUR := Vector2(27.2, -12.0)               ## hier sta je voor de deur
const BOMEN: Array[float] = [-23.5, -18.5, -13.5, 20.8, 24.2]      ## voor de gevel, met heggen ertussen
const BOOM_Y := -4.0
const ZUIL := Vector2(24.5, 23.5)                    ## de hoge reclamezuil
const OPRIT := Rect2(10.0, 25.5, 8.0, 9.0)
const BLAUW := Color(0.05, 0.3, 0.7)
const GOLF := Color(0.05, 0.2, 0.5)                   ## de golfplaat van de gevel: donkerder dan het logo
const GOUD := Color(0.86, 0.68, 0.26)                 ## de panelen om de ingang
const MAST := 2.4                                    ## breedte van de reclamemast
const MAST_HOOG := 23.0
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
	_laag(g, Rect2(HAL.position, Vector2(ONDER.position.x - HAL.position.x, HAL.size.y)), VLOER + HOOG, GOLF)
	_laag(g, ONDER, VLOER + HOOG, GOLF)
	gebouw.lagen[-1].bodem = VLOER + ONDER_HOOG
	gebouw.lagen[-1].afdak = true
	for m in muren():                                     # Shitea3D tekent ze
		g._in_rooster(g._laag(plek(m[0].get_center()), HOEK, m[0].size, false, VLOER + m[1], VLOER + m[2]))
	for y: float in [BRUG_HOOG, BRUG_HOOG + 3.2]:         # vloer en dak van de loopbrug
		var l := g._laag(plek(BRUG.get_center()), HOEK, BRUG.size, false, VLOER + y - 0.3, VLOER + y)
		l.vloer = true
		g._in_rooster(l)
	g._in_rooster(g._laag(plek(ZUIL), HOEK, Vector2.ONE * MAST, false, VLOER - 0.6, VLOER + MAST_HOOG))      # Shitea3D tekent hem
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


## Wat er onder de winkel en op de loopbrug staat: [Rect2, onder, boven, soort] (0 = beton, 1 = donker rooster, 2 = niet tekenen).
static func muren() -> Array:
	var o := ONDER
	var uit := [[Rect2(o.end.x - 0.3, o.position.y, 0.3, o.size.y), 0.0, ONDER_HOOG, 1],
		[Rect2(POORT.y, o.end.y - 0.3, o.end.x - POORT.y, 0.3), 0.0, ONDER_HOOG, 1],
		[Rect2(POORT.y, o.position.y, o.end.x - POORT.y, 0.3), 0.0, ONDER_HOOG, 1],
		[Rect2(BRUG.end.x - 0.3, BRUG.position.y + 0.65, 0.2, 0.2), BRUG_HOOG, BRUG_HOOG + 0.9, 0],         # paaltjes: geen auto's op de brug
		[Rect2(BRUG.end.x - 0.3, BRUG.end.y - 0.85, 0.2, 0.2), BRUG_HOOG, BRUG_HOOG + 0.9, 0]]
	for y: float in [-30.6, -24.4, -18.4, -12.4, -6.4]:
		uit.append([Rect2(POORT.y - 0.1, y - 0.3, 0.6, 0.6), 0.0, ONDER_HOOG, 0])
	for y: float in [BRUG.position.y - 0.2, BRUG.end.y]:
		uit.append([Rect2(BRUG.position.x, y, BRUG.size.x, 0.2), BRUG_HOOG - 0.3, BRUG_HOOG + 2.9, 2])
	return uit


## Zit er een vloer boven je hoofd? (Onder de winkel, of op de loopbrug.)
static func onder(p: Vector2, h: float) -> bool:
	var q := eigen(p)
	return ONDER.has_point(q) and h > VLOER - 1.0 and h < VLOER + 2.0 or op_brug(p, h)


static func op_brug(p: Vector2, h: float) -> bool:
	return absf(h - VLOER - BRUG_HOOG) < 1.0 and BRUG.grow(0.3).has_point(eigen(p))


## Sta je op de loopbrug voor de deur van verdieping 2?
static func bij_brugdeur(p: Vector2, h: float) -> bool:
	return op_brug(p, h) and eigen(p).distance_to(BRUGDEUR) < 1.8


static func masten() -> Array[Vector2]:
	return [Vector2(-26, 24.8), Vector2(-21, 24.8), Vector2(-16, 24.8), Vector2(-11, 24.8), Vector2(-6, 24.8)]


static func heggen() -> Array[Rect2]:
	return [Rect2(-25.5, -4.4, 6.0, 0.9), Rect2(-17.5, -4.4, 6.5, 0.9), Rect2(19.3, -4.4, 6.0, 0.9)]


static func plek(p: Vector2) -> Vector2:
	return MIDDEN + p.rotated(HOEK)


static func eigen(p: Vector2) -> Vector2:
	return (p - MIDDEN).rotated(-HOEK)


static func op_terrein(p: Vector2, marge := 0.0) -> bool:
	var q := eigen(p)
	return TERREIN.grow(marge).has_point(q) or TERREIN_OOST.grow(marge).has_point(q) or TERREIN_NOORD.grow(marge).has_point(q)


## De grond onder Shitea is vlak en loopt eromheen vloeiend over in het landschap (vanuit Terrein.bereken).
static func vlak(p: Vector2, h: float) -> float:
	if p.distance_squared_to(MIDDEN) > 8100.0:
		return h
	var q := eigen(p)
	return lerpf(VLOER, h, smoothstep(0.0, 8.0, minf(minf(Vliegveld.buiten(TERREIN, q), Vliegveld.buiten(TERREIN_OOST, q)), Vliegveld.buiten(TERREIN_NOORD, q))))


## De linkerbovenhoek van elk parkeervak: twee rijen, met een looppad in het midden.
static func vakken() -> Array[Vector2]:
	var uit: Array[Vector2] = []
	for y: float in [1.5, 16.5]:
		for i in 8:
			for x: float in [-28.0 + i * VAK.x, 4.0 + i * VAK.x]:
				if not (y > 10.0 and x > 21.0) and (x < 9.0 or x > 18.0):      # daar staat de zuil, en daar loopt de weg
					uit.append(Vector2(x, y))
	return uit


## De vakken onder de winkel (de auto's staan dwars op de weg).
static func vakken_onder() -> Array[Rect2]:
	var uit: Array[Rect2] = []
	for i in 7:
		uit.append(Rect2(20.4, -28.9 + i * 3.0, 5.2, 3.0))
	return uit


## Asfalt en strepen, zoals Vliegveld.vlakken(): [Rect2, kleur, laag].
static func vlakken() -> Array:
	var uit := [[Rect2(-29.0, -7.0, 58.0, 30.5), ASFALT, 0], [Rect2(9.0, -31.0, 17.0, 24.0), ASFALT, 0], [Rect2(9.0, -40.0, 23.0, 9.0), ASFALT, 0],
		[Rect2(26.0, -31.0, 6.0, 24.0), ASFALT, 0], [Rect2(29.0, -7.0, 3.0, 12.5), ASFALT, 0]]
	for r in vakken_onder():
		uit.append([Rect2(r.position, Vector2(r.size.x, 0.12)), WIT, 1])
	uit.append([Rect2(20.4, -7.9, 5.2, 0.12), WIT, 1])
	for i in 15:                                             # de middenstreep: onder de winkel door, achterlangs en terug
		uit.append([Rect2(13.95, 20.5 - i * 3.7, 0.14, 1.9), WIT, 1])
	for i in 5:
		uit.append([Rect2(14.5 + i * 3.2, -35.5, 1.7, 0.14), WIT, 1])
	for i in 9:
		uit.append([Rect2(28.95, -32.5 + i * 3.7, 0.14, 1.9), WIT, 1])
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
		if v.y < 10.0 and v.x > 0.0 and v.x < 9.0:           # hier staat het busje van Jan Doos (Bezorgdienst)
			continue
		var p := plek(v + VAK * 0.5)
		if kans > 0.4 or not spel.wagenpark.rond(p, 2.7).is_empty():
			continue
		var a := Auto.new([Auto.Soort.GEWOON, Auto.Soort.GEWOON, Auto.Soort.BESTEL][rng.randi() % 3], kleur)
		a.pos = p
		a.hoek = HOEK + PI * (0.5 if v.y > 10.0 else -0.5)
		a.hoogte = NAN
		spel.wagenpark.voeg_toe(a)
	var nr := 0
	for r in vakken_onder():
		nr += 1
		var p := plek(r.get_center())
		if nr % 2 == 0 or not spel.wagenpark.rond(p, 2.4).is_empty():
			continue
		var a := Auto.new(Auto.Soort.GEWOON, Color.from_hsv(fmod(nr * 0.23, 1.0), 0.6, 0.8))
		a.pos = p
		a.hoek = HOEK
		a.hoogte = VLOER                                     # niet op het dak zetten
		spel.wagenpark.voeg_toe(a)
	spel.gebouwen.garage.vul_autos(spel)
