class_name Wagenpark
extends RefCounted
## Alle auto's in het spel (vaste seed): geparkeerd langs de straat, en af en toe bij een huisje.
## Een rooster van 16 m maakt opzoeken snel. Verplaatst een auto, roep dan verplaatst() aan.

const CEL := 16.0
const PLEK := 4                     ## om de zoveel weg-punten (van 2 m) een parkeerplek
const KANS_STAD := 0.3
const KANS_BUITEN := 0.015
const KANS_BOERDERIJ := 0.7
const KLEUREN: Array[Color] = [Color(0.85, 0.12, 0.1), Color(0.15, 0.3, 0.75), Color(0.92, 0.92, 0.92),
	Color(0.13, 0.13, 0.15), Color(0.55, 0.58, 0.62), Color(0.15, 0.5, 0.3), Color(0.95, 0.5, 0.1), Color(0.45, 0.75, 0.9)]
const TAXI_GEEL := Color(1.0, 0.78, 0.05)

var autos: Array[Auto] = []
var _rooster := {}                  ## Vector2i -> Array[Auto]
var _cel_van := {}                  ## Auto -> Vector2i
var _wegen: Wegen
var _gebouwen: Gebouwen
var _rng := RandomNumberGenerator.new()


func _init(wegen: Wegen, gebouwen: Gebouwen, seed_getal := 41) -> void:
	_wegen = wegen
	_gebouwen = gebouwen
	_rng.seed = seed_getal
	for weg in wegen.wegen:
		if weg.soort != Wegen.Soort.BERGWEG and VerreLanden.van(weg.punten[0]) == VerreLanden.Land.THUIS:
			_langs(weg)
	for g in gebouwen.gebouwen:
		if g.soort == Gebouwen.Soort.BOERDERIJ and _rng.randf() < KANS_BOERDERIJ:
			var langs := Vector2.from_angle(g.hoek)
			_parkeer(g.pos + langs * (g.lagen[0].maat.x * 0.5 + 2.5), g.hoek + PI * 0.5, false)
	_rng.seed = 1900                    # vanaf hier eigen toeval voor de verre landen
	for weg in wegen.wegen:
		if VerreLanden.van(weg.punten[0]) != VerreLanden.Land.THUIS:
			_langs(weg)


## Zet op elke lege plek van het vliegveld weer een vliegtuig of heli klaar.
func vul_vliegveld() -> void:
	for i in Vliegveld.VLIEGTUIG_PLEKKEN.size():
		_vlieger(Auto.Soort.VLIEGTUIG, Vliegveld.VLIEGTUIG_PLEKKEN[i], [Color(0.85, 0.16, 0.14), Color(0.15, 0.4, 0.75), Color(0.95, 0.68, 0.12)][i])
	for i in Vliegveld.HANGAR_PLEKKEN.size():
		_vlieger(Auto.Soort.VLIEGTUIG, Vliegveld.HANGAR_PLEKKEN[i], [Color(0.3, 0.7, 0.35), Color(0.6, 0.3, 0.7)][i])
	for i in Vliegveld.PASSAGIER_PLEKKEN.size():
		_vlieger(Auto.Soort.PASSAGIER, Vliegveld.PASSAGIER_PLEKKEN[i], Auto.MAATSCHAPPIJEN[i][1])
	for i in Vliegveld.HELI_PLEKKEN.size():
		_vlieger(Auto.Soort.HELI, Vliegveld.HELI_PLEKKEN[i], [Color(0.92, 0.5, 0.1), Color(0.12, 0.5, 0.42)][i])
	_vlieger(Auto.Soort.HELI, Haven.HELI, Havendienst.BLAUW, Haven.KADE_HOOGTE)
	for land in VerreLanden.LANDEN:
		_vlieger(Auto.Soort.VLIEGTUIG, VerreLanden.plek(land, VerreLanden.VLIEGTUIG_PLEK), Color(0.2, 0.6, 0.55))
		_vlieger(Auto.Soort.HELI, VerreLanden.plek(land, VerreLanden.HELI_PLEK), Color(0.8, 0.2, 0.3))


## Bij elke steiger twee speedboten.
func vul_steigers() -> void:
	var kleuren := [Color(0.9, 0.2, 0.18), Color(0.98, 0.75, 0.15), Color(0.15, 0.55, 0.75), Color(0.95, 0.45, 0.6)]
	for i in _gebouwen.steigers.size():
		var plekken := Haven.ligplaatsen(_gebouwen.steigers[i])
		for j in 2:
			if rond(plekken[j][0], 3.0).is_empty():
				var a := Auto.new(Auto.Soort.BOOT, kleuren[(i + j * 2) % 4])
				a.pos = plekken[j][0]
				a.hoek = plekken[j][1]
				voeg_toe(a)


## Twee fietsen en een scooter per plek; wat er nog staat, blijft staan.
func vul_fietsen(plekken: Array) -> void:
	for i in plekken.size():
		var p: Vector2 = plekken[i][0]
		if rond(p, 3.0).any(func(b): return not b.tweewieler or b.pos.distance_to(p) < 0.7):
			continue
		var a := Auto.new(Auto.Soort.SCOOTER if i % 3 == 1 else Auto.Soort.FIETS, KLEUREN[(i * 3 + i / 3) % KLEUREN.size()])
		a.pos = p
		a.hoek = plekken[i][1]
		a.hoogte = NAN
		voeg_toe(a)


## Bij het bureau staat altijd een politieauto geparkeerd, bij het ziekenhuis een ambulance.
func vul_bureau(plek: Vector2, hoek: float, soort := Auto.Soort.POLITIE, hoogte := NAN) -> void:
	if plek == Vector2.INF or not rond(plek, 4.0).is_empty():
		return
	var a := Auto.new(soort, TAXI_GEEL if soort == Auto.Soort.TAXI else Shitea.GEEL if soort == Auto.Soort.BESTEL else Buslijn.KLEUR if soort == Auto.Soort.BUS else Hulpdiensten.KLEUR.get(soort, Color(0.95, 0.95, 0.97)))
	a.pos = plek
	a.hoek = hoek
	a.hoogte = hoogte
	voeg_toe(a)


## Sneeuwscooters in Brrrland en buggy's in Zandbak. Ze zijn te leen, dus instappen is geen stelen.
func vul_verre_landen(plekken: Array) -> void:
	for i in plekken.size():
		var p: Vector2 = plekken[i]
		if not rond(p, 4.0).is_empty():
			continue
		var koud := VerreLanden.van(p) == VerreLanden.Land.BRRRLAND
		var a := Auto.new(Auto.Soort.SNEEUWSCOOTER if koud else Auto.Soort.BUGGY,
				[Color(0.9, 0.2, 0.15), Color(0.98, 0.72, 0.1), Color(0.15, 0.6, 0.85), Color(0.35, 0.75, 0.25)][i % 4])
		a.pos = p
		a.hoek = i * 1.3
		a.hoogte = NAN
		a.van_speler = true
		voeg_toe(a)


func _vlieger(soort: Auto.Soort, p: Vector2, kleur: Color, hoogte := Vliegveld.HOOGTE) -> void:
	if not rond(p, 15.0 if soort == Auto.Soort.PASSAGIER else 8.0).is_empty():
		return
	var a := Auto.new(soort, kleur)
	a.pos = p
	a.hoek = PI
	a.hoogte = hoogte
	voeg_toe(a)


func voeg_toe(a: Auto) -> void:
	autos.append(a)
	verplaatst(a)


func verwijder(a: Auto) -> void:
	autos.erase(a)
	_rooster[_cel_van[a]].erase(a)
	_cel_van.erase(a)


func is_van_ons(a: Auto) -> bool:
	return _cel_van.has(a)


func verplaatst(a: Auto) -> void:
	var nieuw := Vector2i((a.pos / CEL).floor())
	var oud: Variant = _cel_van.get(a)
	if oud == nieuw:
		return
	if oud != null:
		_rooster[oud].erase(a)
	if not _rooster.has(nieuw):
		_rooster[nieuw] = []
	_rooster[nieuw].append(a)
	_cel_van[a] = nieuw


## Alle auto's waarvan het midden (ongeveer) binnen r meter van p ligt.
func rond(p: Vector2, r: float) -> Array[Auto]:
	var uit: Array[Auto] = []
	for cy in range(floori((p.y - r) / CEL), floori((p.y + r) / CEL) + 1):
		for cx in range(floori((p.x - r) / CEL), floori((p.x + r) / CEL) + 1):
			for a: Auto in _rooster.get(Vector2i(cx, cy), []):
				if a.pos.distance_squared_to(p) < r * r:
					uit.append(a)
	return uit


## Een willekeurige auto (nog zonder plek).
static func nieuwe_auto(rng: RandomNumberGenerator, taxi: bool) -> Auto:
	var r := rng.randf()
	var soort := Auto.Soort.GEWOON
	if r < 0.15:
		soort = Auto.Soort.SPORT
	elif r < 0.35:
		soort = Auto.Soort.BESTEL
	elif r < 0.5 and taxi:
		soort = Auto.Soort.TAXI
	var a := Auto.new(soort, TAXI_GEEL if soort == Auto.Soort.TAXI else KLEUREN[rng.randi() % KLEUREN.size()])
	a.uitvoering = absi(hash(rng.state)) % 10             # geen extra worp: dan blijven alle auto's waar ze waren
	return a


func _langs(weg: Wegen.Weg) -> void:
	for i in range(PLEK, weg.punten.size() - PLEK, PLEK):
		var p := weg.punten[i]
		var stad := p.distance_to(Terrein.STAD_MIDDEN) < Terrein.STAD_STRAAL
		var voor := weg.punten[i + 1] - weg.punten[i - 1]
		for kant: float in [-1.0, 1.0]:
			if _rng.randf() < (KANS_STAD if Terrein.in_stad(p) else KANS_BUITEN):
				# Rechts rijden, dus rechts van de weg staat de neus vooruit.
				_parkeer(p + voor.orthogonal().normalized() * -kant * (weg.breedte * 0.5 + 1.45),
					voor.angle() + (0.0 if kant > 0.0 else PI), stad)


func _parkeer(p: Vector2, hoek: float, stad: bool) -> void:
	var a := nieuwe_auto(_rng, stad)
	a.pos = p
	a.hoogte = NAN          # Spel zet hem op de grond zodra je in de buurt komt
	a.hoek = wrapf(hoek + _rng.randf_range(-0.04, 0.04), -PI, PI)
	# Vrij van gebouwen, andere auto's en (zij)wegen? Kijk op drie punten: neus, midden, kont.
	for k: float in [-1.0, 0.0, 1.0]:
		var q := p + a.vooruit() * k * a.lengte * 0.5
		if _wegen.afstand_tot_weg(q) < 1.0 or not _gebouwen.vrij(q, a.breedte * 0.5 + 0.1):
			return
	if rond(p, 6.5).is_empty():
		voeg_toe(a)
