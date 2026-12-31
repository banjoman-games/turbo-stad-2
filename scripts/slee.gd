class_name Slee
extends RefCounted
## De hondenslee van Slee-Sjaan (Spel.slee): je huisdier trekt hem. Los rondrijden door heel Brrrland, of de Glibberrace van
## drie ronden over het ijs. Zolang `rit` niet NIETS is, zetten wij de speler en het trekdier neer.

enum Rit {NIETS, VRIJ, AF, RACE, UIT}

const RONDEN := 3
## [naam, snelheid van de anderen (m/s), prijs]
const KLASSEN := [["Bibberbeker", 11.2, 750], ["IJspegelbeker", 12.4, 2000], ["Gouden Snotneus", 13.3, 5000]]
## Per soort: [gewone snelheid, sprint, zoveel puf, draaien, grip op het ijs, wat Sjaan erover zegt]
const TREKKERS := {
	Dieren.Soort.HOND: [11.5, 16.0, 1.0, 1.9, 2.4, "Een hond! Die is hiervoor gemaakt."],
	Dieren.Soort.KAT: [12.0, 16.8, 0.85, 2.1, 2.4, "Een kat? Snel, ja. Maar alleen als ZIJ er zin in heeft."],
	Dieren.Soort.PINGUIN: [11.5, 16.2, 1.1, 1.8, 3.6, "Een pinguïn! Die gaat op zijn buik de bocht om."]}
const DIER_VOOR := 3.6                ## het dier loopt zoveel meter voor de bestuurder
const REM := 9.0
const KOEKJE := 0.3                   ## zoveel puf geeft een koekje op de baan
const ZIET := 80.0
const SJAAN := ["Niet loslaten! De slee stopt niet voor jou.", "Gele sneeuw? Niet eten.", "De koe van Boer Bevroren is sneller dan je denkt.", "Er zitten gaten in het ijs. Vraag maar aan mijn vorige slee."]
const KIJKERS := ["Ik heb mijn geld op de koe gezet!", "Waarom is hier een kameel?", "HUP SCHAAP!", "Mijn tenen zijn al een uur stil."]
const TEGEN := [["Boer Bevroren", Dieren.Soort.KOE, Color(0.94, 0.93, 0.9), Color(0.2, 0.4, 0.7), "Boe! Dat betekent: opzij!"],
	["Wollige Wim", Dieren.Soort.SCHAAP, Color(0.94, 0.92, 0.85), Color(0.3, 0.6, 0.3), "Mijn trui trekt mijn slee!"],
	["Sjeik Sjaal", Dieren.Soort.KAMEEL, Color(0.8, 0.62, 0.38), Color(0.92, 0.9, 0.85), "Waar is het zand?!"]]


class Tegen:
	var naam := ""
	var kleur := Color.WHITE
	var dier: Dieren.Dier
	var totaal := 0.0                 ## meters vanaf de streep
	var kant := 0.0
	var wil := 0.0                    ## daar stuurt hij heen
	var v := 0.0
	var pos := Vector2.ZERO
	var hoek := 0.0
	var klaar := 0.0                  ## zijn tijd (0 = rijdt nog)
	var boos := 0.0                   ## even geen nieuwe botsing

var rit := Rit.NIETS
var tijd := 0.0
var klok := 0.0
var richting := 0.0
var vaart := Vector2.ZERO             ## waar de slee echt heen glijdt (m/s)
var stuur := 0.0
var puf := 1.0
var snacks := 0
var s := 0.0
var kant := 0.0
var totaal := 0.0
var klasse := 0
var nat := 0.0                        ## > 0: je klimt net uit een wak
var tegen: Array[Tegen] = []
var koekjes: Array[float] = []        ## per koekje: > 0 = nog zoveel seconden weg
var hopen: Array[float] = []
var slee_plek := Sledebaan.plek(Sledebaan.STAAT)
var slee_hoek := -0.6
var gewonnen := 0                     ## bekers, bewaard
var races := 0                        ## gewonnen races, bewaard
var beste := 0.0                      ## snelste tijd, bewaard
var _leen: Dieren.Dier                ## het leendier van Sjaan
var _likt := 0.0
var _lik_op := INF
var _tel := 0
var _bots := 0.0
var _laatst := Vector2.INF
var _mensen: Array[Voetganger] = []
var _praat := 3.0
var _spel: Spel
var _rng := RandomNumberGenerator.new()


func _init(spel: Spel) -> void:
	_spel = spel
	_rng.randomize()
	koekjes.resize(Sledebaan.KOEKJES.size())
	hopen.resize(Sledebaan.HOPEN.size())


func bewaar() -> Dictionary:
	return {"gewonnen": gewonnen, "races": races, "beste": beste}


func begin(d: Dictionary) -> void:
	_los()
	_zet_terug()
	gewonnen = clampi(int(d.get("gewonnen", 0)), 0, KLASSEN.size())
	races = int(d.get("races", 0))
	beste = float(d.get("beste", 0.0))


## Wie nu opslaat, staat straks weer bij Sjaan.
static func veilig() -> Vector3:
	var p := Sledebaan.plek(Sledebaan.BAAS + Vector2(1.6, 0.0))
	return Vector3(p.x, p.y, VerreLanden.IJS_HOOGTE)


func racet() -> bool:
	return rit in [Rit.AF, Rit.RACE, Rit.UIT]


## Beweegt dit script het huisdier?
func stuurt() -> bool:
	return rit != Rit.NIETS and trekker() == _spel.huisdier.dier


func trekker() -> Dieren.Dier:
	var h := _spel.huisdier.dier
	return _leen if _leen else h


func _eigen_dier() -> bool:
	var d := _spel.huisdier.dier
	return d != null and TREKKERS.has(d.soort) and d.staat != Dieren.Staat.ROL


func _naam() -> String:
	return "Snorrie" if _leen else _spel.huisdier.naam()


func snelheid() -> float:
	return vaart.length()


# ---------------------------------------------------------------- de knop E

func _bij(p: Vector2, ver: float) -> bool:
	var sp := _spel.speler
	return _spel.te_voet and not _spel.reist() and not sp.in_lucht and not sp.zwemt and sp.pos.distance_to(p) < ver and absf(sp.hoogte - _spel.terrein.hoogte(p)) < 1.5


func hint() -> String:
	match rit:
		Rit.VRIJ:
			return "E = van de slee stappen" if snelheid() < 2.6 else "Vooruit = rennen, achteruit = remmen"
		Rit.AF:
			return "Vooruit = sprinten (kost puf), achteruit = remmen"
		Rit.RACE:
			return "E = koekje geven (nog %d)" % snacks if snacks > 0 else ""
		Rit.UIT:
			return ""
	if _spel.missies.actief or VerreLanden.van(_spel.speler_pos()) != VerreLanden.Land.BRRRLAND:
		return ""
	if _bij(Sledebaan.plek(Sledebaan.BAAS), 2.4):
		return "E = Glibberrace (%s)" % KLASSEN[mini(gewonnen, KLASSEN.size() - 1)][0]
	if _bij(slee_plek, 2.4):
		return "E = sleeën met %s" % (_spel.huisdier.naam() if _eigen_dier() else "leenhond Snorrie")
	return ""


func doe() -> bool:
	match rit:
		Rit.VRIJ:
			if snelheid() < 2.6:
				_stap_af()
			return true
		Rit.RACE:
			if snacks > 0 and nat <= 0.0:
				snacks -= 1
				puf = 1.0
				vaart += Vector2.from_angle(richting) * 3.0
				_geluid_dier(0.8)
				_spel.melding.emit("Hap! %s heeft weer puf" % _naam(), true)
			return true
		Rit.AF, Rit.UIT:
			return true
	if hint() == "":
		return false
	if _spel.politie.sterren() > 0:
		_spel.melding.emit("Slee-Sjaan: \"Met sterren op de slee? Dan komen ze MIJ halen. Nee hoor.\"")
		return true
	_span_in()
	if _bij(Sledebaan.plek(Sledebaan.BAAS), 2.4):
		_begin_race()
	else:
		_begin_vrij()
	return true


## Het dier voor de slee. Heb je er geen bij je, dan leen je Snorrie.
func _span_in() -> void:
	if _eigen_dier():
		return
	_leen = _maak_dier(Dieren.Soort.HOND, Color(0.62, 0.65, 0.72))
	_leen.maat = 1.15


func _maak_dier(soort: int, kleur: Color) -> Dieren.Dier:
	var d := _spel.dieren.maak(soort, _spel.speler.pos)
	d.kleur = kleur
	d.blok = true
	d.vast = true
	d.staat = Dieren.Staat.LOOP
	d.maat = 1.0
	_spel.dieren.lijst.append(d)
	return d


func _geluid_dier(sterkte: float) -> void:
	var geluid: String = Dieren.GEGEVENS[trekker().soort].geluid
	if geluid != "":
		_spel.geluid.emit(geluid, _spel.speler.pos, sterkte)


func _zet_rit(r: Rit) -> void:
	rit = r
	tijd = 0.0
	_laatst = _spel.speler.pos


func _op_de_slee(p: Vector2, hoek: float) -> void:
	var sp := _spel.speler
	sp.pos = p
	sp.hoek = hoek
	sp.snelheid = 0.0
	sp.houdt = true
	sp.schaatsen = false
	richting = hoek
	vaart = Vector2.ZERO
	stuur = 0.0
	puf = 1.0
	nat = 0.0
	_likt = 0.0
	_lik_op = INF
	_zet_neer(0.0)


func _begin_vrij() -> void:
	_op_de_slee(slee_plek, slee_hoek)
	_zet_rit(Rit.VRIJ)
	_geluid_dier(0.8)
	_spel.melding.emit("%s staat ervoor. Vooruit! Je mag overal heen in Brrrland" % _naam())


func _stap_af() -> void:
	slee_plek = _spel.speler.pos
	slee_hoek = richting
	_los()


func _zet_terug() -> void:
	slee_plek = Sledebaan.plek(Sledebaan.STAAT)
	slee_hoek = -0.6


## Alles los: de speler staat weer op zijn eigen benen, het dier loopt weer gewoon mee.
func _los() -> void:
	if rit == Rit.NIETS:
		return
	var d := trekker()
	rit = Rit.NIETS
	var sp := _spel.speler
	sp.houdt = false
	sp.snelheid = 0.0
	sp.vz = 0.0
	sp.in_lucht = false
	sp.hoogte = _spel.grond_onder(sp.pos, sp.hoogte + 0.5)
	vaart = Vector2.ZERO
	if d:
		d.kantel = 0.0
		d.snelheid = 0.0
	if _leen:
		_spel.dieren.lijst.erase(_leen)
		_leen = null
	else:
		_spel.huisdier.los()
	for t in tegen:
		_spel.dieren.lijst.erase(t.dier)
	tegen.clear()


# ---------------------------------------------------------------- elke tik

func tik(dt: float) -> void:
	_tik_mensen(dt)
	var sp := _spel.speler
	if rit == Rit.NIETS:
		if slee_plek.distance_squared_to(_spel.speler_pos()) > 22500.0:
			_zet_terug()                               # Sjaan haalt hem weer op
		return
	tijd += dt
	if not _spel.te_voet or _spel.binnen.kamer or _spel.zit_vast() or sp.pos.distance_to(_laatst) > 0.6 or trekker() == null:
		var hier := sp.pos                         # iemand anders heeft hem verplaatst
		var h := sp.hoogte
		_los()
		_zet_terug()
		sp.pos = hier
		sp.hoogte = h
		return
	for d: Dieren.Dier in [_leen] + tegen.map(func(t): return t.dier):
		if d and not _spel.dieren.lijst.has(d):      # Dieren is opnieuw begonnen
			_spel.dieren.lijst.append(d)
	match rit:
		Rit.VRIJ:
			_tik_slee(dt, Input.get_axis("loop_achteruit", "loop_vooruit") if _spel.mag_sturen() else 0.0)
		Rit.AF:
			var n := ceili(3.0 - tijd)
			if n != _tel and n > 0:
				_tel = n
				_spel.geluid.emit("startpiep", sp.pos, 0.7)
				_spel.melding.emit(str(n), true)
			_zet_neer(dt)
			_tik_tegen(dt)
			if tijd >= 3.0:
				_zet_rit(Rit.RACE)
				_spel.geluid.emit("startpiep", sp.pos, 1.0)
				_geluid_dier(1.0)
				_spel.melding.emit("RENNEN!", true)
		Rit.RACE:
			_tik_race(dt)
		Rit.UIT:
			_tik_slee(dt, -0.4)
			_tik_tegen(dt)
			if tijd > 3.5 and snelheid() < 0.5:
				_los()
				_zet_terug()
	_laatst = sp.pos


## Trekken, sturen en glijden. gas: 1 = sprinten, 0 = gewoon (in een race) of uitglijden, onder nul = remmen.
func _tik_slee(dt: float, gas: float) -> void:
	var sp := _spel.speler
	var e: Array = TREKKERS[trekker().soort]
	var op_ijs := VerreLanden.op_ijs(sp.pos)
	stuur = lerpf(stuur, Input.get_axis("links", "rechts") if _spel.mag_sturen() and nat <= 0.0 else 0.0, minf(1.0, dt * 8.0))
	var kijk := Vector2.from_angle(richting)
	var voor := vaart.dot(kijk)
	richting += stuur * e[3] * clampf(absf(voor) / 4.0, 0.25, 1.0) * dt
	kijk = Vector2.from_angle(richting)
	voor = vaart.dot(kijk)
	var opzij := vaart - kijk * voor
	opzij *= exp(-(e[4] if op_ijs else 6.0) * dt)      # op ijs glij je door
	var wens := 0.0
	if gas < -0.1:
		wens = -2.5 if rit == Rit.VRIJ and voor < 0.6 else 0.0      # achteruit, als je ergens tegenaan staat
	elif gas > 0.5 and puf > 0.02:
		wens = e[1]
		puf = maxf(0.0, puf - dt * 0.2 / e[2])
	elif gas > 0.5 or rit == Rit.RACE:
		wens = e[0]
	if gas <= 0.5:
		puf = minf(1.0, puf + dt * 0.07)
	if _likt > 0.0:
		_likt -= dt
		wens = minf(wens, 4.0)
	if nat > 0.0:
		nat -= dt
		wens = 0.0
	var tempo := REM * absf(gas) + 1.0 if gas < -0.1 and wens == 0.0 else 2.2 if wens == 0.0 else 6.0
	voor = move_toward(voor, wens, dt * (tempo if wens >= voor or gas < -0.1 else 3.0))
	if not op_ijs:
		var helling := (_spel.terrein.hoogte(sp.pos + kijk) - _spel.terrein.hoogte(sp.pos - kijk)) * 0.5
		voor -= 9.8 * helling * 0.45 * dt
		voor = clampf(voor, -2.0, 19.0)
	vaart = kijk * voor + opzij
	var oud := sp.pos
	sp.pos += vaart * dt
	var duw := _spel._duw_speler(sp.pos, sp.hoogte) + _spel._duw_speler(sp.pos + kijk * 1.4, sp.hoogte)
	_bots -= dt
	if duw != Vector2.ZERO:
		sp.pos += duw.limit_length(0.3)
		var hard := maxf(0.0, -vaart.dot(duw.normalized()))
		vaart += duw.normalized() * hard * 1.3
		if hard > 3.0 and _bots <= 0.0:
			_bots = 0.6
			_spel.geluid.emit("plof", sp.pos, 0.7)
	if _spel.terrein.hoogte(sp.pos + kijk * DIER_VOOR) < 0.25 or _spel.terrein.hoogte(sp.pos) < 0.25:      # geen zwembad
		sp.pos = oud
		vaart = -vaart * 0.3
		if _bots <= 0.0:
			_bots = 2.5
			_spel.melding.emit("%s wil niet zwemmen" % _naam(), true)
			_geluid_dier(0.6)
		if snelheid() < 1.0:
			richting += dt * 2.5
	_zet_neer(dt)


## De speler achterop, het dier ervoor.
func _zet_neer(dt: float) -> void:
	var sp := _spel.speler
	var g := _spel.terrein.hoogte(sp.pos)
	sp.hoogte = g + 0.14 - (0.75 * clampf(nat, 0.0, 1.0))
	sp.hoek = richting
	sp.snelheid = 0.0
	sp.in_lucht = false
	var d := trekker()
	d.pos = sp.pos + Vector2.from_angle(richting + stuur * 0.16) * DIER_VOOR
	d.grond = _spel.terrein.hoogte(d.pos)
	d.hoogte = d.grond
	d.hoek = richting + stuur * 0.35
	d.staat = Dieren.Staat.LOOP
	d.snelheid = snelheid()
	d.stap += snelheid() * dt * 0.7
	d.rol = 0.0
	d.mee = false
	d.kantel = move_toward(d.kantel, -1.25 if d.soort == Dieren.Soort.PINGUIN and snelheid() > 5.0 else 0.0, dt * 5.0)
	d.roep_tijd -= dt
	if d.roep_tijd <= 0.0:
		d.roep = ""


# ---------------------------------------------------------------- de race

func _begin_race() -> void:
	klasse = mini(gewonnen, KLASSEN.size() - 1)
	klok = 0.0
	s = Sledebaan.lengte - 6.0
	kant = -3.9
	totaal = -6.0
	snacks = 2
	_tel = 0
	koekjes.fill(0.0)
	hopen.fill(0.0)
	tegen.clear()
	for i in TEGEN.size():
		var q: Array = TEGEN[i]
		var t := Tegen.new()
		t.naam = q[0]
		t.kleur = q[3]
		t.totaal = -6.0
		t.kant = -1.3 + i * 2.6
		t.wil = t.kant
		t.dier = _maak_dier(q[1], q[2])
		tegen.append(t)
	_op_de_slee(Sledebaan.plek(Sledebaan.op(s, kant)), Sledebaan.richting(s))
	if trekker().soort == Dieren.Soort.KAT:
		_lik_op = Sledebaan.lengte * _rng.randf_range(0.6, 1.7)
	_zet_rit(Rit.AF)
	_zet_tegen(0.0)
	_spel.melding.emit("Slee-Sjaan: \"%s\"" % ("Geen dier? Neem Snorrie maar mee. Hij bijt alleen in broeken." if _leen else TREKKERS[trekker().soort][5]))


func _tik_race(dt: float) -> void:
	klok += dt
	var sp := _spel.speler
	var gas := Input.get_axis("loop_achteruit", "loop_vooruit") if _spel.mag_sturen() else 0.0
	if totaal > _lik_op:
		_lik_op = INF
		_likt = 0.9
		_spel.melding.emit("%s stopt even om een poot te likken" % _naam(), true)
	_tik_slee(dt, gas)
	_tik_tegen(dt)
	_tik_spullen(dt)
	var sk := Sledebaan.zoek(Sledebaan.eigen(sp.pos), s)
	var stap := wrapf(sk.x - s, -Sledebaan.lengte * 0.5, Sledebaan.lengte * 0.5)
	var ronde_was := ronde()
	totaal += stap
	s = sk.x
	kant = sk.y
	if absf(kant) > Sledebaan.HALF + 0.6:            # losse sneeuw naast de baan
		vaart *= exp(-1.3 * dt)
	if absf(kant) > 13.0:
		sp.pos = Sledebaan.plek(Sledebaan.op(s, 0.0))
		richting = Sledebaan.richting(s)
		vaart = Vector2.ZERO
		_zet_neer(0.0)
		_spel.melding.emit("Sjaan fluit je terug: \"De baan is DAAR!\"", true)
		_spel.geluid.emit("fluit", sp.pos, 0.7)
	if totaal >= RONDEN * Sledebaan.lengte:
		_finish()
	elif ronde() > ronde_was and ronde() > 1:
		_spel.geluid.emit("klik", sp.pos, 1.0)
		_spel.melding.emit("Laatste ronde!" if ronde() == RONDEN else "Ronde %d" % ronde(), true)


func ronde() -> int:
	return clampi(floori(totaal / Sledebaan.lengte) + 1, 1, RONDEN)


## Op welke plaats lig je?
func plaats() -> int:
	return 1 + tegen.filter(func(t): return t.klaar > 0.0 and rit == Rit.RACE or t.totaal > totaal).size()


## Koekjes, sneeuwhopen en wakken. Geteld vanaf het midden van de slee.
func _tik_spullen(dt: float) -> void:
	var kijk := Vector2.from_angle(richting)
	var q := Sledebaan.eigen(_spel.speler.pos)
	for i in koekjes.size():
		koekjes[i] -= dt
		var p := plek_van(Sledebaan.KOEKJES[i])
		if koekjes[i] <= 0.0 and (p.distance_to(q + kijk * DIER_VOOR) < 1.5 or p.distance_to(q + kijk) < 1.4):
			koekjes[i] = 12.0
			puf = minf(1.0, puf + KOEKJE)
			vaart += kijk * 1.2
			_spel.geluid.emit("geld", _spel.speler.pos, 0.35)
	for i in hopen.size():
		hopen[i] -= dt
		if hopen[i] <= 0.0 and plek_van(Sledebaan.HOPEN[i]).distance_to(q + kijk) < 1.3:
			hopen[i] = 12.0
			vaart *= 0.5
			_spel.geluid.emit("plof", _spel.speler.pos, 0.9)
			_spel.sneeuwballen.plofjes.append(Vector3(_spel.speler.pos.x + kijk.x, _spel.speler.pos.y + kijk.y, _spel.speler.hoogte + 0.5))
			_spel.melding.emit(["HAP! Sneeuw", "Dat was een sneeuwpop. WAS", "PLOF! Nu zie je even niets"].pick_random(), true)
	if nat <= 0.0:
		for w: Vector2 in Sledebaan.WAKKEN:
			if plek_van(w).distance_to(q + kijk * 0.6) < Sledebaan.WAK and snelheid() > 1.0:
				nat = 1.3
				_wak_uit = plek_van(w)
				vaart = kijk * 1.0
				_spel.geluid.emit("plons", _spel.speler.pos, 0.9)
				_spel.melding.emit("PLONS! Een wak! KOUD KOUD KOUD", true)
				break
	elif nat - dt <= 0.0:                              # eruit, met een sprongetje voorbij het gat
		_spel.speler.pos += kijk * 0.55
		vaart = kijk * 5.0
		nat = 0.0
	if nat <= 0.0 and _wak_uit != Vector2.INF:
		if _wak_uit.distance_to(q) > Sledebaan.WAK + 1.5:
			_wak_uit = Vector2.INF
		else:
			vaart = kijk * maxf(5.0, vaart.dot(kijk))


var _wak_uit := Vector2.INF


static func plek_van(d: Vector2) -> Vector2:
	return Sledebaan.op(d.x * Sledebaan.lengte, d.y)


func _tik_tegen(dt: float) -> void:
	var sp := _spel.speler
	for t in tegen:
		var tempo := 0.0
		if rit != Rit.AF:
			var ver := clampf((totaal - t.totaal) * 0.003, -0.04, 0.06)      # blijft een beetje in de buurt
			tempo = KLASSEN[klasse][1] * (1.0 + ver + 0.05 * sin(klok * 0.4 + t.dier.soort * 2.0))
			if t.klaar > 0.0:
				tempo = 0.0
		t.v = move_toward(t.v, tempo, dt * 4.0)
		t.totaal += t.v * dt
		t.boos -= dt
		if _rng.randf() < dt * 0.4:
			t.wil = _rng.randf_range(-4.0, 4.0)
		var u := fposmod(t.totaal, Sledebaan.lengte)
		for w: Vector2 in Sledebaan.WAKKEN:
			var voor := fposmod(w.x * Sledebaan.lengte - u, Sledebaan.lengte)
			if voor < 14.0 and absf(t.wil - w.y) < 2.6:
				t.wil = w.y + (2.8 if w.y < 0.0 else -2.8)
		for o in tegen:                                 # niet door elkaar heen
			if o != t and absf(o.totaal - t.totaal) < 5.0 and absf(o.kant - t.kant) < 1.9:
				t.kant += (1.0 if t.kant > o.kant else -1.0) * dt * 1.6
		t.kant = clampf(move_toward(t.kant, t.wil, dt * minf(2.0, t.v * 0.3)), -4.6, 4.6)
		if t.klaar <= 0.0 and rit == Rit.RACE and t.totaal >= RONDEN * Sledebaan.lengte:
			t.klaar = klok
	_zet_tegen(dt)
	for t in tegen:                                     # botsen met jou
		for a: float in [0.4, 3.4]:
			for b: float in [0.4, 3.4]:
				var weg := sp.pos + Vector2.from_angle(richting) * a - t.pos - Vector2.from_angle(t.hoek) * b
				if weg.length() > 1.25 or weg == Vector2.ZERO:
					continue
				sp.pos += weg.normalized() * (1.25 - weg.length()) * 0.5
				vaart += weg.normalized() * dt * 25.0
				t.kant = clampf(t.kant - signf(weg.dot(Vector2.from_angle(t.hoek + PI * 0.5))) * dt * 3.0, -4.8, 4.8)
				if t.boos <= 0.0:
					t.boos = 3.0
					vaart *= 0.9
					t.v *= 0.9
					_spel.geluid.emit("klap", sp.pos, 0.35)
					var i := tegen.find(t)
					t.dier.roep = TEGEN[i][4]
					t.dier.roep_tijd = 1.8


func _zet_tegen(dt: float) -> void:
	for t in tegen:
		var u := fposmod(t.totaal, Sledebaan.lengte)
		t.pos = Sledebaan.plek(Sledebaan.op(u, t.kant))
		t.hoek = Sledebaan.richting(u) + clampf(t.wil - t.kant, -1.0, 1.0) * 0.12 * minf(1.0, t.v * 0.2)
		var d := t.dier
		d.pos = t.pos + Vector2.from_angle(t.hoek) * DIER_VOOR
		d.hoek = t.hoek
		d.grond = VerreLanden.IJS_HOOGTE
		d.hoogte = d.grond
		d.staat = Dieren.Staat.LOOP
		d.snelheid = t.v
		d.stap += t.v * dt * 0.7
		d.roep_tijd -= dt
		if d.roep_tijd <= 0.0:
			d.roep = ""


func _finish() -> void:
	var p := plaats()
	_zet_rit(Rit.UIT)
	var record := beste <= 0.0 or klok < beste
	if record:
		beste = klok
	var tekst := "%s   Jouw tijd: %s" % [KLASSEN[klasse][0], Races.klok(klok)]
	if p == 1:
		races += 1
		var eerst := klasse >= gewonnen
		gewonnen = maxi(gewonnen, klasse + 1)
		_spel.missies.uitslag.emit("GEWONNEN!", tekst, true)
		_spel.geluid.emit("fanfare", _spel.speler.pos, 0.7)
		_spel.verdien(KLASSEN[klasse][2] if eerst else KLASSEN[klasse][2] / 4, "voor de %s" % KLASSEN[klasse][0])
		if not _leen:
			_spel.huisdier._vriend(1)
		_spel.melding.emit("Slee-Sjaan: \"%s\"" % ("Goed gedaan! De volgende race is een stuk sneller." if klasse < KLASSEN.size() - 1 else "De Gouden Snotneus is van jou! Niet aan likken, dan vries je vast."))
	else:
		_spel.missies.uitslag.emit("%dE PLAATS" % p, tekst, false)
		_spel.verdien(100 if p == 2 else 50, "troostprijs")
		var eerste := tegen[0]
		for t in tegen:
			if t.totaal > eerste.totaal:
				eerste = t
		_spel.melding.emit("%s wint en krijgt een warme deken. Jij krijgt een koude hand" % eerste.naam)
	if record:
		_spel.melding.emit("Nieuw record: %s!" % Races.klok(klok))


## Voor de grote tekst boven in beeld.
func tekst() -> String:
	if rit == Rit.AF:
		return "%s: %d ronden, word eerste!" % [KLASSEN[klasse][0], RONDEN]
	if rit != Rit.RACE:
		return ""
	return "%de van %d   ronde %d van %d   %s" % [plaats(), tegen.size() + 1, ronde(), RONDEN, Races.klok(klok)]


## Extra balk voor Balken: hoeveel puf het dier nog heeft.
func balk() -> Array:
	return [] if rit == Rit.NIETS else [puf, Color(0.35, 0.75, 0.95) if puf > 0.25 else Color(0.95, 0.6, 0.15), "Puf"]


# ---------------------------------------------------------------- mensen

func _tik_mensen(dt: float) -> void:
	var vg := _spel.voetgangers
	var ver := _spel.speler_pos().distance_to(Sledebaan.plek(Sledebaan.BAAS))
	if _mensen.is_empty():
		if ver < minf(ZIET, vg.afstand) and _spel.terrein.is_klaar(Sledebaan.plek(Sledebaan.BAAS)):
			for p: Vector2 in [Sledebaan.BAAS] + Sledebaan.KIJKERS:
				var w := Voetganger.new(_rng)
				w.pos = Sledebaan.plek(p)
				w.hoogte = VerreLanden.IJS_HOOGTE
				w.grond = w.hoogte
				w.hoek = (-p).angle()
				if p == Sledebaan.BAAS:
					w.shirt = Sledebaan.LETTER
				w.heeft_paraplu = false
				w.staat = Voetganger.Staat.WACHT
				vg.op_weg_bij(w, _spel.verkeer.banen.dichtstbij(w.pos, Vector2.ZERO).weg)
				vg.mensen.push_front(w)
				_mensen.append(w)
		return
	if ver > ZIET + 40.0 or not vg.mensen.has(_mensen[0]):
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
	_praat = 5.0
	var i := _rng.randi() % _mensen.size()
	if _mensen[i].pos.distance_to(_spel.speler_pos()) < 14.0 and _mensen[i].staat == Voetganger.Staat.WACHT:
		_mensen[i].zeg((SJAAN if i == 0 else KIJKERS).pick_random())
