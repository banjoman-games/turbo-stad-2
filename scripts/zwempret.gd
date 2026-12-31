class_name Zwempret
extends RefCounted
## Alles wat je in Zwembad Lekker Nat kunt doen (Spel.zwempret): glijden, duiken met salto's, en ruzie met de badmeester.
## Op een glijbaan of op het strafbankje telt de speler als reiziger (Spel.reist()): `tik()` zet hem dan op zijn plek.
## Duiken: van een plank springen zet `Poppetje.duikt`; Spel laat dan `tik_duik()` het vallen doen en roept `geland()` aan.

enum Rit {NIETS, GLIJ, BANK}

const PATAT := 4
const ZIET := 60.0
const PER_EEND := 25                 ## euro
const PER_PUNT := 40                 ## euro per punt van de jury
const STRAF := 8.0                   ## seconden op het bankje
const TE_HARD := 4.2                 ## m/s: dit is rennen
const DRAAI := 8.5                   ## zo snel draait een opgerolde duiker (rad/s)
const GESTREKT := 1.3                ## en zo langzaam als hij zich strekt
const VEER := 7.4                    ## sprong van de lage plank (m/s)
const VEER_MEER := 1.3               ## en elke keer doorspringen zoveel meer
const VEER_TOP := 11.3
const HOOFD := 0.3                   ## zoveel mag je scheef het water in (rad) voor een mooie duik

const FLUIT := ["Niet rennen!", "Hé! Lopen! Dit is geen racebaan!", "NIET. REN-NEN."]
const BOB := ["Ik ben Badmeester Bob Baksteen. Nee, ik kan zelf niet zwemmen.", "Wie heeft er in het pierenbad geplast? Alwéér?", "Pleister gevonden. Van wie is deze pleister?",
	"Niet duwen, niet rennen, niet ademen!", "Mijn fluitje is mijn beste vriend."]
const GASTEN := ["Het water is heerlijk! Eén graad!", "Mijn zwembroek is weg. Niet kijken!", "Ik lig hier al sinds gisteren.", "Wat drijft daar? O, een patatje.", "Marco! ... Polo? ... Hallo?", "Ik heb rimpelvingers tot mijn ellebogen."]
const PATATJES := ["Patat met! En met een beetje chloor", "Lekker! Er zat een zwembandje in", "Een meeuw kijkt je heel lang aan"]
## Mensen: [eigen plek, hoogte van de voeten, kijkrichting]. De eerste is de badmeester.
const MENSEN := [[Vector2(-16.0, -4.0), 2.0, 0.0], [Vector2(-7, -8), -1.2, 0.5], [Vector2(-5.4, -7.2), -1.2, -2.6], [Vector2(-3, -1), -1.2, 2.0], [Vector2(8, 11.5), -0.5, 1.0], [Vector2(11.5, 14), -0.5, -2.0],
	[Vector2(-24, 14.5), 0.0, 1.4], [Vector2(18.6, -28.2), 0.0, -1.5], [Vector2(-10, -26.5), 0.0, 2.8], [Vector2(-24, 24), -1.2, -0.8], [Vector2(-20.4, -8), 0.0, 3.0], [Vector2(2.0, 7.2), 0.0, -1.6]]

var rit := Rit.NIETS
var baan := 0
var s := 0.0                         ## meters langs de glijbaan
var v := 0.0
var kant := 0.0                      ## -1 .. 1: links of rechts tegen de wand
var _kant_v := 0.0
var top := 0.0                       ## hoogste snelheid van deze keer
var eenden: Array[bool] = []         ## welke badeendjes liggen er nog
var gepakt := 0
var plank := -1                      ## op welke duikplank staat de speler (-1 = geen)
var gewaarschuwd := 0                ## zo vaak floot de badmeester al
var spetter := Vector3.ZERO          ## laatste plons (x, y, hoogte) en hoe hard; `spetters` telt op
var spetter_hard := 0.0
var spetters := 0
var duik_record := 0.0               ## hoogste cijfer (bewaard)
var eend_record := 0                 ## bewaard
var snel_record := 0                 ## km/u in De Broekverliezer (bewaard)
var _veer := 0
var _geland := 0.0                   ## zo lang geleden landde je op de plank
var _fluit := 0.0
var _straf := 0.0
var _laatst := Vector2.INF
var _mensen: Array[Voetganger] = []
var _er_zijn := false
var _praat := 3.0
var _spel: Spel
var _rng := RandomNumberGenerator.new()

signal badpak_aan                    ## het poppetje moet opnieuw getekend worden


func _init(spel: Spel) -> void:
	_spel = spel
	_rng.seed = 88
	eenden.resize(Zwembad.EENDEN)
	eenden.fill(true)


func bewaar() -> Dictionary:
	return {"duik": duik_record, "eend": eend_record, "snel": snel_record}


func begin(d: Dictionary) -> void:
	_los()
	gewaarschuwd = 0
	duik_record = float(d.get("duik", 0.0))
	eend_record = int(d.get("eend", 0))
	snel_record = int(d.get("snel", 0))


# ---------------------------------------------------------------- de knop E

func _kan() -> bool:
	return _spel.te_voet and not _spel.reist() and not _spel.speler.in_lucht and Zwembad.op_terrein(_spel.speler.pos)


## 0..2 = een glijbaan, 3 = kleedhokje, 4 = patat, -1 = niets.
func bij() -> int:
	if not _kan():
		return -1
	var q := Zwembad.eigen(_spel.speler.pos)
	var h := _spel.speler.hoogte - Zwembad.VLOER
	for i in 3:
		var p := Zwembad.IN[i]
		if absf(h - p.y) < 0.8 and q.distance_to(Vector2(p.x, p.z)) < 1.7:
			return i
	if absf(h) < 0.8 and q.distance_to(Zwembad.KLEED_IN) < 2.4:
		return 3
	if absf(h) < 0.8 and q.distance_to(Zwembad.KRAAM_IN) < 2.4:
		return 4
	return -1


func hint() -> String:
	if rit == Rit.BANK:
		return "Strafbankje   nog %d s" % ceili(_straf)
	if rit == Rit.GLIJ:
		var tekst := "%d km/u" % roundi(v * 3.6)
		return tekst + ("   %d %s" % [gepakt, "badeendje" if gepakt == 1 else "badeendjes"] if baan == Zwembad.Baan.WILD else "")
	var sp := _spel.speler
	if sp.duikt:
		var t := "Salto: %s   Schroef: %s" % [_half(absf(sp.salto) / TAU), _half(absf(sp.schroef) / TAU)]
		return t
	match bij():
		0, 1, 2:
			return "E = glijden: %s" % Zwembad.NAMEN[bij()]
		3:
			return "E = gewone kleren aan" if sp.badpak else "E = badpak aan"
		4:
			return "E = patat eten (%s)" % Winkels.euro(PATAT)
	if plank >= 0 and _kan():
		return "Spring!   Vooruit = salto, opzij = schroef"
	if sp.zwemt and Zwembad.bad(sp.pos) >= 0:
		return "Zwemmen   (zwem naar de kant om eruit te klimmen)"
	return ""


## True = wij hebben iets met de knop gedaan.
func doe() -> bool:
	if rit != Rit.NIETS:
		if rit == Rit.BANK:
			_spel.melding.emit("Bob: \"Zitten blijven! Denk maar na over je voeten\"")
		return true
	if _spel.speler.duikt:
		return true
	var waar := bij()
	if waar < 0:
		if _kan() and _spel.speler.zwemt:
			_spel.melding.emit("Bob gooit een zwemband. Hij gooit mis")
			return true
		return false
	if waar < 3:
		if _spel.politie.sterren() > 0:
			_spel.melding.emit("Bob: \"Eerst die agenten kwijt! Die hebben geen badpak bij zich\"")
			return true
		_begin_glij(waar)
	elif waar == 3:
		zet_badpak(not _spel.speler.badpak)
		_spel.geluid.emit("deur", _spel.speler.pos, 0.5)
		_spel.melding.emit("Een streepjesbadpak uit 1920! Het kriebelt" if _spel.speler.badpak else "Je sokken zijn nat. Hoe dan?")
	elif not _spel.betaal(PATAT):
		_spel.melding.emit("Geen geld, geen patat")
	else:
		_spel.gezond.leven = minf(Gezondheid.MAX, _spel.gezond.leven + 40.0)
		_spel.geluid.emit("geld", _spel.speler.pos, 0.6)
		_spel.melding.emit(PATATJES[_rng.randi() % PATATJES.size()])
	return true


func zet_badpak(aan: bool) -> void:
	if _spel.speler.badpak != aan:
		_spel.speler.badpak = aan
		badpak_aan.emit()


# ---------------------------------------------------------------- elke tik

func tik(dt: float) -> void:
	var ver := _spel.speler_pos().distance_to(Zwembad.MIDDEN)
	var sp := _spel.speler
	if rit != Rit.NIETS and (not _spel.te_voet or _spel.binnen.kamer or sp.pos.distance_to(_laatst) > 0.5):
		_los()                                     # iemand heeft de speler ergens anders neergezet
	_tik_mensen(dt, ver)
	if ver > 100.0:
		plank = -1
		gewaarschuwd = 0
		if sp.badpak and (ver > 160.0 or not _spel.te_voet):
			zet_badpak(false)
			_spel.melding.emit("Je trekt snel je gewone kleren weer aan. Iedereen keek al")
		return
	match rit:
		Rit.GLIJ:
			_tik_glij(dt)
		Rit.BANK:
			_straf -= dt
			_zet(Zwembad.BANK, 0.1, 0.0)
			if _straf <= 0.0:
				_los()
				_zet(Zwembad.BANK + Vector2(1.0, 0.0), 0.0, 0.0)
				_spel.melding.emit("Bob: \"Zo. En nu LOPEN\"")
		_:
			_tik_plank(dt)
			_tik_badmeester(dt)
	_auto_uit_het_bad()


## Zet de speler neer: eigen meters, hoogte boven de tegels.
func _zet(p: Vector2, h: float, hoek: float) -> void:
	var sp := _spel.speler
	sp.pos = Zwembad.plek(p)
	sp.hoogte = Zwembad.VLOER + h
	sp.hoek = Zwembad.HOEK + hoek
	sp.snelheid = 0.0
	sp.vz = 0.0
	sp.in_lucht = false
	_laatst = sp.pos


func _los() -> void:
	rit = Rit.NIETS
	var sp := _spel.speler
	sp.zit = false
	sp.stuurt = false
	sp.in_stoel = false
	sp.duikt = false


func _plons(p: Vector2, hard: float) -> void:
	spetter = Vector3(p.x, p.y, Zwembad.peil(p))
	spetter_hard = clampf(hard, 0.2, 1.0)
	spetters += 1
	_spel.geluid.emit("plons", p, 0.4 + spetter_hard * 0.6)


# ---------------------------------------------------------------- glijden

func _begin_glij(b: int) -> void:
	var sp := _spel.speler
	rit = Rit.GLIJ
	baan = b
	s = 0.3
	v = 2.0
	top = 0.0
	kant = 0.0
	_kant_v = 0.0
	gepakt = 0
	eenden.fill(true)
	sp.zit = true
	sp.stuurt = true
	sp.schaatsen = false
	_zet_in_goot()
	_spel.melding.emit(["Pak de badeendjes! Links en rechts = sturen, vooruit = harder", "Vooruit = plat liggen en nog harder. Hou je broek vast!", "Voor kinderen tot 6 jaar. Niemand kijkt. Snel!"][b])


func _tik_glij(dt: float) -> void:
	var voor := 0.0
	var opzij := 0.0
	if _spel.mag_sturen():
		voor = Input.get_axis("loop_achteruit", "loop_vooruit")
		opzij = Input.get_axis("links", "rechts")
	var helling := -Zwembad.goot(baan, s).basis.x.y          # 1 = recht naar beneden
	var lang := Zwembad.lang(baan)
	var p := Zwembad.kromme(baan).sample_baked(s, true)
	if baan != Zwembad.Baan.WILD and p.y < 0.0:                # door het water uitglijden
		v -= (1.0 + v * 1.05) * dt
	else:
		v += (14.0 * helling - (0.012 - 0.004 * voor) * v * v + 0.5 * voor) * dt
		v = maxf(v, 2.6)
	s += v * dt
	top = maxf(top, v)
	# In de bocht drukt het water je tegen de buitenwand; onderin de goot zakt alles weer naar het midden.
	_kant_v += (-Zwembad.bocht(baan, s) * v * v * 0.6 + opzij * 9.0 - kant * 9.0 - _kant_v * 3.0) * dt
	kant += _kant_v * dt
	if absf(kant) > 1.0:
		kant = signf(kant)
		_kant_v = 0.0
	if baan == Zwembad.Baan.WILD:
		for i in Zwembad.EENDEN:
			var e := Zwembad.eendje(i)
			if eenden[i] and absf(e.x - s) < 0.7 and absf(e.y - kant) < 0.42:
				eenden[i] = false
				gepakt += 1
				_spel.geluid.emit("kwak", _spel.speler.pos, 0.6)
	if s >= lang - 0.1 or v < 0.9:
		_glij_klaar()
	else:
		_zet_in_goot()


func _zet_in_goot() -> void:
	var t := Zwembad.in_goot(baan, s, kant)
	var sp := _spel.speler
	_zet(Vector2(t.origin.x, t.origin.z), t.origin.y, atan2(t.basis.x.z, t.basis.x.x))
	sp.snelheid = 0.0
	sp.stoel = Transform3D(Basis(Vector3.UP, -Zwembad.HOEK), Vector3(Zwembad.MIDDEN.x, Zwembad.VLOER, Zwembad.MIDDEN.y)) * t * Transform3D(Basis.IDENTITY, Vector3(0, 0.22, 0))
	sp.in_stoel = true


func _glij_klaar() -> void:
	var sp := _spel.speler
	var hoek := sp.hoek
	var hard := v
	_los()
	sp.hoogte = maxf(_spel.grond_onder(sp.pos, sp.hoogte), Zwembad.peil(sp.pos) + Spel.DRIJF)
	sp.hoek = hoek
	sp.snelheid = minf(hard, 3.0)
	_plons(sp.pos, hard / 12.0)
	match baan:
		Zwembad.Baan.WILD:
			var record := gepakt > eend_record
			eend_record = maxi(eend_record, gepakt)
			if gepakt == Zwembad.EENDEN:
				_spel.verdien(PER_EEND * gepakt * 2, "ALLE badeendjes! Dubbel geld")
			elif gepakt > 0:
				_spel.verdien(PER_EEND * gepakt, "%d van de %d badeendjes gepakt%s" % [gepakt, Zwembad.EENDEN, ". Nieuw record!" if record else ""])
			else:
				_spel.melding.emit("Nul badeendjes. Ze lachen je uit. Kwak")
		Zwembad.Baan.KAMIKAZE:
			var kmu := roundi(top * 3.6)
			_spel.missies.uitslag.emit("%d km/u" % kmu, "Nieuw record!" if kmu > snel_record else "Je record: %d km/u" % snel_record, true)
			snel_record = maxi(snel_record, kmu)
			_spel.melding.emit("Je broek komt over een minuutje ook beneden")
		_:
			_spel.melding.emit("Een kleuter van vier geeft je een duim omhoog")


# ---------------------------------------------------------------- duiken

func _tik_plank(dt: float) -> void:
	var sp := _spel.speler
	_geland += dt
	if not _spel.te_voet or _spel.reist() or sp.duikt:
		return
	if not sp.in_lucht:
		plank = -1
		var q := Zwembad.eigen(sp.pos)
		for i in 2:
			var p: Array = Zwembad.PLANKEN[i]
			if p[1].grow(0.1).has_point(q) and absf(sp.hoogte - Zwembad.VLOER - p[2]) < 0.3:
				plank = i
		return
	if plank < 0 or sp.rolt or sp.parachute:
		return
	# Losgekomen van de plank: gesprongen of eraf gelopen.
	if sp.vz > 1.0:
		if plank == 0:                             # de lage plank veert: spring door voor meer hoogte
			_veer = _veer + 1 if _geland < 0.5 else 0
			sp.vz = minf(VEER + _veer * VEER_MEER, VEER_TOP)
			_spel.geluid.emit("boing", sp.pos, 0.4)
	else:
		_veer = 0
	sp.duikt = true
	sp.springt = false
	sp.salto = 0.0
	sp.schroef = 0.0
	sp.opgerold = 0.0
	sp.snelheid = clampf(sp.snelheid, 1.7 if plank == 1 or sp.vz < 1.0 else 0.0, 2.6)
	_draai = 0.0
	_schroef = 0.0
	plank = -1


var _draai := 0.0
var _schroef := 0.0


## Vallen na een sprong van de plank (in plaats van Gadgets.tik_lucht).
func tik_duik(sp: Poppetje, dt: float) -> void:
	var voor := 0.0
	var opzij := 0.0
	if _spel.mag_sturen():
		voor = Input.get_axis("loop_achteruit", "loop_vooruit")
		opzij = Input.get_axis("links", "rechts")
	sp.vz -= Spel.LUCHT_ZWAARTEKRACHT * dt
	if absf(voor) > 0.3 or absf(opzij) > 0.3:      # stil springen = veren op de plank; doe je iets, dan ga je er ook af
		sp.snelheid = maxf(sp.snelheid, 1.7)
	if absf(voor) > 0.3:
		_draai = move_toward(_draai, voor * DRAAI, 34.0 * dt)
	else:                                          # strekken: je draait bijna niet meer
		_draai = move_toward(_draai, signf(_draai) * GESTREKT if absf(_draai) > GESTREKT else _draai, 40.0 * dt)
	_schroef = move_toward(_schroef, opzij * 10.0, 40.0 * dt)
	sp.salto += _draai * dt
	sp.schroef += _schroef * dt
	sp.opgerold = move_toward(sp.opgerold, 1.0 if absf(voor) > 0.3 else 0.0, 7.0 * dt)


## De voeten (of het hoofd, of de buik) raken iets.
func geland(in_water: bool, val: float) -> void:
	var sp := _spel.speler
	sp.duikt = false
	if not in_water:
		var q := Zwembad.eigen(sp.pos)
		if Zwembad.PLANKEN[0][1].grow(0.3).has_point(q) and val < 14.0 and sp.hoogte > Zwembad.VLOER + 2.0:
			_geland = 0.0                          # weer op de plank: spring meteen door
			_spel.geluid.emit("boing", sp.pos, 0.25)
			return
		if val > 5.0:
			_spel.melding.emit("NAAST het water. Bob houdt een hand voor zijn ogen")
		_spel.gezond.val(val)
		return
	var c := cijfer(sp.salto, sp.schroef, sp.opgerold)
	_plons(sp.pos, 1.0 if c[1] == "BOMMETJE!" else 0.75 if c[1] == "BUIKLANDING!" else 0.3)
	if c[1] == "BUIKLANDING!":
		_spel.gezond.pijn(5.0)
		_spel.geluid.emit("oef", sp.pos, 0.8)
	var p: float = c[0]
	var record := p > duik_record
	duik_record = maxf(duik_record, p)
	_spel.missies.uitslag.emit("%s" % _punt(p), "%s%s" % [c[1], "   Nieuw record!" if record else ""], p >= 5.0)
	if p >= 6.0:
		_spel.verdien(roundi(p * PER_PUNT), "De jury juicht")
		_spel.geluid.emit("juich", sp.pos, 0.3 + p * 0.05)
	elif c[1] == "BOMMETJE!":
		_spel.melding.emit("Bob is nat. Zijn patat ook")


## Wat vindt de jury ervan? [cijfer 0..10, naam van de sprong]
static func cijfer(salto: float, schroef: float, opgerold: float) -> Array:
	if opgerold > 0.6:
		return [5.0, "BOMMETJE!"]
	var a := fposmod(salto, PI)
	var scheef := minf(a, PI - a)                  # 0 = netjes rechtop of recht op je hoofd
	if scheef > 1.05:
		return [1.0, "BUIKLANDING!"]
	var salto_half := roundi(absf(salto) / PI)
	var schroef_half := floori((absf(schroef) + 0.5) / PI)
	var mooi := 1.0 - clampf((scheef - HOOFD) / 0.9, 0.0, 0.75)
	var c := (3.5 + salto_half * 1.1 + schroef_half * 0.7) * mooi
	var naam := ""
	if salto_half >= 2:
		naam = ["", "", "Salto", "Anderhalve salto", "Dubbele salto", "Tweeënhalve salto", "Driedubbele salto"][mini(salto_half, 6)]
		if salto < 0.0:
			naam += " achterover"
	else:
		naam = "Duik" if salto_half == 1 else "Kaars"
	if schroef_half >= 1:
		naam += " met %s schroef" % _half(schroef_half * 0.5)
	if mooi < 0.7:
		naam += " (een beetje scheef)"
	return [snappedf(clampf(c, 1.0, 10.0), 0.5), naam]


## 1.5 -> "1½"
static func _half(n: float) -> String:
	var h := floori(n * 2.0 + 0.1)
	if h % 2 == 0:
		return str(h / 2)
	return ("" if h == 1 else str(h / 2)) + "½"


static func _punt(p: float) -> String:
	return _half(p)


# ---------------------------------------------------------------- de badmeester

func _tik_badmeester(dt: float) -> void:
	_fluit -= dt
	var sp := _spel.speler
	if _fluit > 0.0 or not _kan() or not _er_zijn or sp.rolt or absf(sp.snelheid) < TE_HARD or absf(sp.hoogte - Zwembad.VLOER) > 0.3 or not Zwembad.TERREIN.has_point(Zwembad.eigen(sp.pos)):
		if _fluit < -45.0:
			gewaarschuwd = 0                             # vergeven en vergeten
		return
	_fluit = 3.5
	gewaarschuwd += 1
	_spel.geluid.emit("fluit", Zwembad.plek(Zwembad.STOEL), 0.9)
	if not _mensen.is_empty():
		_mensen[0].zeg(FLUIT[mini(gewaarschuwd, 3) - 1])
	if gewaarschuwd <= 3:
		_spel.melding.emit("Badmeester Bob: \"%s\"" % FLUIT[gewaarschuwd - 1])
		return
	gewaarschuwd = 0
	rit = Rit.BANK
	_straf = STRAF
	sp.zit = true
	sp.stuurt = true
	_zet(Zwembad.BANK, 0.1, 0.0)
	_spel.verplaatst.emit()
	_spel.melding.emit("Bob: \"En nu acht tellen op het bankje!\"")


## Een auto in het zwembad? Die staat even later weer bij de poort.
func _auto_uit_het_bad() -> void:
	var a := _spel.auto
	if a.in_lucht or a.vliegt or Zwembad.bad(a.pos) < 0 or a.hoogte > Zwembad.VLOER - 0.2:
		return
	_plons(a.pos, 1.0)
	a.pos = Zwembad.plek(Vector2(8.0, -41.0))
	a.hoek = Zwembad.HOEK - PI * 0.5
	a.snelheid = 0.0
	a.hoogte = _spel.terrein.hoogte(a.pos)
	_spel.wagenpark.verplaatst(a)
	_spel.verplaatst.emit()
	_spel.geluid.emit("fluit", a.pos, 0.9)
	_spel.melding.emit("Bob: \"Auto's moeten EERST douchen!\" Hij sleept hem naar de poort")


# ---------------------------------------------------------------- mensen

func _tik_mensen(dt: float, ver: float) -> void:
	var vg := _spel.voetgangers
	if not _er_zijn:
		if ver < minf(ZIET, vg.afstand) and _spel.terrein.is_klaar(Zwembad.MIDDEN) and _spel.terrein.is_klaar(Zwembad.plek(Zwembad.TERREIN.position)) and _spel.terrein.is_klaar(Zwembad.plek(Zwembad.TERREIN.end)):
			_er_zijn = true
			for i in mini(MENSEN.size(), roundi(vg.maximaal * 0.35 * _spel.klimaat.mensen_factor()) + 3):
				_mensen.append(_maak(MENSEN[i], i == 0))
		return
	if ver > ZIET + 30.0:
		for w in _mensen:
			w.weg_ermee = true
		_mensen.clear()
		_er_zijn = false
		return
	for w in _mensen:
		if w.staat == Voetganger.Staat.LOOPT:
			w.staat = Voetganger.Staat.WACHT
	_praat -= dt
	if _praat <= 0.0 and not _mensen.is_empty():
		_praat = 4.0
		var i := _rng.randi() % _mensen.size()
		if _mensen[i].pos.distance_to(_spel.speler_pos()) < 14.0 and _mensen[i].staat == Voetganger.Staat.WACHT:
			_mensen[i].zeg(BOB[_rng.randi() % BOB.size()] if i == 0 else GASTEN[_rng.randi() % GASTEN.size()])


func _maak(m: Array, bob: bool) -> Voetganger:
	var w := Voetganger.new(_rng)
	w.pos = Zwembad.plek(m[0])
	w.hoogte = Zwembad.VLOER + m[1]
	w.grond = w.hoogte
	w.hoek = Zwembad.HOEK + m[2]
	if bob:
		w.shirt = Color(0.95, 0.95, 0.95)
		w.broek = Color(0.85, 0.15, 0.12)
	w.heeft_paraplu = false
	w.staat = Voetganger.Staat.WACHT
	_spel.voetgangers.op_weg_bij(w, _spel.verkeer.banen.dichtstbij(w.pos, Vector2.ZERO).weg)
	_spel.voetgangers.mensen.push_front(w)
	return w
