class_name Magneet
extends RefCounted
## De magneet onder de helikopter (G) en alle containers die je ermee kunt optillen.
## Een container op zijn oude plek is een gewone Laag in het rooster van Gebouwen. Til je hem op, dan staat die op `weg`
## en krijgt de container een eigen Laag; staat hij weer ergens neer, dan zit die in `Gebouwen.los`.

class Bak:
	var nr := 0
	var thuis: Gebouwen.Laag
	var laag: Gebouwen.Laag           ## waar hij nu is (eerst gelijk aan thuis)
	var vz := 0.0
	var v := Vector2.ZERO
	var zinkt := 0.0                  ## > 0: in het water beland (s)

const KABEL := 8.0                    ## zo lang is de kabel (m)
const LIER := 6.0                     ## zo snel gaat hij uit en in (m/s)
const ZWAAR := 24.0                   ## harder vlieg je niet met een container eraan (m/s)
const VAL := 14.0
const STAP := 0.35                    ## zoveel mag iets boven zijn onderkant uitsteken: dan tilt de container eroverheen
const PLAT := 6.0                     ## zo lang ben je een pannenkoek (s)
const Z := Gebouwen.CONTAINER.z

var aan := false
var vast: Bak                         ## deze hangt eraan
var kabel := 0.0
var slinger := Vector2.ZERO           ## zo ver hangt de magneet opzij van de heli
var bakken: Array[Bak] = []
var beweegt: Array[Bak] = []          ## hangt, valt of zinkt: die tekenen de weergaven elk beeldje opnieuw
var stand := 0                        ## verandert als er een stilstaande container bij komt of weggaat
var _slinger_v := Vector2.ZERO
var _heli_v := Vector2.ZERO
var _scheef := 0.0                    ## hoek van de container ten opzichte van de heli
var _naast := Vector2.ZERO            ## zo ver hing hij scheef toen je hem pakte
var _net: Bak                         ## net losgelaten: niet meteen weer pakken
var _gezegd: Bak
var _spel: Spel


func _init(spel: Spel) -> void:
	_spel = spel
	for g in spel.gebouwen.gebouwen:
		for l in g.lagen:
			if l.bak:
				var b := Bak.new()
				b.nr = bakken.size()
				b.thuis = l
				b.laag = l
				bakken.append(b)


func kan() -> bool:
	return not _spel.te_voet and _spel.auto.soort == Auto.Soort.HELI and not _spel.auto.is_kapot()


## Waar de magneet nu hangt (de onderkant).
func plek() -> Vector2:
	return _spel.auto.pos + slinger


func hoogte() -> float:
	return _spel.auto.hoogte - kabel


## Wat doet G nu? Voor de tekst rechtsonder.
func wat() -> String:
	return "container loslaten" if vast else "magneet omhoog" if aan else "magneet omlaag"


## G in de helikopter.
func knop() -> void:
	if not kan():
		return
	if vast:
		laat_los()
	else:
		aan = not aan
		_net = null
		_spel.geluid.emit("klik", _spel.auto.pos, 0.6)
		if aan:
			_spel.melding.emit("Magneet aan! Hang hem boven op een container")


func tik(dt: float) -> void:
	var a := _spel.auto
	if (aan or vast) and not kan():
		laat_los()
		aan = false
	if aan or kabel > 0.0:
		_tik_kabel(a, dt)
	for b in beweegt.duplicate():
		if b != vast:
			_tik_val(b, dt)


func _tik_kabel(a: Auto, dt: float) -> void:
	# De magneet slingert: hij blijft achter als de heli optrekt.
	var v := a.vooruit() * a.snelheid + a.rechts() * a.zijslip
	_slinger_v += (-slinger * 5.0 - _slinger_v * 1.4) * dt - (v - _heli_v).limit_length(1.0) * 0.5
	_heli_v = v
	slinger = (slinger + _slinger_v * dt).limit_length(kabel * 0.4)
	if vast:
		a.snelheid = move_toward(a.snelheid, clampf(a.snelheid, -ZWAAR, ZWAAR), 20.0 * dt)
		_hang(a, dt)
		return
	var p := plek()
	var vloer := maxf(maxf(_spel.terrein.hoogte(p), Terrein.WATER), _spel.gebouwen.dak(p, a.hoogte))
	kabel = clampf(move_toward(kabel, KABEL if aan else 0.0, LIER * dt), 0.0, maxf(0.0, a.hoogte - vloer))
	if not aan or not a.in_lucht:
		return
	var onder := _onder_magneet(p)
	if onder != _net:
		_net = null
	if onder and onder != _net:
		if _staat_iets_op(onder):
			if _gezegd != onder:
				_gezegd = onder
				_spel.melding.emit("Er staat nog een container bovenop. Pak die eerst")
		else:
			_pak(onder)


## De container aan de kabel: hij botst tegen muren (dan kan de heli ook niet verder) en rust op daken en de grond.
func _hang(a: Auto, dt: float) -> void:
	var l := vast.laag
	l.hoek = a.hoek + _scheef
	l.pos = plek() + _naast.move_toward(Vector2.ZERO, 3.0 * dt)       # recht onder de magneet, als daar plaats is
	if _tegen(l) == Vector2.ZERO:
		_naast = l.pos - plek()
	l.pos = plek() + _naast
	var duw := Vector2.ZERO
	for i in 4:                                       # soms zit hij in een hoek tussen twee muren
		var d := _tegen(l)
		if d == Vector2.ZERO:
			break
		l.pos += d * 1.02
		duw += d * 1.02
	if duw != Vector2.ZERO:
		a.pos += duw
		var n := duw.normalized()
		var v := a.vooruit() * a.snelheid + a.rechts() * a.zijslip
		var vn := v.dot(n)
		if vn < 0.0:
			v -= n * vn * 1.2
			a.snelheid = v.dot(a.vooruit())
			a.zijslip = v.dot(a.rechts())
			_heli_v = v
			if vn < -3.0:
				_spel.geluid.emit("klap", l.pos, clampf(-vn / 16.0, 0.2, 1.0))
				_spel.melding.emit("BOENK! De container past niet door de muur")
	var vloer := _vloer(l, l.bodem + STAP)
	var ruimte := a.hoogte - vloer - Z
	if ruimte < 0.3:                                  # de container staat op de grond: lager kan de heli niet
		a.hoogte = move_toward(a.hoogte, vloer + Z + 0.3, 12.0 * dt)
		a.vz = maxf(a.vz, 0.0)
	kabel = clampf(move_toward(kabel, KABEL, LIER * dt), 0.0, maxf(0.3, ruimte))
	l.top = hoogte()
	l.bodem = l.top - Z
	if l.bodem < vloer + 1.3:
		_plet(l)


## Zoveel moet deze container opzij om niet in een muur te zitten. Wat lager is dan zijn onderkant, telt niet.
func _tegen(l: Gebouwen.Laag) -> Vector2:
	var uit := Vector2.ZERO
	for x in _spel.gebouwen.rondom(l.pos, 6.5):
		if x.top > l.bodem + STAP and x.bodem < l.top - 0.05:
			var d := Gebouwen.duw_blok(l, x)
			if d.length_squared() > maxf(uit.length_squared(), 0.0004):
				uit = d
	return uit


## De container waar de magneet op ligt, of null.
func _onder_magneet(p: Vector2) -> Bak:
	for b in bakken:
		if b.laag.pos.distance_squared_to(p) < 60.0 and absf(b.laag.top - hoogte()) < 0.3 and not beweegt.has(b) and Gebouwen._binnen(b.laag, p, 0.3):
			return b
	return null


func _staat_iets_op(b: Bak) -> bool:
	for x in bakken:
		if x != b and absf(x.laag.bodem - b.laag.top) < 0.3 and x.laag.pos.distance_to(b.laag.pos) < 12.5 and not beweegt.has(x):
			for p in _punten(x.laag, 0.9):
				if Gebouwen._binnen(b.laag, p, 0.0):
					return true
	return false


func _pak(b: Bak) -> void:
	var oud := b.laag
	_maak_los(b)
	b.laag.pos = oud.pos
	b.laag.hoek = oud.hoek
	b.laag.top = oud.top
	b.laag.bodem = oud.top - Z
	vast = b
	_naast = oud.pos - plek()
	_scheef = angle_difference(_spel.auto.hoek, oud.hoek)
	beweegt.append(b)
	_spel.geluid.emit("klap", plek(), 0.5)
	_spel.melding.emit("Klak! Hij zit vast. G = loslaten")


## Van zijn plek: de oude Laag telt niet meer mee.
func _maak_los(b: Bak) -> void:
	_spel.gebouwen.los.erase(b.laag)
	b.thuis.weg = true
	var l := Gebouwen.Laag.new()
	l.maat = b.thuis.maat
	l.kleur = b.thuis.kleur
	l.bak = true
	b.laag = l
	stand += 1


func laat_los() -> void:
	if vast == null:
		return
	var b := vast
	vast = null
	_net = b
	b.vz = minf(_spel.auto.vz, 0.0)
	b.v = _heli_v * 0.6
	_spel.geluid.emit("klik", b.laag.pos, 0.7)
	for m in _spel.voetgangers.mensen:                # wie goed oplet, maakt dat hij wegkomt. De rest kijkt omhoog...
		if m.pos.distance_to(b.laag.pos) < 9.0 and m.oplettend <= 0.8 and m.staat == Voetganger.Staat.LOOPT:
			m.zeg("Huh?")
		elif m.staat == Voetganger.Staat.LOOPT and m.pos.distance_to(b.laag.pos) < 11.0:
			m.staat = Voetganger.Staat.VLUCHT
			m.tijd = 2.5
			m.vlucht = (m.pos - b.laag.pos).normalized()
			m.hoek = m.vlucht.angle()
			m.zeg(["Pas op, daar boven!", "Een vliegende container?!"][randi() % 2])


func _tik_val(b: Bak, dt: float) -> void:
	var l := b.laag
	if b.zinkt > 0.0:
		b.zinkt -= dt
		l.bodem -= 1.1 * dt
		l.top = l.bodem + Z
		if b.zinkt <= 0.0:
			b.zinkt = 0.0
			_terug_naar_haven(b)
		return
	b.vz -= VAL * dt
	b.v = b.v.move_toward(Vector2.ZERO, 4.0 * dt)
	l.pos += b.v * dt
	var duw := _tegen(l)
	if duw != Vector2.ZERO:                           # langs de muur naar beneden
		l.pos += duw
		b.v = Vector2.ZERO
	var vloer := _vloer(l, l.bodem + STAP)
	l.bodem += b.vz * dt
	if l.bodem <= vloer:
		if vloer <= Terrein.WATER + 0.05 and _spel.terrein.hoogte(l.pos) < -0.8:
			b.zinkt = 3.0
			_spel.geluid.emit("plons", l.pos, 1.0)
			_spel.melding.emit("Plons! De havenmeester vist hem wel weer op")
			return
		l.bodem = vloer
		_zet_vast(b)
		_spel.geluid.emit("klap", l.pos, clampf(-b.vz / 14.0, 0.3, 1.0))
		_plet(l)
		b.vz = 0.0
	l.top = l.bodem + Z


func _zet_vast(b: Bak) -> void:
	b.laag.top = b.laag.bodem + Z
	beweegt.erase(b)
	_spel.gebouwen.los.append(b.laag)
	stand += 1


## Wat ergens anders staat, weer naar zijn plek in de haven.
func naar_huis(b: Bak) -> void:
	if b.laag != b.thuis and not _staat_iets_op(b):
		_maak_los(b)
		_terug_naar_haven(b)


## Uit zee gevist: boven op wat er nu op zijn oude plek staat.
func _terug_naar_haven(b: Bak) -> void:
	b.laag.pos = b.thuis.pos
	b.laag.hoek = b.thuis.hoek
	b.laag.bodem = _vloer(b.laag, b.thuis.top + 4.0 * Z)
	b.vz = 0.0
	_zet_vast(b)


## Mensen onder een neerkomende container schieten er als een pannenkoek onderuit.
func _plet_mensen(l: Gebouwen.Laag) -> void:
	var eerste := true
	for v in _spel.voetgangers.mensen:
		if v.plat or v.hoogte > l.top or v.hoogte < l.bodem - 1.4 or not Gebouwen._binnen(l, v.pos, 0.2):
			continue
		var naar := Gebouwen._duw_uit(l, v.pos, 0.35)
		v.pos += naar
		v.hoek = (-naar).angle()                       # zijn voeten naar de container, dan ligt hij er helemaal naast
		v.staat = Voetganger.Staat.LIGT
		v.plat = true
		v.tijd = PLAT
		v.worp = Vector2.ZERO
		v.in_lucht = false
		v.vz = 0.0
		_spel.hulp.omver(v, 10.0)                      # de ambulance komt je weer oppompen
		v.zeg(["Pfffft...", "Ik ben een pannenkoek!", "Wie zet dat nou hier neer?"][randi() % 3])
		if eerste:
			eerste = false
			_spel.geluid.emit("oef", v.pos, 0.9)
			_spel.melding.emit("SPLET! Zo plat als een pannenkoek")
			_spel.politie.misdaad(1.0)


## Auto's onder een neerkomende container: een flinke deuk, en hij schuift opzij. De bestuurder stapt boos uit.
func _plet(l: Gebouwen.Laag) -> void:
	_plet_mensen(l)
	for a in _spel.wagenpark.rond(l.pos, 11.0):
		if a == _spel.auto or is_nan(a.hoogte) or a.hoogte < l.bodem - 1.5 or a.hoogte > l.top:
			continue
		var raak := false
		for k: float in [-0.4, 0.0, 0.4]:
			raak = raak or Gebouwen._binnen(l, a.pos + a.vooruit() * a.lengte * k, a.breedte * 0.4)
		var b := _spel.verkeer.van(a)
		if not raak or b and (b.haast > 0.0 or b.lijn or b.blijft):
			continue
		if b:
			_spel.verkeer.stap_uit(b)
		a.snelheid = 0.0
		a.schade = maxf(a.schade, minf(a.schade + 60.0, Auto.KAPOT * 0.9))
		a.pos += Gebouwen._duw_uit(l, a.pos, a.lengte * 0.5)
		_spel.wagenpark.verplaatst(a)
		_spel.melding.emit("KRAK! Dat was een %s" % a.naam())
		if not a.van_speler:
			_spel.politie.misdaad(0.6)


## Het hoogste punt onder een container (grond, dak, water of een andere container), niet hoger dan max_h.
func _vloer(l: Gebouwen.Laag, max_h: float) -> float:
	var h := Terrein.WATER
	for p in _punten(l, 0.9):
		h = maxf(h, _spel.terrein.hoogte(p))
	for x in _spel.gebouwen.rondom(l.pos, 6.5):
		if x.top > h and x.top <= max_h and Gebouwen.duw_blok(l, x).length_squared() > 0.01:
			h = x.top
	return h


static func _punten(l: Gebouwen.Laag, deel: float) -> Array[Vector2]:
	var uit: Array[Vector2] = []
	for x: float in [-0.5, -0.25, 0.0, 0.25, 0.5]:
		for y: float in [-0.5, 0.5]:
			uit.append(l.pos + (l.maat * Vector2(x, y) * deel).rotated(l.hoek))
	return uit


# ---------------------------------------------------------------- opslag

## Alleen wat ergens anders staat dan aan het begin. Een container die nog hangt of valt, staat na het laden weer in de haven.
func bewaar() -> Array:
	var uit := []
	for b in bakken:
		if b.laag != b.thuis:
			var l := b.laag
			uit.append([b.nr] if beweegt.has(b) else [b.nr, snappedf(l.pos.x, 0.01), snappedf(l.pos.y, 0.01), snappedf(l.hoek, 0.001), snappedf(l.bodem, 0.01)])
	return uit


func begin(lijst: Array) -> void:
	aan = false
	vast = null
	_net = null
	kabel = 0.0
	slinger = Vector2.ZERO
	_slinger_v = Vector2.ZERO
	beweegt.clear()
	_spel.gebouwen.los.clear()
	for b in bakken:
		b.thuis.weg = false
		b.laag = b.thuis
		b.zinkt = 0.0
	stand += 1
	var zwevend: Array[Bak] = []
	for d: Array in lijst:
		if int(d[0]) >= bakken.size():
			continue
		var b := bakken[int(d[0])]
		_maak_los(b)
		if d.size() < 5:
			zwevend.append(b)
			continue
		b.laag.pos = Vector2(d[1], d[2])
		b.laag.hoek = d[3]
		b.laag.bodem = d[4]
		_zet_vast(b)
	for b in zwevend:
		_terug_naar_haven(b)
