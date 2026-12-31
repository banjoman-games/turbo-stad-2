class_name Skien
extends RefCounted
## Skiën op De Blauwe Bil (Spel.skien): met de lift omhoog, een race naar beneden tegen Oma Rollator, langs de poortjes en
## over de schansen. Vallen = je wordt een rollende sneeuwbal. Zolang `rit` niet NIETS is, zetten wij de speler neer.

enum Rit {NIETS, WACHT, LIFT, AF, SKI, BAL, UIT}

## [naam, zo lang doet Oma erover (s), prijs]
const KLASSEN := [["Groene Piste", 28.0, 750], ["Rode Piste", 24.5, 2000], ["Zwarte Piste", 21.5, 5000]]
const STRAF := 2.0                   ## per gemist poortje (s)
const POORT_HALF := 2.7
const POORT_DUW := 1.3               ## een goed poortje geeft vaart (m/s)
const CHOCO := 4
const ZIET := 75.0
const PIET := ["De lift is gratis. Naar beneden ook, maar dan sneller.", "Handen, voeten en tong binnenboord!", "Oma Rollator traint hier al sinds 1952.", "Remmen? Dat leer je vanzelf. Bij de finish."]
const GASTEN := ["Mijn neus is eraf gevroren. Heb jij hem gezien?", "Ik ski al tien jaar. Ik ben nog nooit beneden gekomen.", "Hup Oma! HUP OMA!", "Au. Au. Au. Morgen weer!"]
const OMA_WINT := ["Oma: \"Te langzaam, jongeling! Ik heb al soep gemaakt.\"", "Oma: \"Ik had tijd om een trui te breien. Voor jou.\"", "Oma: \"En ik had de handrem er nog op!\""]
## [plek, kijkrichting, shirt]
const MENSEN := [[Skipiste.PIET, 0.6, Color(0.9, 0.3, 0.15)], [Vector2(-16.5, -18.6), -PI * 0.5, Color(0.45, 0.28, 0.18)], [Vector2(2.0, -15.2), -1.4, Color(0.3, 0.6, 0.9)], [Vector2(5.0, -14.8), -1.7, Color(0.95, 0.75, 0.2)]]

var rit := Rit.NIETS
var tijd := 0.0
var klok := 0.0                      ## racetijd (s)
var straf := 0.0
var v := 0.0
var richting := 0.0
var s := 0.0
var kant := 0.0
var vz := 0.0
var in_lucht := false
var hurkt := false
var stuur := 0.0
var draai := 0.0                     ## 0..1: rondje in de lucht (0 = nee)
var bal := 0.0                       ## straal van de sneeuwbal om je heen
var lift_t := 0.0                    ## de lift draait altijd door
var stoel_nr := -1
var volgende := 0                    ## het volgende poortje
var goed := 0
var poortjes: Array[Vector2] = []
var gehaald: Array[int] = []         ## per poortje: 0 = nog niet, 1 = goed, -1 = gemist (voor de weergaven)
var oma_s := 0.0
var gewonnen := 0                    ## zoveel klassen, bewaard
var beste := 0.0                     ## snelste tijd, bewaard
var races := 0                       ## zo vaak van Oma gewonnen, bewaard
var klasse := 0
var _tel := 0
var _laatst := Vector2.INF
var _diep := 0.0
var _mensen: Array[Voetganger] = []
var _praat := 3.0
var _spel: Spel
var _rng := RandomNumberGenerator.new()


func _init(spel: Spel) -> void:
	_spel = spel
	_rng.randomize()
	poortjes = Skipiste.poortjes()
	gehaald.resize(poortjes.size())


func bewaar() -> Dictionary:
	return {"gewonnen": gewonnen, "beste": beste, "races": races}


func begin(d: Dictionary) -> void:
	_los()
	gewonnen = clampi(int(d.get("gewonnen", 0)), 0, KLASSEN.size())
	beste = float(d.get("beste", 0.0))
	races = int(d.get("races", 0))


## Wie nu opslaat, staat straks weer beneden bij de lift.
static func veilig() -> Vector3:
	var p := Skipiste.plek(Skipiste.LIFT_IN)
	return Vector3(p.x, p.y, Skipiste.VLOER)


func racet() -> bool:
	return rit in [Rit.AF, Rit.SKI, Rit.BAL, Rit.UIT]


# ---------------------------------------------------------------- de knop E

func _bij(p: Vector2, ver: float, hoogte: float) -> bool:
	var sp := _spel.speler
	return _spel.te_voet and not _spel.reist() and not sp.in_lucht and absf(sp.hoogte - hoogte) < 1.5 and Skipiste.eigen(sp.pos).distance_to(p) < ver


func hint() -> String:
	match rit:
		Rit.WACHT:
			return "Daar komt je stoeltje..."
		Rit.LIFT:
			return "Lekker zitten. Niet wiebelen!"
		Rit.AF:
			return "Vooruit = hurken, achteruit = remmen"
		Rit.SKI:
			return ("E = rondje draaien!" if draai == 0.0 else "") if in_lucht else "E = ski's uit" if v < 2.0 and klok > 3.0 else ""
		Rit.BAL, Rit.UIT:
			return ""
	if _spel.speler_pos().distance_squared_to(Skipiste.O) > 45000.0:
		return ""
	if _bij(Skipiste.LIFT_IN, 2.6, Skipiste.VLOER):
		return "E = de skilift in (gratis)"
	if _bij(Skipiste.HUT_IN, 1.8, Skipiste.VLOER):
		return "E = warme chocolademelk (%s)" % Winkels.euro(CHOCO)
	if _bij(Skipiste.BOVEN, 6.0, Skipiste.TOP.y):
		return "E = skiën tegen Oma (%s)" % KLASSEN[mini(gewonnen, KLASSEN.size() - 1)][0]
	return ""


func doe() -> bool:
	if rit != Rit.NIETS:
		if rit == Rit.SKI and in_lucht and draai == 0.0:
			draai = 0.001
			_spel.geluid.emit("zoef", _spel.speler.pos, 0.6)
		elif rit == Rit.SKI and not in_lucht and v < 2.0 and klok > 3.0:
			_los()
			_spel.melding.emit("Je loopt verder. Oma wint, zwaait en eet jouw taart op")
		return true
	if hint() == "":
		return false
	if _bij(Skipiste.LIFT_IN, 2.6, Skipiste.VLOER):
		if _spel.politie.sterren() > 0:
			_spel.melding.emit("Piste-Piet: \"Geen boeven in mijn stoeltjes. Die krijg je er nooit meer uit.\"")
			return true
		_zet_rit(Rit.WACHT)
		stoel_nr = _volgende_stoel()
	elif _bij(Skipiste.HUT_IN, 1.8, Skipiste.VLOER):
		if _spel.betaal(CHOCO):
			_spel.gezond.leven = minf(Gezondheid.MAX, _spel.gezond.leven + 35.0)
			_spel.geluid.emit("slurp", _spel.speler.pos, 0.6)
			_spel.melding.emit(["Heerlijk! Je hebt nu een snor van slagroom", "AU, heet! Lekker. AU! Lekker. AU!", "Met drie marshmallows. En een want. O, die hoort er niet in"].pick_random())
		else:
			_spel.melding.emit("Geen geld. Je mag wel even aan de damp ruiken")
	else:
		_begin_race()
	return true


func _zet_rit(r: Rit) -> void:
	rit = r
	tijd = 0.0
	_laatst = _spel.speler.pos


## Welk stoeltje komt als eerste beneden langs?
func _volgende_stoel() -> int:
	var beste_nr := 0
	var ver := INF
	for i in Skipiste.STOELEN:
		var u := fposmod(-stoel_u(i), Skipiste.lift_lang() * 2.0)
		if u > 1.0 and u < ver:
			ver = u
			beste_nr = i
	return beste_nr


func stoel_u(i: int) -> float:
	return fposmod(lift_t * Skipiste.LIFT_V + i * Skipiste.lift_lang() * 2.0 / Skipiste.STOELEN, Skipiste.lift_lang() * 2.0)


## Alles los: de speler staat weer op zijn eigen benen.
func _los() -> void:
	if rit == Rit.NIETS:
		return
	rit = Rit.NIETS
	var sp := _spel.speler
	sp.zit = false
	sp.skiet = false
	sp.hurkt = false
	sp.snelheid = 0.0
	sp.vz = 0.0
	sp.in_lucht = false
	sp.hoogte = _spel.grond_onder(sp.pos, sp.hoogte + 0.5)
	bal = 0.0
	draai = 0.0
	stoel_nr = -1


# ---------------------------------------------------------------- elke tik

func tik(dt: float) -> void:
	lift_t += dt
	_tik_mensen(dt)
	if rit == Rit.NIETS:
		return
	tijd += dt
	var sp := _spel.speler
	if not _spel.te_voet or _spel.binnen.kamer or _spel.zit_vast() or sp.pos.distance_to(_laatst) > 0.5:
		var hier := sp.pos                         # iemand anders heeft hem verplaatst
		var h := sp.hoogte
		_los()
		sp.pos = hier
		sp.hoogte = h
		return
	match rit:
		Rit.WACHT:
			var u := stoel_u(stoel_nr)
			sp.snelheid = 0.0
			sp.hoek = lerp_angle(sp.hoek, _lift_hoek(), minf(1.0, dt * 6.0))
			if u < Skipiste.lift_lang() * 0.5:
				_zet_rit(Rit.LIFT)
				sp.zit = true
				_spel.geluid.emit("zoef", sp.pos, 0.5)
				_spel.melding.emit("Hop, erin! Beneden zie je Iglodorp steeds kleiner worden")
		Rit.LIFT:
			_tik_lift()
		Rit.AF:
			sp.snelheid = 0.0
			var n := ceili(3.0 - tijd)
			if n != _tel and n > 0:
				_tel = n
				_spel.geluid.emit("startpiep", sp.pos, 0.7)
				_spel.melding.emit(str(n), true)
			if tijd >= 3.0:
				_zet_rit(Rit.SKI)
				v = 4.0
				_spel.geluid.emit("startpiep", sp.pos, 1.0)
				_spel.melding.emit("GAAN!", true)
		Rit.SKI:
			_tik_klok(dt)
			_tik_ski(dt)
		Rit.BAL:
			_tik_klok(dt)
			_tik_bal(dt)
		Rit.UIT:
			_tik_uit(dt)
	_laatst = sp.pos


func _lift_hoek() -> float:
	return Vector2(Skipiste.LIFT_B.x - Skipiste.LIFT_A.x, Skipiste.LIFT_B.z - Skipiste.LIFT_A.z).angle()


func _tik_lift() -> void:
	var sp := _spel.speler
	var u := stoel_u(stoel_nr)
	if u > Skipiste.lift_lang() - 2.0:
		_los()
		sp.pos = Skipiste.plek(Skipiste.BOVEN)
		sp.hoogte = _spel.terrein.hoogte(sp.pos)
		sp.hoek = Skipiste.richting(0.0)
		_spel.melding.emit("De top van de Snotterhorn! Oma Rollator staat al te wachten")
		return
	var t := Skipiste.stoel(u)
	sp.pos = Skipiste.plek(Vector2(t.origin.x, t.origin.z))
	sp.hoogte = t.origin.y - 0.45
	sp.hoek = _lift_hoek()
	sp.snelheid = 0.0


func _begin_race() -> void:
	var sp := _spel.speler
	klasse = mini(gewonnen, KLASSEN.size() - 1)
	s = 1.0
	kant = 1.8
	v = 0.0
	vz = 0.0
	klok = 0.0
	straf = 0.0
	volgende = 0
	goed = 0
	oma_s = 1.0
	in_lucht = false
	draai = 0.0
	bal = 0.0
	_tel = 0
	_stijg = 0.0
	gehaald.fill(0)
	richting = Skipiste.richting(s)
	sp.pos = Skipiste.plek(Skipiste.op(s, kant))
	sp.hoogte = _spel.terrein.hoogte(sp.pos)
	sp.hoek = richting
	sp.skiet = true
	sp.schaatsen = false
	_zet_rit(Rit.AF)
	_spel.melding.emit("Oma Rollator: \"Opzij, jongeling! Ik moet voor het eten thuis zijn.\"")


## Oma gaat rustig weg en dan steeds harder. Ze mist nooit een poortje.
func _tik_klok(dt: float) -> void:
	klok += dt
	var f := clampf(klok / KLASSEN[klasse][1], 0.0, 1.0)
	oma_s = lerpf(1.0, eind(), f * 0.75 + f * f * 0.25)


static func eind() -> float:
	return Skipiste.lengte - Skipiste.EINDE


## Zo staat Oma nu op de piste: (s, kant).
func oma() -> Vector2:
	return Vector2(oma_s, -1.8 if oma_s < 8.0 else sin(oma_s * 0.165) * 2.2)


func _tik_ski(dt: float) -> void:
	var sp := _spel.speler
	var voor := 0.0
	var opzij := 0.0
	if _spel.mag_sturen():
		voor = Input.get_axis("loop_achteruit", "loop_vooruit")
		opzij = Input.get_axis("links", "rechts")
	stuur = lerpf(stuur, opzij, minf(1.0, dt * 9.0))
	hurkt = voor > 0.5 and v > 3.0
	var kijk := Vector2.from_angle(richting)
	if in_lucht:
		richting += stuur * 0.5 * dt
		vz -= 9.8 * dt
		sp.hoogte += vz * dt
		if draai > 0.0 and draai < 1.0:
			draai = minf(1.0, draai + dt / 0.62)
	else:
		richting += stuur * (2.1 - clampf(v / 22.0, 0.0, 1.0) * 0.8) * dt
		var helling := (_spel.terrein.hoogte(sp.pos + kijk) - _spel.terrein.hoogte(sp.pos - kijk)) * 0.5
		var a := -9.8 * helling - 0.35 - (0.0062 if hurkt else 0.0095) * v * v - absf(stuur) * v * 0.07
		if voor < -0.5:
			a -= 7.5
		elif voor > 0.5 and v < 3.5:
			a += 4.0                                   # stokken gebruiken
		if absf(kant) > Skipiste.HALF + 1.5:        # naast de piste: diepe sneeuw
			a -= v * 0.45
			_diep += dt
			if _diep > 0.5 and _diep - dt <= 0.5:
				_spel.melding.emit("Diepe sneeuw! Terug naar de piste", true)
		else:
			_diep = 0.0
		v = clampf(v + a * dt, 0.0, 30.0)
	sp.pos += Vector2.from_angle(richting) * v * dt
	var duw := _spel._duw_speler(sp.pos, sp.hoogte)
	sp.pos += duw
	if duw.length() > 0.02 and v > 5.0:
		_val("BOEM! Dat was iets hards")
		return
	var g := _spel.terrein.hoogte(sp.pos)
	if in_lucht:
		if sp.hoogte <= g:
			sp.hoogte = g
			in_lucht = false
			if draai > 0.0 and draai < 0.93:
				_val("Net niet rond! HAP, sneeuw")
				return
			_spel.geluid.emit("plof", sp.pos, 0.4)
			if draai > 0.0:
				v += 2.0
				_spel.verdien(50, "voor een rondje in de lucht")
			draai = 0.0
	else:
		var val := (g - sp.hoogte) / dt               # zo hard gaat de grond omhoog of omlaag
		if g < sp.hoogte + _stijg * dt - 0.13:
			in_lucht = true                        # de schans houdt op
			vz = clampf(_stijg, -2.0, 3.0) + v * 0.12
			_spel.geluid.emit("zoef", sp.pos, 0.8)
		else:
			_stijg = val
			sp.hoogte = g
	sp.in_lucht = false
	sp.snelheid = 0.0
	sp.hurkt = hurkt or in_lucht
	sp.hoek = richting + draai * TAU
	_kijk_waar()


var _stijg := 0.0


## Poortjes, finish, en of hij nog op de berg is.
func _kijk_waar() -> void:
	var q := Skipiste.eigen(_spel.speler.pos)
	var sk := Skipiste.zoek(q, s)
	s = sk.x
	kant = sk.y
	while volgende < poortjes.size() and s >= poortjes[volgende].x:
		var raak := absf(kant - poortjes[volgende].y) < POORT_HALF
		gehaald[volgende] = 1 if raak else -1
		volgende += 1
		if raak:
			goed += 1
			if rit == Rit.SKI:
				v += POORT_DUW
			_spel.geluid.emit("klik", _spel.speler.pos, 0.9)
		else:
			straf += STRAF
			_spel.geluid.emit("beh", _spel.speler.pos, 0.4)
			_spel.melding.emit("Poortje gemist! +%d tellen" % roundi(STRAF), true)
	if s >= eind():
		_finish()
	elif absf(kant) > 38.0:
		_los()
		_spel.melding.emit("Je bent de piste kwijt. Een pinguïn wijst je de weg naar beneden")


func _val(tekst: String) -> void:
	_zet_rit(Rit.BAL)
	v = clampf(v, 7.0, 13.0)
	in_lucht = false
	draai = 0.0
	bal = 0.5
	_spel.speler.skiet = false
	_spel.geluid.emit("oef", _spel.speler.pos, 0.9)
	_spel.melding.emit(tekst + ". Je bent nu een SNEEUWBAL!", true)


## Rollen over de piste, steeds dikker, en dan: PLOF.
func _tik_bal(dt: float) -> void:
	var sp := _spel.speler
	bal = minf(1.35, bal + dt * 0.45)
	v = move_toward(v, 11.0, dt * 4.0)
	var doel := Skipiste.op(minf(s + 7.0, Skipiste.lengte), clampf(kant, -4.0, 4.0) * 0.8)
	richting = lerp_angle(richting, (doel - Skipiste.eigen(sp.pos)).angle(), minf(1.0, dt * 8.0))
	sp.pos += Vector2.from_angle(richting) * v * dt
	sp.hoogte = _spel.terrein.hoogte(sp.pos)
	sp.hoek = richting
	_kijk_waar()
	if rit == Rit.BAL and tijd > 1.9:
		bal = 0.0
		v = 1.0
		_diep = 0.0
		sp.skiet = true
		_stijg = 0.0
		_zet_rit(Rit.SKI)
		richting = Skipiste.richting(s)
		_spel.geluid.emit("plof", sp.pos, 0.8)
		_spel.melding.emit("PLOF! Er zit sneeuw op plekken waar geen sneeuw hoort", true)


func _finish() -> void:
	bal = 0.0
	var sp := _spel.speler
	sp.skiet = true
	draai = 0.0
	in_lucht = false
	_zet_rit(Rit.UIT)
	var totaal := klok + straf
	var oma_tijd: float = KLASSEN[klasse][1]
	var record := beste <= 0.0 or totaal < beste
	if record:
		beste = totaal
	var tekst := "Jij: %s   Oma: %s   Poortjes: %d van %d" % [Races.klok(totaal), Races.klok(oma_tijd), goed, poortjes.size()]
	if totaal < oma_tijd:
		races += 1
		var eerst := klasse >= gewonnen
		gewonnen = maxi(gewonnen, klasse + 1)
		_spel.missies.uitslag.emit("GEWONNEN!", tekst, true)
		_spel.verdien(KLASSEN[klasse][2] if eerst else KLASSEN[klasse][2] / 4, "gewonnen van Oma op de %s" % KLASSEN[klasse][0])
		if eerst:
			_spel.melding.emit("Oma: \"Goed gedaan! De volgende keer doe ik mijn rollator uit.\"" if klasse < KLASSEN.size() - 1 else "Oma: \"Verslagen! Jij bent nu Kampioen van de Blauwe Bil. Doet die van jou ook pijn?\"")
	else:
		_spel.missies.uitslag.emit("OMA WINT!", tekst, false)
		_spel.melding.emit(OMA_WINT.pick_random())
	if record:
		_spel.melding.emit("Nieuw record: %s!" % Races.klok(totaal))


## Uitglijden na de finish.
func _tik_uit(dt: float) -> void:
	var sp := _spel.speler
	v = move_toward(v, 0.0, dt * 14.0)
	sp.pos += Vector2.from_angle(richting) * v * dt
	sp.pos += _spel._duw_speler(sp.pos, sp.hoogte)
	sp.hoogte = _spel.terrein.hoogte(sp.pos)
	sp.hurkt = false
	sp.hoek = richting + smoothstep(0.0, 0.5, tijd) * 1.2      # met een mooie draai
	if v <= 0.0 and tijd > 1.6:
		_los()


## Voor de grote tekst boven in beeld.
func tekst() -> String:
	if not racet() or rit == Rit.UIT:
		return ""
	if rit == Rit.AF:
		return "%s: wees sneller dan %s" % [KLASSEN[klasse][0], Races.klok(KLASSEN[klasse][1])]
	var ver := roundi(s - oma_s)
	return "%s%s   poortjes %d van %d\n%s" % [Races.klok(klok), "  +%d" % roundi(straf) if straf > 0.0 else "", goed, volgende,
			"Jij ligt %d m voor!" % ver if ver > 0 else "Oma ligt %d m voor!" % -ver]


# ---------------------------------------------------------------- mensen

func _tik_mensen(dt: float) -> void:
	var vg := _spel.voetgangers
	var ver := _spel.speler_pos().distance_to(Skipiste.plek(Skipiste.LIFT_IN))
	if _mensen.is_empty():
		if ver < minf(ZIET, vg.afstand) and [Skipiste.TERREIN.position, Skipiste.TERREIN.end, Vector2(-62, -13), Vector2(22, -46)].all(func(p): return _spel.terrein.is_klaar(Skipiste.plek(p))):
			for q: Array in MENSEN:
				var w := Voetganger.new(_rng)
				w.pos = Skipiste.plek(q[0])
				w.hoogte = Skipiste.VLOER
				w.grond = w.hoogte
				w.hoek = q[1]
				w.shirt = q[2]
				w.heeft_paraplu = false
				w.staat = Voetganger.Staat.WACHT
				vg.op_weg_bij(w, _spel.verkeer.banen.dichtstbij(w.pos, Vector2.ZERO).weg)
				vg.mensen.push_front(w)
				_mensen.append(w)
		return
	if ver > ZIET + 30.0 or not vg.mensen.has(_mensen[0]):
		for w in _mensen:
			w.weg_ermee = true
		_mensen.clear()
		return
	for w in _mensen:
		if w.staat == Voetganger.Staat.LOOPT:
			w.staat = Voetganger.Staat.WACHT
	_praat -= dt
	if _praat > 0.0:
		return
	_praat = 5.5
	var i := _rng.randi() % _mensen.size()
	if _mensen[i].pos.distance_to(_spel.speler_pos()) < 13.0 and _mensen[i].staat == Voetganger.Staat.WACHT:
		_mensen[i].zeg((PIET if i == 0 else GASTEN).pick_random())
