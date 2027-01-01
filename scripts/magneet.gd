class_name Magneet
extends RefCounted
## De magneet onder de helikopter (G) en alles wat je ermee kunt optillen: containers en auto's.
## Een opgetilde auto is ook een `Bak` (met `auto`): zo hangt, botst en valt hij precies als een container.
## Een container op zijn oude plek is een gewone Laag in het rooster van Gebouwen. Til je hem op, dan staat die op `weg`
## en krijgt de container een eigen Laag; staat hij weer ergens neer, dan zit die in `Gebouwen.los`.

class Bak:
	var nr := 0
	var thuis: Gebouwen.Laag
	var laag: Gebouwen.Laag           ## waar hij nu is (eerst gelijk aan thuis)
	var vz := 0.0
	var v := Vector2.ZERO
	var hoog := Gebouwen.CONTAINER.z
	var trein := false                ## een wagon, zie Treinkraan
	var auto: Auto                    ## alleen als het een auto is
	var vandaan := Vector2.ZERO       ## daar stond die auto
	var zinkt := 0.0                  ## > 0: in het water beland (s)

const KABEL := 8.0                    ## zo lang is de kabel (m)
const LIER := 6.0                     ## zo snel gaat hij uit en in (m/s)
const ZWAAR := 24.0                   ## harder vlieg je niet met een container eraan (m/s)
const VAL := 14.0
const STAP := 0.35                    ## zoveel mag iets boven zijn onderkant uitsteken: dan tilt de container eroverheen
const PLAT := 6.0                     ## zo lang ben je een pannenkoek (s)
const Z := Gebouwen.CONTAINER.z
const TE_ZWAAR := 8.2                 ## auto's zwaarder dan zoveel ton (bus, vuilniswagen) gaan niet mee
const AUTO_VAL := 5.0                 ## harder neerkomen geeft een auto schade (m/s)...
const AUTO_DEUK := 3.8                ## ...en zo snel gaat dat: van een meter of 35 hoog is hij kapot

var aan := false
var vast: Bak                         ## deze hangt eraan
var kraan: Treinkraan                 ## voor de trein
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
var _net_auto: Auto
var _gezegd: Bak
var _gezegd_auto: Auto
var _spel: Spel


func _init(spel: Spel) -> void:
	_spel = spel
	kraan = Treinkraan.new(spel)
	for g in spel.gebouwen.gebouwen:
		for l in g.lagen:
			if l.bak:
				var b := Bak.new()
				b.nr = bakken.size()
				b.thuis = l
				b.laag = l
				bakken.append(b)


func kan() -> bool:
	return not _spel.te_voet and _spel.auto.soort == Auto.Soort.HELI and _spel.auto != _spel.ontsnapping.heli and not _spel.auto.is_kapot()


## Waar de magneet nu hangt (de onderkant).
func plek() -> Vector2:
	return _spel.auto.pos + slinger


func hoogte() -> float:
	return _spel.auto.hoogte - kabel


## Wat doet G nu? Voor de tekst rechtsonder.
func wat() -> String:
	if vast and vast.auto:
		return "%s loslaten" % vast.auto.naam()
	if vast and vast.trein:
		return "trein loslaten"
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
		_net_auto = null
		_spel.geluid.emit("klik", _spel.auto.pos, 0.6)
		if aan:
			_spel.melding.emit("Magneet aan! Hang hem boven op een container, een auto... of een trein")


func tik(dt: float) -> void:
	var a := _spel.auto
	if (aan or vast) and not kan():
		laat_los()
		aan = false
	if (aan or kabel > 0.0) and not (vast and vast.auto and not _spel.wagenpark.is_van_ons(vast.auto)):
		_tik_kabel(a, dt)
	for b in beweegt.duplicate():
		if b.auto and not _spel.wagenpark.is_van_ons(b.auto):      # opgeruimd terwijl hij hing
			beweegt.erase(b)
			if vast == b:
				vast = null
			continue
		if b != vast:
			_tik_val(b, dt)
	kraan.tik(dt)


func _tik_kabel(a: Auto, dt: float) -> void:
	# De magneet slingert: hij blijft achter als de heli optrekt.
	var v := a.vooruit() * a.snelheid + a.rechts() * a.zijslip
	_slinger_v += (-slinger * 5.0 - _slinger_v * 1.4) * dt - (v - _heli_v).limit_length(1.0) * 0.5
	_heli_v = v
	slinger = (slinger + _slinger_v * dt).limit_length(kabel * 0.4)
	if vast:
		var top := Treinkraan.ZWAAR if vast.trein else ZWAAR + (8.0 if vast.auto and vast.auto.massa < 6.0 else 0.0)      # een brandweerauto is net zo zwaar als een container
		a.snelheid = move_toward(a.snelheid, clampf(a.snelheid, -top, top), 20.0 * dt)
		_hang(a, dt)
		return
	var p := plek()
	var vloer := maxf(maxf(_spel.terrein.hoogte(p), Terrein.WATER), _spel.gebouwen.dak(p, a.hoogte))
	if aan:
		vloer = maxf(vloer, kraan.dak(p))
	var wagen := _auto_onder(p) if aan else null
	if wagen:
		vloer = maxf(vloer, wagen.hoogte + _hoog(wagen))
	kabel = clampf(move_toward(kabel, KABEL if aan else 0.0, LIER * dt), 0.0, maxf(0.0, a.hoogte - vloer))
	if not aan or not a.in_lucht:
		return
	if _net_auto and not _net_auto.in_lucht and wagen != _net_auto:
		_net_auto = null
	if wagen and absf(wagen.hoogte + _hoog(wagen) - hoogte()) < 0.4:
		if wagen != _net_auto and _mag_mee(wagen):
			_pak_auto(wagen)
		return
	if kraan.probeer(p, hoogte()):
		vast = kraan.bak
		_naast = vast.laag.pos - p
		_scheef = angle_difference(a.hoek, vast.laag.hoek)
		return
	var onder := _onder_magneet(p)
	if onder != _net:
		_net = null
	if onder and onder != _net:
		if _staat_iets_op(onder):
			if _gezegd != onder:
				_gezegd = onder
				_spel.melding.emit("Er staat nog iets bovenop. Pak dat eerst")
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
				_spel.melding.emit("BOENK! %s past niet door de muur" % ("De auto" if vast.auto else "De trein" if vast.trein else "De container"))
	var vloer := _vloer(l, l.bodem + STAP)
	var ruimte := a.hoogte - vloer - vast.hoog
	if ruimte < 0.3:                                  # de container staat op de grond: lager kan de heli niet
		a.hoogte = move_toward(a.hoogte, vloer + vast.hoog + 0.3, 12.0 * dt)
		a.vz = maxf(a.vz, 0.0)
	kabel = clampf(move_toward(kabel, KABEL, LIER * dt), 0.0, maxf(0.3, ruimte))
	l.top = hoogte()
	l.bodem = l.top - vast.hoog
	if l.bodem < vloer + 1.3:
		_plet(l, vast.auto)
	_zet_auto(vast)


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
	for a in _spel.wagenpark.rond(b.laag.pos, 8.0):
		if absf(a.hoogte - b.laag.top) < 0.4 and not a.in_lucht and Gebouwen._binnen(b.laag, a.pos, 0.3):
			return true
	return false


## Hangt deze auto eraan?
func draagt(a: Auto) -> bool:
	return vast != null and vast.auto == a


## De auto die onder de magneet staat of rijdt, of null.
func _auto_onder(p: Vector2) -> Auto:
	for a in _spel.wagenpark.rond(p, 7.0):
		if a != _spel.auto and not a.vliegt and not a.in_lucht and a.hoogte + _hoog(a) < _spel.auto.hoogte + 0.1 and Spel._van_auto_af(a, p).length() < 0.3:
			return a
	return null


static func _hoog(a: Auto) -> float:
	match a.soort:
		Auto.Soort.BUS, Auto.Soort.BRANDWEER, Auto.Soort.VUILNIS:
			return 3.0
		Auto.Soort.BESTEL, Auto.Soort.AMBULANCE, Auto.Soort.BOEVENBUS, Auto.Soort.TRACTOR:
			return 2.3
		Auto.Soort.FIETS, Auto.Soort.SCOOTER, Auto.Soort.BUGGY, Auto.Soort.SNEEUWSCOOTER, Auto.Soort.BOOT:
			return 1.2
	return 1.6


func _mag_mee(a: Auto) -> bool:
	var b := _spel.verkeer.van(a)
	var waarom := ""
	if a.massa > TE_ZWAAR or _spel.treintje.is_trein(a) or a.vaart or b and b.lijn:
		waarom = "De %s is te zwaar voor de magneet!" % a.naam()
	elif b and (b.haast > 0.0 or b.blijft) and a.soort != Auto.Soort.BRANDWEER or _spel.missies.wagen and _spel.missies.wagen.auto == a:
		waarom = "Die heeft te veel haast: de magneet glijdt eraf!"
	if waarom != "" and _gezegd_auto != a:
		_gezegd_auto = a
		_spel.melding.emit(waarom)
	return waarom == ""


func _pak_auto(a: Auto) -> void:
	var b := Bak.new()
	b.auto = a
	b.hoog = _hoog(a)
	b.vandaan = a.pos
	b.laag = Gebouwen.Laag.new()
	b.laag.maat = Vector2(a.lengte, a.breedte)
	b.laag.pos = a.pos
	b.laag.hoek = a.hoek
	b.laag.bodem = a.hoogte
	b.laag.top = a.hoogte + b.hoog
	var chauffeur := _spel.verkeer.van(a)
	_spel._glijders.erase(a)
	_spel.boeren.gestolen(a)
	if chauffeur:
		_spel.verkeer.stap_uit(chauffeur)
	for w in _spel.politie.wagens:                     # de agent blijft verbaasd achter
		if w.auto == a and w.agent == null:
			w.agent = _spel.voetgangers.agent(a)
			w.agent.zeg("Hé! Mijn auto!")
			break
	_spel.politie.gestolen(a)
	vast = b
	_naast = a.pos - plek()
	_scheef = angle_difference(_spel.auto.hoek, a.hoek)
	beweegt.append(b)
	_zet_auto(b)
	_spel.geluid.emit("klap", plek(), 0.5)
	_spel.melding.emit("Klak! Je hebt een %s. G = loslaten" % a.naam())
	if not a.van_speler:
		a.van_speler = true
		_spel.politie.misdaad(1.5 if a.soort == Auto.Soort.POLITIE else 1.0 if chauffeur else 0.6)


## De echte auto hangt waar zijn Bak hangt.
func _zet_auto(b: Bak) -> void:
	var a := b.auto
	if a == null:
		return
	a.pos = b.laag.pos
	a.hoek = wrapf(b.laag.hoek, -PI, PI)
	a.hoogte = b.laag.bodem
	a.in_lucht = true
	a.snelheid = 0.0
	a.zijslip = 0.0
	a.glij = Vector2.ZERO
	a.glij_draai = 0.0
	_spel.wagenpark.verplaatst(a)


## De auto staat weer op zijn wielen. Van heel hoog: kapot, en dan vliegt hij in brand.
func _auto_neer(b: Bak) -> void:
	var a := b.auto
	beweegt.erase(b)
	_zet_auto(b)
	a.in_lucht = false
	a.vz = 0.0
	var v := -b.vz
	if v > AUTO_VAL:
		a.schade = minf(Auto.KAPOT, a.schade + (v - AUTO_VAL) * AUTO_DEUK)
	if Eilanden.is_lava(a.pos, a.hoogte):
		a.schade = Auto.KAPOT
	if a.is_kapot() and not a.wrak and Ontploffing.kan(a) and not _spel.knal.lonten.has(a):
		_spel.knal.steek_aan(a)
		_spel.melding.emit("KRAK! Hij staat in brand. Wegwezen!")


## Uit het water gevist. Een auto van jezelf (Bezit) komt terug waar hij stond, een andere is weg.
func _auto_uit_zee(b: Bak) -> void:
	var a := b.auto
	beweegt.erase(b)
	a.in_lucht = false
	if not _spel.bezit.voertuigen.has(a):
		_spel.wagenpark.verwijder(a)
		_spel.zichtbaar.erase(a)
		return
	a.pos = b.vandaan
	a.hoogte = _spel.terrein.bereken(a.pos.x, a.pos.y)
	a.vz = 0.0
	_spel.wagenpark.verplaatst(a)
	_spel.melding.emit("De Wegenwacht heeft je %s opgevist en teruggezet" % a.naam())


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
	if b.trein:
		kraan.laat_los()
		return
	_net = b
	_net_auto = b.auto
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
			m.zeg(["Pas op, daar boven!", "Het regent auto's!" if b.auto else "Een vliegende container?!"][randi() % 2])


func _tik_val(b: Bak, dt: float) -> void:
	var l := b.laag
	if b.zinkt > 0.0:
		b.zinkt -= dt
		l.bodem -= 1.1 * dt
		l.top = l.bodem + b.hoog
		_zet_auto(b)
		if b.zinkt <= 0.0:
			b.zinkt = 0.0
			if b.auto:
				_auto_uit_zee(b)
			else:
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
			if b.auto:
				_spel.knal.lonten.erase(b.auto)            # het vuur is in elk geval uit
			_spel.geluid.emit("plons", l.pos, 1.0)
			_spel.melding.emit("Plons! Dat was de %s" % b.auto.naam() if b.auto else "Plons! De havenmeester vist hem wel weer op")
			return
		l.bodem = vloer
		if b.auto:
			_auto_neer(b)
		else:
			_zet_vast(b)
		_spel.geluid.emit("klap", l.pos, clampf(-b.vz / 14.0, 0.3, 1.0))
		_plet(l, b.auto)
		b.vz = 0.0
		l.top = l.bodem + b.hoog
		return
	l.top = l.bodem + b.hoog
	_zet_auto(b)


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
func _plet(l: Gebouwen.Laag, zelf: Auto = null) -> void:
	_plet_mensen(l)
	for a in _spel.wagenpark.rond(l.pos, 11.0):
		if a == _spel.auto or a == zelf or is_nan(a.hoogte) or a.hoogte < l.bodem - 1.5 or a.hoogte > l.top:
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
	_net_auto = null
	kabel = 0.0
	slinger = Vector2.ZERO
	_slinger_v = Vector2.ZERO
	beweegt.clear()
	kraan.herstel(true)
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
