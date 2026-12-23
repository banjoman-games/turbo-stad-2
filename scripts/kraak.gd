class_name Kraak
extends RefCounted
## Alles voor de eindmissie De Vulkaankraak: de grot op Hete Hoed met de stenen en de kluis,
## de teamgenoten die meelopen, de uitbarsting en het feest. De stappen zelf staan in missies_kraak.gd.
## De weergaven (kraak_3d.gd en kraak_2d.gd) lezen alleen.

const GROT := Vector2(1640, 1896)           ## de ingang; de gang loopt naar het zuiden (+y)
const HOOGTE := 20.0                        ## de vloer van de grot en het terras ervoor
const GANG_BREED := 8.0
const TERRAS := Rect2(1622, 1866, 36, 46)   ## vlak uitgehakt, met de gang erbij
const KLUIS := Vector2(1640, 1909.6)        ## de kluisdeur, in de achterwand (kijkt naar het noorden)
const HELI_PLEK := Rect2(1752, 1892, 18, 18)
const HELI_HOOGTE := 15.0
const LOKPLEK := Vector2(1450, 1960)        ## hier lokt oma de heli naartoe
const DUW_TIJD := 1.5                       ## zo lang moet Bas tegen een steen duwen (s)
const DUW_VAART := 1.3
const VAL_TIJD := 1.7                       ## een lavabrok is zo lang onderweg (s)
const RAAK := 2.0

class Steen:
	var pos: Vector2
	var straal := 1.45
	var hoogte := Kraak.HOOGTE              ## onderkant
	var rol := 0.0                          ## zoveel meter gerold
	var richting := Vector2.DOWN            ## daarheen rolt hij
	var geduwd := 0.0                       ## s; bij DUW_TIJD breekt hij
	var stuk := 0.0                         ## 0 = heel, > 0 = zoveel seconden geleden gebroken

class Brok:
	var pos: Vector2                        ## hier komt hij neer
	var hoogte: float                       ## van de grond daar
	var tijd := 0.0                         ## 0..VAL_TIJD; daarna ligt hij nog even na te gloeien

var stenen: Array[Steen] = []
var kluis_open := 0.0                       ## 0 = dicht, 1 = open
var deur := false                           ## gaat de kluis open?
var schat := 0                              ## 0 = nog in de kluis, 1 = het team heeft hem, 2 = staat te pronken op `feest_plek`
var uitbarsting := 0.0                      ## 0..1, loopt vloeiend op en af
var barst := false                          ## is de vulkaan nu bezig?
var brokken: Array[Brok] = []
var maats: Array[Poppetje] = []             ## de teamgenoten die je ziet staan of lopen
var feest := 0.0                            ## > 0: nog zoveel seconden confetti
var feest_plek := Vector2.ZERO
var feest_hoogte := 0.0
var team_bij := Vector2.INF                 ## hier staat het team te wachten; INF = ze lopen met je mee
var actief := false                         ## de eindmissie is bezig
var _brok_over := 0.0
var _zeur := 0.0
var _spel: Spel
var _rng := RandomNumberGenerator.new()


func _init(spel: Spel) -> void:
	_spel = spel
	_rng.seed = 22
	herstel()


## Het landschap: een vlak terras voor de grot en een plek voor de heli. (Eilanden.hoogte roept dit aan.)
static func vlak(p: Vector2, h: float) -> float:
	h = lerpf(HOOGTE, h, smoothstep(0.0, 14.0, Vliegveld.buiten(TERRAS, p)))
	return lerpf(HELI_HOOGTE, h, smoothstep(0.0, 12.0, Vliegveld.buiten(HELI_PLEK, p)))


## De stenen staan weer voor de uitgang: wie nog in de grot is, staat er nu voor (anders zit je opgesloten).
func uit_de_grot() -> void:
	var d := _spel.speler_pos() - GROT
	if _spel.te_voet and absf(d.x) < 9.0 and d.y > -1.5 and d.y < 40.0 and absf(_spel.speler.hoogte - HOOGTE) < 3.0:
		_spel.zet_neer(GROT - Vector2(0, 14), -PI / 2.0)


## Alles terug zoals het was: stenen voor de grot, kluis dicht, vulkaan rustig.
func herstel() -> void:
	stenen.clear()
	for i in 3:
		var s := Steen.new()
		s.pos = GROT + Vector2((i - 1) * 2.75, 0.4 if i == 1 else 1.0)
		s.straal = 1.3 if i == 1 else 1.4
		stenen.append(s)
	kluis_open = 0.0
	deur = false
	schat = 0
	barst = false
	brokken.clear()
	maats.clear()
	team_bij = Vector2.INF
	actief = false
	feest = 0.0


## Voor wie halverwege verdergaat: de stenen zijn al weg.
func ruim_stenen() -> void:
	stenen.clear()


func stenen_over() -> int:
	return stenen.filter(func(s): return s.stuk == 0.0).size()


func vier(plek: Vector2, hoogte: float) -> void:
	feest = 14.0
	feest_plek = plek
	feest_hoogte = hoogte
	schat = 2
	_spel.geluid.emit("fanfare", plek, 1.0)


# ---------------------------------------------------------------- elke tik

func tik(dt: float) -> void:
	uitbarsting = move_toward(uitbarsting, 1.0 if barst else 0.0, dt * (0.7 if barst else 0.2))
	feest = maxf(0.0, feest - dt)
	if deur or schat > 0:
		kluis_open = move_toward(kluis_open, 1.0, dt * 0.6)
	if _spel.speler_pos().distance_squared_to(GROT) < 3600.0:
		_tik_stenen(dt)
	_tik_brokken(dt)
	if actief:
		_tik_maats(dt)
	elif not maats.is_empty() and feest <= 0.0:
		maats.clear()


func _tik_stenen(dt: float) -> void:
	_zeur -= dt
	for s: Steen in stenen.duplicate():
		if s.stuk > 0.0:
			s.stuk += dt
			if s.stuk > 1.5:
				stenen.erase(s)
	if not _spel.te_voet or absf(_spel.speler.hoogte - HOOGTE) > 2.0:
		return
	var p := _spel.speler
	for s in stenen:
		var naar := s.pos - p.pos
		if s.stuk > 0.0 or naar.length() > s.straal + Poppetje.STRAAL + 0.15 or p.snelheid < 0.5 or naar.normalized().dot(p.vooruit()) < 0.35:
			continue
		if not (_spel.team.is_sterk() and actief):
			if _zeur <= 0.0:
				_zeur = 5.0
				_spel.melding.emit("Oef, loodzwaar! Hier is een spierbundel voor nodig")
			continue
		s.geduwd += dt
		# Vooral de gang in: zo rolt hij niet schuin weg als je hem niet precies in het midden raakt.
		s.richting = naar.normalized()
		if naar.y > 0.0:
			s.richting = (s.richting + Vector2.DOWN * 2.0).normalized()
		var stap := s.richting * DUW_VAART * dt
		s.pos += stap + _spel.gebouwen.botsing(s.pos + stap, s.straal, s.hoogte)
		s.rol += DUW_VAART * dt
		if s.geduwd >= DUW_TIJD:
			s.stuk = 0.001
			_spel.geluid.emit("krak", s.pos, 1.0)
			var over := stenen_over()
			_spel.melding.emit("KRAK! In duizend stukjes" if over == 2 else "KRAK! Nog eentje" if over == 1 else "KRAK! De grot is open")


## Hoeveel moet een poppetje op p opzij voor de stenen?
func botsing(p: Vector2, straal: float, h: float) -> Vector2:
	var duw := Vector2.ZERO
	if stenen.is_empty() or absf(p.x - GROT.x) > 30.0 or absf(p.y - GROT.y) > 30.0 or absf(h - HOOGTE) > 2.5:
		return duw
	for s in stenen:
		var v := p + duw - s.pos
		var d := v.length()
		if s.stuk == 0.0 and d < s.straal + straal:
			duw += v / maxf(d, 0.001) * (s.straal + straal - d)
	return duw


## Gloeiende brokken: je ziet waar ze neerkomen. Geraakt = even stilstaan, meer niet.
func _tik_brokken(dt: float) -> void:
	for b: Brok in brokken.duplicate():
		var was := b.tijd
		b.tijd += dt
		if was < VAL_TIJD and b.tijd >= VAL_TIJD:
			_spel.geluid.emit("landing", b.pos, 0.5)
			if _spel.te_voet and _spel.speler.pos.distance_to(b.pos) < RAAK:
				_spel.speler.snelheid = 0.0
				_spel.geluid.emit("oef", b.pos, 0.7)
				_spel.melding.emit("Au, heet! Pas op voor de rode vlekken")
				_spel.gezond.pijn(8.0)
		if b.tijd > VAL_TIJD + 2.5:
			brokken.erase(b)
	if not barst or not _spel.te_voet or _spel.speler.pos.distance_to(Eilanden.HOED) > 300.0:
		return
	_brok_over -= dt
	if _brok_over <= 0.0:
		_brok_over = _rng.randf_range(0.45, 0.8)
		var b := Brok.new()
		b.pos = _spel.speler.pos + _spel.speler.vooruit() * _rng.randf_range(4.0, 16.0) + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(1.0, 7.0)
		b.hoogte = maxf(0.0, _spel.terrein.hoogte(b.pos))
		brokken.append(b)


# ---------------------------------------------------------------- het team

## De vijf anderen lopen achter je aan. In een auto, boot of heli zitten ze binnen.
func _tik_maats(dt: float) -> void:
	var wacht := team_bij != Vector2.INF
	if not wacht and (not _spel.te_voet or _spel.reist()):
		maats.clear()
		return
	var wie: Array = Team.LEDEN.keys().filter(func(id): return id != _spel.team.wie)
	var namen := wie.map(func(id): return Team.LEDEN[id].naam)
	if maats.map(func(m): return m.naam) != namen:
		maats.clear()
		for i in wie.size():
			var m := _spel.team.maak(wie[i])
			m.pos = _maat_plek(i)
			m.hoogte = _spel.grond_onder(m.pos, _spel.speler.hoogte)
			m.hoek = _spel.speler.hoek
			maats.append(m)
	for i in maats.size():
		var m := maats[i]
		var naar := _maat_plek(i) - m.pos
		var d := naar.length()
		if d > 25.0:                               # te ver achter: even bijspringen
			m.pos = _maat_plek(i)
			m.snelheid = 0.0
		elif d > (0.6 if m.snelheid > 0.2 else 1.4):
			m.hoek = rotate_toward(m.hoek, naar.angle(), 9.0 * dt)
			m._loop(dt, clampf(d * 1.8, 1.0, 8.5))
			m.pos += _spel.gebouwen.botsing(m.pos, Poppetje.STRAAL, m.hoogte)
			m.pos += botsing(m.pos, Poppetje.STRAAL, m.hoogte)
		else:
			m.snelheid = 0.0
			m.hoek = rotate_toward(m.hoek, (_spel.speler_pos() - m.pos).angle(), 4.0 * dt)
		if feest > 0.0:                            # springen van blijdschap
			var t := fposmod(_spel.speeltijd * 1.7 + i * 0.37, 1.0)
			m.hoogte = feest_hoogte + 4.0 * t * (1.0 - t) * 0.9
		else:
			m.hoogte = _spel.grond_onder(m.pos, m.hoogte + 0.5)


## Twee aan twee achter je, of in een halve kring op de wachtplek.
func _maat_plek(i: int) -> Vector2:
	var p := _maat_wens(i)
	if Terrein.is_water(_spel.grond_onder(p, _spel.speler.hoogte)):       # op een smalle steiger: achter elkaar
		return _spel.speler.pos - _spel.speler.vooruit() * (0.4 + i * 0.35)
	return p


func _maat_wens(i: int) -> Vector2:
	if team_bij != Vector2.INF:
		return team_bij + Vector2.from_angle(PI + (i - 2) * 0.6) * 2.6
	var v := _spel.speler.vooruit()
	return _spel.speler.pos - v * (1.7 + (i / 2) * 1.4) + v.orthogonal() * ((i % 2) * 2 - 1) * (0.9 if i < 4 else 0.0)
