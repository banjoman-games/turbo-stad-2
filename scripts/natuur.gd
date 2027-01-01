class_name Natuur
extends RefCounted
## Bomen, bosjes, bloemen en bankjes (vaste seed). Wordt per chunk uitgerekend zodra iemand erom
## vraagt (ook vanuit achtergrond-threads) en daarna bewaard. Weergaven lezen alleen.
##
## Een chunk is verdeeld in vakjes van 6,4 m met in elk vakje hoogstens één boom. Zo staan bomen nooit
## op elkaar, en hoeft de auto voor een botsing maar in 9 vakjes te kijken.
## Een "bosje" is een groepje struiken waar je in kunt rijden om je te verstoppen.

enum Soort {LOOF, DEN, STRUIK, BLOEMEN, BANK, PALM, CACTUS}
enum Gebied {NIETS, VELD, BOS, PARK, TUIN, HAVEN, PALMEN, POOL, WOESTIJN, OASE}

const VAKKEN := 10                                  ## vakjes per chunk (in x en in y)
const VAK := float(Terrein.CHUNK) / VAKKEN
const KANS_BOOM := {Gebied.POOL: 0.2, Gebied.WOESTIJN: 0.05, Gebied.OASE: 0.4, Gebied.VELD: 0.035, Gebied.PALMEN: 0.3, Gebied.BOS: 0.72, Gebied.PARK: 0.3, Gebied.TUIN: 0.12, Gebied.HAVEN: 0.0}
const KANS_BOSJE := {Gebied.POOL: 0.1, Gebied.WOESTIJN: 0.0, Gebied.OASE: 0.55, Gebied.VELD: 0.14, Gebied.PALMEN: 0.2, Gebied.BOS: 0.3, Gebied.PARK: 0.85, Gebied.TUIN: 0.12, Gebied.HAVEN: 0.0}
const BOSJE_STRAAL := 4.5
const STAM_STRAAL := 0.35                           ## voor botsingen
const BOOMGRENS := 72.0                             ## hoger groeien geen bomen

class Stuk:
	## Alles in één chunk. De lijsten horen bij elkaar: nummer i is steeds hetzelfde ding.
	var pos := PackedVector2Array()
	var hoogte := PackedFloat32Array()
	var soort := PackedByteArray()
	var maat := PackedFloat32Array()                ## 1 = normaal
	var draai := PackedFloat32Array()
	var tint := PackedColorArray()
	var boom_in_vak := PackedInt32Array()           ## per vakje het nummer van de boom, of -1
	var bosjes := PackedVector2Array()              ## middelpunten

var _terrein: Terrein
var _wegen: Wegen
var _gebouwen: Gebouwen
var _seed: int
var _bos := FastNoiseLite.new()
var _stukken := {}                                  ## Vector2i -> Stuk
var _slot := Mutex.new()


func _init(terrein: Terrein, wegen: Wegen, gebouwen: Gebouwen, seed_getal := 23) -> void:
	_terrein = terrein
	_wegen = wegen
	_gebouwen = gebouwen
	_seed = seed_getal
	_bos.seed = seed_getal
	_bos.frequency = 1.0 / 170.0
	_bos.fractal_octaves = 2


## Alles wat in deze chunk groeit. Veilig in een thread.
func stuk(c: Vector2i) -> Stuk:
	_slot.lock()
	var klaar: Stuk = _stukken.get(c)
	_slot.unlock()
	if klaar:
		return klaar
	var nieuw := _maak(c)
	_slot.lock()
	_stukken[c] = nieuw
	_slot.unlock()
	return nieuw


## Wat voor gebied is dit? Bepaalt hoeveel er groeit.
func gebied(p: Vector2) -> int:
	var land := VerreLanden.van(p)
	if land != VerreLanden.Land.THUIS:
		return _gebied_ver(land, p)
	if Knalplein.op_terrein(p, 2.0) or Hondenshow.op_terrein(p, 2.5) or Hondenschool.op_terrein(p, 2.5) or Camping.op_terrein(p, 1.5) or Tempel.op_terrein(p, 1.0) or Boomhut.op_terrein(p, 1.0) or Zeepkist.op_terrein(p, 1.5) or Kraam.op_terrein(p, 1.5):
		return Gebied.HAVEN                 # het showveld en de camping: hier groeit niets
	if p.distance_to(Terrein.STAD_MIDDEN) < Terrein.STAD_STRAAL:
		return Gebied.PARK if _gebouwen.is_park(p) else Gebied.TUIN
	if Gevangenis.TERREIN.grow(4.0).has_point(p) or Shitea.op_terrein(p, 2.5) or Kermis.op_terrein(p, 2.5) or Dierentuin.op_terrein(p, 2.5) or Circuit.op_terrein(p, 4.0) or Zwembad.op_terrein(p, 3.0) or Achtbaan.op_terrein(p, 3.0) or p.distance_to(Terrein.HAVENSTAD) < Terrein.HAVENSTAD_STRAAL + 5.0 or Vliegveld.VLAK.has_point(p) or Hekken.OPRIT.grow(4.0).has_point(p) or _gebouwen.erven.op_erf(p) or Haven.KADE.grow(5.0).has_point(p):
		return Gebied.HAVEN                 # beton en startbaan: hier groeit niets
	if p.y > Terrein.EILAND:
		if p.distance_to(Eilanden.HOED) < Eilanden.HOED_STRAAL * 0.72:
			return Gebied.HAVEN             # as en lava
		return Gebied.PALMEN
	return Gebied.BOS if _bos.get_noise_2dv(p) > 0.08 else Gebied.VELD


func _gebied_ver(land: int, p: Vector2) -> int:
	var v := VerreLanden
	if v.op_vliegveld(p) or v.in_dorp(p, -25.0) or v.op_ijs(p):
		return Gebied.HAVEN
	if land == v.Land.BRRRLAND:
		if Skipiste.op_terrein(p, 2.0):
			return Gebied.HAVEN
		return Gebied.POOL
	if p.distance_to(v.plek(land, v.BERG)) < 95.0:
		return Gebied.HAVEN                 # rond de piramides
	return Gebied.OASE if p.distance_to(v.plek(land, v.MEER)) < 105.0 else Gebied.WOESTIJN


## Hoeveel moet een cirkel (auto) verschuiven om niet in een boomstam te staan?
func botsing(p: Vector2, straal: float, h: float) -> Vector2:
	var v0 := Vector2i(floori(p.x / VAK), floori(p.y / VAK))
	for j in range(v0.y - 1, v0.y + 2):
		for i in range(v0.x - 1, v0.x + 2):
			if i < 0 or j < 0 or i >= VAKKEN * Terrein.CHUNKS_X or j >= VAKKEN * Terrein.CHUNKS:
				continue
			var s := stuk(Vector2i(i / VAKKEN, j / VAKKEN))
			var n := s.boom_in_vak[(j % VAKKEN) * VAKKEN + i % VAKKEN]
			if n < 0 or h > s.hoogte[n] + 5.0 * s.maat[n]:     # eroverheen gesprongen
				continue
			var weg := p - s.pos[n]
			var r := straal + STAM_STRAAL * s.maat[n]
			var d := weg.length()
			if d < r:
				return (weg / d if d > 0.001 else Vector2.RIGHT) * (r - d)
	return Vector2.ZERO


## Sta je in een bosje? (Bosjes blijven helemaal binnen hun eigen chunk.)
func in_bosje(p: Vector2) -> bool:
	var c := Vector2i(floori(p.x / Terrein.CHUNK), floori(p.y / Terrein.CHUNK))
	if c.x < 0 or c.y < 0 or c.x >= Terrein.CHUNKS_X or c.y >= Terrein.CHUNKS:
		return false
	for b in stuk(c).bosjes:
		if p.distance_squared_to(b) < BOSJE_STRAAL * BOSJE_STRAAL:
			return true
	return false


# ---------------------------------------------------------------- maken

func _maak(c: Vector2i) -> Stuk:
	var s := Stuk.new()
	s.boom_in_vak.resize(VAKKEN * VAKKEN)
	s.boom_in_vak.fill(-1)
	var hoek := Vector2(c * Terrein.CHUNK)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(c.x, c.y, _seed))
	_maak_bosjes(s, hoek, rng)
	for j in VAKKEN:
		for i in VAKKEN:
			# Eerst alle toevalsgetallen, dan pas kiezen: zo verandert één boom niet de hele rest.
			var p := hoek + Vector2(i + rng.randf_range(0.15, 0.85), j + rng.randf_range(0.15, 0.85)) * VAK
			var kans := rng.randf()
			var soort_kans := rng.randf()
			var maat := rng.randf_range(0.75, 1.35)
			var draai := rng.randf() * TAU
			var g := gebied(p)
			if kans < KANS_BOOM[g]:
				var palm := g == Gebied.PALMEN or g == Gebied.OASE
				var h := _plek(p, 2.0, BOOMGRENS, 1.15 if palm else 2.2)
				if h == -INF or _bij_bosje(s, p, BOSJE_STRAAL + 1.0):
					continue
				# Hoe hoger de berg op, hoe meer dennen.
				var den := g == Gebied.POOL or soort_kans < clampf((h - 8.0) / 25.0, 0.08, 0.95)
				s.boom_in_vak[j * VAKKEN + i] = s.pos.size()
				_zet(s, p, h, Soort.CACTUS if g == Gebied.WOESTIJN else Soort.PALM if palm else Soort.DEN if den else Soort.LOOF, maat, draai, _blad_kleur(den, rng))
			elif g == Gebied.PARK and kans > 0.72:
				var h := _plek(p, 1.5, BOOMGRENS)
				if h == -INF or _bij_bosje(s, p, BOSJE_STRAAL + 1.0):
					continue
				if kans > 0.93:
					_zet(s, p, h, Soort.BANK, 1.0, draai, Color(0.55, 0.36, 0.2))
				else:
					_zet(s, p, h, Soort.BLOEMEN, maat, draai, BLOEM_KLEUREN[int(soort_kans * 3.999)])
	return s


const BLOEM_KLEUREN: Array[Color] = [Color(0.95, 0.25, 0.3), Color(1.0, 0.8, 0.15), Color(0.95, 0.5, 0.8), Color(0.95, 0.95, 0.98)]


## Vier vlakken van 32 m per chunk, elk met misschien een bosje.
func _maak_bosjes(s: Stuk, hoek: Vector2, rng: RandomNumberGenerator) -> void:
	for k in 4:
		var m := hoek + Vector2(k % 2, k / 2) * 32.0 + Vector2(rng.randf_range(6.5, 25.5), rng.randf_range(6.5, 25.5))
		var kans := rng.randf()
		if kans >= KANS_BOSJE[gebied(m)] or _plek(m, BOSJE_STRAAL + 1.5, 60.0) == -INF:
			continue
		s.bosjes.append(m)
		var aantal := rng.randi_range(8, 10)
		for i in aantal:
			# Eén in het midden, de rest in een kring eromheen.
			var p := m
			if i > 0:
				p += Vector2.from_angle(i * TAU / (aantal - 1) + rng.randf() * 0.4) * rng.randf_range(2.4, 3.6)
			_zet(s, p, _terrein.hoogte(p), Soort.STRUIK, rng.randf_range(0.85, 1.3), rng.randf() * TAU, _blad_kleur(false, rng))


static func _bij_bosje(s: Stuk, p: Vector2, r: float) -> bool:
	for b in s.bosjes:
		if p.distance_squared_to(b) < r * r:
			return true
	return false


## De grondhoogte op p, of -INF als hier niets kan groeien (weg, gebouw, strand, water, te steil, te hoog).
func _plek(p: Vector2, ruimte: float, max_h: float, min_h := 2.2) -> float:
	if _wegen.afstand_tot_weg(p) < ruimte or not _gebouwen.vrij(p, ruimte + 0.5):
		return -INF
	var h := _terrein.hoogte(p)
	if Achtbaan.bij_baan(p, h):
		return -INF
	if h < min_h or h > max_h or _terrein.normaal(p).y < 0.8:
		return -INF
	return h


static func _blad_kleur(den: bool, rng: RandomNumberGenerator) -> Color:
	var t := rng.randf()
	if den:
		return Color(0.12, 0.32, 0.18).lerp(Color(0.2, 0.42, 0.22), t)
	return Color(0.2, 0.45, 0.14).lerp(Color(0.45, 0.6, 0.2), t)


static func _zet(s: Stuk, p: Vector2, h: float, soort: int, maat: float, draai: float, tint: Color) -> void:
	s.pos.append(p)
	s.hoogte.append(h)
	s.soort.append(soort)
	s.maat.append(maat)
	s.draai.append(draai)
	s.tint.append(tint)
