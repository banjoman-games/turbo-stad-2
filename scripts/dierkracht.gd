class_name Dierkracht
extends RefCounted
## Wat je huisdier doet als de politie te voet achter je aan zit (Spel.huisdier.kracht). Dat gaat vanzelf, daarna moet hij
## even uitrusten. Hond: bijt een agent in zijn broek. Kat: gaat op haar rug liggen en de agenten moeten haar aaien.
## Pinguïn: glijdt op zijn buik langs ze heen en laat een ijsbaan achter. Niemand raakt gewond, alleen een broek.
## Hoe meer hartjes, hoe langer het duurt en hoe korter hij rust.

enum Fase {NIETS, HEEN, BEZIG}

const VER := {Dieren.Soort.HOND: 12.0, Dieren.Soort.KAT: 9.0, Dieren.Soort.PINGUIN: 9.0}      ## zo dichtbij moet een agent zijn (m)
const RUST := {Dieren.Soort.HOND: 32.0, Dieren.Soort.KAT: 42.0, Dieren.Soort.PINGUIN: 34.0}
const UITLEG := {Dieren.Soort.HOND: "bijt agenten in hun broek", Dieren.Soort.KAT: "laat agenten haar aaien", Dieren.Soort.PINGUIN: "maakt een ijsbaan voor agenten"}
const REN := 11.5
const BIJT_TIJD := 5.0
const AAI_TIJD := 8.0
const GLIJ_TIJD := 1.25
const IJS_TIJD := 9.0
const IJS_STRAAL := 1.5
const ONDERBROEK := 4                ## nummer in Voetganger.BROEKEN: een rode
const AU := ["AU! MIJN BROEK!", "LOS! LOS!", "Deze was NIEUW!", "Hij hangt aan mijn bil!", "Collega! COLLEGA!", "Braaf! Zit! ZIT!"]
const LIEF := ["Ooooh, wie is er lief?", "Kijk nou, wat een pluisje!", "Poesje poes poes poes!", "Mag ik ook even?", "Ze spint! Ze SPINT!", "Boef? Welke boef?", "Ik neem haar mee naar huis."]
const GLIJ := ["WOOOH!", "Wie legt hier IJS neer?!", "Mijn stuitje!", "Help, ik kan niet remmen!"]

class IJs:
	var pos: Vector2
	var hoogte: float
	var tijd: float

var fase := Fase.NIETS
var tijd := 0.0
var rust := 0.0                      ## zo lang moet hij nog uitrusten (s)
var agenten: Array[Voetganger] = []  ## met wie hij bezig is
var ijs: Array[IJs] = []
var buit := 0.0                      ## > 0: de hond loopt trots met een stuk broek in zijn bek
var beet := 0                        ## zoveel agenten beetgenomen, bewaard
var _richting := Vector2.ZERO
var _roep := 0.0
var _teller := 0
var _spel: Spel
var _h: Huisdier


func _init(spel: Spel, h: Huisdier) -> void:
	_spel = spel
	_h = h


## Zolang hij bezig is, bewegen we hem hier (true).
func tik(dt: float) -> bool:
	_teller += 1
	rust = maxf(0.0, rust - dt)
	buit = maxf(0.0, buit - dt)
	_tik_ijs(dt)
	if fase == Fase.NIETS:
		if rust > 0.0 or _teller % 8 != 0 or not _mag():
			return false
		var a := _dichtste()
		if a:
			_begin(a)
		return fase != Fase.NIETS
	tijd += dt
	if _h.dier.pos.distance_to(_spel.speler.pos) > 45.0:      # jij bent allang weg: hij komt achter je aan
		stop()
		return false
	# Wie ondertussen omver gereden is, in brand staat of weg is, doet niet meer mee.
	agenten = agenten.filter(func(v): return _spel.voetgangers.mensen.has(v) and v.staat in [Voetganger.Staat.AGENT, Voetganger.Staat.GEBETEN, Voetganger.Staat.AAIT])
	match _h.dier.soort:
		Dieren.Soort.HOND:
			_hond(dt)
		Dieren.Soort.KAT:
			_kat(dt)
		_:
			_pinguin(dt)
	return true


func _mag() -> bool:
	return _spel.te_voet and _spel.politie.sterren() > 0 and _h.dier != null and not _h.dier.mee and _h.kunst == "" and _h.graaft <= 0.0 \
			and not _spel.reist() and not _spel.optreden.bezig() and not _spel.hondenles.bezig() and _h.dier.pos.distance_to(_spel.speler.pos) < 14.0


func _dichtste() -> Voetganger:
	var beste: Voetganger = null
	var ver: float = VER[_h.dier.soort]
	for v in _agenten_bij(_spel.speler.pos, ver):
		if absf(v.hoogte - _h.dier.hoogte) < 1.5 and v.pos.distance_to(_spel.speler.pos) < ver:
			ver = v.pos.distance_to(_spel.speler.pos)
			beste = v
	return beste


func _agenten_bij(p: Vector2, ver: float) -> Array[Voetganger]:
	var uit: Array[Voetganger] = []
	for w in _spel.politie.wagens:
		if w.agent and w.agent.staat == Voetganger.Staat.AGENT and not w.agent.in_lucht and w.agent.pos.distance_to(p) < ver:
			uit.append(w.agent)
	return uit


func _begin(a: Voetganger) -> void:
	var d := _h.dier
	fase = Fase.HEEN
	tijd = 0.0
	_roep = 0.0
	d.kantel = 0.0
	d.rol = 0.0
	agenten = [a]
	_richting = d.pos.direction_to(a.pos)
	_h._praat(d, 1.0)
	match d.soort:
		Dieren.Soort.HOND:
			_h._zeg(d, "GRRRR!")
			_spel.melding.emit("%s gaat achter de agent aan!" % _h.naam(), true)
		Dieren.Soort.KAT:
			fase = Fase.BEZIG
			agenten.clear()
			_spel.melding.emit("%s leidt ze af. RENNEN!" % _h.naam(), true)
		_:
			fase = Fase.BEZIG
			agenten.clear()
			_h._zeg(d, "Wieieieie!")
			_spel.melding.emit("%s maakt een ijsbaan. Pas op, meneer agent!" % _h.naam(), true)


## Klaar (of weggehaald): de agenten herinneren zich weer wat ze kwamen doen.
func stop() -> void:
	for v in agenten:
		if v.staat in [Voetganger.Staat.GEBETEN, Voetganger.Staat.AAIT]:
			v.staat = Voetganger.Staat.AGENT
	agenten.clear()
	if fase == Fase.NIETS:
		return
	fase = Fase.NIETS
	var d := _h.dier
	if d:
		rust = RUST[d.soort] - 3.0 * _h.hartjes(_h.mee) - _spel.hondenles.totaal(_h.mee)
		d.kantel = 0.0
		d.rol = 0.0
		d.snelheid = 0.0
	_h.los()


func opnieuw() -> void:
	stop()
	rust = 0.0
	buit = 0.0
	ijs.clear()


## Rennen over de grond, met muren en stoepen.
func _ren(kant: Vector2, snel: float, dt: float) -> void:
	var d := _h.dier
	d.hoek = rotate_toward(d.hoek, kant.angle(), dt * 14.0)
	d.snelheid = snel
	d.pos += Vector2.from_angle(d.hoek) * snel * dt
	d.stap += snel * dt
	if _teller % 2 == 0:
		d.pos += _spel._duw_speler(d.pos, d.hoogte)
		d.grond = maxf(_spel.grond_onder(d.pos, d.hoogte), Zwembad.peil(d.pos) - 0.28 * d.maat)
	_h._zak(d, dt)


# ---------------------------------------------------------------- hond

func _hond(dt: float) -> void:
	var d := _h.dier
	if agenten.is_empty():
		stop()
		return
	var v := agenten[0]
	if fase == Fase.HEEN:
		_ren(d.pos.direction_to(v.pos), REN + 0.6 * _spel.hondenles.botjes(_h.mee, Hondenles.Les.BAAN), dt)
		if d.pos.distance_to(v.pos) < 0.9 and absf(d.hoogte - v.hoogte) < 1.2:
			fase = Fase.BEZIG
			tijd = 0.0
			v.staat = Voetganger.Staat.GEBETEN
			v.vlucht = _richting
			_tel()
			_spel.geluid.emit("krak", v.pos, 0.7)
		elif tijd > 4.0:
			stop()                                 # niet te pakken gekregen
		return
	# Hij hangt achter aan de broek.
	d.pos = v.pos - v.vooruit() * (0.25 + 0.42 * d.maat)
	d.hoek = v.hoek + sin(tijd * 22.0) * 0.25
	d.hoogte = v.hoogte + 0.22 / d.maat
	d.grond = v.grond
	d.kantel = 0.35
	d.stap += dt * 9.0
	d.snelheid = 4.0
	if tijd < BIJT_TIJD + _h.hartjes(_h.mee) * 0.5:
		return
	_spel.geluid.emit("krak", v.pos, 1.0)
	_h._praat(d, 0.8)
	v.broek_nr = ONDERBROEK
	v.broek = Voetganger.BROEKEN[ONDERBROEK]
	v.staat = Voetganger.Staat.VLUCHT
	v.tijd = 6.0
	v.vlucht = _spel.speler.pos.direction_to(v.pos)
	v.zeg("RITS! Niet kijken! NIET KIJKEN!")
	_spel.politie.even_niet(v, 12.0)
	_spel.melding.emit("%s heeft een stuk broek. De agent rent naar huis in zijn onderbroek" % _h.naam())
	buit = 9.0
	agenten.clear()
	stop()


## Vanuit Voetgangers: rondjes rennen met een hond aan je broek.
func gebeten(v: Voetganger, dt: float) -> void:
	if fase != Fase.BEZIG or not v in agenten:
		v.staat = Voetganger.Staat.AGENT
		return
	v.vlucht = v.vlucht.rotated((2.4 + sin(tijd * 5.0) * 2.2) * dt)
	v.tik_richting(dt, v.vlucht, true)
	_roept(v, AU, dt)


func _roept(v: Voetganger, zinnen: Array, dt: float) -> void:
	_roep -= dt
	if _roep <= 0.0:
		_roep = 1.7
		v.zeg(zinnen.pick_random())


# ---------------------------------------------------------------- kat

func _kat(dt: float) -> void:
	var d := _h.dier
	d.snelheid = 0.0
	d.rol = move_toward(d.rol, PI, dt * 9.0) if tijd < 0.5 else PI + sin(tijd * 3.0) * 0.35      # op haar rug
	d.stap += dt * 1.2
	_h._zak(d, dt)
	var duur := AAI_TIJD + _h.hartjes(_h.mee) * 0.8
	if tijd < duur - 2.0:
		for v in _agenten_bij(d.pos, 11.0):
			if agenten.size() < plekken():
				agenten.append(v)
				v.staat = Voetganger.Staat.AAIT
				v.zeg(LIEF[agenten.size() - 1])
				_tel()
	if _teller % 90 == 0:
		_h._zeg(d, ["Prrrrr", "♥", "Prrrr... mauw", "Iets naar links graag"].pick_random())
	if tijd > duur or tijd > 2.0 and agenten.is_empty():
		if not agenten.is_empty():
			agenten[0].zeg("O ja! De BOEF!")
			_h._zeg(d, "Sukkels.")
		stop()


## Zoveel agenten tegelijk kunnen haar aaien.
func plekken() -> int:
	return 2 + _h.hartjes(_h.mee) / 2


## Vanuit Voetgangers: naar de kat lopen en aaien.
func aait(v: Voetganger, dt: float) -> void:
	var i := agenten.find(v)
	if fase != Fase.BEZIG or i < 0 or _h.dier == null:
		v.staat = Voetganger.Staat.AGENT
		return
	var kat := _h.dier.pos
	var plek := kat + Vector2.from_angle(i * TAU / plekken() + 0.6) * 0.95
	if v.pos.distance_to(plek) > 0.35:
		v.tik_richting(dt, v.pos.direction_to(plek), v.pos.distance_to(plek) > 2.0)
	else:
		v.tik_richting(dt, Vector2.ZERO, false)
		v.hoek = rotate_toward(v.hoek, (kat - v.pos).angle(), dt * 8.0)
	if i == 0:                                     # om de beurt een lief woordje
		_roep -= dt
		if _roep <= 0.0 and tijd > 1.5:
			_roep = 1.6
			(agenten.pick_random() as Voetganger).zeg(LIEF.pick_random())


## Bukt hij zich over de kat? (voor de weergaven)
func bukt(v: Voetganger) -> bool:
	return v.staat == Voetganger.Staat.AAIT and _h.dier != null and v.pos.distance_to(_h.dier.pos) < 1.4


# ---------------------------------------------------------------- pinguïn

func _pinguin(dt: float) -> void:
	var d := _h.dier
	_ren(_richting, 10.0 if tijd < GLIJ_TIJD * 0.7 else 5.0, dt)
	d.kantel = move_toward(d.kantel, -1.25, dt * 9.0)      # op zijn buik
	if ijs.is_empty() or ijs[-1].pos.distance_to(d.pos) > 1.5:
		var y := IJs.new()
		y.pos = d.pos
		y.hoogte = d.grond
		y.tijd = IJS_TIJD + _h.hartjes(_h.mee)
		ijs.append(y)
	if tijd > GLIJ_TIJD:
		stop()


func _tik_ijs(dt: float) -> void:
	if ijs.is_empty():
		return
	_roep -= dt
	for y in ijs:
		y.tijd -= dt
	ijs = ijs.filter(func(y): return y.tijd > 0.0)
	if _teller % 2 != 0:
		return
	for v in _spel.voetgangers.mensen:
		if v.in_lucht or not v.staat in [Voetganger.Staat.AGENT, Voetganger.Staat.LOOPT, Voetganger.Staat.BOER] or absf(v.snelheid) < 0.5:
			continue
		for y in ijs:
			if y.pos.distance_squared_to(v.pos) < IJS_STRAAL * IJS_STRAAL and absf(y.hoogte - v.hoogte) < 0.6:
				_glijdt_uit(v)
				break


func _glijdt_uit(v: Voetganger) -> void:
	if v.staat == Voetganger.Staat.AGENT:
		_tel()
		_spel.politie.even_niet(v, 7.0)
	v.staat = Voetganger.Staat.LIGT
	v.tijd = 2.6
	v.worp = v.vooruit() * 6.0
	if _roep <= 0.0:                               # niet allemaal door elkaar heen
		_roep = 1.3
		v.zeg(GLIJ.pick_random())
	else:
		v.roep = ""
	_spel.geluid.emit("landing", v.pos, 0.5)


func _tel() -> void:
	beet += 1
	if beet == 1:
		_spel.melding.emit("Elk dier heeft een eigen kracht! Kijk op de telefoon bij Huisdier")
	_h._vriend(1)
