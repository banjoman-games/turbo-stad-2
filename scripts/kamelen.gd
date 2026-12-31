class_name Kamelen
extends RefCounted
## Kameelrijden in Zandbak (Spel.kamelen): los door de woestijn, of de kamelenrace om de piramides. Springen met E, drinken uit
## de plassen, en wie vlak voor een kameel rijdt, wordt bespuugd. Zolang `rit` niet NIETS is, zetten wij de speler neer.

enum Rit {NIETS, VRIJ, AF, RACE, UIT}

const RONDEN := 2
## [naam, snelheid van de anderen (m/s), prijs]
const KLASSEN := [["Koperen Bult", 11.0, 750], ["Zilveren Bult", 12.5, 2000], ["Gouden Bult", 13.5, 5000]]
const STAP := 11.0                    ## gewoon hard
const GALOP := 15.0
const DRAAI := 1.75
const SPRONG := 5.8
const ZWAARTE := 13.0
const HOOG_GENOEG := 0.5              ## zo hoog moet je boven een muurtje zijn
const DORST := 0.15                   ## per seconde galop
const ZIET := 80.0
const RUG := 0.92                     ## zo hoog zet je de voeten van de ruiter
const KAMIEL := ["Mijn kamelen spugen niet. Ze delen.", "Links is sturen, rechts is ook sturen. Meer weet de kameel ook niet.", "Wist je dat? In een bult zit geen water, maar chagrijn.", "Hij heet Gerard. Zeg vooral niks over zijn adem."]
const KIJKERS := ["Hup bult! HUP BULT!", "Ik zit al drie dagen op deze plek. Mooi, hè?", "Er zit zand in mijn boterham. En boterham in mijn zand.", "Pas op, die grijze spuugt met een boogje!"]
const TEGEN := [["Sjeik Sjaal", Color(0.8, 0.62, 0.38), Color(0.92, 0.9, 0.85), "Eindelijk zand! ZAND!"],
	["Oma Rollator", Color(0.72, 0.53, 0.31), Color(0.6, 0.3, 0.7), "Deze heeft vier poten. Beter dan wielen!"],
	["Mummie Moes", Color(0.62, 0.58, 0.52), Color(0.93, 0.9, 0.8), "Mmmmf! MMMMF!"]]


class Tegen:
	var naam := ""
	var kleur := Color.WHITE
	var dier: Dieren.Dier
	var totaal := 0.0                 ## meters vanaf de streep
	var kant := 0.0
	var wil := 0.0
	var v := 0.0
	var z := 0.0                      ## hoogte van zijn sprong
	var vz := 0.0
	var pos := Vector2.ZERO
	var hoek := 0.0
	var klaar := 0.0
	var boos := 0.0
	var nat := 0.0                    ## bespuugd: nog zoveel seconden traag
	var spuug := 5.0                  ## zo lang moet hij nog sparen

var rit := Rit.NIETS
var tijd := 0.0
var klok := 0.0
var richting := 0.0
var v := 0.0
var stuur := 0.0
var z := 0.0
var vz := 0.0
var water := 1.0
var nat := 0.0
var s := 0.0
var kant := 0.0
var totaal := 0.0
var klasse := 0
var tegen: Array[Tegen] = []
var muurtjes: Array[float] = []       ## > 0 = omver, nog zoveel seconden
var spuugjes: Array = []              ## [van, naar, 0..1] (Vector3: x, hoogte, y)
var kameel: Dieren.Dier
var plek := Kamelenbaan.plek(Kamelenbaan.STAAT)
var plek_hoek := 0.4
var gewonnen := 0                     ## bekers, bewaard
var races := 0                        ## gewonnen races, bewaard
var beste := 0.0                      ## snelste tijd, bewaard
var _spuug := 0.0
var _tel := 0
var _bots := 0.0
var _hoef := 0.0
var _in_zand := false
var _in_plas := false
var _laatst := Vector2.INF
var _mensen: Array[Voetganger] = []
var _praat := 3.0
var _spel: Spel
var _rng := RandomNumberGenerator.new()


func _init(spel: Spel) -> void:
	_spel = spel
	_rng.randomize()
	muurtjes.resize(Kamelenbaan.MUURTJES.size())


func bewaar() -> Dictionary:
	return {"gewonnen": gewonnen, "races": races, "beste": beste}


func begin(d: Dictionary) -> void:
	_los()
	_zet_terug()
	gewonnen = clampi(int(d.get("gewonnen", 0)), 0, KLASSEN.size())
	races = int(d.get("races", 0))
	beste = float(d.get("beste", 0.0))


## Wie nu opslaat, staat straks weer bij Kamiel.
func veilig() -> Vector3:
	var p := Kamelenbaan.plek(Kamelenbaan.BAAS + Vector2(1.6, 0.0))
	return Vector3(p.x, p.y, _spel.terrein.bereken(p.x, p.y))


func racet() -> bool:
	return rit in [Rit.AF, Rit.RACE, Rit.UIT]


# ---------------------------------------------------------------- de knop E

func _bij(p: Vector2, ver: float) -> bool:
	var sp := _spel.speler
	return _spel.te_voet and not _spel.reist() and not sp.in_lucht and not sp.zwemt and sp.pos.distance_to(p) < ver and absf(sp.hoogte - _spel.terrein.hoogte(p)) < 1.5


func hint() -> String:
	match rit:
		Rit.VRIJ:
			return "E = afstappen" if v < 2.6 else "E = springen"
		Rit.AF:
			return "Vooruit = galop (geeft dorst), E = springen"
		Rit.RACE:
			return "E = springen"
		Rit.UIT:
			return ""
	if _spel.missies.actief or VerreLanden.van(_spel.speler_pos()) != VerreLanden.Land.ZANDBAK:
		return ""
	if _bij(Kamelenbaan.plek(Kamelenbaan.BAAS), 2.4):
		return "E = kamelenrace (%s)" % KLASSEN[mini(gewonnen, KLASSEN.size() - 1)][0]
	if _bij(plek, 2.6):
		return "E = rijden op kameel Gerard"
	return ""


func doe() -> bool:
	match rit:
		Rit.VRIJ, Rit.RACE:
			if rit == Rit.VRIJ and v < 2.6 and z <= 0.0:
				plek = _spel.speler.pos
				plek_hoek = richting
				_los()
			elif z <= 0.0:
				vz = SPRONG
				z = 0.01
				_spel.geluid.emit("zoef", _spel.speler.pos, 0.5)
			return true
		Rit.AF, Rit.UIT:
			return true
	if hint() == "":
		return false
	if _spel.politie.sterren() > 0:
		_spel.melding.emit("Kamelen-Kamiel: \"Eerst van die sterren af. Gerard is allergisch voor sirenes.\"")
		return true
	if _bij(Kamelenbaan.plek(Kamelenbaan.BAAS), 2.4):
		_begin_race()
	else:
		_stijg_op(plek, plek_hoek)
		_zet_rit(Rit.VRIJ)
		_spel.geluid.emit("kameel", _spel.speler.pos, 0.8)
		_spel.melding.emit("Hop, tussen de bulten! Vooruit = lopen, met turbo = galop")
	return true


func _maak_dier(kleur: Color) -> Dieren.Dier:
	var d := _spel.dieren.maak(Dieren.Soort.KAMEEL, _spel.speler.pos)
	d.kleur = kleur
	d.blok = true
	d.vast = true
	d.staat = Dieren.Staat.LOOP
	d.maat = 1.0
	_spel.dieren.lijst.append(d)
	return d


## Gerard staat klaar bij de tent, of waar je hem achterliet.
func _tik_gerard() -> void:
	var dichtbij := plek.distance_squared_to(_spel.speler_pos()) < 16900.0
	if not dichtbij:
		_spel.dieren.lijst.erase(kameel)
		kameel = null
		if plek.distance_squared_to(_spel.speler_pos()) > 40000.0:
			_zet_terug()
		return
	if kameel == null:
		kameel = _maak_dier(Color(0.8, 0.62, 0.38))
	elif not _spel.dieren.lijst.has(kameel):
		_spel.dieren.lijst.append(kameel)
	kameel.pos = plek
	kameel.hoek = plek_hoek
	kameel.grond = _spel.terrein.hoogte(plek)
	kameel.hoogte = kameel.grond
	kameel.snelheid = 0.0
	kameel.staat = Dieren.Staat.LOOP


func _zet_terug() -> void:
	plek = Kamelenbaan.plek(Kamelenbaan.STAAT)
	plek_hoek = 0.4


func _zet_rit(r: Rit) -> void:
	rit = r
	tijd = 0.0
	_laatst = _spel.speler.pos


func _stijg_op(p: Vector2, hoek: float) -> void:
	var sp := _spel.speler
	if kameel == null:
		kameel = _maak_dier(Color(0.8, 0.62, 0.38))
	sp.pos = p
	sp.snelheid = 0.0
	sp.ruiter = true
	sp.schaatsen = false
	richting = hoek
	v = 0.0
	z = 0.0
	vz = 0.0
	stuur = 0.0
	water = 1.0
	nat = 0.0
	_spuug = 2.0
	_zet_neer(0.0)


## Alles los: de speler staat naast de kameel.
func _los() -> void:
	if rit == Rit.NIETS:
		return
	rit = Rit.NIETS
	var sp := _spel.speler
	sp.ruiter = false
	sp.snelheid = 0.0
	sp.vz = 0.0
	sp.in_lucht = false
	for k: float in [1.5, -1.5]:
		var p := sp.pos + Vector2.from_angle(richting + k).normalized() * 1.2
		if _spel._duw_speler(p, _spel.terrein.hoogte(p)) == Vector2.ZERO:
			sp.pos = p
			break
	sp.hoogte = _spel.grond_onder(sp.pos, _spel.terrein.hoogte(sp.pos) + 0.5)
	v = 0.0
	z = 0.0
	spuugjes.clear()
	for t in tegen:
		_spel.dieren.lijst.erase(t.dier)
	tegen.clear()


# ---------------------------------------------------------------- elke tik

func tik(dt: float) -> void:
	_tik_mensen(dt)
	var sp := _spel.speler
	if rit == Rit.NIETS:
		_tik_gerard()
		return
	tijd += dt
	if not _spel.te_voet or _spel.binnen.kamer or _spel.zit_vast() or sp.pos.distance_to(_laatst) > 0.6:
		var hier := sp.pos                         # iemand anders heeft hem verplaatst
		var h := sp.hoogte
		_los()
		_zet_terug()
		sp.pos = hier
		sp.hoogte = h
		return
	for d: Dieren.Dier in [kameel] + tegen.map(func(t): return t.dier):
		if not _spel.dieren.lijst.has(d):            # Dieren is opnieuw begonnen
			_spel.dieren.lijst.append(d)
	for i in range(spuugjes.size() - 1, -1, -1):
		spuugjes[i][2] += dt * 3.5
		if spuugjes[i][2] >= 1.0:
			spuugjes.remove_at(i)
	match rit:
		Rit.VRIJ:
			var gas := Input.get_axis("loop_achteruit", "loop_vooruit") if _spel.mag_sturen() else 0.0
			_tik_rijden(dt, 0.0 if gas < -0.1 else GALOP if gas > 0.1 and Input.is_action_pressed("turbo") else 8.0 if gas > 0.1 else v * 0.5, gas < -0.1)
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
				_spel.geluid.emit("kameel", sp.pos, 0.8)
				_spel.melding.emit("BRUUUH!", true)
		Rit.RACE:
			_tik_race(dt)
		Rit.UIT:
			_tik_rijden(dt, 0.0, false)
			_tik_tegen(dt)
			if tijd > 3.5 and v < 0.5:
				_los()
				_zet_terug()
	_laatst = sp.pos


## Lopen, galopperen, sturen en springen.
func _tik_rijden(dt: float, wens: float, remt: bool) -> void:
	var sp := _spel.speler
	stuur = lerpf(stuur, Input.get_axis("links", "rechts") if _spel.mag_sturen() else 0.0, minf(1.0, dt * 8.0))
	if remt and rit == Rit.VRIJ and v < 0.6:
		wens = -2.0                                    # achteruit
	if z > 0.0:
		vz -= ZWAARTE * dt
		z += vz * dt
		richting += stuur * 0.6 * dt
		if z <= 0.0:
			z = 0.0
			_spel.geluid.emit("plof", sp.pos, 0.4)
	else:
		richting += stuur * DRAAI * clampf(absf(v) / 4.0, 0.35, 1.0) * dt
		if nat > 0.0:
			nat -= dt
			wens = minf(wens, 7.0)
		if _in_zand:
			wens = minf(wens, 5.5)
		v = move_toward(v, wens, dt * (11.0 if remt or _in_zand and v > wens else 6.5 if wens > v else 3.5))
		_hoef -= absf(v) * dt
		if _hoef <= 0.0:
			_hoef = 2.4
			_spel.geluid.emit("stap", sp.pos, 0.35)
	var kijk := Vector2.from_angle(richting)
	var oud := sp.pos
	sp.pos += kijk * v * dt
	var g := _spel.terrein.hoogte(sp.pos)
	var duw := _spel._duw_speler(sp.pos, g + z) + _spel._duw_speler(sp.pos + kijk * 1.0, g + z)
	_bots -= dt
	if duw != Vector2.ZERO:
		sp.pos += duw.limit_length(0.3)
		var hard := v * maxf(0.0, -kijk.dot(duw.normalized()))
		v -= hard * minf(1.0, dt * 14.0)
		if hard > 4.0 and _bots <= 0.0:
			_bots = 1.0
			v *= 0.4
			_spel.geluid.emit("klap", sp.pos, 0.4)
	if _spel.terrein.hoogte(sp.pos + kijk * 1.2) < 0.3 or g < 0.3:
		sp.pos = oud
		v = 0.0
		richting += dt * 2.0
		if _bots <= 0.0:
			_bots = 2.5
			_spel.melding.emit("Gerard: \"Bruuuh.\" (Dat betekent: ik zwem niet)", true)
	_zet_neer(dt)


func _zet_neer(dt: float) -> void:
	var sp := _spel.speler
	var g := _spel.terrein.hoogte(sp.pos)
	var d := kameel
	d.stap += absf(v) * dt * 0.55
	d.pos = sp.pos
	d.grond = g
	d.hoogte = g + z
	d.hoek = richting
	d.snelheid = absf(v)
	d.staat = Dieren.Staat.LOOP
	d.kantel = 0.0
	d.rol = 0.0
	d.roep_tijd -= dt
	if d.roep_tijd <= 0.0:
		d.roep = ""
	sp.hoogte = g + z + RUG + 0.05 * sin(d.stap * 3.2) * minf(1.0, absf(v) * 0.2)
	sp.hoek = richting
	sp.snelheid = 0.0
	sp.in_lucht = false


# ---------------------------------------------------------------- de race

func _begin_race() -> void:
	klasse = mini(gewonnen, KLASSEN.size() - 1)
	klok = 0.0
	s = Kamelenbaan.lengte - 5.0
	kant = -3.9
	totaal = -5.0
	_tel = 0
	_in_zand = false
	_in_plas = false
	muurtjes.fill(0.0)
	tegen.clear()
	for i in TEGEN.size():
		var q: Array = TEGEN[i]
		var t := Tegen.new()
		t.naam = q[0]
		t.kleur = q[2]
		t.totaal = -5.0
		t.kant = -1.3 + i * 2.6
		t.wil = t.kant
		t.spuug = _rng.randf_range(4.0, 9.0)
		t.dier = _maak_dier(q[1])
		tegen.append(t)
	_stijg_op(Kamelenbaan.plek(Kamelenbaan.op(s, kant)), Kamelenbaan.richting(s))
	_zet_rit(Rit.AF)
	_zet_tegen(0.0)
	_spel.melding.emit("Kamelen-Kamiel: \"Twee rondjes om de piramides! Spring over de muurtjes en drink uit de plassen.\"")


func _tik_race(dt: float) -> void:
	klok += dt
	var sp := _spel.speler
	var gas := Input.get_axis("loop_achteruit", "loop_vooruit") if _spel.mag_sturen() else 0.0
	var wens := STAP
	if gas < -0.1:
		wens = 3.0
	elif gas > 0.1 and water > 0.01:
		wens = GALOP
		water = maxf(0.0, water - DORST * dt)
	else:
		water = minf(1.0, water + 0.05 * dt)
	_tik_rijden(dt, wens, gas < -0.1)
	_tik_tegen(dt)
	var sk := Kamelenbaan.zoek(Kamelenbaan.eigen(sp.pos), s)
	var was := s
	var erbij := wrapf(sk.x - s, -Kamelenbaan.lengte * 0.5, Kamelenbaan.lengte * 0.5)
	var ronde_was := ronde()
	totaal += erbij
	s = sk.x
	kant = sk.y
	_tik_spullen(dt, was, erbij)
	if absf(kant) > Kamelenbaan.HALF + 0.8:          # mul zand naast de baan
		v = maxf(minf(v, 5.0), v - 12.0 * dt)
	if absf(kant) > 14.0:
		sp.pos = Kamelenbaan.plek(Kamelenbaan.op(s, 0.0))
		richting = Kamelenbaan.richting(s)
		v = 0.0
		_zet_neer(0.0)
		_spel.melding.emit("Gerard zag een luchtspiegeling. De baan is hier!", true)
	if totaal >= RONDEN * Kamelenbaan.lengte:
		_finish()
	elif ronde() > ronde_was and ronde() > 1:
		_spel.geluid.emit("klik", sp.pos, 1.0)
		_spel.melding.emit("Laatste ronde!", true)


func ronde() -> int:
	return clampi(floori(totaal / Kamelenbaan.lengte) + 1, 1, RONDEN)


func plaats() -> int:
	return 1 + tegen.filter(func(t): return t.klaar > 0.0 and rit == Rit.RACE or t.totaal > totaal).size()


static func plek_van(d: Vector2) -> Vector2:
	return Kamelenbaan.op(d.x * Kamelenbaan.lengte, d.y)


func _tik_spullen(dt: float, was: float, erbij: float) -> void:
	var sp := _spel.speler
	for i in muurtjes.size():
		muurtjes[i] -= dt
		var m: Vector3 = Kamelenbaan.MUURTJES[i]
		var ver := fposmod(m.x * Kamelenbaan.lengte - was - 0.9, Kamelenbaan.lengte)       # zijn borst raakt het eerst
		if muurtjes[i] > 0.0 or erbij <= 0.0 or ver > erbij or absf(kant - m.y) > m.z + 0.3:
			continue
		if z > HOOG_GENOEG:
			continue
		muurtjes[i] = 14.0
		v *= 0.35
		_spel.geluid.emit("krak", sp.pos, 0.8)
		_spel.melding.emit(["KRAK! Dat was tweeduizend jaar oud", "BONK! Springen, zei Kamiel", "Dat muurtje stond er al sinds de farao. Nu niet meer"].pick_random(), true)
	var q := Kamelenbaan.eigen(sp.pos)
	var plas := false
	for p: Vector2 in Kamelenbaan.PLASSEN:
		plas = plas or z <= 0.0 and plek_van(p).distance_to(q) < Kamelenbaan.PLAS + 0.4
	if plas and not _in_plas:
		water = minf(1.0, water + 0.5)
		v *= 0.9
		_spel.geluid.emit("slurp", sp.pos, 0.7)
	_in_plas = plas
	var zand := false
	for p: Vector2 in Kamelenbaan.DRIJFZAND:
		zand = zand or z <= 0.0 and plek_van(p).distance_to(q) < Kamelenbaan.ZAND
	if zand and not _in_zand:
		_spel.melding.emit("Drijfzand! Spring eroverheen", true)
		_spel.geluid.emit("kwak", sp.pos, 0.3)
	_in_zand = zand
	# Zit er iemand vlak voor je neus? Ptoe!
	_spuug -= dt
	if _spuug <= 0.0 and z <= 0.0:
		for t in tegen:
			var voor := t.totaal - totaal
			if voor > 1.5 and voor < 8.0 and absf(t.kant - kant) < 1.8 and t.nat <= 0.0:
				_spuug = 6.0
				t.nat = 1.6
				_ptoe(kameel, t.dier)
				t.dier.roep = "BAH!"
				t.dier.roep_tijd = 1.4
				_spel.melding.emit("PTOE! Raak: %s" % t.naam, true)
				break


func _ptoe(van: Dieren.Dier, naar: Dieren.Dier) -> void:
	spuugjes.append([Vector3(van.pos.x, van.hoogte + 2.1, van.pos.y), Vector3(naar.pos.x, naar.hoogte + 1.9, naar.pos.y), 0.0])
	_spel.geluid.emit("kameel", van.pos, 0.6)


func _tik_tegen(dt: float) -> void:
	var sp := _spel.speler
	for t in tegen:
		var tempo := 0.0
		if rit != Rit.AF:
			var ver := clampf((totaal - t.totaal) * 0.002, -0.04, 0.06)      # blijft een beetje in de buurt
			tempo = KLASSEN[klasse][1] * (1.0 + ver + 0.05 * sin(klok * 0.35 + t.kleur.r * 9.0))
			if t.klaar > 0.0:
				tempo = 0.0
		t.nat -= dt
		if t.nat > 0.0:
			tempo = minf(tempo, 6.5)
		t.v = move_toward(t.v, tempo, dt * 5.0)
		t.totaal += t.v * dt
		t.boos -= dt
		t.spuug -= dt
		if _rng.randf() < dt * 0.35:
			t.wil = _rng.randf_range(-4.0, 4.0)
		var u := fposmod(t.totaal, Kamelenbaan.lengte)
		if t.z > 0.0:
			t.vz -= ZWAARTE * dt
			t.z = maxf(0.0, t.z + t.vz * dt)
		else:
			for i in muurtjes.size():
				var m: Vector3 = Kamelenbaan.MUURTJES[i]
				var voor := fposmod(m.x * Kamelenbaan.lengte - u, Kamelenbaan.lengte)
				if voor < 4.0 and voor > 2.0 and muurtjes[i] <= 0.0 and absf(t.kant - m.y) < m.z + 0.8 and t.v > 3.0:
					t.vz = SPRONG
					t.z = 0.01
		for p: Vector2 in Kamelenbaan.DRIJFZAND:
			var voor := fposmod(p.x * Kamelenbaan.lengte - u, Kamelenbaan.lengte)
			if voor < 16.0 and absf(t.wil - p.y) < 2.8:
				t.wil = p.y + (3.4 if p.y < 0.0 else -3.4)
		for o in tegen:
			if o != t and absf(o.totaal - t.totaal) < 3.4 and absf(o.kant - t.kant) < 1.7:
				t.kant += (1.0 if t.kant > o.kant else -1.0) * dt * 1.8
		t.kant = clampf(move_toward(t.kant, t.wil, dt * minf(2.2, t.v * 0.3)), -4.6, 4.6)
		if t.klaar <= 0.0 and rit == Rit.RACE and t.totaal >= RONDEN * Kamelenbaan.lengte:
			t.klaar = klok
		if rit == Rit.RACE and t.spuug <= 0.0 and t.klaar <= 0.0 and totaal - t.totaal > 1.5 and totaal - t.totaal < 7.0 and absf(t.kant - kant) < 1.6 and z <= 0.0:
			t.spuug = 11.0
			nat = 0.9
			_ptoe(t.dier, kameel)
			_spel.melding.emit("PTOE! %s spuugt in je nek" % t.naam, true)
	_zet_tegen(dt)
	for t in tegen:                                     # duwen en trekken
		for a: float in [-0.5, 0.8]:
			for b: float in [-0.5, 0.8]:
				var weg := sp.pos + Vector2.from_angle(richting) * a - t.pos - Vector2.from_angle(t.hoek) * b
				if weg.length() > 1.15 or weg == Vector2.ZERO or absf(t.z - z) > 1.0:
					continue
				sp.pos += weg.normalized() * (1.15 - weg.length()) * 0.5
				t.kant = clampf(t.kant - signf(weg.dot(Vector2.from_angle(t.hoek + PI * 0.5))) * dt * 3.0, -4.8, 4.8)
				if t.boos <= 0.0:
					t.boos = 3.0
					v *= 0.92
					t.v *= 0.92
					_spel.geluid.emit("klap", sp.pos, 0.3)
					t.dier.roep = TEGEN[tegen.find(t)][3]
					t.dier.roep_tijd = 1.8


func _zet_tegen(dt: float) -> void:
	for t in tegen:
		var u := fposmod(t.totaal, Kamelenbaan.lengte)
		t.pos = Kamelenbaan.plek(Kamelenbaan.op(u, t.kant))
		t.hoek = Kamelenbaan.richting(u) + clampf(t.wil - t.kant, -1.0, 1.0) * 0.12 * minf(1.0, t.v * 0.2)
		var d := t.dier
		d.pos = t.pos
		d.hoek = t.hoek
		d.grond = _spel.terrein.hoogte(t.pos)
		d.hoogte = d.grond + t.z
		d.staat = Dieren.Staat.LOOP
		d.snelheid = t.v
		d.stap += t.v * dt * 0.55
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
		_spel.melding.emit("Kamelen-Kamiel: \"%s\"" % ("Gerard glimlacht! O nee. Hij moest boeren." if klasse < KLASSEN.size() - 1 else "De Gouden Bult! Zet hem op je rug, dan hoor je bij de familie."))
	else:
		_spel.missies.uitslag.emit("%dE PLAATS" % p, tekst, false)
		_spel.verdien(100 if p == 2 else 50, "troostprijs")
		var eerste := tegen[0]
		for t in tegen:
			if t.totaal > eerste.totaal:
				eerste = t
		_spel.melding.emit("%s wint een jaar gratis zand. Jij krijgt ook zand" % eerste.naam)
	if record:
		_spel.melding.emit("Nieuw record: %s!" % Races.klok(klok))


## Voor de grote tekst boven in beeld.
func tekst() -> String:
	if rit == Rit.AF:
		return "%s: %d ronden, word eerste!" % [KLASSEN[klasse][0], RONDEN]
	if rit != Rit.RACE:
		return ""
	return "%de van %d   ronde %d van %d   %s" % [plaats(), tegen.size() + 1, ronde(), RONDEN, Races.klok(klok)]


## Extra balk voor Balken: hoeveel water er nog in de kameel zit.
func balk() -> Array:
	return [water, Color(0.3, 0.65, 0.95) if water > 0.25 else Color(0.95, 0.5, 0.15), "Water"] if racet() else []


# ---------------------------------------------------------------- mensen

func _tik_mensen(dt: float) -> void:
	var vg := _spel.voetgangers
	var ver := _spel.speler_pos().distance_to(Kamelenbaan.plek(Kamelenbaan.BAAS))
	if _mensen.is_empty():
		if ver < minf(ZIET, vg.afstand) and _spel.terrein.is_klaar(Kamelenbaan.plek(Kamelenbaan.BAAS)):
			for p: Vector2 in [Kamelenbaan.BAAS] + Kamelenbaan.KIJKERS:
				var w := Voetganger.new(_rng)
				w.pos = Kamelenbaan.plek(p)
				w.hoogte = _spel.terrein.hoogte(w.pos)
				w.grond = w.hoogte
				w.hoek = PI * 0.5
				if p == Kamelenbaan.BAAS:
					w.shirt = Kamelenbaan.LETTER
				w.heeft_paraplu = false
				w.staat = Voetganger.Staat.WACHT
				vg.op_weg_bij(w, _spel.verkeer.banen.dichtstbij(w.pos, Vector2.ZERO).weg)
				vg.mensen.push_front(w)
				_mensen.append(w)
		return
	if ver > ZIET + 60.0 or not vg.mensen.has(_mensen[0]):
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
		_mensen[i].zeg((KAMIEL if i == 0 else KIJKERS).pick_random())
