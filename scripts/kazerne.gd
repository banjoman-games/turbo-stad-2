class_name Kazerne
extends RefCounted
## Brandweerkazerne De Natte Slang: een hal waar je in kunt rijden, met twee roldeuren die vanzelf opengaan,
## een toren om de slangen in te drogen en een slaapkamer erboven: met de ladder omhoog, langs de glijpaal omlaag. De muren tekent Gebouwen3D; dak, deuren en spullen: kazerne_3d/2d.gd.
## Plekken staan hier in "eigen" meters: het midden van de vloer is (0, 0) en de straat ligt aan de +y-kant.

const MIDDEN := Vector2(653.55, 927.42)
const HOEK := 0.32
const VLOER := 4.16                  ## net boven het hoogste stukje grond
const PLAAT := Vector2(16.2, 22.0)   ## betonnen vloer, met de oprit erbij
const HAL := Rect2(-4.6, -10.8, 12.6, 14.0)
const TOREN := Rect2(-8.0, -10.8, 3.4, 3.4)
const MUUR := 0.4
const HOOG := 5.6                    ## onderkant van het dak
const DEUR := Vector2(4.4, 4.1)      ## breed, hoog
const DEUR_X: Array[float] = [-1.4, 4.8]
const PLEK_Y := -4.4                 ## hier staan de wagens, met de neus naar de deur
const TEMPO := 0.8                   ## een deur is in 1 / 0,8 s open
const ETAGE := 6.0                   ## vloer van de slaapkamer (m boven VLOER)
const BOVEN := Rect2(-4.6, -10.8, 12.6, 7.0)
const BOVEN_HOOG := 8.8              ## onderkant van het bovenste dak
const PAAL := Vector2(6.75, -9.55)
const PAALGAT := Rect2(5.9, -10.4, 1.7, 1.7)
const LADDER := Vector2(2.6, -6.5)   ## je klimt aan de kant van de deuren
const LADDERGAT := Rect2(2.0, -6.44, 1.2, 1.24)
const KAST := Rect2(2.1, -7.2, 1.0, 0.62)     ## achter de ladder: van die kant kun je er niet op
const KAST_HOOG := 2.2
const GLIJ := 4.5                    ## m/s langs de paal
const BEDDEN: Array[float] = [-3.3, -1.3, 0.7, 2.7]
const MIJN_BED := 3                  ## dat is voor de speler (Dienst)
const BAKSTEEN := Color(0.62, 0.27, 0.2)

class Roldeur:
	var laag: Gebouwen.Laag          ## hiermee bots je; gaat hij open, dan schuift de onderkant omhoog
	var open := 0.0
	var gaat_open := false

var deuren: Array[Roldeur] = []
var ladder: Gebouwen.Laag


func _init(g: Gebouwen) -> void:
	var k := g._vast(MIDDEN, Gebouwen.Ramen.GEEN, BAKSTEEN, Color(0.82, 0.8, 0.76))
	k.soort = Gebouwen.Soort.HAVEN
	k.hoek = HOEK
	k.basis = VLOER - 1.0
	var bodem := VLOER - 1.0
	k.lagen.append(g._gekleurd(_laag(g, Vector2.ZERO, PLAAT, bodem, VLOER), Color(0.6, 0.6, 0.58)))
	var m := HAL.get_center()
	var voor := HAL.end.y - MUUR * 0.5
	k.lagen.append(_laag(g, Vector2(m.x, HAL.position.y + MUUR * 0.5), Vector2(HAL.size.x, MUUR), bodem, VLOER + HOOG))
	for x: float in [HAL.position.x + MUUR * 0.5, HAL.end.x - MUUR * 0.5]:
		k.lagen.append(_laag(g, Vector2(x, m.y), Vector2(MUUR, HAL.size.y - MUUR * 2.0), bodem, VLOER + HOOG))
	var links := HAL.position.x                       # de stukken muur tussen de deuren
	for x: float in DEUR_X + [HAL.end.x + DEUR.x * 0.5]:
		var rechts := x - DEUR.x * 0.5
		k.lagen.append(_laag(g, Vector2((links + rechts) * 0.5, voor), Vector2(rechts - links, MUUR), bodem, VLOER + HOOG))
		links = x + DEUR.x * 0.5
	k.lagen.append(_laag(g, Vector2(m.x, voor), Vector2(HAL.size.x, MUUR), VLOER + DEUR.y, VLOER + HOOG))
	k.lagen.append(_laag(g, TOREN.get_center(), TOREN.size, bodem, VLOER + 11.0))
	k.lagen.append(g._gekleurd(_laag(g, TOREN.get_center(), TOREN.size + Vector2(0.6, 0.6), VLOER + 11.0, VLOER + 11.5), Color(0.82, 0.8, 0.76)))
	g._zet_erbij(k)
	# Het dak en de deuren horen wel bij de botsingen, maar niet bij het gebouw: die tekenen we zelf.
	for r in vloerdelen():
		g._in_rooster(_laag(g, r.get_center(), r.size, VLOER + HOOG, VLOER + ETAGE))
	for r in bovenmuren():
		g._in_rooster(_laag(g, r.get_center(), r.size, VLOER + ETAGE, VLOER + BOVEN_HOOG))
	g._in_rooster(_laag(g, BOVEN.get_center(), BOVEN.size + Vector2(0.5, 0.5), VLOER + BOVEN_HOOG, VLOER + BOVEN_HOOG + 0.4))
	for x in BEDDEN:
		g._in_rooster(_laag(g, Vector2(x, -9.3), Vector2(1.1, 2.1), VLOER + ETAGE, VLOER + ETAGE + 0.5))
	ladder = _laag(g, LADDER, Vector2(0.9, 0.12), VLOER, VLOER + ETAGE)
	ladder.klim = true
	g._in_rooster(ladder)
	g._in_rooster(_laag(g, KAST.get_center(), KAST.size, VLOER, VLOER + KAST_HOOG))
	for x in DEUR_X:
		var d := Roldeur.new()
		d.laag = _laag(g, Vector2(x, voor), Vector2(DEUR.x, 0.3), VLOER, VLOER + DEUR.y)
		g._in_rooster(d.laag)
		deuren.append(d)


func _laag(g: Gebouwen, p: Vector2, maat: Vector2, bodem: float, top: float) -> Gebouwen.Laag:
	return g._laag(plek(p), HOEK, maat, false, bodem, top)


## Het dak van de hal = de vloer van de slaapkamer, in stukken om de twee gaten heen.
static func vloerdelen() -> Array[Rect2]:
	var r := HAL.grow(0.25)
	var uit: Array[Rect2] = []
	var y := r.position.y
	for gat: Rect2 in [PAALGAT, LADDERGAT]:            # van achter naar voren
		uit.append(Rect2(r.position.x, y, r.size.x, gat.position.y - y))
		uit.append(Rect2(r.position.x, gat.position.y, gat.position.x - r.position.x, gat.size.y))
		uit.append(Rect2(gat.end.x, gat.position.y, r.end.x - gat.end.x, gat.size.y))
		y = gat.end.y
	uit.append(Rect2(r.position.x, y, r.size.x, r.end.y - y))
	return uit


static func bovenmuren() -> Array[Rect2]:
	var b := BOVEN
	return [Rect2(b.position, Vector2(b.size.x, MUUR)), Rect2(b.position.x, b.end.y - MUUR, b.size.x, MUUR),
		Rect2(b.position.x, b.position.y + MUUR, MUUR, b.size.y - MUUR * 2.0), Rect2(b.end.x - MUUR, b.position.y + MUUR, MUUR, b.size.y - MUUR * 2.0)]


## Van eigen meters naar de wereld, en terug.
static func plek(p: Vector2) -> Vector2:
	return MIDDEN + p.rotated(HOEK)


static func eigen(p: Vector2) -> Vector2:
	return (p - MIDDEN).rotated(-HOEK)


## Parkeerplek i in de hal: [plek, hoek] met de neus naar buiten.
static func wagenplek(i: int) -> Array:
	return [plek(Vector2(DEUR_X[i], PLEK_Y)), HOEK + PI * 0.5]


static func binnen(p: Vector2, h: float) -> bool:
	return HAL.has_point(eigen(p)) and h < VLOER + HOOG - 0.5 and h > VLOER - 2.0


## Sta je in de slaapkamer?
static func boven(p: Vector2, h: float) -> bool:
	return BOVEN.has_point(eigen(p)) and h >= VLOER + HOOG - 0.5 and h < VLOER + BOVEN_HOOG


func bij_paal(p: Vector2) -> bool:
	return PAALGAT.has_point(eigen(p))


## Door een van de gaten gestapt: rustig langs de paal (of de ladder) omlaag in plaats van vallen.
func glijd(s: Poppetje, dt: float) -> bool:
	var h := s.hoogte - VLOER
	if h < 1.3 or h > ETAGE + 0.05 or s.vz > 0.5 or s.pos.distance_squared_to(MIDDEN) > 400.0:
		return false
	var p := eigen(s.pos)
	if PAALGAT.has_point(p):
		s.pos = plek(p.move_toward(PAAL + Vector2(0.0, 0.28), 2.5 * dt))
		s.hoek = rotate_toward(s.hoek, HOEK - PI * 0.5, 6.0 * dt)
	elif not LADDERGAT.has_point(p):
		return false
	s.snelheid = 0.0
	s.vz = maxf(s.vz - Spel.LUCHT_ZWAARTEKRACHT * dt, -GLIJ)
	return true


func tik(spel: Spel, dt: float) -> void:
	var ver := spel.speler_pos().distance_to(MIDDEN) > 90.0
	for i in deuren.size():
		var d := deuren[i]
		var ploeg := spel.hulp.ploeg.wil_deur(i)
		if ver and d.open == 0.0 and not ploeg:
			continue
		var wil := ploeg or not ver and _wil_erdoor(spel, i) or d.open > 0.0 and _staat_eronder(spel, d)
		if wil != d.gaat_open:
			d.gaat_open = wil
			spel.geluid.emit("roldeur", d.laag.pos, 0.8)
		d.open = move_toward(d.open, 1.0 if wil else 0.0, dt * TEMPO)
		d.laag.bodem = VLOER + DEUR.y * d.open


## Te voet moet je dichtbij staan. Met de auto op de oprit of in de hal, en een brandweerauto al vanaf de straat.
func _wil_erdoor(spel: Spel, i: int) -> bool:
	var p := eigen(spel.speler_pos())
	var voor := HAL.end.y
	var opzij := absf(p.x - DEUR_X[i])
	if spel.reist():
		return false
	if spel.te_voet:
		return opzij < 3.2 and absf(p.y - voor) < 4.0
	if absf(spel.auto.hoogte - VLOER) > 3.0:
		return false                                   # vliegt erover
	return opzij < 3.6 and p.y > HAL.position.y and p.y < voor + (15.0 if spel.auto.soort == Auto.Soort.BRANDWEER else 8.5)


func _staat_eronder(spel: Spel, d: Roldeur) -> bool:
	for a in spel.wagenpark.rond(d.laag.pos, 7.0):
		if absf(eigen(a.pos).y - HAL.end.y) < a.lengte * 0.5 + 0.5 and absf((a.pos - d.laag.pos).rotated(-HOEK).x) < DEUR.x * 0.5 + 0.5:
			return true
	return spel.te_voet and spel.speler.pos.distance_to(d.laag.pos) < 1.6
