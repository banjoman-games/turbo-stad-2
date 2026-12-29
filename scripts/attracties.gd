class_name Attracties
extends RefCounted
## Wat je op de kermis kunt doen (Spel.attracties): in het reuzenrad, botsauto's rijden, eendjes schieten (het scherm
## daarvan is Schiettent) en suikerspin eten. Waar alles staat: Kermis. In een attractie telt de speler als reiziger
## (Spel.reist()): hij loopt niet zelf, `tik()` zet hem op zijn plek.

enum Rit {NIETS, RAD, BOTS}

const PRIJS_RAD := 5
const PRIJS_BOTS := 5
const PRIJS_SCHIET := 10
const PRIJS_SPIN := 3
const DRAAI := 0.19                  ## zo snel draait het reuzenrad (rad/s)
const RONDES := 2
const BOTS_TIJD := 60.0
const PER_BOTS := 20                 ## euro per rake klap
const AANTAL := 7                    ## botsauto's (nummer 0 is van jou)
const BIJ := 2.4
const TOP := 6.0                     ## m/s
const GAS := 8.0
const STUUR := 2.7                   ## rad/s
const DIK := 0.95                    ## straal van een botsauto (m)
const RAAK := 1.8                    ## m/s: vanaf hier telt een klap
const ZIET := 60.0

const BOVEN := ["Vanaf hier zie je Shitea. Een bord zegt: verdwaald? Volg de pijl. Welke pijl?", "Iemand beneden zwaait. Of hij wordt aangevallen door een meeuw", "De haven! De vulkaan! En je eigen auto. Fout geparkeerd",
	"Het rad piept een beetje. Dat hoort zo, zegt Wielemien. Ze keek er wel raar bij"]
const SPINNEN := ["Je plakt nu aan alles vast. Zelfs aan je eigen neus", "Roze, zoet en groter dan je hoofd", "Een wesp kijkt jaloers toe"]
## [eigen plek, kijkrichting, shirt, wat hij zegt]: de bazen van de attracties
const BAZEN := [
	[Vector2(-10.4, -6.0), 1.2, Color(0.85, 0.2, 0.25), ["Instappen! Het rad gaat rond! Dat doen raden!", "Ik ben Wielemien. Boven niet wiebelen!", "Gisteren stapte er iemand halverwege uit. Eén keer."]],
	[Vector2(20.4, -2.0), 1.6, Color(0.15, 0.4, 0.85), ["Botsen mag! Alleen hier, hè?", "Rijbewijs? Haha! Nee joh!", "Ik ben Bonkie Bots. Mijn nek zit scheef."]],
	[Vector2(-24.6, 14.6), 0.4, Color(0.95, 0.7, 0.1), ["Schiet de eendjes om! Ze zijn van blik!", "Iedereen wint! Behalve de meesten.", "Ik ben Kurk Kees. Die ene eend lacht jou uit."]],
	[Vector2(22.6, 5.6), 2.6, Color(0.98, 0.5, 0.75), ["Suikerspin! Bijna zonder spin!", "Zoet Zoetje, aangenaam. Geen hand geven, ik plak."]]]
## Bezoekers: [eigen plek, kijkrichting]
const BEZOEKERS := [[Vector2(-3.0, 4.0), -2.2], [Vector2(-4.0, 3.2), 0.7], [Vector2(8.0, -2.2), -1.5], [Vector2(11.0, -2.4), -1.7], [Vector2(-19.0, -5.0), -1.2],
	[Vector2(-24.0, 6.0), 3.1], [Vector2(14.0, 9.0), 0.0], [Vector2(15.2, 9.2), 3.1], [Vector2(6.0, 14.0), -1.9], [Vector2(-8.0, 13.0), -2.5]]
const KREETJES := ["Kijk mama, zonder handen!", "Ik ben nog duizelig.", "Nog één keertje!", "Mijn oliebol is gevallen...", "Hoger! Hoger!"]
const KNUFFELS := ["Eend Eduard", "Kameel Kamiel", "Frikandel Frits", "Inspecteur Beer", "De Sok van Oma", "Gouden Gans Greet"]
const PRIJSJE := 8                   ## zoveel eenden voor een knuffel

class Botsauto:
	var pos: Vector2                ## eigen meters
	var v := Vector2.ZERO
	var hoek := 0.0
	var doel := Vector2.ZERO        ## waar de bestuurder heen wil
	var tijd := 0.0
	var terug := 0.0
	var rust := 0.0                 ## net geraakt: telt even niet nog eens

signal schieten                      ## de Schiettent gaat open
signal botste(kracht: float)         ## een klap in de botsauto (Trilling)

var rit := Rit.NIETS
var draai := 0.0                     ## stand van het reuzenrad
var bakje := 0                       ## waar jij in zit
var autos: Array[Botsauto] = []
var raak := 0
var tijd := 0.0
var schiet_record := 0               ## bewaard
var bots_record := 0                 ## bewaard
var knuffels: Array = []             ## gewonnen (bewaard)
var _gedraaid := 0.0
var _wil_uit := false
var _laatst := Vector2.INF           ## hier hebben wij de speler neergezet
var _mensen: Array[Voetganger] = []
var _er_zijn := false
var _praat := 3.0
var _spel: Spel
var _rng := RandomNumberGenerator.new()


func _init(spel: Spel) -> void:
	_spel = spel
	_rng.seed = 83
	for i in AANTAL:
		var a := Botsauto.new()
		a.pos = Kermis.BAAN.position + Vector2(3.0 + (i % 4) * 6.0, 4.0 + (i / 4) * 8.0)
		a.hoek = _rng.randf() * TAU
		a.doel = Kermis.BAAN.get_center()
		autos.append(a)


## Welk bakje hangt het laagst?
func _onderste() -> int:
	return posmod(roundi(-draai / TAU * Kermis.BAKJES), Kermis.BAKJES)


func bakje_hoek(i: int) -> float:
	return draai + i * TAU / Kermis.BAKJES


func bewaar() -> Dictionary:
	return {"schiet": schiet_record, "bots": bots_record, "knuffels": knuffels}


func begin(d: Dictionary) -> void:
	rit = Rit.NIETS
	schiet_record = int(d.get("schiet", 0))
	bots_record = int(d.get("bots", 0))
	knuffels = d.get("knuffels", []).duplicate()


# ---------------------------------------------------------------- de knop E

## Waar sta je bij? 0 = niets, 1 = rad, 2 = botsauto's, 3 = schiettent, 4 = suikerspin.
func bij() -> int:
	var s := _spel.speler
	if not _spel.te_voet or _spel.reist() or s.in_lucht or absf(s.hoogte - Kermis.VLOER) > 1.0 or s.pos.distance_squared_to(Kermis.MIDDEN) > 1600.0:
		return 0
	var q := Kermis.eigen(s.pos)
	var plekken := [Kermis.RAD_IN, Kermis.BAAN_IN, Kermis.SCHIET_IN, Kermis.SPIN_IN]
	for i in 4:
		if q.distance_to(plekken[i]) < BIJ:
			return i + 1
	return 0


func hint() -> String:
	match rit:
		Rit.RAD:
			return "Je stapt zo uit" if _wil_uit else "Reuzenrad   %d m hoog   E = uitstappen" % roundi(_spel.speler.hoogte - Kermis.VLOER)
		Rit.BOTS:
			return "Botsauto's   %d keer raak   nog %d s   (E = stoppen)" % [raak, ceili(tijd)]
	match bij():
		1:
			return "E = in het reuzenrad (%s)" % Winkels.euro(PRIJS_RAD)
		2:
			return "E = botsauto rijden (%s)" % Winkels.euro(PRIJS_BOTS)
		3:
			return "E = eendjes schieten (%s)" % Winkels.euro(PRIJS_SCHIET)
		4:
			return "E = suikerspin eten (%s)" % Winkels.euro(PRIJS_SPIN)
	return ""


## True = wij hebben iets met de knop gedaan.
func doe() -> bool:
	if rit == Rit.RAD:
		if not _wil_uit:
			_wil_uit = true
			if _spel.speler.hoogte > Kermis.VLOER + 5.0:
				_spel.melding.emit("Wielemien: \"HIER uitstappen? Wacht maar tot je beneden bent!\"")
		return true
	if rit == Rit.BOTS:
		_klaar_met_botsen()
		return true
	var waar := bij()
	if waar == 0:
		return false
	if _spel.politie.sterren() > 0:
		_spel.melding.emit("\"Eerst die agenten kwijtraken! Dit is een nette kermis\"")
		return true
	if not _spel.betaal([PRIJS_RAD, PRIJS_BOTS, PRIJS_SCHIET, PRIJS_SPIN][waar - 1]):
		_spel.melding.emit("Je hebt niet genoeg geld. Zelfs niet voor een halve")
		return true
	match waar:
		1:
			_begin_rad()
		2:
			_begin_bots()
		3:
			schieten.emit()
		4:
			_spel.gezond.leven = minf(Gezondheid.MAX, _spel.gezond.leven + 40.0)
			_spel.geluid.emit("geld", _spel.speler.pos, 0.6)
			_spel.melding.emit("Mmm! " + SPINNEN[_rng.randi() % SPINNEN.size()])
	return true


# ---------------------------------------------------------------- elke tik

func tik(dt: float) -> void:
	draai = fposmod(draai + DRAAI * dt, TAU)
	var ver := _spel.speler_pos().distance_to(Kermis.MIDDEN)
	if rit != Rit.NIETS and (not _spel.te_voet or _spel.binnen.kamer or _spel.speler.pos.distance_to(_laatst) > 0.5):
		_los()                                     # iemand heeft de speler ergens anders neergezet (gewisseld, geladen)
	_tik_mensen(dt, ver)
	if ver < 130.0:
		_tik_autos(dt)
	match rit:
		Rit.RAD:
			_gedraaid += DRAAI * dt
			var a := fposmod(bakje_hoek(bakje), TAU)
			if _gedraaid > PI and _gedraaid - DRAAI * dt <= PI:
				_spel.melding.emit(BOVEN[_rng.randi() % BOVEN.size()])
			if (_wil_uit or _gedraaid > TAU * RONDES - 0.3) and (a < 0.12 or a > TAU - 0.12):
				_stap_uit(Kermis.RAD_IN)
				_spel.melding.emit("Je staat weer op de grond. De grond draait nog even door")
				return
			var b := Kermis.bakje(a)
			_zet(Vector2(b.x, b.y), Kermis.VLOER + b.z, Kermis.HOEK + PI * 0.5)
		Rit.BOTS:
			tijd -= dt
			if tijd <= 0.0:
				_klaar_met_botsen()
				return
			var mijn := autos[0]
			_zet(mijn.pos, Kermis.VLOER + 0.12, Kermis.HOEK + mijn.hoek)


func _zet(p: Vector2, h: float, hoek: float) -> void:
	var s := _spel.speler
	s.pos = Kermis.plek(p)
	s.hoogte = h
	s.hoek = hoek
	s.snelheid = 0.0
	s.vz = 0.0
	s.in_lucht = false
	_laatst = s.pos


func _begin_rad() -> void:
	rit = Rit.RAD
	bakje = _onderste()
	_gedraaid = 0.0
	_wil_uit = false
	_ga_zitten()
	var b := Kermis.bakje(bakje_hoek(bakje))
	_zet(Vector2(b.x, b.y), Kermis.VLOER + b.z, Kermis.HOEK + PI * 0.5)
	_spel.melding.emit("Wielemien: \"Hou je vast! En je pet ook!\"")


func _begin_bots() -> void:
	rit = Rit.BOTS
	raak = 0
	tijd = BOTS_TIJD
	_ga_zitten()
	_spel.speler.stuurt = true
	_zet(autos[0].pos, Kermis.VLOER + 0.12, Kermis.HOEK + autos[0].hoek)
	_spel.melding.emit("Bonkie Bots: \"Ram ze! Ram ze allemaal!\"")


func _ga_zitten() -> void:
	_spel.speler.zit = true
	_spel.geluid.emit("dingdong", _spel.speler.pos, 0.7)


func _los() -> void:
	rit = Rit.NIETS
	_spel.speler.zit = false
	_spel.speler.stuurt = false


func _stap_uit(p: Vector2) -> void:
	_zet(p, Kermis.VLOER, Kermis.HOEK + PI * 0.5)
	_los()


func _klaar_met_botsen() -> void:
	_stap_uit(Kermis.BAAN_IN)
	_spel.geluid.emit("toet", _spel.speler.pos, 0.7)
	if raak == 0:
		_spel.melding.emit("Nul keer raak. Bonkie Bots geeft je een folder over veilig rijden")
		return
	var record := raak > bots_record
	bots_record = maxi(raak, bots_record)
	_spel.verdien(raak * PER_BOTS, "%d keer raak!%s" % [raak, " Nieuw record!" if record else ""])


# ---------------------------------------------------------------- de botsauto's

func _tik_autos(dt: float) -> void:
	for i in autos.size():
		var a := autos[i]
		var gas := 0.0
		var stuur := 0.0
		a.rust -= dt
		if i == 0 and rit == Rit.BOTS:
			if _spel.mag_sturen():
				gas = clampf(maxf(Input.get_action_strength("gas"), Input.get_action_strength("loop_vooruit"))
						- maxf(Input.get_action_strength("rem"), Input.get_action_strength("loop_achteruit")), -1.0, 1.0)
				stuur = Input.get_axis("links", "rechts")
		elif i > 0:
			var wil := _bestuur(a, i, dt)
			gas = wil.x
			stuur = wil.y
		var voor := Vector2.from_angle(a.hoek)
		a.hoek += stuur * STUUR * dt * (1.0 if gas >= 0.0 else -1.0)
		a.v += voor * gas * GAS * dt
		var langs := voor * a.v.dot(voor)
		a.v = langs * exp(-(0.6 if gas != 0.0 else 1.6) * dt) + (a.v - langs) * exp(-3.0 * dt)      # opzij glijden mag een beetje
		a.v = a.v.limit_length(TOP * 1.4 if a.rust > 0.0 else TOP)
		a.pos += a.v * dt
		var r := Kermis.BAAN.grow(-DIK)
		var in_baan := a.pos.clamp(r.position, r.end)
		if in_baan != a.pos:                       # tegen de rand
			var n := (in_baan - a.pos).normalized()
			var hard := -a.v.dot(n)
			if hard > 0.0:
				a.v += n * hard * 1.7
				if i == 0 and hard > 2.0 and rit == Rit.BOTS:
					_spel.geluid.emit("boing", Kermis.plek(a.pos), 0.4)
					botste.emit(hard)
			a.pos = in_baan
	for i in autos.size():
		for k in range(i + 1, autos.size()):
			_bots(i, k)


func _bots(i: int, k: int) -> void:
	var a := autos[i]
	var b := autos[k]
	var d := b.pos - a.pos
	var ver := d.length()
	if ver >= DIK * 2.0:
		return
	var n := d / ver if ver > 0.01 else Vector2.RIGHT
	var duw := n * (DIK * 2.0 - ver) * 0.5
	a.pos -= duw
	b.pos += duw
	var van_a := a.v.dot(n)
	var hard := van_a - b.v.dot(n)
	if hard <= 0.0:
		return
	a.v -= n * hard * 0.95
	b.v += n * hard * 0.95
	if hard < RAAK:
		return
	if i == 0 and rit == Rit.BOTS:
		_spel.geluid.emit("boing" if hard < 5.0 else "klap", Kermis.plek(a.pos), 0.3 + hard * 0.06)
		botste.emit(hard)
		if b.rust <= 0.0 and van_a > hard * 0.4:   # jij reed erin, niet hij
			raak += 1
			if raak % 10 == 0:
				_spel.melding.emit("%d keer raak! Bonkie Bots staat te springen" % raak)
	elif rit == Rit.NIETS:
		_spel.geluid.emit("boing", Kermis.plek(a.pos), 0.15)
	a.rust = 0.5
	b.rust = 0.5


## Iedereen rijdt achter een ander aan, en kiest om de paar seconden iemand anders. Geeft (gas, sturen).
func _bestuur(a: Botsauto, i: int, dt: float) -> Vector2:
	a.tijd -= dt
	if a.tijd <= 0.0:
		a.tijd = _rng.randf_range(1.5, 4.0)
		var wie := autos[_rng.randi() % autos.size()]
		a.doel = wie.pos if wie != a else Kermis.BAAN.get_center()
		if a.v.length() < 0.8:
			a.terug = 0.9                          # zit klem
	a.terug -= dt
	if a.terug > 0.0:
		return Vector2(-1.0, 1.0 if i % 2 else -1.0)
	var hoek := wrapf((a.doel - a.pos).angle() - a.hoek, -PI, PI)
	if a.pos.distance_to(a.doel) < 1.5:
		a.tijd = 0.0
	return Vector2(0.8 if absf(hoek) < 1.2 else 0.35, clampf(hoek * 2.0, -1.0, 1.0))


# ---------------------------------------------------------------- de schiettent

## Vanuit Schiettent: zoveel eenden omgeschoten. Geeft de tekst voor op het eindbord.
func schiet_klaar(eenden: int) -> String:
	var record := eenden > schiet_record
	schiet_record = maxi(schiet_record, eenden)
	var tekst := "Nieuw record! " if record else ""
	if eenden < PRIJSJE:
		return tekst + ("De eenden lachen je uit. Kwak." if eenden < 3 else "Goed geprobeerd! Vanaf %d eenden win je een knuffel." % PRIJSJE)
	var over := KNUFFELS.filter(func(k): return not knuffels.has(k))
	if over.is_empty():
		_spel.verdien(500, "Alle knuffels heb je al. Dan maar geld")
		return tekst + "Je hebt alle knuffels al! Kurk Kees huilt een beetje."
	var k: String = over[_rng.randi() % over.size()]
	knuffels.append(k)
	return tekst + "Gewonnen: %s! (knuffel %d van %d)" % [k, knuffels.size(), KNUFFELS.size()]


# ---------------------------------------------------------------- mensen

## De bazen en een paar bezoekers staan er alleen als je in de buurt bent.
func _tik_mensen(dt: float, ver: float) -> void:
	var vg := _spel.voetgangers
	if not _er_zijn:
		if ver < minf(ZIET, vg.afstand) and _spel.terrein.is_klaar(Kermis.MIDDEN) and _spel.terrein.is_klaar(Kermis.plek(Kermis.TERREIN.position)):
			_er_zijn = true
			for b in BAZEN:
				_mensen.append(_maak(b[0], b[1], b[2]))
			for i in mini(BEZOEKERS.size(), roundi(vg.maximaal * 0.3 * _spel.klimaat.mensen_factor()) + 2):
				_mensen.append(_maak(BEZOEKERS[i][0], BEZOEKERS[i][1], Voetganger.SHIRTS[i % Voetganger.SHIRTS.size()]))
		return
	if ver > ZIET + 30.0:
		for v in _mensen:
			v.weg_ermee = true
		_mensen.clear()
		_er_zijn = false
		return
	for v in _mensen:                              # omver gereden of opzij gesprongen: hij blijft waar hij is
		if v.staat == Voetganger.Staat.LOOPT:
			v.staat = Voetganger.Staat.WACHT
	_praat -= dt
	if _praat <= 0.0 and rit == Rit.NIETS and not _mensen.is_empty():
		_praat = 4.0
		var i := _rng.randi() % _mensen.size()
		var v := _mensen[i]
		if v.pos.distance_to(_spel.speler_pos()) < 14.0 and v.staat == Voetganger.Staat.WACHT:
			var zinnen: Array = BAZEN[i][3] if i < BAZEN.size() else KREETJES
			v.zeg(zinnen[_rng.randi() % zinnen.size()])


func _maak(p: Vector2, hoek: float, shirt: Color) -> Voetganger:
	var v := Voetganger.new(_rng)
	v.pos = Kermis.plek(p)
	v.hoogte = Kermis.VLOER
	v.grond = Kermis.VLOER
	v.hoek = Kermis.HOEK + hoek
	v.shirt = shirt
	v.heeft_paraplu = false
	v.staat = Voetganger.Staat.WACHT
	_spel.voetgangers.op_weg_bij(v, _spel.verkeer.banen.dichtstbij(v.pos, Vector2.ZERO).weg)
	_spel.voetgangers.mensen.push_front(v)
	return v
