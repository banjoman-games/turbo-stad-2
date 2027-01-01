class_name Gebouwen
extends RefCounted
## Alle gebouwen (vaste seed). Ze worden langs de wegen gezet, met de voorkant naar de straat:
## hoogbouw in het centrum, flats eromheen, huizen in de woonwijken, hier en daar een huisje of
## boerderij buiten de stad, en het winkelcentrum City Platzak. Weergaven lezen alleen.
##
## Elk gebouw bestaat uit één of meer "lagen": massieve blokken of cilinders van een bodem tot een
## top. Een getrapte toren is een paar lagen op elkaar. De auto botst tegen elke laag die hoger is
## dan de auto, en kan landen op een plat dak.

enum Vorm {BLOK, ROND, TRAP, HUIS}
enum Soort {HOOGBOUW, FLAT, HUIS, BOERDERIJ, WINKELCENTRUM, FABRIEK, LOODS, TANK, CONTAINERS, VLIEGVELD, HAVEN, VER, SCHUUR}
enum Ramen {GEEN, KANTOOR, HUIS, WINKEL}

const RASTER := 2.0                          ## bezet-rooster om overlap te voorkomen (m)
const N := int(Terrein.GROOTTE / RASTER)
const CEL := 16.0                            ## opzoekrooster voor botsingen
const STOEP := 3.0                           ## ruimte tussen asfalt en gevel
const TUSSENRUIMTE := 1.5                    ## minimaal tussen twee gebouwen
const CENTRUM := 130.0                       ## tot hier hoogbouw (afstand tot het stadsmidden)
const FLATS := 190.0                         ## tot hier flats, daarna woonwijk

class Laag:
	var pos: Vector2
	var hoek: float
	var maat: Vector2       ## breedte (langs de straat) x diepte; rond: maat.x = middellijn
	var rond: bool
	var bodem: float        ## onderkant (hoogte in meters)
	var top: float          ## bovenkant: hier botst de auto tegen, of landt hij op
	var kleur := Color(0, 0, 0, 0)   ## doorzichtig = de kleur van het gebouw
	var bak := false        ## een container: Magneet kan hem optillen, en de weergaven van Magneet tekenen hem
	var weg := false        ## die container staat nu ergens anders: hier is niets
	var afdak := false      ## je kunt eronder staan: in 3D ook van onderen te zien, in 2D weggelaten
	var vloer := false      ## een verdieping of helling: je rijdt eroverheen en eronderdoor, maar botst er niet tegenaan
	var schuin := 0.0       ## een helling: zoveel meter hoger aan de -y-kant (top en bodem zijn die van de lage kant)
	var klim := false       ## een hek: te voet klim je eroverheen

## De voordeur: aan de kant van de straat. Getekend door de shader van Gebouwen3D.
class Deur:
	var pos: Vector2        ## midden van de deur, op de muur
	var naar: Vector2       ## naar buiten
	var hoogte: float       ## van de stoep
	var maat: Vector2       ## breed, hoog

const CEL_HUIS := 3.2                ## zo ver staan de ramen van een huis uit elkaar (ook in de shader van Gebouwen3D)

class Gebouw:
	var pos: Vector2
	var hoek: float
	var vorm: int
	var soort: int
	var basis: float        ## laagste grondhoogte onder het gebouw
	var lagen: Array[Laag] = []
	var kleur: Color
	var dak_kleur: Color
	var ramen: int
	var deur: Deur          ## null = geen deur (tank, kraan, piramide...)
	var nok := 0.0          ## alleen HUIS: hoe hoog het puntdak boven de muren uitsteekt

var gebouwen: Array[Gebouw] = []
var winkelcentrum: Gebouw
var steigers: Array[Haven.Steiger] = []
var terminal: Gebouw              ## van het vliegveld
var hekken: Hekken
var kazerne: Kazerne              ## de brandweer
var garage: Garage                ## de parkeergarage ernaast, met de voetbalvelden
var shitea: Shitea                ## de meubelhal met zijn parkeerplaats
var kermis: Kermis                ## de kermis bij Niksveld
var dierentuin: Dierentuin        ## De Beestenboel in Verstopwoud
var knalplein: Knalplein          ## oud en nieuw, midden in de stad
var kamelenbaan: Kamelenbaan      ## om de piramides van Zandbak
var sledebaan: Sledebaan          ## de race op het Glibbermeer
var skipiste: Skipiste            ## De Blauwe Bil in Brrrland, met lift en gevechtsveld
var camping: Camping              ## De Natte Slaapzak aan het Meer van Minder
var hondenschool: Hondenschool    ## De Slimme Snuit in Rijtjesdorp
var hondenshow: Hondenshow        ## het showveld in het park van Rijtjesdorp
var achtbaan: Achtbaan            ## De Maagomkeerder, tegen de Mount Puf
var zwembad: Zwembad              ## Zwembad Lekker Nat op het haveneiland
var circuit: Circuit              ## Circuit Bochtvoort bij Niksveld
var erven: Erven                  ## schuren, weilanden en akkers bij de boerderijen
var spoor: Spoor                  ## het treinviaduct hoort bij de botsingen
var bord_pos := Vector2.ZERO      ## midden van de gevel met de ingang van City Platzak
var bord_richting := Vector2.DOWN ## naar buiten, van die gevel af

var los: Array[Laag] = []         ## containers die met de magneet ergens anders zijn neergezet

var _terrein: Terrein
var _wegen: Wegen
var _rng := RandomNumberGenerator.new()
var _park := FastNoiseLite.new()
var _bezet := PackedByteArray()
var _rooster := {}        ## Vector2i -> Array[Laag] (voor botsingen)
var _per_chunk := {}      ## Vector2i -> Array[Gebouw] (voor de weergaven)


func _init(terrein: Terrein, wegen: Wegen, seed_getal := 11) -> void:
	_terrein = terrein
	_wegen = wegen
	_rng.seed = seed_getal
	_park.seed = seed_getal
	_park.frequency = 0.012
	_bezet.resize(N * N)
	_markeer_wegen()
	_maak_winkelcentrum()
	_markeer_vlak(Vliegveld.VLAK)
	_markeer_vlak(Haven.KADE)
	_langs_wegen()
	_maak_vliegveld()
	_maak_hutjes()
	_maak_haven()
	_maak_gevangenis()
	for land in VerreLanden.LANDEN:
		_maak_ver_land(land)
	for g in gebouwen:
		var c := Vector2i(floori(g.pos.x / Terrein.CHUNK), floori(g.pos.y / Terrein.CHUNK))
		if not _per_chunk.has(c):
			_per_chunk[c] = []
		_per_chunk[c].append(g)
		for l in g.lagen:
			_in_rooster(l)
	_bezet = PackedByteArray()   # niet meer nodig
	for g in gebouwen:
		_maak_deur(g)
	spoor = Spoor.new(terrein, wegen)
	for l in spoor.lagen:
		_in_rooster(l)
	hekken = Hekken.new(self)
	erven = Erven.new(self, terrein, wegen)
	kazerne = Kazerne.new(self)
	shitea = Shitea.new(self)
	garage = Garage.new(self)
	kermis = Kermis.new(self)
	dierentuin = Dierentuin.new(self)
	circuit = Circuit.new(self)
	zwembad = Zwembad.new(self)
	achtbaan = Achtbaan.new(self, terrein, wegen)
	hondenshow = Hondenshow.new(self)
	camping = Camping.new(self)
	hondenschool = Hondenschool.new(self)
	Tempel.bouw(self)
	skipiste = Skipiste.new(self)
	sledebaan = Sledebaan.new(self)
	kamelenbaan = Kamelenbaan.new(self)
	knalplein = Knalplein.new(self)


## Een gebouw dat er later bij komt (staat al in `gebouwen`): ook in de roosters.
func _zet_erbij(g: Gebouw) -> void:
	var c := Vector2i(floori(g.pos.x / Terrein.CHUNK), floori(g.pos.y / Terrein.CHUNK))
	if not _per_chunk.has(c):
		_per_chunk[c] = []
	_per_chunk[c].append(g)
	for l in g.lagen:
		_in_rooster(l)


## Een vast "toevalsgetal" 0..1 per huis, zodat niet elk huis er hetzelfde uitziet.
static func gok(g: Gebouw, nr: int) -> float:
	return fposmod(sin(g.pos.x * 12.9898 + g.pos.y * 78.233 + nr * 37.7) * 43758.5453, 1.0)


## Woonhuis met puntdak: dat krijgt een schoorsteen, dakkapel, afdakje en bloembakken.
static func is_woonhuis(g: Gebouw) -> bool:
	return g.vorm == Vorm.HUIS and g.ramen == Ramen.HUIS


## Aan welke kant (+1 / -1) van de lengteas zit de voordeur? 0 = in de zijgevel, of geen deur.
static func voorkant(g: Gebouw) -> float:
	if g.deur == null:
		return 0.0
	var d := g.deur.naar.dot(Vector2.from_angle(g.lagen[0].hoek).orthogonal())
	return signf(d) if absf(d) > 0.5 else 0.0


## Plek van de schoorsteen, van het midden van het huis langs de nok en opzij (m). INF = geen.
static func schoorsteen(g: Gebouw) -> Vector2:
	if not is_woonhuis(g) or g.nok < 2.4:            # strandhutjes stoken niet
		return Vector2.INF
	return Vector2(g.lagen[0].maat.x * (0.32 if gok(g, 1) < 0.5 else -0.32), g.lagen[0].maat.y * 0.1 * (1.0 if gok(g, 2) < 0.5 else -1.0))


## De dakkapellen aan de straatkant: plek langs de nok (m).
static func kapellen(g: Gebouw) -> Array[float]:
	if not is_woonhuis(g) or g.nok < 2.4 or voorkant(g) == 0.0 or gok(g, 3) < 0.35:
		return []
	var breed := g.lagen[0].maat.x
	if breed > 9.5 and gok(g, 4) < 0.6:
		return [-breed * 0.22, breed * 0.22]
	return [0.0]


func _maak_deur(g: Gebouw) -> void:
	if not (g.soort in [Soort.HOOGBOUW, Soort.FLAT, Soort.HUIS, Soort.BOERDERIJ, Soort.FABRIEK, Soort.LOODS] or g.ramen == Ramen.HUIS):
		return
	var l := g.lagen[0]
	var beste := INF
	for i in 16 if l.rond else 4:
		var richting := Vector2.from_angle(l.hoek + PI * 0.5 + i * TAU / 4.0)
		var diep := l.maat.y if i % 2 == 0 else l.maat.x
		if l.rond:                                  # midden op een van de 16 vlakken van de cilinder
			richting = Vector2.from_angle((i + 0.5) * TAU / 16.0)
			diep = l.maat.x * cos(PI / 16.0)
		var p := l.pos + richting * diep * 0.5
		var stoep := p + richting * 1.1
		var d := minf(_wegen.afstand_tot_weg(stoep), 80.0) + (0.0 if l.rond or i % 2 == 0 else 1.5)
		if d >= beste or d < 1.0 or not vrij(stoep, 0.7):
			continue
		beste = d
		g.deur = Deur.new()
		g.deur.pos = p
		g.deur.naar = richting
	if g.deur == null:
		return
	var q := g.deur.pos + g.deur.naar * 0.5
	g.deur.hoogte = maxf(_terrein.bereken(q.x, q.y), g.basis)
	g.deur.maat = Vector2(1.15, 2.15) if g.ramen == Ramen.HUIS else Vector2(4.2, 3.8) if g.soort == Soort.LOODS else Vector2(2.6, 2.6)


func _in_rooster(l: Laag) -> void:
	var r := maxf(l.maat.x, l.maat.y) * 0.75
	for cy in range(floori((l.pos.y - r) / CEL), floori((l.pos.y + r) / CEL) + 1):
		for cx in range(floori((l.pos.x - r) / CEL), floori((l.pos.x + r) / CEL) + 1):
			var k := Vector2i(cx, cy)
			if not _rooster.has(k):
				_rooster[k] = []
			_rooster[k].append(l)


## De gebouwen waarvan het midden in deze chunk ligt.
func in_chunk(c: Vector2i) -> Array:
	return _per_chunk.get(c, [])


## Hoeveel moet een cirkel (auto) verschuiven om uit alle gebouwen te zijn die hoger zijn dan h?
## Vector2.ZERO = geen botsing.
func botsing(p: Vector2, straal: float, h: float) -> Vector2:
	var lijst: Array = _rooster.get(Vector2i(floori(p.x / CEL), floori(p.y / CEL)), [])
	var duw := Vector2.ZERO
	for l: Laag in lijst:
		if l.top <= h + 0.3 or l.bodem > h + 1.5 or l.weg or l.vloer:
			continue
		var d := _duw_uit(l, p + duw, straal)
		duw += d
	for l in los:
		if l.pos.distance_squared_to(p) < 120.0 and l.top > h + 0.3 and l.bodem <= h + 1.5:
			duw += _duw_uit(l, p + duw, straal)
	for t in spoor.dichtbij:                   # rijdende treinen
		if absf(t.lagen[1].pos.x - p.x) < 45.0 and absf(t.lagen[1].pos.y - p.y) < 45.0:
			for l in t.lagen:
				if l.top > h + 0.3 and l.bodem < h + 1.5:
					duw += _duw_uit(l, p + duw, straal)
	return duw


## Alle blokken in de buurt van p (sommige dubbel), voor de botsingen van containers.
func rondom(p: Vector2, r: float) -> Array[Laag]:
	var uit: Array[Laag] = []
	for cy in range(floori((p.y - r) / CEL), floori((p.y + r) / CEL) + 1):
		for cx in range(floori((p.x - r) / CEL), floori((p.x + r) / CEL) + 1):
			for l: Laag in _rooster.get(Vector2i(cx, cy), []):
				if not l.weg:
					uit.append(l)
	for l in los:
		if l.pos.distance_to(p) < r + 8.5:
			uit.append(l)
	return uit


## Zoveel moet blok a opzij om van b af te zijn (van boven gezien). ZERO = ze raken elkaar niet.
static func duw_blok(a: Laag, b: Laag) -> Vector2:
	if b.rond:
		return -_duw_uit(a, b.pos, b.maat.x * 0.5)
	var kleinst := INF
	var uit := Vector2.ZERO
	var weg := a.pos - b.pos
	for as_hoek: float in [a.hoek, a.hoek + PI * 0.5, b.hoek, b.hoek + PI * 0.5]:
		var n := Vector2.from_angle(as_hoek)
		var ruim := 0.0                           # halve breedte van allebei langs deze as
		for l: Laag in [a, b]:
			var x := Vector2.from_angle(l.hoek)
			ruim += absf(n.dot(x)) * l.maat.x * 0.5 + absf(n.dot(x.orthogonal())) * l.maat.y * 0.5
		var diep := ruim - absf(weg.dot(n))
		if diep <= 0.0:
			return Vector2.ZERO
		if diep < kleinst:
			kleinst = diep
			uit = n * diep * (1.0 if weg.dot(n) >= 0.0 else -1.0)
	return uit


## Het hek op plek p waar iemand die op hoogte h staat tegenop kan klimmen, of null.
func klimbaar(p: Vector2, h: float) -> Laag:
	for l: Laag in _rooster.get(Vector2i(floori(p.x / CEL), floori(p.y / CEL)), []):
		if l.klim and not l.weg and l.top > h + 0.5 and l.bodem < h + 0.5 and _binnen(l, p, 0.15):
			return l
	return null


## Het hoogste dak onder p dat niet hoger is dan max_h, of -INF.
func dak(p: Vector2, max_h: float) -> float:
	var lijst: Array = _rooster.get(Vector2i(floori(p.x / CEL), floori(p.y / CEL)), [])
	var beste := -INF
	for l: Laag in lijst:
		if l.schuin > 0.0:
			var t := l.top + _stijging(l, p)
			if t <= max_h and t > beste and _binnen(l, p, 0.0):
				beste = t
		elif l.top <= max_h and l.top > beste and not l.weg and _binnen(l, p, 0.0):
			beste = l.top
	for l in los:
		if l.top <= max_h and l.top > beste and l.pos.distance_squared_to(p) < 80.0 and _binnen(l, p, 0.0):
			beste = l.top
	return beste


## De laagste onderkant boven p, voor wie op hoogte h staat (INF = open lucht).
func plafond(p: Vector2, h: float) -> float:
	var laagst := INF
	for l: Laag in _rooster.get(Vector2i(floori(p.x / CEL), floori(p.y / CEL)), []):
		var bodem := l.bodem + (_stijging(l, p) if l.schuin > 0.0 else 0.0)
		if bodem > h + 0.8 and bodem < laagst and not l.weg and _binnen(l, p, Poppetje.STRAAL):
			laagst = bodem
	return laagst


## Parkgebied in de stad: hier komen geen gebouwen langs de weg.
func is_park(p: Vector2) -> bool:
	return _park.get_noise_2dv(p) > 0.38


## Is een cirkel rond p helemaal vrij van gebouwen? Veilig in een thread.
func vrij(p: Vector2, straal: float) -> bool:
	for cy in range(floori((p.y - straal) / CEL), floori((p.y + straal) / CEL) + 1):
		for cx in range(floori((p.x - straal) / CEL), floori((p.x + straal) / CEL) + 1):
			for l: Laag in _rooster.get(Vector2i(cx, cy), []):
				if _binnen(l, p, straal):
					return false
	return true


## Hoeveel hoger dan de lage kant is een helling op deze plek?
static func _stijging(l: Laag, p: Vector2) -> float:
	return l.schuin * clampf(0.5 - (p - l.pos).rotated(-l.hoek).y / l.maat.y, 0.0, 1.0)


static func _binnen(l: Laag, p: Vector2, marge: float) -> bool:
	if l.rond:
		return p.distance_to(l.pos) < l.maat.x * 0.5 + marge
	var q := (p - l.pos).rotated(-l.hoek)
	return absf(q.x) < l.maat.x * 0.5 + marge and absf(q.y) < l.maat.y * 0.5 + marge


static func _duw_uit(l: Laag, p: Vector2, straal: float) -> Vector2:
	if l.rond:
		var v := p - l.pos
		var r := l.maat.x * 0.5 + straal
		var d := v.length()
		if d >= r:
			return Vector2.ZERO
		return (v / maxf(d, 0.001)) * (r - d)
	var q := (p - l.pos).rotated(-l.hoek)
	var half := l.maat * 0.5
	var dichtst := q.clamp(-half, half)
	var verschil := q - dichtst
	var d := verschil.length()
	var duw: Vector2
	if d > 0.0001:
		if d >= straal:
			return Vector2.ZERO
		duw = verschil / d * (straal - d)
	else:
		# Midden in het blok: naar de dichtstbijzijnde kant eruit.
		var dx := half.x - absf(q.x)
		var dy := half.y - absf(q.y)
		duw = Vector2((1.0 if q.x >= 0.0 else -1.0) * (dx + straal), 0.0) if dx < dy else Vector2(0.0, (1.0 if q.y >= 0.0 else -1.0) * (dy + straal))
	return duw.rotated(l.hoek)


# ---------------------------------------------------------------- bezet-rooster

func _markeer_wegen() -> void:
	for weg in _wegen.wegen:
		if VerreLanden.van(weg.punten[0]) != VerreLanden.Land.THUIS:
			continue
		# De tussenruimte gaat er hier af: die telt _vrij_snel straks er weer bij.
		var r := weg.breedte * 0.5 + STOEP - TUSSENRUIMTE
		for p in weg.punten:
			_markeer_schijf(p, r)
	for k in _wegen.kruispunten:
		_markeer_schijf(k.pos, k.straal + STOEP - TUSSENRUIMTE)


func _markeer_vlak(r: Rect2) -> void:
	for j in range(int(r.position.y / RASTER), int(r.end.y / RASTER)):
		for i in range(int(r.position.x / RASTER), int(r.end.x / RASTER)):
			_bezet[j * N + i] = 1


func _markeer_schijf(m: Vector2, r: float) -> void:
	for j in range(maxi(0, floori((m.y - r) / RASTER)), mini(N, floori((m.y + r) / RASTER) + 1)):
		for i in range(maxi(0, floori((m.x - r) / RASTER)), mini(N, floori((m.x + r) / RASTER) + 1)):
			if Vector2((i + 0.5) * RASTER, (j + 0.5) * RASTER).distance_squared_to(m) <= r * r:
				_bezet[j * N + i] = 1


## De rooster-cellen onder een (gedraaide) rechthoek of cirkel, met wat marge eromheen.
func _cellen(l: Laag, marge: float) -> PackedInt32Array:
	var uit := PackedInt32Array()
	var r := (l.maat.x * 0.5 if l.rond else l.maat.length() * 0.5) + marge
	for j in range(floori((l.pos.y - r) / RASTER), floori((l.pos.y + r) / RASTER) + 1):
		for i in range(floori((l.pos.x - r) / RASTER), floori((l.pos.x + r) / RASTER) + 1):
			if i < 0 or j < 0 or i >= N or j >= N:
				uit.append(-1)
				continue
			if _binnen(l, Vector2((i + 0.5) * RASTER, (j + 0.5) * RASTER), marge):
				uit.append(j * N + i)
	return uit


## Zelfde als _vrij(_cellen(l, marge)), maar stopt bij de eerste bezette cel.
func _vrij_snel(l: Laag, marge: float) -> bool:
	var r := (l.maat.x * 0.5 if l.rond else l.maat.length() * 0.5) + marge
	for j in range(floori((l.pos.y - r) / RASTER), floori((l.pos.y + r) / RASTER) + 1):
		for i in range(floori((l.pos.x - r) / RASTER), floori((l.pos.x + r) / RASTER) + 1):
			var m := Vector2((i + 0.5) * RASTER, (j + 0.5) * RASTER)
			if not _binnen(l, m, marge):
				continue
			if i < 0 or j < 0 or i >= N or j >= N or _bezet[j * N + i] != 0:
				return false
	return true


func _vrij(cellen: PackedInt32Array) -> bool:
	for c in cellen:
		if c < 0 or _bezet[c] != 0:
			return false
	return true


# ---------------------------------------------------------------- plaatsen

## Probeer een gebouw met deze onderste laag neer te zetten. Gelukt = true.
func _probeer(g: Gebouw, max_scheef: float) -> bool:
	var onder := g.lagen[0]
	if not _vrij_snel(onder, TUSSENRUIMTE):
		return false
	var cellen := _cellen(onder, 0.0)   # de tussenruimte zit al in de controle hierboven
	# Grond: niet in het water en niet te scheef.
	var laag := INF
	var hoog := -INF
	var half := onder.maat * 0.5
	if onder.rond:
		half = Vector2(half.x, half.x) * 0.7
	for o in [Vector2.ZERO, Vector2(half.x, half.y), Vector2(-half.x, half.y), Vector2(half.x, -half.y), Vector2(-half.x, -half.y)]:
		var q: Vector2 = onder.pos + (o as Vector2).rotated(onder.hoek)
		var h := _terrein.bereken(q.x, q.y)
		laag = minf(laag, h)
		hoog = maxf(hoog, h)
	if laag < 1.3 or hoog - laag > max_scheef:
		return false
	g.basis = laag - 0.3
	var hoogte := 0.0
	for l in g.lagen:
		# De lagen hebben nu hun hoogte ten opzichte van de grond; maak er echte hoogtes van.
		l.bodem += g.basis
		l.top += g.basis
		hoogte = maxf(hoogte, l.top)
	for c in cellen:
		_bezet[c] = 1
	if g.soort == Soort.CONTAINERS:
		g.lagen.remove_at(0)                # dat was alleen het terrein, om een plek te zoeken
	gebouwen.append(g)
	return true


func _laag(pos: Vector2, hoek: float, maat: Vector2, rond: bool, bodem: float, top: float) -> Laag:
	var l := Laag.new()
	l.pos = pos
	l.hoek = hoek
	l.maat = maat
	l.rond = rond
	l.bodem = bodem
	l.top = top
	return l


func _zone(p: Vector2) -> int:
	if p.distance_to(Terrein.HAVENSTAD) < Terrein.HAVENSTAD_STRAAL:
		return Soort.FABRIEK                # _ontwerp kiest zelf: fabriek, loods, tank of containers
	var r := p.distance_to(Terrein.STAD_MIDDEN)
	if r < CENTRUM:
		return Soort.HOOGBOUW
	if r < FLATS:
		return Soort.FLAT
	if r < Terrein.STAD_STRAAL - 5.0:
		return Soort.HUIS
	return Soort.BOERDERIJ


func _langs_wegen() -> void:
	for weg in _wegen.wegen:
		if weg.soort == Wegen.Soort.BERGWEG or VerreLanden.van(weg.punten[0]) != VerreLanden.Land.THUIS:
			continue
		var n := weg.punten.size()
		var lengte := (n - 1) * Wegen.STAP
		for kant: float in [-1.0, 1.0]:
			var afstand := _rng.randf() * 6.0
			while afstand < lengte - 6.0:
				var i := int(afstand / Wegen.STAP)
				var p := weg.punten[i]
				var voor := (weg.punten[mini(i + 1, n - 1)] - weg.punten[maxi(i - 1, 0)]).normalized()
				var zone := _zone(p)
				# Parken: in de stad blijven sommige plekken leeg (daar zet Natuur bomen en bosjes).
				if zone != Soort.BOERDERIJ and zone != Soort.FABRIEK and is_park(p):
					afstand += 6.0
					continue
				if zone == Soort.BOERDERIJ and _rng.randf() > 0.05:
					afstand += 8.0
					continue
				var g := _ontwerp(zone, voor.angle())
				var maat := g.lagen[0].maat
				var breed := maat.x
				var diep := maat.x if g.lagen[0].rond else maat.y
				var opzij := voor.orthogonal() * kant
				var midden := p + opzij * (weg.breedte * 0.5 + STOEP + diep * 0.5 + 1.0) + voor * (breed * 0.5)
				for l in g.lagen:
					l.pos += midden
				g.pos = midden
				if _probeer(g, 3.5 if zone == Soort.BOERDERIJ else 2.5):
					afstand += breed + TUSSENRUIMTE + (_rng.randf_range(60.0, 140.0) if zone == Soort.BOERDERIJ else _rng.randf() * 3.0)
				else:
					afstand += 1.5


## Een nieuw gebouw (nog op positie 0,0 en met hoogtes vanaf de grond).
func _ontwerp(zone: int, hoek: float) -> Gebouw:
	var g := Gebouw.new()
	g.hoek = hoek
	g.soort = zone
	var r := _rng.randf()
	match zone:
		Soort.HOOGBOUW:
			g.ramen = Ramen.KANTOOR
			g.kleur = _kies([Color(0.78, 0.8, 0.82), Color(0.6, 0.68, 0.76), Color(0.86, 0.8, 0.66),
					Color(0.93, 0.93, 0.9), Color(0.45, 0.62, 0.66), Color(0.7, 0.55, 0.5)])
			g.dak_kleur = g.kleur.darkened(0.35)
			var maat := Vector2(_rng.randf_range(16.0, 24.0), _rng.randf_range(14.0, 22.0))
			var h := _rng.randf_range(18.0, 52.0)
			if r < 0.35:
				g.vorm = Vorm.BLOK
				g.lagen.append(_laag(Vector2.ZERO, hoek, maat, false, 0.0, h))
			elif r < 0.65:
				g.vorm = Vorm.ROND
				var d := _rng.randf_range(14.0, 21.0)
				g.lagen.append(_laag(Vector2.ZERO, hoek, Vector2(d, d), true, 0.0, h))
			else:
				# Getrapte toren: 2 of 3 lagen, elke laag smaller. Soms rond.
				g.vorm = Vorm.TRAP
				var rond := _rng.randf() < 0.4
				if rond:
					maat = Vector2(maat.x, maat.x)
				var lagen := _rng.randi_range(2, 3)
				var bodem := 0.0
				for k in lagen:
					var top := h * float(k + 1) / lagen + (6.0 if k == lagen - 1 else 0.0)
					g.lagen.append(_laag(Vector2.ZERO, hoek, maat, rond, bodem, top))
					bodem = top
					maat *= 0.72
		Soort.FLAT:
			g.ramen = Ramen.KANTOOR
			g.kleur = _kies([Color(0.66, 0.4, 0.33), Color(0.85, 0.78, 0.62), Color(0.93, 0.88, 0.66),
					Color(0.72, 0.72, 0.7), Color(0.6, 0.7, 0.62)])
			g.dak_kleur = Color(0.4, 0.4, 0.42)
			var h := _rng.randf_range(9.0, 18.0)
			if r < 0.2:
				g.vorm = Vorm.ROND
				var d := _rng.randf_range(12.0, 17.0)
				g.lagen.append(_laag(Vector2.ZERO, hoek, Vector2(d, d), true, 0.0, h))
			else:
				g.vorm = Vorm.BLOK
				g.lagen.append(_laag(Vector2.ZERO, hoek, Vector2(_rng.randf_range(14.0, 24.0), _rng.randf_range(10.0, 14.0)), false, 0.0, h))
		Soort.HUIS:
			g.vorm = Vorm.HUIS
			g.ramen = Ramen.HUIS
			g.kleur = _kies([Color(0.95, 0.9, 0.78), Color(0.93, 0.78, 0.76), Color(0.74, 0.84, 0.92),
					Color(0.96, 0.9, 0.6), Color(0.96, 0.96, 0.94), Color(0.7, 0.42, 0.34), Color(0.78, 0.9, 0.74)])
			g.dak_kleur = _kies([Color(0.62, 0.22, 0.16), Color(0.42, 0.28, 0.2), Color(0.32, 0.32, 0.36), Color(0.76, 0.4, 0.24)])
			g.nok = _rng.randf_range(2.5, 3.5)
			var muur := _rng.randf_range(5.2, 6.4)
			g.lagen.append(_laag(Vector2.ZERO, hoek, Vector2(_rng.randf_range(8.0, 11.0), _rng.randf_range(7.5, 9.5)), false, 0.0, muur + g.nok))
		Soort.FABRIEK:
			_ontwerp_haven(g, r)
		_:
			g.vorm = Vorm.HUIS
			g.ramen = Ramen.HUIS
			var schuur := _rng.randf() < 0.5
			g.kleur = Color(0.68, 0.18, 0.14) if schuur else Color(0.95, 0.92, 0.84)
			g.dak_kleur = Color(0.3, 0.3, 0.32) if schuur else Color(0.6, 0.24, 0.16)
			g.nok = _rng.randf_range(3.0, 4.0)
			g.lagen.append(_laag(Vector2.ZERO, hoek, Vector2(_rng.randf_range(11.0, 16.0), _rng.randf_range(8.5, 10.5)), false, 0.0, _rng.randf_range(4.5, 5.5) + g.nok))
	# Kleine verschillen, zodat buren nooit precies gelijk zijn.
	g.kleur = g.kleur.lightened(_rng.randf_range(-0.06, 0.06))
	return g


const CONTAINER := Vector3(12.2, 2.45, 2.6)      ## lang, breed, hoog (echte maten)

func _ontwerp_haven(g: Gebouw, r: float) -> void:
	g.ramen = Ramen.GEEN
	if r < 0.32:
		# Fabriek: een groot blok met een of twee schoorstenen op het dak.
		g.soort = Soort.FABRIEK
		g.vorm = Vorm.BLOK
		g.ramen = Ramen.KANTOOR
		g.kleur = _kies([Color(0.6, 0.36, 0.3), Color(0.7, 0.66, 0.58), Color(0.52, 0.56, 0.6)])
		g.dak_kleur = Color(0.36, 0.37, 0.4)
		var maat := Vector2(_rng.randf_range(22.0, 32.0), _rng.randf_range(17.0, 24.0))
		var h := _rng.randf_range(9.0, 13.0)
		g.lagen.append(_laag(Vector2.ZERO, g.hoek, maat, false, 0.0, h))
		for i in _rng.randi_range(1, 2):
			var pijp := _laag(Vector2(maat.x * (0.32 - 0.2 * i), -maat.y * 0.28).rotated(g.hoek), g.hoek, Vector2(2.8, 2.8), true, h, h + _rng.randf_range(11.0, 17.0))
			pijp.kleur = Color(0.72, 0.4, 0.32)
			g.lagen.append(pijp)
	elif r < 0.58:
		g.soort = Soort.LOODS
		g.vorm = Vorm.HUIS
		g.kleur = _kies([Color(0.45, 0.58, 0.68), Color(0.78, 0.76, 0.7), Color(0.5, 0.62, 0.5), Color(0.76, 0.6, 0.36)])
		g.dak_kleur = Color(0.5, 0.52, 0.55)
		g.nok = _rng.randf_range(1.8, 2.6)
		g.lagen.append(_laag(Vector2.ZERO, g.hoek, Vector2(_rng.randf_range(18.0, 28.0), _rng.randf_range(13.0, 17.0)), false, 0.0, _rng.randf_range(5.5, 7.5) + g.nok))
	elif r < 0.74:
		g.soort = Soort.TANK
		g.vorm = Vorm.ROND
		g.kleur = _kies([Color(0.9, 0.9, 0.88), Color(0.8, 0.84, 0.88), Color(0.88, 0.8, 0.62)])
		g.dak_kleur = g.kleur.darkened(0.12)
		var d := _rng.randf_range(10.0, 15.0)
		g.lagen.append(_laag(Vector2.ZERO, g.hoek, Vector2(d, d), true, 0.0, _rng.randf_range(7.0, 11.0)))
	else:
		# Containerterrein: twee rijen van vier plekken, op elke plek 0 tot 3 containers op elkaar.
		g.soort = Soort.CONTAINERS
		g.vorm = Vorm.BLOK
		g.kleur = Color(0.5, 0.5, 0.5)
		g.dak_kleur = g.kleur
		g.lagen.append(_laag(Vector2.ZERO, g.hoek, Vector2(27.0, 14.0), false, 0.0, 0.1))
		for i in 8:
			var plek := Vector2(-6.8 if i % 2 == 0 else 6.8, (i / 2 - 1.5) * 3.6).rotated(g.hoek)
			for k in _rng.randi_range(1 if i == 0 else 0, 3):
				# De onderste is 30 cm langer naar beneden: de grond is niet helemaal vlak.
				var bak := _laag(plek, g.hoek, Vector2(CONTAINER.x, CONTAINER.y), false,
						0.0 if k == 0 else k * CONTAINER.z + 0.3, (k + 1) * CONTAINER.z + 0.3)
				bak.kleur = _kies([Color(0.75, 0.22, 0.18), Color(0.18, 0.38, 0.66), Color(0.2, 0.52, 0.34),
						Color(0.88, 0.55, 0.14), Color(0.85, 0.85, 0.82), Color(0.5, 0.26, 0.5)])
				bak.bak = true
				g.lagen.append(bak)


func _kies(kleuren: Array) -> Color:
	return kleuren[_rng.randi() % kleuren.size()]


## Terminal, verkeerstoren en hangars. Die hebben een vaste plek (zie Vliegveld).
func _maak_vliegveld() -> void:
	terminal = _vast(Vliegveld.TERMINAL, Ramen.WINKEL, Color(0.86, 0.88, 0.9), Color(0.45, 0.5, 0.56))
	terminal.lagen.append(_laag(terminal.pos, 0.0, Vector2(18, 56), false, 0.0, 9.0))
	terminal.lagen.append(_laag(terminal.pos, 0.0, Vector2(10, 30), false, 9.0, 13.0))
	var toren := _vast(Vliegveld.TOREN, Ramen.GEEN, Color(0.88, 0.88, 0.86), Color(0.75, 0.25, 0.2))
	toren.lagen.append(_laag(toren.pos, 0.0, Vector2(5, 5), true, 0.0, 21.0))
	var kamer := _laag(toren.pos, 0.0, Vector2(9, 9), true, 21.0, 24.5)
	kamer.kleur = Color(0.25, 0.4, 0.52)
	toren.lagen.append(kamer)
	toren.lagen.append(_laag(toren.pos, 0.0, Vector2(10, 10), true, 24.5, 25.3))
	for r in Vliegveld.HANGARS:                    # muren en een dak; je kunt er zo in
		var p := r.get_center()
		var hoog := 7.0 if r.size.y < 30.0 else 9.4
		var hangar := _vast(p, Ramen.GEEN, Color(0.55, 0.65, 0.74), Color(0.42, 0.46, 0.5))
		hangar.lagen.append(_laag(Vector2(r.end.x - 0.25, p.y), 0.0, Vector2(0.5, r.size.y), false, 0.0, hoog))
		for y: float in [r.position.y + 0.25, r.end.y - 0.25]:
			hangar.lagen.append(_laag(Vector2(p.x, y), 0.0, Vector2(r.size.x, 0.5), false, 0.0, hoog))
		for kant: float in [-1.0, 1.0]:              # de schuifdeuren staan open
			var deur := _laag(Vector2(r.position.x + 0.4, p.y + kant * (r.size.y * 0.5 - 2.0)), 0.0, Vector2(0.3, 3.0), false, 0.0, hoog - 0.1)
			deur.kleur = Color(0.3, 0.33, 0.37)
			hangar.lagen.append(deur)
		var dak_laag := _laag(p, 0.0, r.size + Vector2(1, 1), false, hoog, hoog + 0.9)
		dak_laag.afdak = true
		hangar.lagen.append(dak_laag)
	for g in gebouwen.slice(-2 - Vliegveld.HANGARS.size()):
		for l in g.lagen:
			l.bodem += g.basis
			l.top += g.basis


## Strandhutjes met rieten daken op Palmpje, met de voorkant naar zee.
func _maak_hutjes() -> void:
	var kleuren := [Color(0.95, 0.75, 0.4), Color(0.45, 0.78, 0.8), Color(0.95, 0.6, 0.55), Color(0.75, 0.85, 0.5), Color(0.9, 0.88, 0.8)]
	for i in 5:
		var richting := Vector2.from_angle(-2.4 + i * 0.42)
		var p := Eilanden.PALMPJE + richting * 118.0
		var g := _vast(p, Ramen.HUIS, kleuren[i], Color(0.74, 0.6, 0.34))
		g.vorm = Vorm.HUIS
		g.hoek = richting.angle() + PI * 0.5
		g.nok = 2.2
		g.basis = _terrein.bereken(p.x, p.y) - 0.6
		g.lagen.append(_laag(p, g.hoek, Vector2(7.0, 5.5), false, g.basis, g.basis + 3.6 + g.nok))


const BAK_KLEUREN := [Color(0.75, 0.22, 0.18), Color(0.18, 0.38, 0.66), Color(0.2, 0.52, 0.34), Color(0.88, 0.55, 0.14), Color(0.85, 0.85, 0.82), Color(0.5, 0.26, 0.5)]

## Kade, kranen, containers, vrachtschip en steigers. Hoogtes zijn hier echte hoogtes.
func _maak_haven() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 15
	var y0 := Haven.KADE_HOOGTE
	var muur := _havending(Vector2(Haven.KADE.get_center().x, Haven.KADE.end.y + 0.6), -4.0, Color(0.42, 0.42, 0.42))
	muur.lagen.append(_laag(muur.pos, 0.0, Vector2(Haven.KADE.size.x, 2.4), false, -4.0, y0 + 0.03))

	for x in Haven.KRANEN:
		var kraan := _havending(Vector2(x, 1388), y0, Color(0.95, 0.7, 0.12))
		for dx: float in [-7.5, 7.5]:
			for y: float in [1380.0, 1396.0]:
				kraan.lagen.append(_laag(Vector2(x + dx, y), 0.0, Vector2(1.4, 1.4), false, y0, 25.0))
		for y: float in [1380.0, 1396.0]:
			kraan.lagen.append(_laag(Vector2(x, y), 0.0, Vector2(16.4, 1.4), false, 23.0, 25.0))
		kraan.lagen.append(_laag(Vector2(x, 1402), 0.0, Vector2(3.0, 52.0), false, 25.0, 27.2))
		var kabel := _laag(Vector2(x, 1411), 0.0, Vector2(0.25, 0.25), false, 19.0, 25.0)
		kabel.kleur = Color(0.1, 0.1, 0.1)
		kraan.lagen.append(kabel)
		var last := _laag(Vector2(x, 1411), 0.0, Vector2(CONTAINER.x, CONTAINER.y), false, 16.4, 19.0)
		last.kleur = BAK_KLEUREN[rng.randi() % BAK_KLEUREN.size()]
		kraan.lagen.append(last)

	for x: float in [1885.0, 1899.0, 1930.0, 1944.0, 1975.0, 1989.0]:
		for rij: float in [1342.0, 1360.0]:
			var stapel := _havending(Vector2(x, rij), y0, Color(0.5, 0.5, 0.5))
			for i in 4:
				_stapel(stapel, Vector2(x, rij - 4.0 + i * 2.7), y0, rng.randi_range(1, 3), rng)

	var m := Haven.SCHIP
	var schip := _havending(m, -3.0, Color(0.55, 0.14, 0.12))
	schip.dak_kleur = Color(0.4, 0.42, 0.45)
	schip.lagen.append(_laag(m, 0.0, Vector2(90, 13), false, -3.0, 5.0))
	schip.lagen.append(_laag(m + Vector2(48.5, 0), 0.0, Vector2(7, 9.5), false, -3.0, 5.6))
	schip.lagen.append(_laag(m + Vector2(54, 0), 0.0, Vector2(4, 5), false, -3.0, 6.2))
	var brug := _laag(m + Vector2(-37, 0), 0.0, Vector2(9, 11.5), false, 5.0, 16.0)
	brug.kleur = Color(0.93, 0.93, 0.9)
	schip.lagen.append(brug)
	var pijp := _laag(m + Vector2(-39, 0), 0.0, Vector2(3, 3), true, 16.0, 20.0)
	pijp.kleur = Color(0.15, 0.3, 0.55)
	schip.lagen.append(pijp)
	for i in 5:
		for j in 4:
			_stapel(schip, m + Vector2(-23.0 + i * 13.0, -4.1 + j * 2.7), 5.0, rng.randi_range(1, 3), rng)

	_maak_grot()
	steigers = Haven.maak_steigers(_terrein)
	for s in steigers:
		var langs := s.eind - s.begin
		var g := _havending((s.begin + s.eind) * 0.5, 0.7, Color(0.55, 0.4, 0.26))
		g.lagen.append(_laag(g.pos, langs.angle(), Vector2(langs.length(), Haven.STEIGER_BREEDTE), false, 0.7, Haven.STEIGER_HOOGTE))
		var d := 4.0
		while d < langs.length():
			for kant: float in [-1.0, 1.0]:
				var paal := _laag(s.begin + langs.normalized() * d + langs.normalized().orthogonal() * kant * 1.5, langs.angle(), Vector2(0.35, 0.35), false, -8.0, 1.8)
				paal.kleur = Color(0.38, 0.27, 0.18)
				g.lagen.append(paal)
			d += 7.0


	# De kiosk van de botenwinkel.
	var kiosk := _havending(Vector2(1824.5, 1398), y0, Color(0.95, 0.93, 0.85))
	kiosk.lagen.append(_laag(kiosk.pos, 0.0, Vector2(4.0, 4.6), false, y0, y0 + 2.6))
	var luifel := _laag(kiosk.pos, 0.0, Vector2(5.0, 5.4), false, y0 + 2.6, y0 + 2.9)
	luifel.kleur = Color(0.12, 0.35, 0.65)
	kiosk.lagen.append(luifel)


# ---------------------------------------------------------------- de verre landen

func _ver(p: Vector2, hoek: float, ramen: int, kleur: Color, dak_kleur: Color) -> Gebouw:
	var g := _vast(p, ramen, kleur, dak_kleur)
	g.soort = Soort.VER
	g.hoek = hoek
	g.basis = _terrein.bereken(p.x, p.y) - 0.3
	return g


func _gekleurd(l: Laag, kleur: Color) -> Laag:
	l.kleur = kleur
	return l


## Vliegveld, dorp en bezienswaardigheden van Brrrland of Zandbak.
func _maak_ver_land(land: int) -> void:
	var koud := land == VerreLanden.Land.BRRRLAND
	var h := VerreLanden.HOOGTE - 0.3
	var t := _ver(VerreLanden.plek(land, VerreLanden.TERMINAL), 0.0, Ramen.WINKEL,
			Color(0.6, 0.72, 0.82) if koud else Color(0.9, 0.8, 0.62), Color(0.45, 0.5, 0.56) if koud else Color(0.7, 0.52, 0.35))
	t.lagen.append(_laag(t.pos, 0.0, VerreLanden.TERMINAL_MAAT, false, h, h + 7.0))
	var toren := _ver(VerreLanden.plek(land, VerreLanden.TOREN), 0.0, Ramen.GEEN, Color(0.88, 0.88, 0.86), Color(0.75, 0.25, 0.2))
	toren.lagen.append(_laag(toren.pos, 0.0, Vector2(4, 4), true, h, h + 13.0))
	toren.lagen.append(_gekleurd(_laag(toren.pos, 0.0, Vector2(7, 7), true, h + 13.0, h + 16.0), Color(0.25, 0.4, 0.52)))
	toren.lagen.append(_laag(toren.pos, 0.0, Vector2(8, 8), true, h + 16.0, h + 16.7))
	_maak_dorp(land, koud)
	if koud:
		_maak_sneeuwpop(VerreLanden.plek(land, VerreLanden.DORP))
	else:
		_maak_piramides(land)


## Huizen langs de straten van het dorp: chalets en iglo's, of lemen huizen met een plat dak.
func _maak_dorp(land: int, koud: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 290 + land
	var staat: Array[Laag] = []
	for weg in _wegen.wegen:
		if VerreLanden.van(weg.punten[0]) != land:
			continue
		for kant: float in [-1.0, 1.0]:
			var i := rng.randi_range(5, 8)
			while i < weg.punten.size() - 5:
				var p := weg.punten[i]
				i += 2
				if not VerreLanden.in_dorp(p, 12.0):
					continue
				var iglo := koud and rng.randf() < 0.35
				var maat := Vector2(6.4, 6.4) if iglo else Vector2(rng.randf_range(7.5, 10.5), rng.randf_range(7.0, 9.0))
				var voor := (weg.punten[i - 1] - weg.punten[i - 3]).normalized()
				var naar_weg := -voor.orthogonal() * kant
				var plek := p - naar_weg * (weg.breedte * 0.5 + STOEP + 1.0 + maat.y * 0.5)
				var l := _laag(plek, voor.angle(), maat, false, 0.0, 0.0)
				if not _past_ver(l, staat):
					continue
				staat.append(l)
				i += int(maat.x / Wegen.STAP)
				if iglo:
					_maak_iglo(plek, naar_weg)
				elif koud:
					_maak_chalet(l, rng)
				else:
					_maak_lemen_huis(l, rng)


func _past_ver(l: Laag, staat: Array[Laag]) -> bool:
	for x: float in [-0.5, 0.0, 0.5]:
		for y: float in [-0.5, 0.0, 0.5]:
			if _wegen.afstand_tot_weg(l.pos + (l.maat * Vector2(x, y)).rotated(l.hoek)) < STOEP:
				return false
	return staat.all(func(b): return b.pos.distance_to(l.pos) > (b.maat.length() + l.maat.length()) * 0.45 + 0.8)


func _maak_iglo(p: Vector2, naar_weg: Vector2) -> void:
	var g := _ver(p, naar_weg.angle(), Ramen.GEEN, Color(0.86, 0.91, 0.97), Color(0.9, 0.95, 1.0))
	var b := g.basis
	for k: Vector3 in [Vector3(6.4, 0.0, 1.5), Vector3(5.4, 1.5, 2.4), Vector3(3.8, 2.4, 3.1), Vector3(1.9, 3.1, 3.5)]:
		g.lagen.append(_laag(p, 0.0, Vector2(k.x, k.x), true, b + k.y, b + k.z))
	g.lagen.append(_laag(p + naar_weg * 3.3, g.hoek, Vector2(2.2, 2.2), false, b, b + 1.9))
	g.lagen.append(_gekleurd(_laag(p + naar_weg * 4.42, g.hoek, Vector2(0.08, 1.3), false, b, b + 1.6), Color(0.15, 0.22, 0.32)))


func _maak_chalet(l: Laag, rng: RandomNumberGenerator) -> void:
	var hout := [Color(0.5, 0.32, 0.2), Color(0.62, 0.4, 0.24), Color(0.72, 0.26, 0.2), Color(0.3, 0.42, 0.5)]
	var g := _ver(l.pos, l.hoek, Ramen.HUIS, hout[rng.randi() % hout.size()], Color(0.86, 0.9, 0.96))   # een dik pak sneeuw op het dak
	g.vorm = Vorm.HUIS
	g.nok = rng.randf_range(3.6, 4.6)            # steile daken: daar glijdt de sneeuw af
	g.lagen.append(_laag(l.pos, l.hoek, l.maat, false, g.basis, g.basis + rng.randf_range(3.4, 4.4) + g.nok))


func _maak_lemen_huis(l: Laag, rng: RandomNumberGenerator) -> void:
	var leem := [Color(0.86, 0.68, 0.46), Color(0.92, 0.8, 0.6), Color(0.8, 0.58, 0.4), Color(0.95, 0.9, 0.8)]
	var kleur: Color = leem[rng.randi() % leem.size()]
	var g := _ver(l.pos, l.hoek, Ramen.HUIS, kleur, kleur.lightened(0.15))
	g.vorm = Vorm.TRAP
	var top := g.basis + rng.randf_range(3.6, 6.8)
	g.lagen.append(_laag(l.pos, l.hoek, l.maat, false, g.basis, top))
	if rng.randf() < 0.55:                       # een kamertje op het dak
		var hoekje := (l.maat * Vector2(0.2, -0.2)).rotated(l.hoek)
		g.lagen.append(_laag(l.pos + hoekje, l.hoek, l.maat * 0.5, false, top, top + 2.6))
	elif rng.randf() < 0.4:                      # of een koepeltje
		g.lagen.append(_gekleurd(_laag(l.pos, 0.0, Vector2(4.4, 4.4), true, top, top + 1.4), Color(0.2, 0.55, 0.65)))
		g.lagen.append(_gekleurd(_laag(l.pos, 0.0, Vector2(2.8, 2.8), true, top + 1.4, top + 2.3), Color(0.2, 0.55, 0.65)))


## Een sneeuwpop zo groot als een flat, midden in Iglodorp.
func _maak_sneeuwpop(p: Vector2) -> void:
	var g := _ver(p, 0.0, Ramen.GEEN, Color(0.93, 0.95, 1.0), Color(0.93, 0.95, 1.0))
	var b := g.basis
	var zwart := Color(0.1, 0.1, 0.12)
	for k: Vector3 in [Vector3(8, 0, 1.2), Vector3(10, 1.2, 6), Vector3(8, 6, 7.2), Vector3(6.4, 7.2, 8), Vector3(7.8, 8, 11.6), Vector3(6, 11.6, 12.6),
			Vector3(4.6, 12.6, 13.2), Vector3(5.8, 13.2, 16.2), Vector3(4.4, 16.2, 17)]:
		g.lagen.append(_laag(p, 0.0, Vector2(k.x, k.x), true, b + k.y, b + k.z))
	g.lagen.append(_gekleurd(_laag(p, 0.0, Vector2(6.6, 6.6), true, b + 12.5, b + 13.2), Color(0.85, 0.15, 0.15)))     # sjaal
	g.lagen.append(_gekleurd(_laag(p, 0.0, Vector2(6.4, 6.4), true, b + 17.0, b + 17.4), zwart))                         # hoed
	g.lagen.append(_gekleurd(_laag(p, 0.0, Vector2(4.2, 4.2), true, b + 17.4, b + 20.4), zwart))
	g.lagen.append(_gekleurd(_laag(p + Vector2(-3.7, 0), 0.0, Vector2(2.6, 0.7), false, b + 14.3, b + 15.0), Color(0.95, 0.5, 0.1)))   # wortel
	for y: float in [-1.0, 1.0]:
		g.lagen.append(_gekleurd(_laag(p + Vector2(-2.75, y), 0.0, Vector2(0.5, 0.6), false, b + 15.2, b + 15.8), zwart))
	for z: float in [3.2, 5.0]:
		g.lagen.append(_gekleurd(_laag(p + Vector2(-5.0, 0), 0.0, Vector2(0.4, 0.7), false, b + z, b + z + 0.7), zwart))


## Drie piramides en een sfinks bij de woestijn, en een markt in het dorp.
func _maak_piramides(land: int) -> void:
	var steen := Color(0.87, 0.72, 0.46)
	for q: Vector3 in [Vector3(20, -14, 58), Vector3(-34, 24, 34), Vector3(34, 46, 26)]:
		var p := VerreLanden.plek(land, VerreLanden.BERG + Vector2(q.x, q.y))
		var g := _ver(p, 0.0, Ramen.GEEN, steen, steen.lightened(0.08))
		g.vorm = Vorm.TRAP
		var lagen := int(q.z / 4.4)
		for i in lagen:
			var maat := q.z * (1.0 - float(i) / lagen)
			g.lagen.append(_laag(p, 0.0, Vector2(maat, maat), false, g.basis + i * 2.7, g.basis + (i + 1) * 2.7))
		g.lagen.append(_gekleurd(_laag(p, 0.0, Vector2(2, 2), false, g.basis + lagen * 2.7, g.basis + lagen * 2.7 + 1.5), Color(1.0, 0.82, 0.25)))
	var s := VerreLanden.plek(land, VerreLanden.BERG + Vector2(-52, -24))
	var sfinks := _ver(s, 0.0, Ramen.GEEN, Color(0.83, 0.66, 0.42), Color(0.85, 0.69, 0.46))
	var b := sfinks.basis
	for d in [[Vector2(3, 0), Vector2(16, 7), 0.0, 5.0], [Vector2(-9, 2.4), Vector2(9, 2), 0.0, 1.8], [Vector2(-9, -2.4), Vector2(9, 2), 0.0, 1.8],
			[Vector2(-4, 0), Vector2(3.6, 4), 5.0, 10.0]]:
		sfinks.lagen.append(_laag(s + d[0], 0.0, d[1], false, b + d[2], b + d[3]))
	sfinks.lagen.append(_gekleurd(_laag(s + Vector2(-3.4, 0), 0.0, Vector2(4.0, 5.6), false, b + 5.0, b + 9.0), Color(0.2, 0.45, 0.6)))
	var doeken := [Color(0.85, 0.2, 0.2), Color(0.15, 0.5, 0.7), Color(0.95, 0.75, 0.2), Color(0.3, 0.6, 0.35), Color(0.6, 0.3, 0.65), Color(0.95, 0.5, 0.2)]
	for i in doeken.size():
		var r := Vector2.from_angle(i * TAU / doeken.size())
		var p := VerreLanden.plek(land, VerreLanden.DORP) + r * 11.0
		var kraam := _ver(p, r.angle(), Ramen.GEEN, Color(0.55, 0.38, 0.24), doeken[i])
		kraam.lagen.append(_laag(p, r.angle(), Vector2(1.6, 3.4), false, kraam.basis, kraam.basis + 1.3))
		for y: float in [-1.7, 1.7]:
			kraam.lagen.append(_laag(p + Vector2(0.9, y).rotated(r.angle()), 0.0, Vector2(0.2, 0.2), false, kraam.basis, kraam.basis + 2.7))
		kraam.lagen.append(_gekleurd(_laag(p, r.angle(), Vector2(3.0, 4.2), false, kraam.basis + 2.7, kraam.basis + 3.0), doeken[i]))
	var put := _ver(VerreLanden.plek(land, VerreLanden.DORP), 0.0, Ramen.GEEN, Color(0.7, 0.6, 0.48), Color(0.25, 0.5, 0.65))
	put.lagen.append(_laag(put.pos, 0.0, Vector2(3, 3), true, put.basis, put.basis + 1.2))


## De grot op Hete Hoed: een open gang tussen rotswanden, met een boog boven de ingang.
func _maak_grot() -> void:
	var y0 := Kraak.HOOGTE
	var m := Kraak.GROT
	var half := Kraak.GANG_BREED * 0.5
	var g := _havending(m, y0 - 2.0, Color(0.46, 0.39, 0.37))
	g.dak_kleur = Color(0.34, 0.29, 0.28)
	for kant: float in [-1.0, 1.0]:
		g.lagen.append(_laag(m + Vector2(kant * (half + 3.5), 8.0), 0.0, Vector2(7, 17), false, y0 - 3.0, y0 + 8.0))
		g.lagen.append(_laag(m + Vector2(kant * (half + 4.5), 0.5), kant * 0.3, Vector2(8, 5), false, y0 - 3.0, y0 + 6.0))
		g.lagen.append(_laag(m + Vector2(kant * (half + 9.5), 3.0), kant * 0.5, Vector2(6, 6), false, y0 - 3.0, y0 + 3.6))
	g.lagen.append(_laag(m + Vector2(0, 16.0), 0.0, Vector2(22, 4), false, y0 - 3.0, y0 + 9.5))
	g.lagen.append(_laag(m + Vector2(0, 0.6), 0.04, Vector2(15, 3), false, y0 + 5.2, y0 + 8.4))


func _maak_gevangenis() -> void:
	var y0 := Gevangenis.VLOER
	var g := _havending(Gevangenis.MIDDEN, y0 - 2.0, Color(0.66, 0.6, 0.52))
	for l: Array in Gevangenis.lagen():
		var laag := _laag(Gevangenis.plek(l[0]), 0.0, l[1], l[2], y0 + l[3], y0 + l[4])
		laag.kleur = l[5]
		g.lagen.append(laag)


func _havending(p: Vector2, basis: float, kleur: Color) -> Gebouw:
	var g := _vast(p, Ramen.GEEN, kleur, kleur.darkened(0.12))
	g.soort = Soort.HAVEN
	g.basis = basis
	return g


func _stapel(g: Gebouw, p: Vector2, bodem: float, aantal: int, rng: RandomNumberGenerator) -> void:
	for k in aantal:
		var bak := _laag(p, 0.0, Vector2(CONTAINER.x, CONTAINER.y), false, bodem + k * CONTAINER.z, bodem + (k + 1) * CONTAINER.z)
		bak.kleur = BAK_KLEUREN[rng.randi() % BAK_KLEUREN.size()]
		bak.bak = true
		g.lagen.append(bak)


func _vast(p: Vector2, ramen: int, kleur: Color, dak_kleur: Color) -> Gebouw:
	var g := Gebouw.new()
	g.pos = p
	g.soort = Soort.VLIEGVELD
	g.vorm = Vorm.BLOK
	g.ramen = ramen
	g.kleur = kleur
	g.dak_kleur = dak_kleur
	g.basis = Vliegveld.HOOGTE - 0.3
	gebouwen.append(g)
	return g


## City Platzak: een groot, laag winkelcentrum vlak bij het centrum, met een bord bij de ingang.
func _maak_winkelcentrum() -> void:
	var maat := Vector2(46.0, 30.0)
	var beste := Vector2.INF
	var beste_d := INF
	var proef := _laag(Vector2.ZERO, 0.0, maat, false, 0.0, 0.0)
	var r := 40.0
	while r < 170.0 and beste == Vector2.INF:
		for i in int(TAU * r / 4.0):
			var p := Terrein.STAD_MIDDEN + Vector2.from_angle(i * 4.0 / r) * r
			proef.pos = p
			# Snel: eerst een paar losse punten, dan pas het hele vlak.
			var snel := true
			for o in [Vector2.ZERO, Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				var q: Vector2 = p + (o as Vector2) * maat * 0.5
				var c := Vector2i(q / RASTER)
				if c.x < 0 or c.y < 0 or c.x >= N or c.y >= N or _bezet[c.y * N + c.x] != 0:
					snel = false
					break
			if snel and _vrij(_cellen(proef, 1.0)) and r < beste_d:
				beste = p
				beste_d = r
		r += 4.0
	if beste == Vector2.INF:
		push_warning("Geen plek voor City Platzak gevonden")
		return
	var g := Gebouw.new()
	g.pos = beste
	g.hoek = 0.0
	g.vorm = Vorm.BLOK
	g.soort = Soort.WINKELCENTRUM
	g.ramen = Ramen.WINKEL
	g.kleur = Color(0.94, 0.94, 0.92)
	g.dak_kleur = Color(0.55, 0.58, 0.62)
	g.lagen.append(_laag(beste, 0.0, maat, false, 0.0, 11.0))
	if not _probeer(g, 6.0):
		push_warning("City Platzak past niet")
		return
	winkelcentrum = g
	# De ingang komt aan de kant die het dichtst bij een weg ligt.
	var kortst := INF
	for kant in [Vector2(0, 1), Vector2(0, -1), Vector2(1, 0), Vector2(-1, 0)]:
		var gevel: Vector2 = beste + kant * maat * 0.5
		var d := _wegen.afstand_tot_weg(gevel + kant * 2.0)
		if d < kortst:
			kortst = d
			bord_pos = gevel
			bord_richting = kant
