class_name Oudjaar
extends RefCounted
## Oud en nieuw (Spel.oudjaar): aftellen op het Knalplein, lonten aansluiten, vuurwerk boven de hele stad en oliebollen.
## Op de echte 31 december en 1 januari is het elke nacht feest; op andere dagen begin je het bij Karel Knal.
## Ook elke vuurpijl uit je rugzak loopt hierlangs: `pijlen` = onderweg omhoog, `sterren` = aan het knallen.

enum Fase {NIETS, AFTELLEN, SHOW}
enum Soort {BOL, RING, WILG, HART, LACH, JAAR, HONDERD}      ## HONDERD = voor de Optocht

const AFTEL := 62.0                    ## seconden voor middernacht (1 minuut in het spel = 1 seconde)
const SHOW := 70.0
const FINALE := 58.0
const LOS := [44.0, 27.0, 13.0]        ## op deze momenten schiet er een lont los (s voor middernacht)
const PER_LONT := 100
const ALLES := 1500                    ## alle acht lonten: zoveel erbij
const DUUR := [2.6, 2.6, 4.0, 3.2, 3.2, 5.0, 5.0]      ## zo lang zie je de sterren (s), per soort
const MAX_STERREN := 26
const KLEUREN := [Color(1.0, 0.25, 0.2), Color(0.3, 0.6, 1.0), Color(0.35, 1.0, 0.4), Color(1.0, 0.75, 0.2), Color(0.95, 0.35, 1.0), Color(0.3, 1.0, 0.95), Color(1.0, 1.0, 0.9)]
const VER_WEG := 110.0
const ZIET := 60.0
const VOL := 7.0                       ## zoveel oliebollen passen er in je buik
const BOL_PRIJS := 3
const KAUW := 0.42                     ## zo lang kauw je op een hap (s)
const VERSLIK := 1.3
const HAPPEN := 4                      ## per oliebol
const ETEN_TIJD := 25.0
## [naam, oliebollen van de beste ander, prijs]
const WEDSTRIJDEN := [["Bollenbeginner", 5.0, 250], ["Poederprof", 7.0, 750], ["Olieboloog", 9.2, 2000]]
const ETERS := ["Bolle Bart", "Oma Rollator"]
const KAREL := ["Afstand houden! Ik had vroeger ook wenkbrauwen.", "Vuurwerk is net als mijn oom: eerst stil, dan heel hard.", "Acht dozen, acht lonten, en ik heb maar twee handen.", "Nooit terug naar een pijl die niet afging. Die is boos."]
const OLLIE := ["Oliebollen! Zo vers dat ze nog boos zijn.", "Dieet? Dat begint morgen. Altijd morgen.", "Met krenten, zonder krenten, en eentje met een sok. Sorry.", "Poedersuiker is gewoon sneeuw die lekker is."]
const GASTEN := ["Is het al twaalf uur? En nu?", "Mijn goede voornemen: meer oliebollen.", "Ik heb een oorwarmer op. WAT ZEG JE?", "Vorig jaar viel ik om elf uur in slaap.", "Ik ga dit jaar echt sporten. Of zitten."]
const HOERA := ["GELUKKIG NIEUWJAAR!", "OOOOOH!", "AAAAAH!", "Proost! Met appelsap!", "Die leek op mijn tante!", "Nog een! NOG EEN!"]

class Pijl:
	var p := Vector2.ZERO
	var h := 0.0
	var v := 26.0
	var top := 30.0
	var soort := Soort.BOL
	var kleur := Color.WHITE
	var maat := 11.0
	var drift := Vector2.ZERO          ## m/s opzij, dan zie je de knal beter

class Ster:
	var p := Vector3.ZERO              ## x, hoogte, y
	var t := 0.0
	var soort := Soort.BOL
	var kleur := Color.WHITE
	var maat := 11.0

var fase := Fase.NIETS
var tijd := 0.0                        ## sinds middernacht
var lonten: Array[bool] = []
var pijlen: Array[Pijl] = []
var sterren: Array[Ster] = []
var flits := 0.0                       ## 0..1: de grond licht op
var flits_kleur := Color.WHITE
var eet := -1.0                        ## >= 0: de eetwedstrijd is bezig, nog zoveel seconden
var happen := 0
var kauw := 0.0                        ## nog zo lang kauwen
var verslikt := false
var anderen: Array[float] = [0.0, 0.0]
var buik := 0.0
var shows := 0                         ## keer met alle acht lonten, bewaard
var gegeten := 0                       ## oliebollen, bewaard
var gewonnen := 0                      ## eetwedstrijden (klasse), bewaard
var zeges := 0                         ## gewonnen eetwedstrijden, bewaard
var _los := 0
var _tel := 0
var _volgende := 0.0
var _stad := 0.0
var _finale := 0
var _bong := 0
var _au := false
var _jaar := false
var _mensen: Array[Voetganger] = []    ## 0 = Karel, 1 = Ollie, 2 en 3 = de eters, daarna de gasten
var _praat := 3.0
var _spel: Spel
var _rng := RandomNumberGenerator.new()


func _init(spel: Spel) -> void:
	_spel = spel
	_rng.randomize()
	lonten.resize(Knalplein.DOZEN.size())


func bewaar() -> Dictionary:
	return {"shows": shows, "gegeten": gegeten, "gewonnen": gewonnen, "zeges": zeges}


func begin(d: Dictionary) -> void:
	stop()
	buik = 0.0
	shows = int(d.get("shows", 0))
	gegeten = int(d.get("gegeten", 0))
	gewonnen = clampi(int(d.get("gewonnen", 0)), 0, WEDSTRIJDEN.size())
	zeges = int(d.get("zeges", 0))


## Mag altijd.
func stop() -> void:
	fase = Fase.NIETS
	lonten.fill(false)
	pijlen.clear()
	sterren.clear()
	flits = 0.0
	eet = -1.0


## Is het buiten het spel ook oud en nieuw?
static func echt() -> bool:
	var d := Time.get_date_dict_from_system()
	return d.month == 12 and d.day == 31 or d.month == 1 and d.day == 1


## Het jaar dat in de lucht verschijnt.
static func jaar() -> int:
	var d := Time.get_date_dict_from_system()
	return d.year + (1 if d.month == 12 else 0)


## Zoveel seconden tot middernacht.
func nog() -> float:
	return (24.0 - _spel.klimaat.uur) * Klimaat.SECONDEN_PER_UUR


func aangesloten() -> int:
	return lonten.count(true)


func vast() -> bool:
	return eet >= 0.0


func op_plein(ver := 45.0) -> bool:
	return _spel.speler_pos().distance_to(Knalplein.MIDDEN) < ver


# ---------------------------------------------------------------- de knop E

func _bij(p: Vector2, ver: float) -> bool:
	var sp := _spel.speler
	return _spel.te_voet and not _spel.reist() and not sp.in_lucht and sp.pos.distance_to(Knalplein.plek(p)) < ver and absf(sp.hoogte - Knalplein.VLOER) < 1.5


func _doos() -> int:
	for i in Knalplein.DOZEN.size():
		if _bij(Knalplein.DOZEN[i], 1.9):
			return i
	return -1


func hint() -> String:
	if vast():
		return "Verslikt! Even hoesten..." if verslikt else "E = HAP!" if kauw <= 0.0 else "Kauwen..."
	if not op_plein(25.0) or _spel.missies.actief:
		return ""
	if _bij(Knalplein.KOPEN, 2.2):
		return "E = oliebol eten (%s)" % Winkels.euro(BOL_PRIJS)
	if fase == Fase.AFTELLEN:
		var i := _doos()
		if i >= 0:
			return "Deze lont zit vast" if lonten[i] else "E = lont aansluiten"
	if fase == Fase.NIETS:
		if _bij(Knalplein.ETEN, 2.4):
			return "E = oliebollen-eetwedstrijd (%s)" % WEDSTRIJDEN[mini(gewonnen, WEDSTRIJDEN.size() - 1)][0]
		if _bij(Knalplein.KAREL, 2.4):
			return "E = oud en nieuw vieren!"
	return ""


func doe() -> bool:
	if vast():
		_hap()
		return true
	var h := hint()
	if h == "":
		return false
	if _bij(Knalplein.KOPEN, 2.2):
		_eet_bol()
	elif fase == Fase.AFTELLEN:
		var i := _doos()
		if not lonten[i]:
			lonten[i] = true
			_spel.geluid.emit("klik", _spel.speler.pos, 1.0)
			if aangesloten() == lonten.size():
				_spel.melding.emit("Alle acht! Karel: \"Hou ze in de gaten, ze schieten soms los!\"", true)
	elif _spel.politie.sterren() > 0:
		_spel.melding.emit("\"Eerst van die sterren af. Wij willen alleen sterren in de lucht!\"")
	elif _bij(Knalplein.ETEN, 2.4):
		_begin_eten()
	else:
		_spel.klimaat.uur = 24.0 - AFTEL / Klimaat.SECONDEN_PER_UUR
		begin_aftellen()
		if _spel.gadgets.aantal("vuurpijl") == 0:
			_spel.gadgets.heb["vuurpijl"] = 3
			_spel.gadgets.gekozen = "vuurpijl"
			_spel.melding.emit("Karel geeft je drie vuurpijlen: G = afsteken")
	return true


# ---------------------------------------------------------------- het feest

func begin_aftellen() -> void:
	stop()
	fase = Fase.AFTELLEN
	_los = 0
	_tel = 0
	if _spel.klimaat.weer != Klimaat.Weer.ZON:             # vuurwerk houdt niet van regen
		_spel.klimaat.zet_weer(Klimaat.Weer.ZON)
	if op_plein(60.0):
		_spel.melding.emit("Karel Knal: \"Nog een minuut! Sluit de acht lonten achter het hek aan!\"", true)
	else:
		_spel.melding.emit("Bijna middernacht! Op het Knalplein (%s) telt iedereen af" % "★")


func _middernacht() -> void:
	fase = Fase.SHOW
	tijd = 0.0
	_volgende = 0.0
	_stad = 1.0
	_finale = 0
	_bong = 0
	_au = false
	_jaar = false
	_spel.missies.uitslag.emit("GELUKKIG NIEUWJAAR!", "Het is %d!" % jaar(), true)
	if op_plein(60.0):
		_spel.geluid.emit("juich", _spel.speler_pos(), 0.9)
	if _spel.huisdier.dier:
		_spel.melding.emit("Je huisdier heeft oorwarmers op. Het vindt alles prima")


func tik(dt: float) -> void:
	_tik_mensen(dt)
	_tik_lucht(dt)
	buik = maxf(0.0, buik - dt / 12.0)
	if vast():
		_tik_eten(dt)
	if fase == Fase.NIETS:
		if nog() < AFTEL and nog() > AFTEL - 1.0 and echt() and _spel.klimaat.land == 0 and not _spel.zit_vast():
			begin_aftellen()
		return
	if _spel.klimaat.land != 0:
		stop()
		return
	if fase == Fase.AFTELLEN:
		_tik_aftellen()
	else:
		_tik_show(dt)


func _tik_aftellen() -> void:
	var n := ceili(nog())
	if _spel.klimaat.uur < 12.0:
		_middernacht()
		return
	if n > AFTEL + 2.0:                                  # de klok is verzet
		stop()
		return
	if _los < LOS.size() and nog() < LOS[_los]:
		_los += 1
		var vol := range(lonten.size()).filter(func(i): return lonten[i])
		if not vol.is_empty():
			lonten[vol[_rng.randi() % vol.size()]] = false
			if op_plein(40.0):
				_spel.geluid.emit("boing", _spel.speler_pos(), 0.6)
				_spel.melding.emit(["PLOP! Er is een lont losgeschoten", "Een duif trekt aan een lont. Weg! KSST!", "Oeps, iemand struikelt over een lont"][_los - 1], true)
	if n != _tel and n <= 10 and n > 0:
		_tel = n
		_spel.melding.emit(str(n), true)
		_spel.geluid.emit("startpiep", _spel.speler_pos(), 0.6)
		if op_plein(40.0) and _mensen.size() > 4:
			_mensen[4 + n % (_mensen.size() - 4)].zeg("%d!" % n)


func _tik_show(dt: float) -> void:
	tijd += dt
	if _bong < 12 and tijd > _bong * 1.6:
		_bong += 1
		_spel.geluid.emit("bong", _spel.speler_pos(), 0.7 if op_plein() else 0.3)
	var n := aangesloten()
	var hier := _spel.speler_pos()
	if not _jaar and tijd > 5.0:                          # als de grote letters weg zijn
		_jaar = true
		_schiet(Knalplein.plek(Vector2(0.0, 13.0)), Knalplein.VLOER, 25.0, Soort.JAAR, KLEUREN[3], 15.0, Vector2(0.0, 24.0))
	_volgende -= dt
	if _volgende <= 0.0 and tijd > 1.0 and absf(tijd - 7.0) > 2.0 and tijd < FINALE - 2.0:
		_volgende = lerpf(2.4, 0.6, n / 8.0) * _rng.randf_range(0.7, 1.3)
		var kan := range(lonten.size()).filter(func(i): return lonten[i])
		var i: int = kan[_rng.randi() % kan.size()] if not kan.is_empty() else _rng.randi() % lonten.size()
		var p := Knalplein.plek(Knalplein.DOZEN[i])
		if hier.distance_to(p) < 2.6 and _spel.te_voet and not _au:
			_au = true
			_spel.geluid.emit("oef", hier, 0.9)
			if _spel.gezond.leven > 25.0:
				_spel.gezond.pijn(8.0)
			_spel.melding.emit("AU! Karel: \"Achter het hek! Daar gaan mijn wenkbrauwen weer!\"", true)
		_schiet(p, Knalplein.VLOER + 0.7, _rng.randf_range(20.0, 34.0), _kies(), KLEUREN[_rng.randi() % KLEUREN.size()], _rng.randf_range(9.0, 14.0), Vector2(_rng.randf_range(-9.0, 9.0), _rng.randf_range(12.0, 22.0)))
	_stad -= dt
	if _stad <= 0.0 and tijd < SHOW:                      # ook verderop in de stad steken ze wat af
		_stad = _rng.randf_range(0.8, 1.9)
		var p := hier + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(50.0, VER_WEG)
		_schiet(p, _spel.terrein.hoogte(p), _rng.randf_range(28.0, 45.0), _kies() if _rng.randf() < 0.4 else Soort.BOL, KLEUREN[_rng.randi() % KLEUREN.size()], _rng.randf_range(7.0, 11.0))
	if tijd > FINALE and _finale < (12 if n == 8 else n):
		if tijd > FINALE + _finale * 0.45:
			_finale += 1
			var p := Knalplein.plek(Knalplein.DOZEN[_finale % 8])
			_schiet(p, Knalplein.VLOER + 0.7, 20.0 + (_finale % 3) * 6.0, [Soort.HART, Soort.WILG, Soort.LACH, Soort.RING, Soort.BOL, Soort.WILG][_finale % 6], KLEUREN[_finale % KLEUREN.size()], 14.0, Vector2((_finale % 5 - 2) * 6.0, 20.0))
	if tijd > SHOW:
		_klaar(n)


func _klaar(n: int) -> void:
	fase = Fase.NIETS
	lonten.fill(false)
	if n == 0:
		if op_plein(60.0):
			_spel.melding.emit("Karel Knal: \"Geen lont vast, dus een klein showtje. Morgen beter!\"")
		return
	if n == 8:
		shows += 1
		_spel.melding.emit("Karel Knal: \"De mooiste show OOIT! Ik voel iets nats. O, dat is mijn frisdrank.\"")
	_spel.verdien(n * PER_LONT + (ALLES if n == 8 else 0), "voor %s" % ("alle acht lonten" if n == 8 else "1 lont" if n == 1 else "%d lonten" % n))


func _kies() -> Soort:
	var r := _rng.randf()
	return Soort.BOL if r < 0.42 else Soort.RING if r < 0.6 else Soort.WILG if r < 0.8 else Soort.HART if r < 0.92 else Soort.LACH


func _schiet(p: Vector2, h: float, hoog: float, soort: Soort, kleur: Color, maat: float, drift := Vector2.ZERO) -> void:
	if pijlen.size() + sterren.size() >= MAX_STERREN:
		return
	var q := Pijl.new()
	q.p = p
	q.h = h
	q.top = h + hoog
	q.soort = soort
	q.kleur = kleur
	q.maat = maat
	q.drift = drift
	pijlen.append(q)
	_spel.geluid.emit("pijl", _hoor(p), 0.5)


## Vuurwerk hoor je verder dan andere dingen: doe alsof het dichterbij is.
func _hoor(p: Vector2) -> Vector2:
	return _spel.speler_pos().lerp(p, 0.4)


## Een pijl uit je eigen rugzak (Gadgets).
func steek_af() -> bool:
	var s := _spel.speler
	if s.zwemt or s.in_lucht:
		return false
	if _spel.gebouwen.plafond(s.pos, s.hoogte) < INF:
		_spel.melding.emit("Niet onder een dak! Dan heb je straks geen dak meer")
		return false
	_schiet(s.pos + Vector2.from_angle(s.hoek) * 1.2, s.hoogte, _rng.randf_range(24.0, 34.0), _kies(), KLEUREN[_rng.randi() % KLEUREN.size()], 11.0, Vector2.from_angle(s.hoek) * 17.0)
	return true


func _tik_lucht(dt: float) -> void:
	flits = maxf(0.0, flits - dt * 2.2)
	for i in range(pijlen.size() - 1, -1, -1):
		var q := pijlen[i]
		q.h += q.v * dt
		q.p += q.drift * dt
		if q.h < q.top:
			continue
		pijlen.remove_at(i)
		var s := Ster.new()
		s.p = Vector3(q.p.x, q.top, q.p.y)
		s.soort = q.soort
		s.kleur = q.kleur
		s.maat = q.maat
		sterren.append(s)
		_spel.geluid.emit("knetter" if q.soort == Soort.WILG else "vuurwerk", _hoor(q.p), 0.75)
		var dicht := clampf(1.2 - q.p.distance_to(_spel.speler_pos()) / VER_WEG, 0.0, 1.0)
		if dicht > flits:
			flits = dicht
			flits_kleur = q.kleur
	for i in range(sterren.size() - 1, -1, -1):
		sterren[i].t += dt
		if sterren[i].t > DUUR[sterren[i].soort]:
			sterren.remove_at(i)


# ---------------------------------------------------------------- oliebollen

func _eet_bol() -> void:
	if buik > VOL:
		_spel.melding.emit("Je broek zegt: krrrk. Even wachten met oliebollen!")
		return
	if not _spel.betaal(BOL_PRIJS):
		_spel.melding.emit("Ollie: \"Geen geld, geen bol. Je mag wel ruiken.\"")
		return
	buik += 1.0
	gegeten += 1
	var sp := _spel.speler
	_spel.geluid.emit("hap", sp.pos, 0.9)
	var r := _rng.randf()
	var beter := 10.0
	if r < 0.4:
		_spel.melding.emit(["Een gewone oliebol. Nou ja, gewoon... HEERLIJK!", "Er zit poedersuiker op je neus. En op je rug?", "Met krenten! Eentje liep nog. Nee hoor. Of wel?"][_rng.randi() % 3])
	elif r < 0.65:
		beter = 25.0
		_spel.melding.emit("Een appelbeignet! Dat is fruit, dus gezond")
	elif r < 0.83:
		sp.vz = 9.5
		sp.in_lucht = true
		_spel.geluid.emit("boing", sp.pos, 0.9)
		_spel.melding.emit("BOING! Daar zat wel heel veel gist in")
	else:
		_spel.gadgets.vuur = Gadgets.VUUR_TIJD
		_spel.geluid.emit("vlam", sp.pos, 0.8)
		_spel.melding.emit("Een PEPERBOL! Ollie: \"O jee, die was voor mijn schoonmoeder!\"")
	_spel.gezond.leven = minf(Gezondheid.MAX, _spel.gezond.leven + beter)


func _begin_eten() -> void:
	eet = ETEN_TIJD + 3.0
	happen = 0
	kauw = 0.0
	verslikt = false
	anderen = [0.0, 0.0]
	_tel = 0
	var sp := _spel.speler
	sp.pos = Knalplein.plek(Knalplein.ETEN)
	sp.hoek = -PI * 0.5
	sp.snelheid = 0.0
	_spel.melding.emit("Hap, kauw, hap! Druk op E als je mond leeg is. Te vroeg = verslikken!", true)


func _hap() -> void:
	if eet > ETEN_TIJD or verslikt:
		return
	if kauw > 0.0:
		verslikt = true
		kauw = VERSLIK
		_spel.geluid.emit("beh", _spel.speler.pos, 0.6)
		return
	happen += 1
	kauw = KAUW
	_spel.geluid.emit("hap", _spel.speler.pos, 0.8)


func _tik_eten(dt: float) -> void:
	var sp := _spel.speler
	if not _spel.te_voet or _spel.binnen.kamer or _spel.zit_vast() or sp.pos.distance_to(Knalplein.plek(Knalplein.ETEN)) > 1.5:
		eet = -1.0
		return
	eet -= dt
	sp.snelheid = 0.0
	if eet > ETEN_TIJD:
		var n := ceili(eet - ETEN_TIJD)
		if n != _tel:
			_tel = n
			_spel.melding.emit(str(n), true)
			_spel.geluid.emit("startpiep", sp.pos, 0.6)
		return
	if _tel > 0:
		_tel = 0
		_spel.melding.emit("ETEN!", true)
		_spel.geluid.emit("startpiep", sp.pos, 1.0)
	kauw = maxf(0.0, kauw - dt)
	if kauw <= 0.0:
		verslikt = false
	var beste: float = WEDSTRIJDEN[mini(gewonnen, WEDSTRIJDEN.size() - 1)][1]
	for i in 2:
		anderen[i] += dt / ETEN_TIJD * beste * (1.0 if i == gewonnen % 2 else 0.8) * (1.0 + 0.5 * sin(eet * 1.3 + i * 2.0))
	if eet > 0.0:
		return
	eet = -1.0
	var k := mini(gewonnen, WEDSTRIJDEN.size() - 1)
	var ik := float(happen) / HAPPEN
	gegeten += int(ik)
	buik = VOL
	if ik > maxf(anderen[0], anderen[1]):
		var eerst := k >= gewonnen
		zeges += 1
		gewonnen = maxi(gewonnen, k + 1)
		_spel.missies.uitslag.emit("GEWONNEN!", "%s: %.1f oliebollen" % [WEDSTRIJDEN[k][0], ik], true)
		_spel.geluid.emit("fanfare", sp.pos, 0.7)
		_spel.verdien(WEDSTRIJDEN[k][2] if eerst else WEDSTRIJDEN[k][2] / 4, "voor de %s" % WEDSTRIJDEN[k][0])
	else:
		_spel.missies.uitslag.emit("VERLOREN", "Jij at %.1f oliebollen, %s %.1f" % [ik, ETERS[0 if anderen[0] > anderen[1] else 1], maxf(anderen[0], anderen[1])], false)
		_spel.geluid.emit("beh", sp.pos, 0.7)


# ---------------------------------------------------------------- in beeld

func bezig() -> bool:
	return vast() or fase == Fase.AFTELLEN or fase == Fase.SHOW and op_plein(60.0)


func tekst() -> String:
	if vast():
		return "Jij %d   %s %d   %s %d   nog %d s" % [happen / HAPPEN, ETERS[0], int(anderen[0]), ETERS[1], int(anderen[1]), ceili(minf(eet, ETEN_TIJD))]
	if fase == Fase.AFTELLEN:
		return "Nog %d seconden tot %d!" % [ceili(nog()), jaar()] + ("   Lonten: %d van 8" % aangesloten() if op_plein(60.0) else "")
	return "GELUKKIG NIEUWJAAR!"


## Extra balk voor Balken: hoe leeg je mond is.
func balk() -> Array:
	if not vast():
		return []
	return [1.0 - kauw / (VERSLIK if verslikt else KAUW), Color(0.95, 0.3, 0.2) if verslikt else Color(0.35, 0.85, 0.35) if kauw <= 0.0 else Color(0.95, 0.75, 0.25), "Mond"]


## Wat er op de grote klok staat.
func klok() -> String:
	if fase == Fase.AFTELLEN:
		return "0:%02d" % mini(59, ceili(nog()))
	if fase == Fase.SHOW:
		return str(jaar())
	return "%02d:%02d" % [int(_spel.klimaat.uur), int(fmod(_spel.klimaat.uur, 1.0) * 60.0)]


# ---------------------------------------------------------------- mensen

func _tik_mensen(dt: float) -> void:
	var vg := _spel.voetgangers
	var ver := _spel.speler_pos().distance_to(Knalplein.MIDDEN)
	if _mensen.is_empty():
		if ver < minf(ZIET, vg.afstand) and _spel.terrein.is_klaar(Knalplein.MIDDEN):
			for i in 4:
				_zet_neer([Knalplein.KAREL, Knalplein.OLLIE, Knalplein.TAFEL.get_center() + Vector2(-2.0, -1.4), Knalplein.TAFEL.get_center() + Vector2(1.6, -1.4)][i], [-PI * 0.5, 0.0, PI * 0.5, PI * 0.5][i])
			_mensen[0].shirt = Knalplein.LETTER
			_mensen[1].shirt = Color(0.95, 0.95, 0.92)
			_mensen[3].shirt = Color(0.6, 0.3, 0.7)
			_mensen[3].haar = Color(0.85, 0.85, 0.88)
		return
	if ver > ZIET + 60.0 or not vg.mensen.has(_mensen[0]):
		for w in _mensen:
			w.weg_ermee = true
		_mensen.clear()
		return
	if fase != Fase.NIETS and _mensen.size() == 4:
		for p: Vector2 in Knalplein.GASTEN:
			_zet_neer(p, PI * 0.5)
	elif fase == Fase.NIETS and _mensen.size() > 4 and ver > 25.0:
		for i in range(4, _mensen.size()):
			_mensen[i].weg_ermee = true
		_mensen.resize(4)
	for w in _mensen:
		if w.staat == Voetganger.Staat.LOOPT:
			w.staat = Voetganger.Staat.WACHT
		if fase == Fase.SHOW and tijd < 25.0 and not w.in_lucht and w.staat == Voetganger.Staat.WACHT and _rng.randf() < dt * 0.8:
			w.in_lucht = true                              # springen van blijdschap
			w.vz = 3.4
	_praat -= dt
	if _praat > 0.0:
		return
	_praat = 1.6 if fase == Fase.SHOW else 4.5
	var i := _rng.randi() % _mensen.size()
	if fase != Fase.SHOW and (i == 2 or i == 3):
		i -= 2
	if _mensen[i].pos.distance_to(_spel.speler_pos()) < 16.0 and _mensen[i].staat == Voetganger.Staat.WACHT:
		_mensen[i].zeg((HOERA if fase == Fase.SHOW else KAREL if i == 0 else OLLIE if i == 1 else GASTEN).pick_random())


func _zet_neer(p: Vector2, hoek: float) -> void:
	var w := Voetganger.new(_rng)
	w.pos = Knalplein.plek(p)
	w.hoogte = _spel.terrein.hoogte(w.pos)
	w.grond = w.hoogte
	w.hoek = hoek
	w.heeft_paraplu = false
	w.staat = Voetganger.Staat.WACHT
	_spel.voetgangers.op_weg_bij(w, _spel.verkeer.banen.dichtstbij(w.pos, Vector2.ZERO).weg)
	_spel.voetgangers.mensen.push_front(w)
	_mensen.append(w)
