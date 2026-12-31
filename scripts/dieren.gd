class_name Dieren
extends RefCounted
## Alle dieren. Net als de voetgangers bestaan ze alleen in de buurt van de speler. Welke dieren je
## tegenkomt hangt af van de plek: honden in de stad, koeien in de wei, pinguïns in Brrrland.
## Rijd je een dier aan, dan rolt het om, ligt het even te spartelen en staat het weer op: het raakt nooit
## gewond. Vaak springt het nog op tijd weg. Een koe houdt je auto flink tegen!

signal geaaid(d: Dier)
signal omgereden(d: Dier)

enum Soort {HOND, KAT, DUIF, EEND, MEEUW, KOE, SCHAAP, HERT, PINGUIN, KAMEEL, OLIFANT, GIRAF, LEEUW, AAP}
enum Staat {RUST, LOOP, VLUCHT, VLIEG, VOLG, ROL}

## loop/ren = snelheid (m/s), bang = zo dichtbij mag een poppetje komen (0 = niet bang), groep = zoveel bij elkaar,
## zwaar = zoveel vaart verlies je bij een botsing (0..1), aai = wat je leest als je hem aait.
const GEGEVENS := {
	Soort.HOND: {"naam": "hond", "loop": 1.6, "ren": 7.0, "bang": 0.0, "groep": 1, "zwaar": 0.1, "geluid": "woef", "roep": ["Woef!", "Waf waf!"], "aai": "Brave hond! Hij loopt met je mee", "volgt": true,
		"kleuren": [Color(0.55, 0.36, 0.2), Color(0.88, 0.74, 0.5), Color(0.18, 0.16, 0.15), Color(0.93, 0.91, 0.87)]},
	Soort.KAT: {"naam": "kat", "loop": 1.3, "ren": 7.5, "bang": 2.2, "groep": 1, "zwaar": 0.0, "geluid": "miauw", "roep": ["Miauw!", "Pffft!"], "aai": "Prrrrr...",
		"kleuren": [Color(0.9, 0.55, 0.2), Color(0.17, 0.16, 0.17), Color(0.6, 0.6, 0.62), Color(0.95, 0.94, 0.9)]},
	Soort.DUIF: {"naam": "duif", "loop": 0.6, "ren": 9.0, "bang": 4.0, "groep": 5, "zwaar": 0.0, "geluid": "koer", "roep": [],
		"kleuren": [Color(0.55, 0.58, 0.65), Color(0.45, 0.47, 0.54), Color(0.85, 0.85, 0.87)]},
	Soort.EEND: {"naam": "eend", "loop": 0.7, "ren": 2.8, "bang": 3.0, "groep": 4, "zwaar": 0.0, "geluid": "kwak", "roep": ["Kwak!", "Kwak kwak!"],
		"kleuren": [Color(0.55, 0.45, 0.33), Color(0.72, 0.7, 0.66), Color(0.96, 0.95, 0.9)]},
	Soort.MEEUW: {"naam": "meeuw", "loop": 8.0, "ren": 11.0, "bang": 0.0, "groep": 2, "zwaar": 0.0, "geluid": "meeuw", "roep": [],
		"kleuren": [Color(0.95, 0.95, 0.96)]},
	Soort.KOE: {"naam": "koe", "loop": 0.7, "ren": 4.0, "bang": 0.0, "groep": 3, "zwaar": 0.7, "geluid": "boe", "roep": ["Boe!", "Boeeee!"], "aai": "De koe geeft je een lik",
		"kleuren": [Color(0.94, 0.93, 0.9), Color(0.5, 0.29, 0.17), Color(0.92, 0.9, 0.86)]},
	Soort.SCHAAP: {"naam": "schaap", "loop": 0.8, "ren": 5.0, "bang": 1.4, "groep": 4, "zwaar": 0.35, "geluid": "beh", "roep": ["Bèèèh!", "Mèèè!"], "aai": "Lekker zacht!",
		"kleuren": [Color(0.94, 0.92, 0.85), Color(0.9, 0.87, 0.78)]},
	Soort.HERT: {"naam": "hert", "loop": 1.2, "ren": 11.0, "bang": 13.0, "groep": 2, "zwaar": 0.4, "geluid": "", "roep": [],
		"kleuren": [Color(0.58, 0.37, 0.2), Color(0.66, 0.44, 0.25)]},
	Soort.PINGUIN: {"naam": "pinguïn", "loop": 0.7, "ren": 2.6, "bang": 0.0, "groep": 6, "zwaar": 0.1, "geluid": "toet", "roep": ["Toet!", "Nut nut!"], "aai": "De pinguïn waggelt met je mee", "volgt": true,
		"kleuren": [Color(0.13, 0.14, 0.18)]},
	Soort.KAMEEL: {"naam": "kameel", "loop": 1.0, "ren": 6.0, "bang": 0.0, "groep": 2, "zwaar": 0.7, "geluid": "kameel", "roep": ["Bruuuh!", "Ptoe!"], "aai": "Bah, hij spuugt!",
		"kleuren": [Color(0.8, 0.62, 0.38), Color(0.72, 0.53, 0.31)]},
	# Alleen in de dierentuin (Verblijven, Dierendienst):
	Soort.OLIFANT: {"naam": "olifant", "loop": 0.8, "ren": 5.5, "bang": 0.0, "groep": 1, "zwaar": 0.9, "geluid": "tetter", "roep": ["Tetteretet!", "Toeoeoet!"], "aai": "De olifant kriebelt terug. Met zijn neus",
		"kleuren": [Color(0.56, 0.56, 0.6), Color(0.5, 0.49, 0.52)]},
	Soort.GIRAF: {"naam": "giraf", "loop": 0.9, "ren": 6.0, "bang": 0.0, "groep": 1, "zwaar": 0.8, "geluid": "", "roep": ["...", "Smak smak"], "aai": "Je kunt net bij zijn knie",
		"kleuren": [Color(0.94, 0.76, 0.36), Color(0.9, 0.7, 0.32)]},
	Soort.LEEUW: {"naam": "leeuw", "loop": 0.9, "ren": 6.0, "bang": 0.0, "groep": 1, "zwaar": 0.6, "geluid": "brul", "roep": ["ROAAAR!", "Grrrr...", "Gaaaap"], "aai": "Hij spint! Heel, heel hard",
		"kleuren": [Color(0.85, 0.64, 0.32), Color(0.8, 0.58, 0.28)]},
	Soort.AAP: {"naam": "aap", "loop": 1.4, "ren": 6.0, "bang": 0.0, "groep": 1, "zwaar": 0.1, "geluid": "oehoe", "roep": ["Oe oe aa aa!", "Oehoe!", "Banaan?"], "aai": "De aap aait jou ook. En pikt je horloge. En geeft het terug",
		"kleuren": [Color(0.42, 0.27, 0.16), Color(0.32, 0.2, 0.13)]},
}
const CONTROLE := 8                 ## botsen en grondhoogte: elke 8e tik, om de beurt
const VOLG_TIJD := 40.0             ## zo lang loopt een geaaide hond met je mee (s)
const AAI_AFSTAND := 1.9
const SCHRIKT_OP_TIJD := 0.4        ## deze kans heeft een dier om voor je auto weg te springen
const ROL_TIJD := 0.9               ## omrollen, en daarna liggen tot LIG_TIJD, en opstaan tot STA_TIJD (s)
const LIG_TIJD := 2.6
const STA_TIJD := 3.0

class Dier:
	var soort: int
	var pos := Vector2.ZERO
	var hoogte := 0.0
	var grond := 0.0
	var hoek := 0.0
	var snelheid := 0.0
	var vz := 0.0
	var staat := Staat.RUST
	var tijd := 0.0                 ## hoe lang deze staat nog duurt
	var thuis := Vector2.ZERO       ## blijft hier in de buurt
	var doel := 0.0                 ## de kant waar hij heen wil (hoek)
	var stap := 0.0                 ## gelopen meters (vogels in de lucht: vleugelslagen)
	var maat := 1.0
	var kleur := Color.WHITE
	var roep := ""
	var roep_tijd := 0.0
	var mee := false                ## Huisdier: zit bij je in de auto
	var open := false               ## ...en daar zie je hem helemaal (fiets, boot, buggy)
	var kantel := 0.0               ## neus omhoog (radialen)
	var rol := 0.0                  ## gerold om zijn lengteas (PI = op zijn rug)
	var rol_tijd := 0.0
	var worp := Vector2.ZERO        ## zo vliegt hij weg na een aanrijding (m/s)
	var blijft := 0.0               ## > 0: verstijfd van schrik, hij springt niet meer weg
	var vriend := 0.0               ## zo lang liep hij nog met je mee
	var blok := false               ## Treindienst of Dierendienst zet hem neer en beweegt hem
	var hok := -1                   ## nummer van zijn verblijf in de dierentuin (-1 = vrij)
	var haast := 0.0                ## > 0: hij krijgt eten en loopt wat sneller
	var vast := false               ## hoort bij een missie: verdwijnt niet als je ver weg bent

	func in_lucht() -> bool:
		return staat == Staat.VLIEG

var lijst: Array[Dier] = []
var maximaal := 20                  ## Main zet dit naar de kwaliteit
var afstand := 90.0
var _spel: Spel
var _rng := RandomNumberGenerator.new()
var _teller := 0
var _oeps := 0.0                    ## even geen nieuwe melding over omgerolde dieren


func _init(spel: Spel) -> void:
	_spel = spel
	_rng.seed = 2020


## Alles weg en opnieuw vullen, ook dichtbij (bij het begin en na een reis).
func opnieuw() -> void:
	lijst.clear()
	for i in 60:
		if lijst.size() >= maximaal:
			return
		_probeer_nieuw(12.0)


func tik(dt: float) -> void:
	_teller += 1
	_oeps -= dt
	var p := _spel.speler_pos()
	if _teller % 12 == 0:
		for i in range(lijst.size() - 1, -1, -1):
			if not lijst[i].vast and lijst[i].pos.distance_squared_to(p) > (afstand + 15.0) * (afstand + 15.0):
				lijst.remove_at(i)
		if lijst.size() < maximaal:
			_probeer_nieuw(afstand * 0.55)
	for i in lijst.size():
		_tik_een(lijst[i], dt, (_teller + i) % CONTROLE == 0)
	if not _spel.te_voet and _spel.botsen:
		_auto_gevaar(_spel.auto)


# ---------------------------------------------------------------- nieuwe dieren

func _probeer_nieuw(vanaf: float) -> void:
	var p := _spel.speler_pos() + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(vanaf, afstand)
	if not VerreLanden.GEBIED[VerreLanden.van(p)].grow(-10.0).has_point(p) or not _spel.terrein.is_klaar(p):
		return
	var soort := _wat_leeft_hier(p)
	if soort < 0:
		return
	var g: Dictionary = GEGEVENS[soort]
	for i in _rng.randi_range(1, g.groep):
		if lijst.size() >= maximaal:
			return
		var q := p + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.0, 1.2 * g.groep)
		if _past(soort, q):
			lijst.append(maak(soort, q))


func maak(soort: int, p: Vector2) -> Dier:
	var g: Dictionary = GEGEVENS[soort]
	var d := Dier.new()
	d.soort = soort
	d.pos = p
	d.thuis = p
	d.hoek = _rng.randf_range(-PI, PI)
	d.doel = d.hoek
	d.maat = _rng.randf_range(0.88, 1.12)
	d.kleur = g.kleuren[_rng.randi() % g.kleuren.size()]
	d.tijd = _rng.randf_range(0.5, 4.0)
	d.grond = maxf(0.0, _spel.terrein.hoogte(p))
	d.hoogte = d.grond
	if soort == Soort.MEEUW:
		d.staat = Staat.VLIEG
		d.tijd = INF
		d.hoogte += _rng.randf_range(9.0, 20.0)
	return d


func _past(soort: int, p: Vector2) -> bool:
	if soort == Soort.MEEUW:
		return true
	var h := _spel.terrein.hoogte(p)
	if soort == Soort.EEND:
		return h < -0.35
	return h > 0.4 and _spel.wegen.afstand_tot_weg(p) > 1.2 and _spel.gebouwen.vrij(p, 1.4) and _spel._duw_speler(p, h) == Vector2.ZERO


## Welk dier hoort bij deze plek? -1 = niets.
func _wat_leeft_hier(p: Vector2) -> int:
	var h := _spel.terrein.hoogte(p)
	var land := VerreLanden.van(p)
	var kans := _rng.randf()
	if h < 0.0:
		var zoet := p.distance_to(Terrein.MEER_MIDDEN) < 150.0 or (land == VerreLanden.Land.ZANDBAK and p.distance_to(VerreLanden.plek(land, VerreLanden.MEER)) < 100.0)
		if zoet:
			return Soort.EEND
		return Soort.MEEUW if land != VerreLanden.Land.ZANDBAK and lijst.filter(func(d): return d.soort == Soort.MEEUW).size() < 5 else -1
	if land == VerreLanden.Land.BRRRLAND:
		if VerreLanden.in_dorp(p, 10.0):
			return Soort.HOND if kans < 0.25 else -1
		return Soort.PINGUIN if not VerreLanden.op_vliegveld(p) and h < 25.0 and kans < 0.6 else -1
	if land == VerreLanden.Land.ZANDBAK:
		if VerreLanden.in_dorp(p, 10.0):
			return Soort.KAT if kans < 0.25 else Soort.KAMEEL if kans < 0.4 else -1
		return Soort.KAMEEL if not VerreLanden.op_vliegveld(p) and h < 25.0 and kans < 0.4 else -1
	match _spel.natuur.gebied(p):
		Natuur.Gebied.PARK:
			return Soort.HOND if kans < 0.4 else Soort.DUIF if kans < 0.9 else Soort.KAT
		Natuur.Gebied.TUIN:
			return Soort.DUIF if kans < 0.25 else Soort.KAT if kans < 0.45 else Soort.HOND if kans < 0.6 else -1
		Natuur.Gebied.HAVEN:
			return Soort.KAT if Terrein.in_stad(p, 0.0) and kans < 0.15 else -1
		Natuur.Gebied.BOS:
			return Soort.HERT if h < 60.0 and kans < 0.3 else -1
		Natuur.Gebied.VELD:
			if h < 35.0 and h > 1.5:
				return Soort.KOE if kans < 0.22 else Soort.SCHAAP if kans < 0.42 else -1
	return -1


# ---------------------------------------------------------------- gedrag

func _tik_een(d: Dier, dt: float, controle: bool) -> void:
	var g: Dictionary = GEGEVENS[d.soort]
	d.tijd -= dt
	d.blijft -= dt
	if d.roep != "":
		d.roep_tijd -= dt
		if d.roep_tijd <= 0.0:
			d.roep = ""
	if d.blok and d.staat != Staat.ROL:
		return
	if d.staat == Staat.VLIEG:
		_vlieg(d, dt)
		return
	if d.staat == Staat.ROL:
		_rol(d, dt)
		return
	if d.soort == Soort.DUIF and d.staat == Staat.VLUCHT:
		_stijg_op(d)
		return

	if d.tijd <= 0.0:
		if d.staat == Staat.RUST:
			d.staat = Staat.LOOP
			d.tijd = _rng.randf_range(2.0, 6.0)
			# Te ver van huis? Dan loopt hij terug.
			d.doel = (d.thuis - d.pos).angle() if d.pos.distance_to(d.thuis) > 9.0 else _rng.randf_range(-PI, PI)
			if _rng.randf() < 0.12:
				_praat(d, 0.5, false)
		else:
			d.staat = Staat.RUST
			d.tijd = _rng.randf_range(2.0, 8.0)

	# Te dichtbij? Rennend maak je ze eerder bang.
	if _spel.te_voet and g.bang > 0.0 and d.staat != Staat.VLUCHT:
		var weg := d.pos - _spel.speler.pos
		var grens: float = g.bang * (1.4 if absf(_spel.speler.snelheid) > 3.0 else 0.6 if absf(_spel.speler.snelheid) < 0.3 else 1.0)
		if weg.length_squared() < grens * grens and absf(_spel.speler.hoogte - d.hoogte) < 3.0:
			_schrik(d, weg.angle())

	var wens := 0.0
	match d.staat:
		Staat.LOOP:
			wens = g.loop * (1.6 if d.haast > 0.0 else 1.0)
			d.haast -= dt
		Staat.VLUCHT:
			wens = g.ren
		Staat.VOLG:
			var naar := _spel.speler_pos() - d.pos
			d.doel = naar.angle()
			wens = 0.0 if naar.length() < 2.2 else clampf(naar.length() * 1.3, g.loop, g.ren)
	d.snelheid = move_toward(d.snelheid, wens, dt * (18.0 if d.staat == Staat.VLUCHT else 6.0))
	if wens > 0.0:
		d.hoek = rotate_toward(d.hoek, d.doel, dt * (9.0 if d.staat != Staat.LOOP else 2.5))
	if d.snelheid > 0.0:
		d.pos += Vector2.from_angle(d.hoek) * d.snelheid * dt
		d.stap += d.snelheid * dt
	if controle and d.snelheid > 0.0:
		_controleer(d)
	if d.vz != 0.0 or d.hoogte > d.grond + 0.4:            # een sprong
		d.vz -= 12.0 * dt
		d.hoogte += d.vz * dt
		if d.hoogte <= d.grond:
			d.hoogte = d.grond
			d.vz = 0.0
	else:
		d.hoogte = lerpf(d.hoogte, d.grond, minf(1.0, dt * 10.0))


## Niet door muren of bomen, eenden op het water en de rest op het land. Op de weg lopen ze liever niet.
func _controleer(d: Dier) -> void:
	if d.hok >= 0:                                 # in de dierentuin: tussen de hekken
		var binnen := Dierentuin.klem(d.pos, d.hok)
		if binnen != d.pos:
			d.pos = binnen
			d.doel = (Dierentuin.klem(d.thuis, d.hok) - d.pos).angle() + _rng.randf_range(-0.6, 0.6)
		var stoot := _spel.gebouwen.botsing(d.pos, 0.6, Dierentuin.VLOER)
		if stoot != Vector2.ZERO:
			d.pos += stoot
			d.doel = stoot.angle() + _rng.randf_range(-1.2, 1.2)
		return
	var h := _spel.terrein.hoogte(d.pos)
	var terug := Vector2.from_angle(d.hoek) * d.snelheid * CONTROLE / 60.0 * 1.2
	var fout := h > -0.25 if d.soort == Soort.EEND else h < 0.3
	if d.staat == Staat.LOOP and d.soort != Soort.EEND and _spel.wegen.afstand_tot_weg(d.pos) < 0.8:
		fout = true
	if fout:
		d.pos -= terug
		d.doel = wrapf(d.hoek + PI + _rng.randf_range(-0.8, 0.8), -PI, PI)
		d.hoek = d.doel
		return
	if d.soort != Soort.EEND:
		var duw := _spel._duw_speler(d.pos, h)
		if duw != Vector2.ZERO:
			d.pos += duw
			d.doel = wrapf(duw.angle() + _rng.randf_range(-1.2, 1.2), -PI, PI)
	d.grond = maxf(0.0, h)


func _schrik(d: Dier, kant: float) -> void:
	if d.staat in [Staat.VLUCHT, Staat.VLIEG, Staat.ROL]:
		return
	d.staat = Staat.VLUCHT
	d.tijd = _rng.randf_range(1.5, 3.0)
	d.doel = wrapf(kant + _rng.randf_range(-0.5, 0.5), -PI, PI)
	if _rng.randf() < 0.5:
		_praat(d, 0.7)


func _praat(d: Dier, sterkte: float, tekst := true) -> void:
	var g: Dictionary = GEGEVENS[d.soort]
	if g.geluid != "":
		_spel.geluid.emit(g.geluid, d.pos, sterkte)
	if tekst and not g.roep.is_empty():
		d.roep = g.roep[_rng.randi() % g.roep.size()]
		d.roep_tijd = 1.6


# ---------------------------------------------------------------- vogels

func _stijg_op(d: Dier) -> void:
	d.staat = Staat.VLIEG
	d.tijd = _rng.randf_range(6.0, 11.0)
	d.snelheid = 5.0
	d.vz = 4.0


## Een meeuw draait rondjes; een duif vliegt een ronde en landt weer op een vrije plek.
func _vlieg(d: Dier, dt: float) -> void:
	var g: Dictionary = GEGEVENS[d.soort]
	var duif := d.soort == Soort.DUIF
	d.snelheid = move_toward(d.snelheid, g.ren if duif else g.loop, dt * 6.0)
	var naar_huis := d.thuis - d.pos
	if naar_huis.length() > (14.0 if duif else 26.0):
		d.doel = naar_huis.angle()
	else:
		d.doel = wrapf(d.hoek + 0.5, -PI, PI)              # rustig rondcirkelen
	d.hoek = rotate_toward(d.hoek, d.doel, dt * 0.9)
	d.pos += Vector2.from_angle(d.hoek) * d.snelheid * dt
	d.stap += dt * (9.0 if duif else 3.0)
	if (_teller + d.get_instance_id()) % 20 == 0:
		d.grond = maxf(0.0, _spel.grond_onder(d.pos, d.hoogte)) if _spel.terrein.is_klaar(d.pos) else d.grond
	if not duif:
		if _rng.randf() < dt * 0.04:
			_praat(d, 0.5)
		d.hoogte = maxf(d.hoogte, d.grond + 6.0) + sin(d.stap * 0.3) * dt * 0.6
		return
	if d.tijd > 0.0:
		d.hoogte = move_toward(d.hoogte, d.grond + 9.0, 4.5 * dt)
	else:
		d.hoogte -= 3.0 * dt
		if d.hoogte <= d.grond + 0.1:
			if _spel.terrein.is_klaar(d.pos) and _past(Soort.DUIF, d.pos):
				d.staat = Staat.RUST
				d.tijd = _rng.randf_range(3.0, 8.0)
				d.snelheid = 0.0
				d.vz = 0.0
				d.hoogte = d.grond
				d.thuis = d.pos
			else:
				d.tijd = 2.0                                # hier kan het niet: nog een rondje


# ---------------------------------------------------------------- auto's

func _auto_gevaar(a: Auto) -> void:
	var v := absf(a.snelheid)
	if v < 2.5:
		return
	var voor := a.vooruit() * signf(a.snelheid)
	for d in lijst:
		if d.staat == Staat.VLIEG or d.staat == Staat.ROL or d.mee:
			continue
		var weg := d.pos - a.pos
		if weg.length_squared() > 2500.0 or absf(d.hoogte - a.hoogte) > 2.0:
			continue
		var vooruit := weg.dot(voor)
		var opzij := weg.dot(voor.orthogonal())
		var kant := voor.orthogonal() * (1.0 if opzij >= 0.0 else -1.0)
		if vooruit > 0.0 and vooruit < v * 0.9 + 3.0 and absf(opzij) < a.breedte * 0.5 + 2.2 and d.blijft <= 0.0 and d.staat != Staat.VLUCHT:
			if _rng.randf() < SCHRIKT_OP_TIJD:
				_schrik(d, kant.angle())
			else:
				d.blijft = 1.5                         # hij staat je met grote ogen aan te kijken
		if d.staat != Staat.VLIEG and Spel._van_auto_af(a, d.pos).length() < 0.5:
			_rijd_om(d, a, voor, kant, v)


## Boem, omver! Klein vliegt verder dan groot.
func _rijd_om(d: Dier, a: Auto, voor: Vector2, kant: Vector2, v: float) -> void:
	var g: Dictionary = GEGEVENS[d.soort]
	d.vriend = d.tijd if d.staat == Staat.VOLG else 0.0
	d.staat = Staat.ROL
	d.rol_tijd = 0.0
	d.worp = voor * clampf(v * (0.9 - 0.4 * g.zwaar), 3.0, 14.0) + kant * 2.5
	d.vz = clampf(2.0 + v * 0.12, 2.5, 5.5)
	d.snelheid = 0.0
	a.snelheid *= 1.0 - g.zwaar
	_praat(d, 1.0)
	_spel.geluid.emit("klap", d.pos, 0.2 + 0.4 * g.zwaar)
	if _oeps <= 0.0:
		_oeps = 8.0
		var eigen := d == _spel.huisdier.dier
		_spel.melding.emit("Oeps! %s rolt om, maar staat zo weer op" % (_spel.huisdier.naam() if eigen else "De " + g.naam))
	omgereden.emit(d)


## Omrollen, op zijn rug spartelen, en hup: weer overeind.
func _rol(d: Dier, dt: float) -> void:
	d.rol_tijd += dt
	var t := d.rol_tijd
	if d.worp != Vector2.ZERO:
		var oud := d.pos
		d.pos += d.worp * dt
		d.worp = d.worp.move_toward(Vector2.ZERO, 9.0 * dt)
		var h := _spel.terrein.hoogte(d.pos)
		var nat := h > -0.25 if d.soort == Soort.EEND else h < 0.3
		if nat or _spel.gebouwen.botsing(d.pos, 0.4, h) != Vector2.ZERO or _spel.natuur.botsing(d.pos, 0.3, h) != Vector2.ZERO:
			d.pos = oud
			d.worp = Vector2.ZERO
		else:
			d.grond = maxf(0.0, h)
	d.vz -= 12.0 * dt
	d.hoogte = maxf(d.grond, d.hoogte + d.vz * dt)
	if d.hoogte <= d.grond:
		d.vz = 0.0
	if t < ROL_TIJD:
		d.rol = ease(t / ROL_TIJD, 0.6) * PI * 3.0
	elif t < LIG_TIJD:
		d.rol = PI * 3.0 + sin(t * 11.0) * 0.12
		d.stap += dt * 2.2
		if d.roep == "":
			d.roep = "★ ★ ★"
			d.roep_tijd = LIG_TIJD - t
	elif t < STA_TIJD:
		d.rol = PI * (3.0 + (t - LIG_TIJD) / (STA_TIJD - LIG_TIJD))
	else:
		d.rol = 0.0
		d.thuis = d.pos
		if d.vriend > 0.0:                         # een hond neemt je niets kwalijk
			d.staat = Staat.VOLG
			d.tijd = d.vriend
		else:
			d.staat = Staat.RUST
			_schrik(d, (d.pos - _spel.speler_pos()).angle())
		_praat(d, 0.6)


# ---------------------------------------------------------------- aaien

## Het dier dat je nu kunt aaien, of null.
func aaibaar() -> Dier:
	if not _spel.te_voet or _spel.reist():
		return null
	var beste: Dier = null
	var beste_d := AAI_AFSTAND
	for d in lijst:
		var ver := d.pos.distance_to(_spel.speler.pos)
		if ver < beste_d and not d.blok and GEGEVENS[d.soort].has("aai") and d.staat != Staat.VLUCHT and d.staat != Staat.ROL and absf(d.hoogte - _spel.speler.hoogte) < 1.0:
			beste = d
			beste_d = ver
	return beste


func aai(d: Dier) -> void:
	var g: Dictionary = GEGEVENS[d.soort]
	_praat(d, 0.8, false)
	d.roep = "♥"
	d.roep_tijd = 2.0
	d.doel = (_spel.speler.pos - d.pos).angle()
	d.hoek = d.doel
	d.snelheid = 0.0
	d.staat = Staat.VOLG if g.get("volgt", false) else Staat.RUST
	d.tijd = VOLG_TIJD if d.staat == Staat.VOLG else 4.0
	_spel.melding.emit(g.aai)
	geaaid.emit(d)
