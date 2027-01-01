class_name Binnen
extends RefCounted
## Naar binnen: elke winkel, elk huis, het ziekenhuis en de vertrekhal is een kamer waar je in rondloopt.
## Een kamer heeft eigen meters: het midden is (0, 0) en de deur zit onderaan (+y). Zolang je binnen bent staat
## de straat stil: `Spel.speler` wacht voor de deur, en `loper` is het poppetje dat in de kamer loopt.
## Hoe een kamer eruitziet staat in de functies _maak_...() onderaan.

signal veranderd                    ## een andere kamer, of dezelfde met andere spullen: de weergaven bouwen opnieuw

const HOOG := 3.2                   ## van de muren
const DEUR := 1.6                   ## breed
const BIJ := 1.5                    ## zo dicht moet je bij een punt staan om er iets te doen
const ZORG := 65                    ## Zuster Pleister maakt je beter (€)

## Een blok of een ton: meubels, balies, kleden...
class Ding:
	var pos: Vector2
	var maat: Vector2
	var bodem := 0.0
	var top := 1.0
	var kleur: Color
	var rond := false
	var hoek := 0.0
	var botst := true
	var muur := false               ## een tussenmuur tot het plafond: de camera blijft ervoor

class Mens:
	var pop: Poppetje
	var ligt := false               ## pos = zijn midden, het hoofd ligt aan de kant waar hij niet heen kijkt
	var rent := false               ## op de loopband
	var regels: Array = []          ## wat hij zegt als je langskomt
	var roep := ""
	var roep_tijd := 0.0
	var dichtbij := false

class Punt:
	var pos: Vector2
	var tekst: String               ## achter "E = "
	var actie: String               ## "winkel", "zuster", of iets om te zeggen

## Een rolpoort voor een trap of lift: gaat open als je eraan komt, en loop je erdoor, dan gebeurt `actie`.
class Poort:
	var pos: Vector2
	var naar: Vector2               ## de kant van de trap op
	var actie: String
	var open := 0.0                 ## 0 = dicht, 1 = helemaal opgerold

const POORT_BREED := 2.2
const POORT_HOOG := 2.35

class Bord:
	var tekst: String
	var pos: Vector2
	var hoogte := 2.3
	var hoek := PI * 0.5            ## deze kant kijkt hij op
	var groot := 0.35               ## hoogte van de letters (m)
	var kleur := Color.WHITE

class Kamer:
	var fotos: Array = []          ## aan de muur: [recept (Achtbaanrit), plek, hoogte]
	var naam: String
	var uitgang := true            ## false = een verdieping: hier zit geen deur naar buiten
	var uit_bord := "Uit"           ## op de deur naar buiten
	var uit_tekst := "naar buiten"
	var plafond := false
	var poorten: Array[Poort] = []
	var fakkels := false           ## geen ramen, warm licht (Piramide)
	var bol := Vector3.ZERO        ## een rollende rots: x, y en straal (0 = geen)
	var donker := false             ## 's nachts bij iemand thuis
	var maat: Vector2
	var vloer: Color
	var muur: Color
	var dingen: Array[Ding] = []
	var mensen: Array[Mens] = []
	var dieren: Array[Dieren.Dier] = []      ## huisdieren, in kamermeters (Huisdier)
	var punten: Array[Punt] = []
	var borden: Array[Bord] = []
	var autos: Array[Auto] = []     ## in de showroom: `pos`, `hoogte` en `hoek` in kamermeters

var kamer: Kamer                    ## null = je bent buiten
var winkel: Winkels.Winkel          ## null = het ziekenhuis of het bureau
var bureau := false                 ## je bent op het politiebureau
var loper: Poppetje
var _spel: Spel
var _rng := RandomNumberGenerator.new()


func _init(spel: Spel) -> void:
	_spel = spel
	spel.bezit.veranderd.connect(func():
		if kamer and winkel and winkel.soort == Winkels.Soort.HUIS:
			vernieuw())
	spel.team.gewisseld.connect(vernieuw)


# ---------------------------------------------------------------- in en uit

## Door de deur van deze winkel (of null: het ziekenhuis).
func ga(w: Winkels.Winkel, naar_bureau := false) -> void:
	winkel = w
	bureau = naar_bureau
	_spel.meubels.shitea.opnieuw()
	kamer = _maak(w)
	loper = null
	_nieuwe_loper(Vector2(0, kamer.maat.y * 0.5 - 1.1), -PI * 0.5)
	_spel.speler.snelheid = 0.0
	_spel.geluid.emit("deur", _spel.speler.pos, 0.6)
	veranderd.emit()
	_spel.verplaatst.emit()


## Na een knock-out word je naast een bed wakker.
func ga_ziekenhuis() -> void:
	ga(null)
	loper.pos = Vector2(4.4, -2.0)
	loper.hoek = PI


## Het politiebureau in: op bezoek, of rechtstreeks de cel in.
func ga_bureau() -> void:
	ga(null, true)
	if _spel.gevangenis.zit:
		loper.pos = Gevangenis.bureau_cel(_spel.gevangenis.cel)
		loper.hoek = PI * 0.5


## Net van poppetje gewisseld: je staat naast je eigen bed.
func thuis(huis: Winkels.Winkel) -> void:
	ga(huis)
	loper.pos = Vector2(kamer.maat.x * 0.5 - 1.6, -kamer.maat.y * 0.5 + 2.2)
	loper.hoek = PI * 0.75


## Weer naar buiten, met je rug naar de deur. Mag altijd aangeroepen worden.
func uit() -> void:
	_spel.spook.stop()
	if kamer == null:
		return
	var inbraak := _spel.inbraak.binnen()
	var piramide := _spel.piramide.binnen()
	var tempel := _spel.tempel.binnen()
	_spel.meubels.laat_los()
	_spel.meubels.shitea.opnieuw()
	kamer = null
	winkel = null
	if inbraak:
		_spel.inbraak.buiten()
	if piramide:
		_spel.piramide.buiten()
	if tempel:
		_spel.tempel.buiten()
	bureau = false
	loper = null
	var s := _spel.speler
	s.hoek = wrapf(s.hoek + PI, -PI, PI)
	for g in _spel.gebouwen.in_chunk(Vector2i(floori(s.pos.x / Terrein.CHUNK), floori(s.pos.y / Terrein.CHUNK))):
		if g.deur and g.deur.pos.distance_to(s.pos) < 3.0:
			s.hoek = g.deur.naar.angle()
	for ver: float in [1.5, 1.0, 0.5]:              # een paar stappen van de gevel af: dan past de camera erachter
		var p := s.pos + s.vooruit() * ver
		var h := _spel.grond_onder(p, s.hoogte)
		if absf(h - s.hoogte) < 0.4 and not Terrein.is_water(h) and _spel._duw_speler(p, h) == Vector2.ZERO:
			s.pos = p
			s.hoogte = h
			break
	_spel.geluid.emit("deur", s.pos, 0.6)
	_spel.verplaatst.emit()


## Andere kleren, een ander poppetje, of het huis is net gekocht.
func vernieuw() -> void:
	if kamer == null:
		return
	kamer = _maak(winkel)
	_nieuwe_loper(loper.pos, loper.hoek)
	veranderd.emit()


func _nieuwe_loper(p: Vector2, hoek: float) -> void:
	loper = _spel.team.maak(_spel.team.wie)
	loper.zet_uiterlijk(_spel.speler.uiterlijk())
	loper.pos = p
	loper.hoek = hoek


# ---------------------------------------------------------------- rondlopen

func tik(dt: float) -> void:
	var s := loper
	var oud := s.pos
	s.zet_conditie(_spel.speler.conditie)
	var mag := _spel.mag_sturen() and not s.zit
	var rennen := mag and Input.is_action_pressed("turbo")
	var voor := Input.get_axis("loop_achteruit", "loop_vooruit") if mag else 0.0
	var opzij := Input.get_axis("links", "rechts") if mag else 0.0
	if _spel.van_boven:
		s.tik_richting(dt, Vector2(opzij, -voor), rennen)
	else:
		_spel.draai_bij(s, dt, voor)
		s.tik_draaien(dt, voor, opzij, rennen)
	if s.in_lucht:                                 # een sprongetje
		s.vz -= Spel.LUCHT_ZWAARTEKRACHT * dt
		s.hoogte = maxf(0.0, s.hoogte + s.vz * dt)
		s.in_lucht = s.hoogte > 0.0
	s.pos += duw(s.pos)
	s.pos += duw(s.pos)
	if duw(s.pos).length() > 0.05:                 # klem in een hoekje
		s.pos = oud
		s.snelheid = 0.0
	for m in kamer.mensen:
		_tik_mens(m, dt)
	_spel.huisdier.tik_binnen(dt)
	if bureau:
		_spel.gevangenis.tik_bureau(dt)
		if kamer == null:                          # vrijgelaten
			return
		s = loper
	if _spel.inbraak.binnen():
		_spel.inbraak.tik_binnen(dt)
		if kamer == null:                          # gepakt
			return
		s = loper
	if _spel.piramide.binnen():
		_spel.piramide.tik(dt)
		if kamer == null:                          # eruit, met de schat
			return
		s = loper
	if _spel.tempel.binnen():
		_spel.tempel.tik_binnen(dt)
		s = loper
	_spel.meubels.tik(dt)
	if _tik_poorten(dt):                           # op een andere verdieping
		return
	s = loper
	# Door de deur lopen = naar buiten.
	if mag and kamer.uitgang and s.pos.y > kamer.maat.y * 0.5 - 0.6 and absf(s.pos.x) < DEUR * 0.5 and s.snelheid > 0.5 and s.vooruit().y > 0.6:
		uit()


func _tik_poorten(dt: float) -> bool:
	for p in kamer.poorten:
		var weg := loper.pos - p.pos
		var dichtbij := weg.length() < 2.6
		if dichtbij and p.open == 0.0:
			_spel.geluid.emit("deur", _spel.speler.pos, 0.35)
		p.open = move_toward(p.open, 1.0 if dichtbij else 0.0, dt * 2.5)
		if weg.dot(p.naar) > 0.7 and weg.dot(p.naar) < 1.6 and absf(weg.dot(p.naar.orthogonal())) < POORT_BREED * 0.5:
			_spel.meubels.doe(p.actie)
			return true
	return false


func _tik_mens(m: Mens, dt: float) -> void:
	m.roep_tijd -= dt
	if m.roep_tijd <= 0.0:
		m.roep = ""
	if m.rent:
		m.pop.snelheid = m.pop.ren_snelheid
		m.pop.stap += m.pop.ren_snelheid * dt
	var naar := loper.pos - m.pop.pos
	var dichtbij := naar.length() < 3.4
	if dichtbij and not m.dichtbij and not m.regels.is_empty():
		m.roep = m.regels.pick_random()
		m.roep_tijd = 2.5 + m.roep.length() * 0.06
	m.dichtbij = dichtbij or (m.dichtbij and naar.length() < 5.0)
	if dichtbij and not m.pop.zit and not m.ligt and not m.rent and not m.regels.is_empty():
		m.pop.hoek = rotate_toward(m.pop.hoek, naar.angle(), 5.0 * dt)


## Hoeveel moet een poppetje op p verschuiven om vrij te staan van muren, meubels en mensen?
func duw(p: Vector2, zelf: Mens = null) -> Vector2:
	var r := Poppetje.STRAAL
	var half := kamer.maat * 0.5 - Vector2.ONE * r
	var uit_muur := p.clamp(-half, half) - p
	var q := p + uit_muur
	for d in kamer.dingen:
		if d.botst and d.bodem < 1.7:
			q += _uit_ding(q, r, d.pos, d.maat * 0.5, d.hoek, d.rond)
	for d in kamer.poorten:
		if d.open < 0.7:
			q += _uit_ding(q, r, d.pos, Vector2(0.06, POORT_BREED * 0.5), d.naar.angle(), false)
	for a in kamer.autos:
		q += _uit_ding(q, r, a.pos, Vector2(a.lengte, a.breedte) * 0.5, a.hoek, false)
	for m in kamer.mensen:
		if not m.ligt and m != zelf:
			q += _uit_ding(q, r, m.pop.pos, Vector2.ONE * 0.3, 0.0, true)
	return q - p


static func _uit_ding(p: Vector2, r: float, midden: Vector2, half: Vector2, hoek: float, rond: bool) -> Vector2:
	var q := (p - midden).rotated(-hoek)
	if rond:
		var d := q.length()
		if d >= half.x + r:
			return Vector2.ZERO
		return ((q / d if d > 0.001 else Vector2.DOWN) * (half.x + r - d)).rotated(hoek)
	var af := q - q.clamp(-half, half)
	var ver := af.length()
	if ver >= r:
		return Vector2.ZERO
	if ver > 0.001:
		return (af / ver * (r - ver)).rotated(hoek)
	var x := half.x + r - absf(q.x)                # er middenin: langs de kortste kant eruit
	var y := half.y + r - absf(q.y)
	return (Vector2(x * (1.0 if q.x > 0.0 else -1.0), 0) if x < y else Vector2(0, y * (1.0 if q.y > 0.0 else -1.0))).rotated(hoek)


# ---------------------------------------------------------------- iets doen (E)

func bij_deur() -> bool:
	return kamer.uitgang and loper.pos.distance_to(Vector2(0, kamer.maat.y * 0.5)) < 1.7


func punt() -> Punt:
	var beste: Punt = null
	for p in kamer.punten:
		if p.pos.distance_to(loper.pos) < BIJ and (beste == null or p.pos.distance_to(loper.pos) < beste.pos.distance_to(loper.pos)):
			beste = p
	return beste


## Zit je achter de tralies van het bureau?
func in_cel() -> bool:
	return bureau and _spel.gevangenis.zit and not _spel.gevangenis.vlucht


## De regel rechtsonder in beeld.
func hint() -> String:
	if in_cel():
		return "E = borg betalen (%s)" % Winkels.euro(_spel.gevangenis.borg())
	var p := punt()
	if _spel.meubels.hint(p) != "":
		return _spel.meubels.hint(p)
	if p == null and _spel.inbraak.binnen():
		return "E = wegwezen met %s" % Winkels.euro(_spel.inbraak.zak) if bij_deur() else _spel.inbraak.hint_binnen()
	if p == null and _spel.piramide.binnen() and _spel.piramide.zaal == Piramide.Zaal.GANG:
		return _spel.piramide.hint()
	if p == null and not bij_deur() and _spel.huisdier.hint_binnen() != "":
		return _spel.huisdier.hint_binnen()
	return "E = " + p.tekst if p else "E = " + kamer.uit_tekst if bij_deur() else kamer.naam


func doe() -> void:
	if in_cel():
		_spel.gevangenis.betaal_borg()
		return
	var p := punt()
	if _spel.meubels.doe(p.actie if p else ""):
		return
	if p == null:
		if bij_deur():
			uit()
		else:
			_spel.huisdier.doe_binnen()
		return
	if p.actie.begins_with("huisdier:"):
		_spel.huisdier.bij_hokje(p.actie.trim_prefix("huisdier:"))
		return
	if p.actie.begins_with("piramide:"):
		_spel.piramide.doe(p.actie.trim_prefix("piramide:"))
		return
	if p.actie.begins_with("tempel:"):
		_spel.tempel.actie(p.actie.trim_prefix("tempel:"))
		return
	if p.actie.begins_with("buit"):
		_spel.inbraak.pak(int(p.actie.trim_prefix("buit")))
		return
	match p.actie:
		"winkel":
			# Met de politie achter je aan mag je alleen omkleden; dat is bij de deur al bekeken.
			_spel.winkel_in.emit(winkel)
		"zuster":
			_verzorg()
		"dienst":
			_spel.ambulancedienst.begin()
		"politiedienst":
			_spel.politiedienst.begin()
		_:
			_spel.melding.emit(p.actie)
			_spel.geluid.emit("klik", _spel.speler.pos, 0.6)


func _verzorg() -> void:
	if _spel.gezond.leven > Gezondheid.MAX - 1.0:
		_spel.melding.emit("Zuster Pleister: \"Jij mankeert niks. Hup, naar buiten!\"")
		return
	var betaald := _spel.betaal(ZORG)
	_spel.gezond.beter()
	_spel.melding.emit("Zuster Pleister: \"Pleistertje erop, kusje erop, klaar!\"" if betaald else "Zuster Pleister: \"Geen geld? Dan krijg je de pleister met eendjes.\"")


# ---------------------------------------------------------------- bouwstenen

func _blok(p: Vector2, maat: Vector2, top: float, kleur: Color, bodem := 0.0, hoek := 0.0) -> Ding:
	var d := Ding.new()
	d.pos = p
	d.maat = maat
	d.top = top
	d.kleur = kleur
	d.bodem = bodem
	d.hoek = hoek
	kamer.dingen.append(d)
	return d


## Een tussenmuur van de vloer tot het plafond.
func _wand(p: Vector2, maat: Vector2, kleur := Color(0.95, 0.95, 0.92)) -> void:
	_blok(p, maat, HOOG, kleur).muur = true
	_blok(p, maat + Vector2(0.04, 0.04), 0.16, kleur.darkened(0.45)).botst = false


func _ton(p: Vector2, breed: float, top: float, kleur: Color, bodem := 0.0) -> Ding:
	var d := _blok(p, Vector2(breed, breed), top, kleur, bodem)
	d.rond = true
	return d


## Ligt plat op de grond: je loopt eroverheen.
func _kleed(p: Vector2, maat: Vector2, kleur: Color) -> void:
	_blok(p, maat, 0.03, kleur).botst = false


func _plant(p: Vector2) -> void:
	_ton(p, 0.5, 0.5, Color(0.7, 0.4, 0.25))
	_ton(p, 0.9, 1.3, Color(0.2, 0.55, 0.25), 0.5)
	_ton(p, 0.55, 1.7, Color(0.28, 0.66, 0.3), 1.3)


func _stoel(p: Vector2, hoek: float, kleur: Color) -> void:
	_blok(p, Vector2(0.6, 0.6), 0.5, kleur, 0.0, hoek)
	_blok(p - Vector2.from_angle(hoek) * 0.26, Vector2(0.12, 0.6), 1.05, kleur.darkened(0.2), 0.5, hoek)


func _bed(p: Vector2, kleur: Color) -> void:       # het kussen ligt aan de rechterkant (+x)
	_blok(p, Vector2(2.1, 1.1), 0.55, Color(0.9, 0.9, 0.92))
	_blok(p - Vector2(0.4, 0), Vector2(1.32, 1.14), 0.62, kleur, 0.5)
	_blok(p + Vector2(0.75, 0), Vector2(0.45, 0.8), 0.7, Color.WHITE, 0.55)
	_blok(p + Vector2(1.08, 0), Vector2(0.08, 1.15), 0.95, Color(0.5, 0.35, 0.22))


func _mens(p: Vector2, hoek: float, regels: Array, shirt := Color.TRANSPARENT) -> Mens:
	var m := Mens.new()
	m.pop = Poppetje.new()
	m.pop.huid = [Color(0.93, 0.73, 0.58), Color(0.72, 0.5, 0.36), Color(0.5, 0.33, 0.24)][_rng.randi() % 3]
	m.pop.haar = Winkelscherm.HAAR[_rng.randi() % 5][1]
	m.pop.kapsel = _rng.randi() % 4
	m.pop.shirt = shirt if shirt.a > 0.0 else Color.from_hsv(_rng.randf(), 0.6, 0.8)
	m.pop.pos = p
	m.pop.hoek = hoek
	m.regels = regels
	kamer.mensen.append(m)
	return m


func _punt(p: Vector2, tekst: String, actie: String) -> void:
	var q := Punt.new()
	q.pos = p
	q.tekst = tekst
	q.actie = actie
	kamer.punten.append(q)


func _bord(tekst: String, p: Vector2, hoogte := 2.4, groot := 0.35, kleur := Color.WHITE, hoek := PI * 0.5) -> void:
	var b := Bord.new()
	b.tekst = tekst
	b.pos = p
	b.hoogte = hoogte
	b.groot = groot
	b.kleur = kleur
	b.hoek = hoek
	kamer.borden.append(b)


func _auto(soort: Auto.Soort, kleur: Color, p: Vector2, hoek: float, hoogte := 0.0) -> void:
	var a := Auto.new(soort, kleur)
	a.uitvoering = kamer.autos.size()
	a.pos = p
	a.hoek = hoek
	a.hoogte = hoogte
	kamer.autos.append(a)


## Een toonbank met een verkoper erachter; ervoor doet E het winkelscherm open.
func _balie(x: float, y: float, breed: float, kleur: Color, tekst: String, regels: Array, shirt: Color, actie := "winkel") -> void:
	_blok(Vector2(x, y), Vector2(breed, 0.8), 1.05, kleur)
	_blok(Vector2(x, y), Vector2(breed + 0.1, 0.9), 1.12, kleur.lightened(0.3), 1.05)
	_blok(Vector2(x + breed * 0.3, y), Vector2(0.45, 0.4), 1.45, Color(0.2, 0.2, 0.24), 1.12)       # kassa
	_mens(Vector2(x, y - 0.95), PI * 0.5, regels, shirt)
	_punt(Vector2(x, y + 1.1), tekst, actie)


# ---------------------------------------------------------------- de kamers

func _maak(w: Winkels.Winkel) -> Kamer:
	kamer = Kamer.new()
	kamer.naam = w.naam if w else "Politiebureau " + _spel.bureaus.dichtste(_spel.speler.pos).plaats if bureau else "Ziekenhuis"
	_rng.seed = hash(kamer.naam)                 # steeds dezelfde mensen
	if w == null:
		if bureau:
			_maak_bureau()
		else:
			_maak_ziekenhuis()
		_spel.huisdier.in_kamer(kamer, w)
		return kamer
	match w.soort:
		Winkels.Soort.KLEDING: _maak_kleding()
		Winkels.Soort.KAPPER: _maak_kapper()
		Winkels.Soort.SPORTSCHOOL: _maak_sportschool()
		Winkels.Soort.HUIS: _maak_huis(w)
		Winkels.Soort.AUTOZAAK: _maak_autozaak()
		Winkels.Soort.WERKPLAATS: _maak_werkplaats()
		Winkels.Soort.VLIEGZAAK: _maak_vliegzaak()
		Winkels.Soort.BOTENZAAK: _maak_botenzaak()
		Winkels.Soort.TICKETS: _maak_vertrekhal(VerreLanden.van(w.pos))
		Winkels.Soort.GADGETS: _maak_gadgets()
		Winkels.Soort.INBRAAK: _spel.inbraak.richt_in(self, w)
		Winkels.Soort.MEUBELS: _spel.meubels.maak_winkel(self)
		Winkels.Soort.PIRAMIDE: _spel.piramide.richt_in(self)
		Winkels.Soort.TEMPEL: _spel.tempel.richt_in(self)
		Winkels.Soort.ASIEL: _spel.huisdier.maak_asiel(self)
	_spel.huisdier.in_kamer(kamer, w)
	if kamer.uitgang and not kamer.fakkels:
		_bord(w.naam, Vector2(0, -kamer.maat.y * 0.5), 2.7, 0.55)
	return kamer


func _ruimte(maat: Vector2, vloer: Color, muur: Color) -> void:
	kamer.maat = maat
	kamer.vloer = vloer
	kamer.muur = muur


func _maak_kleding() -> void:
	_ruimte(Vector2(14, 10), Color(0.78, 0.66, 0.5), Color(0.92, 0.72, 0.82))
	_balie(0, -3.2, 3.2, Color(0.75, 0.3, 0.55), "passen en kopen", ["Die broek staat je geweldig!", "Passen is gratis, hoor!", "Alles op maat. Welke maat? Ja."], Color(0.85, 0.3, 0.6))
	for x: float in [-4.6, 4.6]:
		for y: float in [-2.6, 0.2, 2.8]:                                # rekken vol shirts
			for i in 7:
				_blok(Vector2(x + (i - 3) * 0.34, y), Vector2(0.26, 0.7), 1.45, Winkelscherm.SHIRT[(i + int(y * 3.0) + 9) % 9][1], 0.5).botst = false
			_blok(Vector2(x, y), Vector2(2.5, 0.08), 1.55, Color(0.5, 0.5, 0.55), 1.47).botst = false
			_blok(Vector2(x, y), Vector2(2.4, 0.5), 0.1, Color(0.5, 0.5, 0.55))
	for x: float in [-1.8, 1.8]:                                         # etalagepoppen
		_ton(Vector2(x, 2.9), 1.1, 0.12, Color(0.95, 0.95, 0.95)).botst = false
		_mens(Vector2(x, 2.9), PI * 0.5, []).pop.hoogte = 0.12
	_mens(Vector2(3.0, -1.2), 0.0, ["Heeft u deze ook in onzichtbaar?", "Ik zoek een trui voor mijn cactus."])


func _maak_kapper() -> void:
	_ruimte(Vector2(11, 9), Color(0.85, 0.87, 0.88), Color(0.45, 0.74, 0.76))
	_balie(-3.2, -2.8, 2.4, Color(0.25, 0.55, 0.6), "knippen en kopen", ["Knippen, kleuren of een hanenkam?", "Er kan altijd nog iets af!"], Color(0.2, 0.6, 0.65))
	for i in 3:
		var x := 0.4 + i * 1.9
		_blok(Vector2(x, -4.3), Vector2(1.2, 0.4), 0.9, Color(0.93, 0.93, 0.95))
		_blok(Vector2(x, -4.44), Vector2(1.1, 0.08), 2.2, Color(0.72, 0.86, 0.95), 1.0)     # spiegel
		_stoel(Vector2(x, -3.0), -PI * 0.5, Color(0.7, 0.15, 0.2))
	var klant := _mens(Vector2(2.3, -1.9), -PI * 0.5, ["Alleen de puntjes, zei ik nog...", "Is dit nou een hanenkam of een ongeluk?"])
	klant.pop.kapsel = 2
	klant.pop.haar = Color(0.98, 0.4, 0.7)
	for i in 9:                                                          # haar op de grond
		_kleed(Vector2(1.4 + _rng.randf() * 3.4, -2.2 + _rng.randf() * 1.6), Vector2(0.3, 0.14), Winkelscherm.HAAR[i % 8][1])
	for i in 3:
		_stoel(Vector2(4.9, 0.4 + i * 1.0), PI, Color(0.2, 0.45, 0.5))
	_plant(Vector2(-4.8, 3.4))


func _maak_sportschool() -> void:
	_ruimte(Vector2(16, 11), Color(0.32, 0.34, 0.38), Color(0.93, 0.68, 0.35))
	_balie(0, -3.8, 2.8, Color(0.25, 0.25, 0.3), "trainen", ["Kom op! Nog honderd!", "Spierpijn is gewoon blij vlees.", "Eerst warm worden, dan pas zweten."], Color(0.9, 0.4, 0.1))
	for i in 3:                                                          # loopbanden
		var y := -2.4 + i * 2.0
		_blok(Vector2(-5.8, y), Vector2(2.2, 1.0), 0.2, Color(0.12, 0.12, 0.14))
		_blok(Vector2(-6.8, y), Vector2(0.1, 0.9), 1.3, Color(0.55, 0.57, 0.62), 0.2)
		if i != 1:
			var m := _mens(Vector2(-5.7, y), PI, ["Hijg... ik ren al... een uur...", "Ben ik er al bijna?"])
			m.rent = true
			m.pop.hoogte = 0.2
	for i in 5:                                                          # halters op een rek
		_blok(Vector2(4.0 + i * 0.8, -4.9), Vector2(0.55, 0.3), 1.0 + 0.04 * i, Color.from_hsv(i * 0.17, 0.7, 0.8), 0.7).botst = false
	_blok(Vector2(5.6, -4.9), Vector2(4.2, 0.6), 0.7, Color(0.4, 0.42, 0.46))
	_kleed(Vector2(4.6, 1.6), Vector2(4.6, 4.0), Color(0.2, 0.45, 0.75))
	_blok(Vector2(4.6, 1.4), Vector2(2.6, 0.12), 0.35, Color(0.7, 0.7, 0.74), 0.25)          # de zware halter
	for x: float in [3.3, 5.9]:
		_blok(Vector2(x, 1.4), Vector2(0.3, 0.9), 0.8, Color(0.1, 0.1, 0.12))
	_punt(Vector2(4.6, 2.2), "halter optillen", "Hnnnnggg... Hij beweegt niet. Hij is ook vastgeschroefd.")
	_ton(Vector2(1.8, -1.6), 0.7, 2.4, Color(0.7, 0.15, 0.12), 0.8)                           # bokszak
	_punt(Vector2(1.8, -0.7), "boksen", "POK! De bokszak slaat terug. Au.")
	_mens(Vector2(6.8, 3.2), PI, ["Ik kom hier alleen voor de spiegel.", "Honderd kilo! Aan koekjes dan."])


## Zes huizen, elk met een eigen inrichting.
func _maak_huis(w: Winkels.Winkel) -> void:
	var b := _spel.bezit
	var mijn := b.van_mij(w)
	var stijl: Array = {
		"flat": [Vector2(9, 8), Color(0.62, 0.6, 0.58), Color(0.8, 0.82, 0.7), Color(0.4, 0.5, 0.7)],
		"rijtjeshuis": [Vector2(11, 9), Color(0.7, 0.5, 0.32), Color(0.95, 0.88, 0.7), Color(0.75, 0.35, 0.25)],
		"villa": [Vector2(18, 13), Color(0.93, 0.92, 0.9), Color(0.96, 0.94, 0.88), Color(0.55, 0.2, 0.5)],
		"boerderij": [Vector2(13, 10), Color(0.55, 0.38, 0.24), Color(0.82, 0.66, 0.46), Color(0.7, 0.16, 0.12)],
		"loods": [Vector2(16, 12), Color(0.5, 0.52, 0.54), Color(0.62, 0.4, 0.34), Color(0.95, 0.7, 0.15)],
		"hut": [Vector2(8, 7), Color(0.9, 0.8, 0.55), Color(0.78, 0.62, 0.36), Color(0.2, 0.7, 0.72)]}.get(w.id, [Vector2(11, 9), Color(0.7, 0.5, 0.32), Color(0.95, 0.88, 0.7), Color(0.4, 0.5, 0.7)])
	var maat: Vector2 = stijl[0]
	var stof: Color = stijl[3]
	_ruimte(maat, stijl[1], stijl[2])
	var h := maat * 0.5
	_bed(Vector2(h.x - 1.3, -h.y + 0.8), stof)
	if mijn:
		_punt(Vector2(h.x - 1.4, -h.y + 2.0), "slapen, garage en verhuizen", "winkel")
	# Keukentje linksboven
	_blok(Vector2(-h.x + 1.6, -h.y + 0.4), Vector2(2.0, 0.7), 0.95, Color(0.9, 0.9, 0.88))
	_blok(Vector2(-h.x + 1.6, -h.y + 0.4), Vector2(0.7, 0.5), 1.0, Color(0.15, 0.15, 0.18), 0.95)
	_blok(Vector2(-h.x + 0.35, -h.y + 0.4), Vector2(0.7, 0.8), 1.9, Color(0.8, 0.88, 0.92))
	_punt(Vector2(-h.x + 0.7, -h.y + 1.4), "koelkast open", {"flat": "In de koelkast: een halve citroen en een sok.", "villa": "In de koelkast: kaviaar. En daarachter: frikandellen.",
			"boerderij": "In de koelkast: melk, melk, en... een kip? Tok!", "hut": "In de koelkast: zand. Overal zand."}.get(w.id, "In de koelkast: restjes pizza. Van wanneer? Beter niet vragen."))
	# Bank en tv
	_kleed(Vector2(-h.x + 2.2, h.y - 2.2), Vector2(2.6, 2.2), stof.lightened(0.35))
	_blok(Vector2(-h.x + 3.2, h.y - 2.2), Vector2(0.8, 2.0), 0.5, stof)
	_blok(Vector2(-h.x + 3.6, h.y - 2.2), Vector2(0.25, 2.0), 1.0, stof.darkened(0.15))
	_blok(Vector2(-h.x + 0.35, h.y - 2.2), Vector2(0.5, 1.6), 0.5, Color(0.4, 0.28, 0.18))
	_blok(Vector2(-h.x + 0.3, h.y - 2.2), Vector2(0.1, 1.4), 1.4, Color(0.1, 0.12, 0.2), 0.55)
	_punt(Vector2(-h.x + 1.4, h.y - 2.2), "tv kijken", ["Op tv: 'Boer zoekt tractor'. Spannend!", "Op tv: het weer. Morgen: ook weer.", "Op tv: een achtervolging. Hé, dat ben jij!"][_rng.randi() % 3])
	match w.id:
		"villa":
			_kleed(Vector2(4.6, 3.0), Vector2(6.4, 4.4), Color(0.8, 0.8, 0.78))
			_blok(Vector2(4.6, 3.0), Vector2(5.4, 3.4), 0.06, Color(0.2, 0.65, 0.9))        # een zwembad in de kamer
			_punt(Vector2(4.6, 0.8), "aan het water voelen", "Brrr! Wie heeft er ijsblokjes in het zwembad gedaan?")
			_ton(Vector2(-1.2, -h.y + 0.9), 0.9, 1.0, Color(0.92, 0.92, 0.9))
			_ton(Vector2(-1.2, -h.y + 0.9), 0.55, 1.75, Color(1.0, 0.8, 0.2), 1.0)          # een gouden kop
			_punt(Vector2(-1.2, -h.y + 2.0), "beeld bekijken", "Een gouden beeld van... een frikandel. Kunst!")
			_plant(Vector2(1.6, -h.y + 0.8))
		"boerderij":
			for q: Vector2 in [Vector2(5.4, 1.2), Vector2(5.4, 2.6), Vector2(4.2, 2.7)]:
				_blok(q, Vector2(1.1, 1.1), 0.8, Color(0.9, 0.76, 0.35))
			_punt(Vector2(4.0, 1.5), "in het hooi zoeken", "Je vindt een speld. Nu nog een hooiberg... o wacht.")
		"loods":
			_auto(Auto.Soort.SPORT, Color(0.2, 0.75, 0.4), Vector2(4.2, 2.2), 0.4)
			_punt(Vector2(1.4, 1.2), "motor bekijken", "Hij doet het niet. Hij is wel heel mooi.")
			_ton(Vector2(1.0, -h.y + 0.9), 0.8, 1.0, Color(0.2, 0.4, 0.7))
		"hut":
			_blok(Vector2(1.8, h.y - 0.5), Vector2(0.5, 0.15), 2.1, Color(0.95, 0.45, 0.4))  # surfplank
		_:
			_ton(Vector2(1.3, 0.4), 1.3, 0.75, Color(0.62, 0.42, 0.25))
			_stoel(Vector2(2.4, 0.4), PI, Color(0.5, 0.33, 0.2))
	_plant(Vector2(h.x - 0.6, h.y - 0.6))
	_spel.meubels.richt_huis_in(self, w)
	if mijn:
		_spel.huisdier.richt_huis_in(self)
		var fotos := _spel.achtrit.fotos
		for i in fotos.size():
			kamer.fotos.append([fotos[i], Vector2((i - (fotos.size() - 1) * 0.5) * 1.05, -h.y), 1.72])
		return
	if b.verkocht(w):                                                    # een teamgenoot is thuis
		var wie: String = b.huizen[w.id]
		var m := _mens(Vector2(0.4, -1.4), PI * 0.5, ["Hé, gezellig! Koffie?", "Voeten vegen, hè!", "Doe alsof je thuis bent. Maar niet te veel."])
		m.pop = _spel.team.maak(wie)
		m.pop.pos = Vector2(0.4, -1.4)
		m.pop.hoek = PI * 0.5
		_punt(Vector2(0.4, -0.2), "kletsen met %s" % _spel.team.naam(wie), "winkel")
		return
	_mens(Vector2(0.4, -1.4), PI * 0.5, ["Ruim! Licht! En maar een klein beetje muizen.", "Een droomhuis. Vooral als je slaapt.", "De buren zijn heel rustig. Tot nu toe."], Color(0.15, 0.2, 0.4))
	_punt(Vector2(0.4, -0.2), "praten met de makelaar (%s)" % Winkels.euro(w.prijs), "winkel")
	_bord("TE KOOP", Vector2(0, -h.y), 1.9, 0.5, Color(1.0, 0.45, 0.3))


func _maak_autozaak() -> void:
	_ruimte(Vector2(22, 14), Color(0.88, 0.89, 0.9), Color(0.82, 0.3, 0.26))
	_balie(0, -5.2, 3.6, Color(0.5, 0.12, 0.1), "auto's bekijken en kopen", ["Van een oud dametje geweest. Ze reed 200.", "Deze auto rijdt zuinig. Vooral bergaf.", "Het stuur zit er gratis bij!"], Color(0.8, 0.2, 0.15))
	_auto(Auto.Soort.SPORT, Color(0.95, 0.5, 0.1), Vector2(-7.0, -1.2), 0.6)
	_auto(Auto.Soort.GEWOON, Color(0.45, 0.75, 0.9), Vector2(7.0, -1.2), PI - 0.6)
	_auto(Auto.Soort.BUGGY, Color(0.2, 0.65, 0.35), Vector2(-7.0, 4.0), 0.0)
	_auto(Auto.Soort.SCOOTER, Color(0.98, 0.45, 0.72), Vector2(5.6, 4.0), PI * 0.5)
	_auto(Auto.Soort.FIETS, Color(0.15, 0.3, 0.75), Vector2(7.6, 4.0), PI * 0.5)
	for x: float in [-7.0, 7.0]:
		_kleed(Vector2(x, -1.2), Vector2(6.4, 5.4), Color(0.3, 0.3, 0.34))
	_mens(Vector2(3.0, 0.6), 0.0, ["Zit er ook een bank in? Voor thuis?", "Ik kijk alleen. Al drie weken."])
	_plant(Vector2(-10.2, -6.2))
	_plant(Vector2(10.2, -6.2))


func _maak_werkplaats() -> void:
	_ruimte(Vector2(15, 11), Color(0.45, 0.46, 0.48), Color(0.72, 0.7, 0.64))
	_balie(-3.6, -3.4, 2.6, Color(0.8, 0.45, 0.1), "sleutelen", ["Hij maakt een raar geluid? Radio harder!", "Schroefje over. Zal wel niks zijn.", "Dat wordt duur. Grapje! Of toch niet."], Color(0.2, 0.35, 0.65))
	for x: float in [2.6, 5.4]:                                          # de brug
		_blok(Vector2(x, -1.6), Vector2(0.4, 0.4), 2.6, Color(0.85, 0.7, 0.1))
	_blok(Vector2(4.0, -1.6), Vector2(2.8, 0.3), 1.25, Color(0.85, 0.7, 0.1), 1.1)
	_auto(Auto.Soort.TAXI, Color(1.0, 0.78, 0.05), Vector2(4.0, -1.6), PI * 0.5, 1.25)
	_mens(Vector2(1.6, -0.2), 0.0, ["Geef eens een sleutel twaalf. Nee, die is dertien.", "Sleutel is weg. Zoon ook."], Color(0.2, 0.35, 0.65))
	for q: Vector2 in [Vector2(-6.8, 1.0), Vector2(-6.8, 2.0), Vector2(-5.8, 1.5)]:         # stapels banden
		for i in 3:
			_ton(q, 0.8 - 0.05 * (i % 2), 0.28 * (i + 1), Color(0.1, 0.1, 0.12) if i % 2 == 0 else Color(0.17, 0.17, 0.19), 0.28 * i)
	_blok(Vector2(0.6, -5.0), Vector2(2.2, 0.7), 1.1, Color(0.75, 0.15, 0.12))               # gereedschapskist
	_kleed(Vector2(3.2, 2.6), Vector2(1.5, 1.1), Color(0.12, 0.11, 0.13))                    # olievlek
	_punt(Vector2(0.6, -4.0), "gereedschap bekijken", "Alles hangt op kleur. Alles is oranje van het roest.")


func _maak_vliegzaak() -> void:
	_ruimte(Vector2(20, 14), Color(0.7, 0.76, 0.8), Color(0.3, 0.6, 0.7))
	_balie(-5.0, -4.8, 3.2, Color(0.1, 0.4, 0.5), "vliegtuigen en heli's bekijken", ["Omhoog gaat vanzelf. Omlaag helemaal!", "De vleugels zitten er altijd bij in.", "Bij Wim vlieg je er niet in. Of wel."], Color(0.1, 0.45, 0.55))
	_kleed(Vector2(4.2, 0.4), Vector2(9.0, 7.0), Color(0.3, 0.33, 0.38))
	_auto(Auto.Soort.HELI, Color(0.95, 0.5, 0.1), Vector2(4.2, 0.4), 2.7)
	_ton(Vector2(-7.6, 1.8), 1.0, 0.8, Color(0.92, 0.92, 0.9))
	_blok(Vector2(-7.6, 1.8), Vector2(1.6, 0.2), 1.1, Color(0.8, 0.2, 0.2), 0.95).botst = false          # modelvliegtuigje
	_blok(Vector2(-7.6, 1.8), Vector2(0.3, 1.8), 1.08, Color(0.9, 0.9, 0.92), 1.0).botst = false
	_punt(Vector2(-7.6, 3.0), "modelvliegtuig bekijken", "Schaal 1 op 10. De piloot is een mier.")
	_mens(Vector2(-1.4, 1.6), 0.0, ["Past hij in een rijtjeshuis?", "Mag ik even toeteren?"])


func _maak_botenzaak() -> void:
	_ruimte(Vector2(17, 12), Color(0.55, 0.42, 0.28), Color(0.4, 0.6, 0.78))
	_balie(-4.0, -3.8, 3.0, Color(0.12, 0.28, 0.5), "boten bekijken", ["Hij drijft. Dat is het belangrijkste.", "Een gat? Dat is een zwembad met uitzicht.", "Ahoi, landrot!"], Color(0.12, 0.28, 0.5))
	for x: float in [1.6, 5.4]:
		_blok(Vector2(x, -1.0), Vector2(0.4, 2.4), 0.6, Color(0.42, 0.3, 0.18))
	_auto(Auto.Soort.BOOT, Color(0.85, 0.15, 0.15), Vector2(3.6, -1.0), 0.0, 0.8)
	for i in 3:
		_ton(Vector2(-7.4 + i * 1.1, 4.6), 0.8, 1.0, [Color(0.75, 0.3, 0.2), Color(0.25, 0.5, 0.35), Color(0.8, 0.65, 0.2)][i])
	_punt(Vector2(-6.3, 3.6), "in de ton kijken", "Vis. Het is altijd vis.")
	_blok(Vector2(7.6, 3.6), Vector2(0.6, 2.4), 0.7, Color(0.7, 0.55, 0.35))
	_mens(Vector2(2.8, 2.4), -PI * 0.5, ["Ik word al zeeziek van kijken.", "Kan hij ook op de snelweg?"])


## Thuis een grote hal, in de verre landen een kleintje.
func _maak_vertrekhal(land: int) -> void:
	var thuis := land == VerreLanden.Land.THUIS
	_ruimte(Vector2(26, 15) if thuis else Vector2(17, 11), Color(0.8, 0.82, 0.85), [Color(0.55, 0.72, 0.82), Color(0.7, 0.84, 0.95), Color(0.92, 0.76, 0.5)][land])
	var h := kamer.maat * 0.5
	var regels := ["Goedemorgen! Raam, gangpad of vleugel?", "Uw koffer mag mee. U ook, meestal.", "Beenruimte kost extra. Benen niet."]
	_balie(-3.4, -h.y + 2.4, 2.8, Color(0.1, 0.4, 0.5), "ticket boeken", regels, Color(0.1, 0.45, 0.55))
	if thuis:
		_balie(-7.6, -h.y + 2.4, 2.8, Color(0.1, 0.4, 0.5), "ticket boeken", ["Ook hier kunt u in de rij staan!", "Volgende! O, dat bent u."], Color(0.1, 0.45, 0.55))
	# Het vertrekbord
	var regel := "VERTREK\n"
	for ander in VerreLanden.NAMEN.size():
		if ander != land:
			regel += "%02d:%02d  %s  %s\n" % [_rng.randi_range(6, 22), _rng.randi_range(0, 5) * 10, VerreLanden.NAMEN[ander] if ander > 0 else "Naar huis", ["op tijd", "bijna op tijd", "piloot zoek"][_rng.randi() % 3]]
	_blok(Vector2(h.x * 0.5, -h.y + 0.08), Vector2(6.0, 0.14), 2.75, Color(0.06, 0.07, 0.1), 1.2).botst = false
	_bord(regel.strip_edges(), Vector2(h.x * 0.5, -h.y + 0.17), 1.98, 0.3, Color(1.0, 0.82, 0.2))
	# De gate: een poortje in de rechtermuur
	for y: float in [-0.9, 0.9]:
		_blok(Vector2(h.x - 1.2, y), Vector2(0.5, 0.25), 2.2, Color(0.85, 0.86, 0.88))
	_blok(Vector2(h.x - 1.2, 0), Vector2(0.5, 2.05), 2.45, Color(0.85, 0.86, 0.88), 2.2)
	_blok(Vector2(h.x - 0.06, 0), Vector2(0.1, 1.5), 2.2, Color(0.2, 0.35, 0.5))
	_bord("GATE 1", Vector2(h.x, 0), 2.6, 0.4, Color(1.0, 0.85, 0.2), PI)
	_punt(Vector2(h.x - 2.0, 0), "door de gate", "PIEP PIEP! Eerst een ticket boeken aan de balie.")
	_mens(Vector2(h.x - 1.4, -1.9), PI, ["Schoenen uit! Riem af! Grapje.", "Zit er een kaas in uw tas? Ik ruik kaas."], Color(0.15, 0.2, 0.35))
	# Bagageband met koffers
	_blok(Vector2(-h.x + 1.1, 1.0), Vector2(1.4, h.y + 2.0), 0.5, Color(0.16, 0.16, 0.19))
	for i in 4:
		_blok(Vector2(-h.x + 1.1, 1.0 + (i - 1.5) * 1.8), Vector2(0.75, 1.05), 1.0, Color.from_hsv(i * 0.23 + 0.05, 0.65, 0.75), 0.5, 0.2 * (i % 2))
	_punt(Vector2(-h.x + 2.4, 1.0), "koffer pakken", "Dat is niet jouw koffer. Er zit een pinguin in.")
	# Bankjes met wachtende mensen
	for rij in 2 if thuis else 1:
		for i in 5:
			_stoel(Vector2(0.6 + i * 0.95, 1.2 + rij * 2.6), PI * 0.5, Color(0.2, 0.35, 0.55))
	_mens(Vector2(-2.6, 2.6), 0.0, ["Mijn vlucht is vertraagd. Sinds dinsdag.", "Ik ga nooit weg. Ik kom voor de bankjes."])
	if thuis:
		_mens(Vector2(6.6, -2.6), -PI * 0.5, ["Brrrland of Zandbak? Ik heb al mijn sokken bij me.", "Is dit de rij voor de wc?"])
		_mens(Vector2(-5.6, -1.4), -PI * 0.5, ["Ik stond hier eerst, hoor!", "Twee kaartjes: een voor mij, een voor mijn cactus."])
	_plant(Vector2(h.x - 0.8, h.y - 0.8))
	_plant(Vector2(0, -h.y + 0.8))


func _maak_gadgets() -> void:
	_ruimte(Vector2(12, 10), Color(0.3, 0.28, 0.36), Color(0.52, 0.32, 0.72))
	_balie(0, -3.2, 3.0, Color(0.95, 0.75, 0.15), "gadgets bekijken", ["Alles getest! Op mijn buurman.", "Boem? Nee hoor. Bijna nooit.", "Handleiding? Die is ontploft."], Color(0.3, 0.85, 0.5))
	kamer.mensen[-1].pop.kapsel = 3
	kamer.mensen[-1].pop.haar = Color(0.95, 0.95, 0.98)
	for x: float in [-5.5, 5.5]:                                         # kasten vol rommel
		_blok(Vector2(x, -0.6), Vector2(0.8, 5.4), 0.4, Color(0.4, 0.3, 0.22))
		_blok(Vector2(x, -0.6), Vector2(0.8, 5.4), 1.3, Color(0.4, 0.3, 0.22), 1.2).botst = false
		for i in 12:
			_blok(Vector2(x, -2.9 + (i % 6) * 0.92), Vector2(0.45, 0.5), (0.8 if i < 6 else 1.7) + _rng.randf() * 0.25, Color.from_hsv(_rng.randf(), 0.7, 0.9), 0.4 if i < 6 else 1.3).botst = false
	_ton(Vector2(3.0, 2.2), 0.9, 2.0, Color(0.9, 0.9, 0.93), 0.3)                             # een raket
	_ton(Vector2(3.0, 2.2), 0.6, 2.5, Color(0.85, 0.2, 0.2), 2.0)
	_ton(Vector2(3.0, 2.2), 1.3, 0.3, Color(0.3, 0.3, 0.34))
	_punt(Vector2(2.0, 2.2), "op de rode knop drukken", "3... 2... 1... pffft. Batterijen niet inbegrepen.")
	_ton(Vector2(-2.6, 2.0), 0.8, 0.9, Color(0.5, 0.5, 0.55))
	_ton(Vector2(-2.6, 2.0), 0.6, 1.35, Color(0.4, 1.0, 0.5), 0.9)                            # borrelend spul
	_punt(Vector2(-2.6, 3.0), "aan het groene spul ruiken", "Mmm, appel. En een beetje sok.")


## Hoe het er per bureau uitziet (Politiebureaus.Stijl) en wat de baas zegt.
const BUREAUS := {
	Politiebureaus.Stijl.STAD: {"vloer": Color(0.62, 0.64, 0.66), "muur": Color(0.55, 0.66, 0.8), "tralies": Color(0.24, 0.26, 0.3), "balie": Color(0.25, 0.35, 0.6), "jas": Color(0.12, 0.2, 0.42), "haar": Color(0.35, 0.2, 0.1), "kapsel": 0, "extra": "baard",
		"poster": "GEZOCHT\nTurbo Tim\n(snel)", "aangifte": ["Uw kat zit in de boom? Dan is hij dus niet weg.", "Gestolen fiets? Welke kleur? Dan rijd ik er misschien op."],
		"zeg": ["Goedemiddag! Komt u iets aangeven?", "Wie heeft mijn donut opgegeten? WIE?", "Ik hou jou in de gaten. Met mijn snor.", "Ik zoek nog een agent. Kun jij hard rennen?"]},
	Politiebureaus.Stijl.PET: {"vloer": Color(0.72, 0.56, 0.38), "muur": Color(0.9, 0.86, 0.72), "tralies": Color(0.35, 0.3, 0.25), "balie": Color(0.55, 0.36, 0.2), "jas": Color(0.15, 0.25, 0.6), "haar": Color(0.75, 0.55, 0.25), "kapsel": 1, "extra": "",
		"poster": "GEZOCHT\nMijn pet\n(blauw)", "aangifte": ["De buurman maakt lawaai? Ik BEN de buurman.", "Uw heg is gestolen? Heel de heg?"],
		"zeg": ["Zie je die pet op het dak? Die is van mijn moeder.", "Hier gebeurt nooit iets. Heerlijk. Doe jij dat even zo laten?", "Ik ruik koekjes. Nummer 14 bakt weer."]},
	Politiebureaus.Stijl.VILLA: {"vloer": Color(0.93, 0.9, 0.88), "muur": Color(0.86, 0.62, 0.7), "tralies": Color(0.85, 0.66, 0.2), "balie": Color(0.95, 0.93, 0.9), "jas": Color(0.55, 0.15, 0.4), "haar": Color(0.85, 0.85, 0.85), "kapsel": 2, "extra": "",
		"poster": "GEZOCHT\nGoede smaak\n(zeldzaam)", "aangifte": ["Uw butler is zoek? Heeft u onder het zilver gekeken?", "Een gewone fiets? Die nemen wij hier niet in behandeling."],
		"zeg": ["Voeten vegen. Beide.", "Onze tralies zijn verguld. Niet likken, dat deed de vorige.", "De gevangenen krijgen hier kaviaar. Ze smeken om water en brood."]},
	Politiebureaus.Stijl.HAVEN: {"vloer": Color(0.42, 0.45, 0.47), "muur": Color(0.3, 0.5, 0.56), "tralies": Color(0.55, 0.3, 0.18), "balie": Color(0.8, 0.45, 0.15), "jas": Color(0.1, 0.3, 0.38), "haar": Color(0.2, 0.2, 0.22), "kapsel": 3, "extra": "baard",
		"poster": "GEZOCHT\nContainer 7\n(vol garnalen)", "aangifte": ["Uw boot is gezonken? Dan weten we waar hij is: beneden.", "Smokkelwaar? Waar? Ik bedoel: hoeveel?"],
		"zeg": ["Ahoy! Handen boven water!", "Die geur? Bewijsstuk 12. Een kabeljauw. Uit april.", "De laatste die ontsnapte, zwom de verkeerde kant op. Hij stuurt nog kaartjes."]},
	Politiebureaus.Stijl.WESTERN: {"vloer": Color(0.5, 0.35, 0.22), "muur": Color(0.66, 0.48, 0.3), "tralies": Color(0.2, 0.2, 0.2), "balie": Color(0.42, 0.27, 0.15), "jas": Color(0.6, 0.45, 0.25), "haar": Color(0.6, 0.6, 0.6), "kapsel": 0, "extra": "baard",
		"poster": "WANTED\nEen koe\n(Bertha)", "aangifte": ["Paard kwijt? Kijk eens onder je. Je zit erop.", "Dit dorp is te klein voor ons allebei. Schuif even op."],
		"zeg": ["Howdy. Dat betekent: ga zitten.", "Ik ben de snelste van Niksveld. Er woont verder niemand.", "Vroeger had ik een hulpsheriff. Hij was een koe. Hij was beter dan ik."]},
	Politiebureaus.Stijl.STRAND: {"vloer": Color(0.9, 0.8, 0.55), "muur": Color(0.5, 0.82, 0.88), "tralies": Color(0.75, 0.6, 0.3), "balie": Color(0.95, 0.75, 0.25), "jas": Color(0.95, 0.4, 0.3), "haar": Color(0.95, 0.85, 0.4), "kapsel": 1, "extra": "",
		"poster": "GEZOCHT\nEen aap\n(gooit noten)", "aangifte": ["Zandkasteel vernield? De zee is al drie keer verhoord.", "Je slipper is weg? Neem een nummer. Dit is nummer 412."],
		"zeg": ["Relax, je bent gearresteerd.", "De tralies zijn van bamboe. Niet op kauwen, panda's doen dat.", "Insmeren in de cel is verplicht. Vraag maar aan de kreeft. Dat was Henk."]},
	Politiebureaus.Stijl.SNEEUW: {"vloer": Color(0.8, 0.9, 0.96), "muur": Color(0.7, 0.85, 0.95), "tralies": Color(0.55, 0.75, 0.9), "balie": Color(0.6, 0.8, 0.92), "jas": Color(0.2, 0.35, 0.55), "haar": Color(0.9, 0.9, 0.92), "kapsel": 2, "extra": "baard",
		"poster": "GEZOCHT\nWarmte\n(wie dan ook)", "aangifte": ["Bevroren tong aan een lantaarnpaal? Zeg eens AAA.", "Uw sneeuwpop is weg? Het was lente. Ik heb de lente laten gaan."],
		"zeg": ["Bbbb... blijf st-staan!", "De verwarming? Die zit in cel 2. Voor diefstal.", "Hier krijgt iedereen k-koude voeten van. De vorige liet ze hier."]},
	Politiebureaus.Stijl.WOESTIJN: {"vloer": Color(0.85, 0.7, 0.45), "muur": Color(0.93, 0.78, 0.55), "tralies": Color(0.45, 0.3, 0.15), "balie": Color(0.7, 0.35, 0.2), "jas": Color(0.92, 0.88, 0.75), "haar": Color(0.15, 0.1, 0.08), "kapsel": 3, "extra": "baard",
		"poster": "GEZOCHT\nWater\n(beloning: dorst)", "aangifte": ["Zand gestolen? Hoeveel had u er geteld?", "Een kameel spuugde op u? Welke hand gaf u hem?"],
		"zeg": ["Welkom. Er is thee. Er was thee.", "Ontsnappen mag. Naar links is zand. Naar rechts ook.", "Die botten daar? Die wachtte op zijn advocaat."]}}


## Wat er alleen op dit bureau staat.
func _bureau_extra(stijl: int) -> void:
	var goud := Color(0.95, 0.75, 0.2)
	match stijl:
		Politiebureaus.Stijl.PET:                                      # kapstok met petten en een klok
			_ton(Vector2(-7.0, 4.6), 0.12, 1.9, Color(0.4, 0.26, 0.15))
			for i in 3:
				_ton(Vector2(-7.0, 4.6) + Vector2.from_angle(i * TAU / 3.0) * 0.3, 0.45, 1.5 + i * 0.2, Color(0.15, 0.25, 0.65), 1.32 + i * 0.2).botst = false
			_blok(Vector2(0.6, 1.8), Vector2(3.2, 2.0), 0.03, Color(0.65, 0.25, 0.25)).botst = false
		Politiebureaus.Stijl.VILLA:                                    # rood kleed en gouden beeld
			_blok(Vector2(0, 2.4), Vector2(1.8, 5.8), 0.03, Color(0.7, 0.1, 0.18)).botst = false
			_ton(Vector2(-2.6, 2.0), 0.9, 0.9, Color(0.95, 0.95, 0.93))
			_ton(Vector2(-2.6, 2.0), 0.45, 1.9, goud, 0.9)
			_ton(Vector2(-2.6, 2.0), 0.6, 2.3, goud, 1.9)
			_punt(Vector2(-2.6, 3.2), "beeld bekijken", "\"Commissaris Chic, door Commissaris Chic.\" Het beeld knippert.")
		Politiebureaus.Stijl.HAVEN:                                    # een net met een vis en een patrouilleboot-stuur
			_blok(Vector2(-2.4, 1.6), Vector2(1.6, 1.0), 0.8, Color(0.5, 0.38, 0.24))
			for i in 3:
				_blok(Vector2(-2.9 + i * 0.5, 1.6), Vector2(0.25, 0.8), 0.95, Color(0.6, 0.7, 0.78), 0.8, 0.2 * i - 0.2).botst = false
			_punt(Vector2(-2.4, 2.8), "bewijsstuk 12 ruiken", "Je ruikt aan bewijsstuk 12. Bewijsstuk 12 ruikt terug.")
			_ton(Vector2(1.4, 4.6), 0.8, 1.0, Color(0.85, 0.2, 0.15))
		Politiebureaus.Stijl.WESTERN:                                  # hooi, een ton en een hulpsheriff
			_blok(Vector2(-2.4, 1.8), Vector2(1.5, 1.0), 0.9, Color(0.9, 0.76, 0.35))
			_ton(Vector2(1.6, 4.4), 0.8, 1.1, Color(0.5, 0.33, 0.18))
			_blok(Vector2(-2.4, 1.8), Vector2(1.0, 0.55), 1.5, Color(0.95, 0.95, 0.92), 0.9)
			_blok(Vector2(-1.8, 1.8), Vector2(0.4, 0.4), 1.85, Color(0.3, 0.22, 0.18), 1.35)
			_punt(Vector2(-2.4, 3.0), "hulpsheriff Bertha groeten", "\"Boe.\" Dat betekent: legitimatie, alstublieft.")
		Politiebureaus.Stijl.STRAND:                                   # opblaaskrokodil, strandbal en een ligstoel
			_blok(Vector2(-2.2, 2.0), Vector2(2.4, 0.7), 0.4, Color(0.25, 0.7, 0.3))
			_blok(Vector2(-0.8, 2.0), Vector2(0.7, 0.5), 0.6, Color(0.3, 0.78, 0.35), 0.15)
			_ton(Vector2(1.6, 4.4), 0.8, 0.8, Color(0.95, 0.35, 0.3))
			_punt(Vector2(-2.2, 3.2), "krokodil aaien", "Pfffft. Hij liep leeg. Dat is mishandeling van een agent.")
		Politiebureaus.Stijl.SNEEUW:                                   # pinguïn in de wacht en een wak in de vloer
			_ton(Vector2(-2.4, 2.0), 1.6, 0.05, Color(0.1, 0.3, 0.5)).botst = false
			_ton(Vector2(-3.6, 2.4), 0.55, 0.9, Color(0.1, 0.1, 0.13))
			_blok(Vector2(-3.36, 2.4), Vector2(0.12, 0.35), 0.7, Color(0.95, 0.95, 0.95), 0.15)
			_blok(Vector2(-3.25, 2.4), Vector2(0.22, 0.12), 0.8, Color(0.95, 0.6, 0.1), 0.7)
			_punt(Vector2(-2.4, 3.4), "in het wak kijken", "Er zwemt iemand in boeien voorbij. Hij zwaait. Met allebei zijn handen.")
		Politiebureaus.Stijl.WOESTIJN:                                 # kruiken, kleed en een thermometer
			_blok(Vector2(-1.6, 2.2), Vector2(3.4, 2.2), 0.03, Color(0.65, 0.18, 0.2)).botst = false
			_blok(Vector2(-1.6, 2.2), Vector2(2.6, 1.4), 0.04, goud, 0.03).botst = false
			for i in 3:
				_ton(Vector2(1.2 + i * 0.7, 4.6), 0.6, 0.7 + i * 0.25, Color(0.75, 0.42, 0.25))
			_punt(Vector2(1.9, 3.6), "in de kruik kijken", "In de kruik zit een boef. \"Sst! Ik ontsnap al sinds dinsdag.\"")


## Drie cellen achterin, de balie van de baas rechts en de uitgang vooraan.
func _maak_bureau() -> void:
	var b := _spel.bureaus.dichtste(_spel.speler.pos)
	var i0: Dictionary = BUREAUS[b.stijl]
	_ruimte(Vector2(15, 11), i0.vloer, i0.muur)
	var g := _spel.gevangenis
	var staal: Color = i0.tralies
	var n := Gevangenis.BUREAU_CELLEN
	var achter := -kamer.maat.y * 0.5
	var diep := Gevangenis.BUREAU_DEUR - achter
	for i in n + 1:                                                      # hekken tussen de cellen
		var x := (i - n * 0.5) * 4.0
		_blok(Vector2(x, achter + diep * 0.5), Vector2(0.14, diep), 0.5, staal)
		_blok(Vector2(x, achter + diep * 0.5), Vector2(0.1, diep), 2.6, staal, 2.5)
		for k in 9:
			_blok(Vector2(x, achter + (k + 0.5) * diep / 9.0), Vector2(0.07, 0.07), 2.5, staal, 0.5)
	var praat := [["Ik heb alleen een fiets geleend. Van de politie.", "Psst... tegen de tralies duwen helpt!"], ["Is er al soep?", "Ik zit hier voor de rust."], ["Ik ben onschuldig! Een beetje.", "%s snurkt. De hele nacht." % b.baas]]
	for i in n:
		var c := Gevangenis.bureau_cel(i)
		_blok(Vector2(c.x - 1.2, achter + 1.3), Vector2(1.0, 2.1), 0.5, Color(0.35, 0.42, 0.6))      # bed
		_blok(Vector2(c.x - 1.2, achter + 0.55), Vector2(0.8, 0.45), 0.62, Color.WHITE, 0.5)
		_ton(Vector2(c.x + 1.3, achter + 0.6), 0.6, 0.5, Color(0.9, 0.9, 0.92))                       # wc
		var van_mij := g.zit and g.cel == i
		if van_mij and g.vlucht:
			for k in 4:                                                  # kromme tralies op de grond
				_blok(Vector2(c.x - 0.9 + k * 0.5, Gevangenis.BUREAU_DEUR + 0.7), Vector2(0.07, 1.8), 0.07, staal, 0.0, 0.3 * k - 0.5).botst = false
			continue
		_blok(Vector2(c.x, Gevangenis.BUREAU_DEUR), Vector2(3.86, 0.14), 0.12, staal)
		_blok(Vector2(c.x, Gevangenis.BUREAU_DEUR), Vector2(3.86, 0.1), 2.6, staal, 2.5)
		for k in 11:
			_blok(Vector2(c.x - 1.75 + k * 0.35, Gevangenis.BUREAU_DEUR), Vector2(0.07, 0.07), 2.5, staal, 0.12)
		if not van_mij and _rng.randf() < 0.8:
			_mens(c + Vector2(0.6, -0.2), PI * 0.5, praat[i], Color(0.95, 0.55, 0.15))
	# De balie
	var slaapt := g.zit and g.vlucht
	_blok(Vector2(4.6, 1.2), Vector2(3.4, 0.8), 1.05, i0.balie)
	_blok(Vector2(4.6, 1.2), Vector2(3.5, 0.9), 1.12, (i0.balie as Color).lightened(0.45), 1.05)
	_blok(Vector2(5.7, 1.2), Vector2(0.45, 0.4), 1.5, Color(0.2, 0.2, 0.24), 1.12)
	_ton(Vector2(3.6, 1.2), 0.22, 1.32, Color(0.9, 0.9, 0.85), 1.12)                                   # koffie
	var snor := _mens(Vector2(4.6, 0.2), PI * 0.5, ["Zzzz... nog vijf minuutjes, mam...", "Zzz... handen omhoog... zzz..."] if slaapt \
			else i0.zeg, i0.jas)
	snor.pop.haar = i0.haar
	snor.pop.kapsel = i0.kapsel
	snor.pop.extra = i0.extra
	if not g.zit:
		_punt(Vector2(4.6, 2.3), "iets aangeven", "%s: \"%s\"" % [b.baas, i0.aangifte[_rng.randi() % 2]])
		_punt(Vector2(1.6, 1.4), "politiedienst draaien", "politiedienst" if b.stijl == Politiebureaus.Stijl.STAD else "Een dienst draaien? Dat regelt Inspecteur Snor, in Hoogbouwhausen.")
	# Prikbord, bankje en donuts
	_blok(Vector2(7.42, 3.6), Vector2(0.1, 2.4), 2.2, Color(0.7, 0.52, 0.32), 1.0).botst = false
	_bord(i0.poster, Vector2(7.36, 3.6), 1.6, 0.24, Color(1.0, 0.95, 0.8), PI)
	_bureau_extra(b.stijl)
	for i in 3:
		_stoel(Vector2(-6.8, 1.0 + i), 0.0, i0.balie)
	_ton(Vector2(-4.4, 3.6), 1.1, 0.75, Color(0.62, 0.42, 0.25))
	for i in 5:
		_ton(Vector2(-4.4, 3.6) + Vector2.from_angle(i * TAU / 5.0) * 0.3, 0.24, 0.83, Color.from_hsv(i * 0.19, 0.5, 0.95), 0.75).botst = false
	if not g.zit:
		_punt(Vector2(-4.4, 2.5), "donut pakken", "Je pakt een donut. %s kijkt de andere kant op. Expres?" % b.baas)
	_plant(Vector2(6.8, -0.8))
	_bord("BUREAU " + b.plaats.to_upper(), Vector2(0, achter), 2.85, 0.4, Color(0.75, 0.88, 1.0))


func _maak_ziekenhuis() -> void:
	_ruimte(Vector2(18, 12), Color(0.82, 0.9, 0.9), Color(0.93, 0.96, 0.96))
	_balie(-4.0, -3.8, 3.4, Color(0.3, 0.65, 0.65), "laten verzorgen (%s)" % Winkels.euro(ZORG), ["Au? Dat zeggen ze allemaal.", "Diep zuchten. Nee, niet zo diep!", "Ben jij alweer van een dak gevallen?"], Color(0.95, 0.97, 1.0), "zuster")
	kamer.mensen[-1].pop.kapsel = 1
	for i in 3:
		var y := -4.4 + i * 3.4
		_bed(Vector2(7.6, y), Color(0.55, 0.8, 0.85))
		_blok(Vector2(7.6, y + 1.35), Vector2(2.6, 0.06), 2.0, Color(0.6, 0.85, 0.75), 0.3)              # gordijn
		if i != 1:                                                       # het middelste bed is voor jou
			var m := _mens(Vector2(7.5, y), PI, [["Ik wilde alleen een pleister...", "Sst, ik lig hier voor het eten."], [], ["Ik ben tegen een koe gereden. De koe won.", "Hoe laat is het pudding?"]][i])
			m.ligt = true
			m.pop.hoogte = 0.78
	for i in 4:
		_stoel(Vector2(-8.4, -0.6 + i * 1.0), 0.0, Color(0.3, 0.6, 0.65))
	_mens(Vector2(-6.6, 1.6), PI, ["Mijn nummer is 803. Ze zijn bij 4.", "Mijn arm zit vast in een brievenbus. Zat."])
	_mens(Vector2(2.4, 0.4), PI, ["Dokter Prik. Ik zeg altijd eerst sorry.", "Hm. Hm. Hm. Interessant. Volgende!", "Mijn chauffeur is ziek. Kun jij rijden?"], Color(0.95, 0.97, 1.0))
	_punt(Vector2(1.2, 0.4), "ambulancedienst rijden", "dienst")
	_blok(Vector2(2.6, -5.4), Vector2(1.1, 0.8), 2.0, Color(0.8, 0.2, 0.2))                  # snoepautomaat
	_punt(Vector2(2.6, -4.2), "automaat proberen", "Klonk! Er valt een appel uit. Bah, gezond.")
	_plant(Vector2(-8.3, 5.2))
	_bord("✚ ZIEKENHUIS", Vector2(-4.0, -6.0), 2.6, 0.45, Color(0.85, 0.12, 0.15))
