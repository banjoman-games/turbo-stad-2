class_name Spookschip
extends RefCounted
## Het spookschip De Natte Nachtmerrie (Spel.spookschip). Het vaart alleen 's nachts, van Verstopwoud om Palmpje heen. Vaar er met
## een boot naast en klim aan boord. Kapitein Zwartneus kan niet slapen: zijn bemanning heeft zijn slaapspullen gepikt.
## Spoken sluipen alleen als je NIET kijkt; kijk je, dan schamen ze zich en staan ze stil.
## Alles aan dek gaat in scheepsmeters: `u` = naar voren, `y` = naar rechts, z = boven het dek. `plaats(u, y, z)` = de wereld.
## Waar het schip is, volgt helemaal uit de klok, dus dat hoeft niet bewaard te worden.

enum Fase {NIETS, WACHT, DEK, JACHT, TERUG, FEEST}
enum Staat {SLUIP, SCHAAM, LACH, WEG, GEPAKT}

const LETTER := Color(0.1, 0.5, 0.35)
const VAN := 21.0                           ## van hoe laat tot hoe laat hij vaart (uur)
const TOT := 5.5
const ROUTE: Array[Vector2] = [Vector2(905, 1500), Vector2(780, 1590), Vector2(600, 1630), Vector2(430, 1680), Vector2(310, 1800), Vector2(290, 2000),
	Vector2(340, 2210), Vector2(520, 2350), Vector2(760, 2360), Vector2(970, 2230), Vector2(1080, 2020), Vector2(1080, 1800), Vector2(1020, 1620)]
const DEK := 3.0                            ## zo hoog ligt het dek boven het water
const LANG := 13.0                          ## van het midden tot de boeg
const BREED := 3.7
const LOOP := 3.05                          ## zo ver kun je naar opzij lopen
const TOUW := Vector2(-1.5, 3.05)           ## hier hangt het touw naar je boot
const ZWARTNEUS := Vector2(-9.6, 0.0)       ## de kapitein achter zijn stuurrad
const DINGEN_IN_DE_WEG := [Vector3(4.5, 0.0, 0.5), Vector3(-4.0, 0.0, 0.5), Vector3(0.3, -0.2, 1.15), Vector3(7.6, 1.3, 0.7), Vector3(-8.6, 0.0, 0.5), Vector3(-9.6, 0.0, 0.55)]   ## masten, luik, ton, stuurrad, kapitein: u, y, straal
const DINGEN := ["SLAAPMUTS", "KNUFFELINKTVIS", "NACHTLAMPJE"]
const MOED := 5
const ZIET := 9.0                           ## zo ver telt kijken mee (m)
const PAK := 1.9
const PRIJS := 15000
const PRIJS_WEER := 4000
const DOEK := 1.6
const BOE := ["BOE! Je haren staan rechtop", "BOE! Dat was koud. En een beetje slijmerig", "BOE! Je gilt als een theeketel", "BOE! Iets kietelt onder je oksel"]
const WEGWEZEN := ["\"Hihihi!\" Weg is hij", "\"Kijk niet zo!\" PLOEP", "\"Ik word er verlegen van!\" PLOEP"]
const SLAAPT := ["Kapitein Zwartneus: \"ZZZZ... mijn soep... ZZZZ...\"", "Kapitein Zwartneus: \"Zzz... nog vijf eeuwtjes, mam...\"", "Hij snurkt zo hard dat de zeilen bol staan"]

class Spook:
	var nr := 0
	var ding := -1                          ## welk slaapspul hij heeft, -1 = niets
	var pos := Vector2.ZERO                 ## (u, y)
	var hoek := 0.0                         ## in scheepsmeters
	var staat := Staat.WEG
	var tijd := 0.0
	var groot := 0.0                        ## 0 = weg .. 1 = helemaal te zien
	var gezien := 0.0                       ## zolang kijkt er al iemand (s)

var fase := Fase.NIETS
var spoken: Array[Spook] = []
var gevonden: Array[bool] = [false, false, false]
var u := 0.0
var y := 0.0
var z := 0.0
var vz := 0.0
var hoek := 0.0                             ## kijkrichting aan dek
var moed := MOED
var veilig_tijd := 0.0                      ## net geschrokken: even met rust
var donker := 0.0
var slaapt := false                         ## Zwartneus slaapt (tot het schip weg is), bewaard
var keer := 0                               ## zo vaak geholpen, bewaard
var gehoord := 0                            ## zo vaak is het schip aangekondigd, bewaard
var boot: Auto                              ## hangt aan het touw, of null (komen zwemmen)
var kapitein := Poppetje.new()
var stoel := Vector2.ZERO                   ## de ligstoel op het strand: wachten op de nacht
var _stoel_hoek := 0.0
var _lijn := Curve2D.new()
var _lang := 1.0
var _tijd := 0.0
var _was_er := false
var _begroet := false
var _gewaarschuwd := false
var _laatst := Vector2.INF
var _spel: Spel
var _rng := RandomNumberGenerator.new()


func _init(spel: Spel) -> void:
	_spel = spel
	_rng.randomize()
	for i in ROUTE.size():
		var voor := ROUTE[mini(i + 1, ROUTE.size() - 1)] - ROUTE[maxi(i - 1, 0)]
		_lijn.add_point(ROUTE[i], -voor / 6.0, voor / 6.0)
	_lang = _lijn.get_baked_length()
	for s in spel.gebouwen.steigers:
		if s.naam == "Verstopwoud":
			var langs: Vector2 = (s.eind - s.begin).normalized()
			stoel = s.begin - langs * 3.0 - langs.orthogonal() * 4.5
			_stoel_hoek = langs.angle()
	kapitein.naam = "Zwartneus"
	kapitein.huid = Color(0.55, 0.9, 0.7)
	kapitein.haar = Color(0.3, 0.55, 0.45)
	kapitein.shirt = Color(0.15, 0.4, 0.36)
	kapitein.broek = Color(0.1, 0.25, 0.25)
	kapitein.kapsel = 1
	kapitein.extra = "baard"
	kapitein.vorm = Vector3(1.15, 1.08, 1.15)


func bewaar() -> Dictionary:
	return {"keer": keer, "gehoord": gehoord, "slaapt": slaapt and er_is()}


func begin(d: Dictionary) -> void:
	_wis()
	keer = maxi(0, int(d.get("keer", 0)))
	gehoord = maxi(0, int(d.get("gehoord", 0)))
	slaapt = bool(d.get("slaapt", false))
	_was_er = er_is()


# ---------------------------------------------------------------- het schip

## 0..1 van de nacht, of -1 als het dag is.
func deel() -> float:
	var t := fposmod(_spel.klimaat.uur - VAN, 24.0) / fposmod(TOT - VAN, 24.0)
	return t if t < 1.0 and _spel.klimaat.land == VerreLanden.Land.THUIS else -1.0


func er_is() -> bool:
	return deel() >= 0.0


func pos() -> Vector2:
	return _lijn.sample_baked(maxf(0.0, deel()) * _lang)


func richting() -> float:
	var s := clampf(maxf(0.0, deel()) * _lang, 4.0, _lang - 4.0)
	return (_lijn.sample_baked(s + 4.0) - _lijn.sample_baked(s - 4.0)).angle()


## Hoe ver hij uit de golven is gekomen: -9 (onder water) .. 0. Hij deint ook een beetje.
func diepte() -> float:
	var d := deel()
	return lerpf(-16.0, 0.0, smoothstep(0.0, 0.03, minf(d, 1.0 - d))) + sin(_tijd * 0.8) * 0.12


func plaats(pu: float, py: float, pz: float) -> Array:
	var h := richting()
	return [pos() + Vector2(pu, py).rotated(h), DEK + pz + diepte(), h]


## Zo breed is het schip op u (de helft).
static func halve(pu: float) -> float:
	return BREED * sqrt(maxf(0.0, 1.0 - pow(maxf(0.0, (pu - 3.0) / (LANG - 3.0)), 2.0))) if pu > 3.0 else BREED


func aan_dek() -> bool:
	return fase >= Fase.DEK


func bezig() -> bool:
	return fase != Fase.NIETS


## Zo ver is p van de romp (m). Negatief = erin.
func _van_romp(p: Vector2) -> float:
	var q := (p - pos()).rotated(-richting())
	return maxf(absf(q.y) - halve(clampf(q.x, -LANG, LANG)), absf(q.x) - LANG)


# ---------------------------------------------------------------- knoppen

func _kan_aan_boord() -> bool:
	if fase != Fase.NIETS or not er_is() or _van_romp(_spel.speler_pos()) > 5.5:
		return false
	return _spel.speler.zwemt and not _spel.reist() if _spel.te_voet else _spel.auto.vaart


func _bij_stoel() -> bool:
	return fase == Fase.NIETS and not er_is() and _spel.te_voet and not _spel.reist() and not _spel.speler.in_lucht and _spel.missies.actief == null \
			and _spel.binnen.kamer == null and _spel.speler.pos.distance_to(stoel) < 1.9


func _bij(p: Vector2, r := 1.9) -> bool:
	return Vector2(u, y).distance_to(p) < r


## Het spook dat je nu kunt betrappen, of null.
func _te_pakken() -> Spook:
	for s in spoken:
		if s.staat == Staat.SCHAAM and s.pos.distance_to(Vector2(u, y)) < PAK and _kijkt_naar(s):
			return s
	return null


func hint() -> String:
	if aan_dek():
		if fase == Fase.FEEST:
			return ""
		if fase == Fase.JACHT:
			if _te_pakken():
				return "E = KIEKEBOE!"
			for s in spoken:
				if s.staat == Staat.SLUIP and s.groot > 0.5 and s.pos.distance_to(Vector2(u, y)) < 3.2:
					return "Je voelt koude adem in je nek... Draai je om!"
		if _bij(ZWARTNEUS, 3.0):
			return "E = alles teruggeven" if fase == Fase.TERUG else "Hij slaapt. Sssst" if slaapt else "E = praten met kapitein Zwartneus" if fase == Fase.DEK else ""
		if _bij(TOUW):
			return "E = langs het touw naar je boot" if boot else "E = in zee springen"
		return "Kijk naar een spook, loop erheen en druk op E" if fase == Fase.JACHT else ""
	if _kan_aan_boord():
		return "E = aan boord klimmen (het spookschip)" if diepte() > -1.0 else "Het schip komt uit zee. Nog even wachten..."
	if _bij_stoel():
		return "E = in de ligstoel wachten tot het donker is"
	return ""


func doe() -> bool:
	if aan_dek():
		if fase == Fase.FEEST:
			return true
		var s := _te_pakken() if fase == Fase.JACHT else null
		if s:
			_kiekeboe(s)
		elif _bij(ZWARTNEUS, 3.0):
			_praat()
		elif _bij(TOUW):
			_van_boord("")
		return true
	if fase == Fase.WACHT:
		return true
	if _kan_aan_boord():
		if diepte() < -1.0:
			return not _spel.te_voet
		if _spel.politie.sterren() > 1:
			_spel.melding.emit("Een stem uit de mist: \"Geen boeven aan boord! Ik ben zelf al een boef!\"", true)
		elif _spel.missies.actief:
			_spel.melding.emit("Maak eerst je missie af. Spoken hebben alle tijd", true)
		else:
			_aan_boord()
		return true
	if _bij_stoel():
		if _spel.politie.sterren() > 0:
			_spel.melding.emit("Met de politie achter je aan kun je niet luieren", true)
			return true
		fase = Fase.WACHT
		_tijd = 0.0
		_laatst = _spel.speler.pos
		return true
	return false


## De springknop. True = wij hebben hem gebruikt.
func spring() -> bool:
	if not aan_dek():
		return fase == Fase.WACHT
	if z <= 0.0 and fase != Fase.FEEST:
		vz = 4.6
		_spel.geluid.emit("stap", _spel.speler.pos, 0.6)
	return true


func vast() -> bool:
	return fase == Fase.WACHT


# ---------------------------------------------------------------- aan en van boord

func _aan_boord() -> void:
	var sp := _spel.speler
	boot = null if _spel.te_voet else _spel.auto
	if boot:
		boot.snelheid = 0.0
		boot.zijslip = 0.0
		boot.turbo_actief = false
	_spel.te_voet = true
	sp.zwemt = false
	sp.in_lucht = false
	sp.springt = false
	sp.rolt = false
	sp.klimt = null
	sp.wiel_factor = 1.0
	sp.snelheid = 0.0
	u = TOUW.x
	y = TOUW.y - 0.3
	z = 0.0
	vz = 0.0
	hoek = -PI * 0.5
	fase = Fase.DEK
	moed = MOED
	veilig_tijd = 0.0
	_gewaarschuwd = false
	_begroet = false
	gevonden = [false, false, false]
	spoken.clear()
	_spel.kijk = 0.0
	_spel.geluid.emit("bong", sp.pos, 0.7)
	_spel.melding.emit("Je bent aan boord van DE NATTE NACHTMERRIE. Het dek kraakt. Jij ook" if not slaapt else "Je sluipt aan boord. Zwartneus slaapt als een roosje", true)
	_zet_neer()


func _praat() -> void:
	match fase:
		Fase.DEK:
			if slaapt:
				_spel.melding.emit(SLAAPT[_rng.randi() % SLAAPT.size()], true)
				return
			_begin_jacht()
		Fase.TERUG:
			_gewonnen()
		_:
			_spel.melding.emit("Zwartneus gaapt: \"Nog %d. En kijk ze AAN, dan durven ze niet!\"" % gevonden.count(false), true)


func _begin_jacht() -> void:
	fase = Fase.JACHT
	moed = MOED
	if keer == 0:
		_spel.melding.emit("Zwartneus: \"Jij hebt MIJN SCHAT opgegraven! Hou maar. Spoken hebben geen zakken.\"" if _spel.schatjacht.keer > 0 else "Zwartneus: \"Wie klimt daar op mijn schip? O, bezoek! Dat is pas 300 jaar geleden.\"", true)
		_spel.melding.emit("Zwartneus: \"Ik kan niet slapen! Mijn bemanning pikte mijn slaapmuts, mijn knuffelinktvis en mijn nachtlampje.\"")
	else:
		_spel.melding.emit("Zwartneus: \"Ze hebben het WEER gedaan! En nu zijn ze met meer.\"", true)
	_spel.melding.emit("Spoken sluipen als je niet kijkt. Kijk ze aan en druk dichtbij op E: KIEKEBOE!")
	for i in 3 + mini(keer, 3):
		var s := Spook.new()
		s.nr = i
		s.ding = i if i < 3 else -1
		s.tijd = 1.5 + i * 1.2
		spoken.append(s)


func _kiekeboe(s: Spook) -> void:
	s.staat = Staat.GEPAKT
	s.tijd = 1.0
	_spel.speler.gooit = 1.0
	_spel.geluid.emit("gil", _spel.speler.pos, 0.7)
	if s.ding < 0:
		_spel.melding.emit("KIEKEBOE! Dit spook had alleen een natte sok", true)
		return
	gevonden[s.ding] = true
	_spel.geluid.emit("geld", _spel.speler.pos, 0.6)
	_spel.melding.emit("KIEKEBOE! Het spook schrikt zich een hoedje en laat iets vallen: %s!" % DINGEN[s.ding], true)
	if not gevonden.has(false):
		fase = Fase.TERUG
		for q in spoken:
			if q.staat != Staat.GEPAKT:
				q.staat = Staat.GEPAKT
				q.tijd = 1.0
		_spel.melding.emit("Je hebt alles! Breng het naar Zwartneus, achter het stuurrad")


func _gewonnen() -> void:
	fase = Fase.FEEST
	_tijd_feest = 0.0
	slaapt = true
	keer += 1
	_spel.geluid.emit("fanfare", _spel.speler.pos, 0.6)
	_spel.missies.uitslag.emit("WELTERUSTEN, ZWARTNEUS!", "Muts op, inktvis in zijn arm, lampje aan. Hij snurkt al", true)
	if keer == 1:
		_spel.verdien(PRIJS, "van kapitein Zwartneus")
		_spel.meubels.dozen.append("flessengeest")
		_spel.melding.emit("En je krijgt FLESSENGEEST FLOEP! Hij zit in een doos voor in je huis")
	else:
		_spel.verdien(PRIJS_WEER, "van kapitein Zwartneus")

var _tijd_feest := 0.0


func _wis() -> void:
	var sp := _spel.speler
	if aan_dek():
		sp.in_lucht = false
		sp.gooit = 0.0
		sp.juicht = false
	fase = Fase.NIETS
	spoken.clear()
	donker = 0.0
	z = 0.0
	vz = 0.0
	boot = null
	_laatst = Vector2.INF


## Weer naar beneden: in je boot, of met een plons in zee.
func _van_boord(waarom: String) -> void:
	var b := boot
	var sp := _spel.speler
	var w := plaats(TOUW.x, BREED + 2.2, 0.0)
	_wis()
	sp.snelheid = 0.0
	sp.vz = 0.0
	if b and _spel.wagenpark.autos.has(b):
		_spel._stap_in(b)
	else:
		sp.pos = w[0]
		sp.hoogte = Spel.DRIJF
		sp.hoek = float(w[2]) + PI * 0.5
		sp.zwemt = true
		_spel.geluid.emit("plons", sp.pos, 0.8)
	if waarom != "":
		_spel.melding.emit(waarom, true)


## Stoppen mag altijd (een missie begint).
func stop() -> void:
	if aan_dek() and _spel.te_voet and _spel.speler.pos == _laatst:
		_van_boord("")
	else:
		_wis()


# ---------------------------------------------------------------- elke tik

func tik(dt: float) -> void:
	_tijd += dt
	var nu := er_is()
	if nu and not _was_er and _spel.bediening:
		if gehoord < 3 and keer == 0:
			gehoord += 1
			_spel.geluid.emit("bong", _spel.speler_pos(), 0.5)
			_spel.melding.emit("In de verte luidt een scheepsbel... Bij Verstopwoud komt iets groens uit zee (groene G op de kaart)")
	if not nu and not aan_dek():
		slaapt = false
	_was_er = nu
	if fase == Fase.WACHT:
		_tik_wacht()
		return
	if not aan_dek():
		if nu and diepte() > -2.0:
			_duw_boot()
		return
	if not _spel.te_voet or _spel.speler.pos != _laatst or _spel.missies.actief:
		stop()                                    # iemand anders heeft de speler neergezet
		return
	if deel() > 0.965 or not nu:
		_van_boord("De zon komt op! Het schip lost op onder je voeten... %s" % ("PLOF, in je boot" if boot else "PLONS"))
		return
	if deel() > 0.9 and not _gewaarschuwd:
		_gewaarschuwd = true
		_spel.melding.emit("Het wordt licht aan de horizon. Het schip wordt al een beetje doorzichtig!", true)
	_tik_dek(dt)


func _tik_wacht() -> void:
	if not _spel.te_voet or _spel.speler.pos != _laatst:
		_wis()
		return
	donker = clampf(minf(_tijd * 2.0, (DOEK - _tijd) * 2.0), 0.0, 1.0)
	_spel.speler.snelheid = 0.0
	if _tijd > DOEK * 0.5 and not er_is():
		_spel.klimaat.uur = VAN + 0.02
		_was_er = true
		_spel.geluid.emit("bong", _spel.speler.pos, 0.6)
	if _tijd >= DOEK:
		_wis()
		_spel.melding.emit("Je wordt wakker van een scheepsbel. Er komt iets groens uit zee! Pak een boot aan de steiger", true)


func _duw_boot() -> void:
	var a := _spel.auto
	if _spel.te_voet or not a.vaart:
		return
	var q := (a.pos - pos()).rotated(-richting())
	var ruim := 1.3
	if absf(q.x) > LANG + ruim or absf(q.y) > halve(clampf(q.x, -LANG, LANG)) + ruim:
		return
	q.y = (halve(clampf(q.x, -LANG, LANG)) + ruim) * (1.0 if q.y >= 0.0 else -1.0)
	a.pos = pos() + q.rotated(richting())
	a.snelheid *= 0.9
	_spel.wagenpark.verplaatst(a)


func _tik_dek(dt: float) -> void:
	var sp := _spel.speler
	veilig_tijd = maxf(0.0, veilig_tijd - dt)
	sp.gooit = maxf(0.0, sp.gooit - dt * 3.0)
	sp.juicht = fase == Fase.FEEST
	# Lopen: even doen alsof het schip stilligt, daarna terug naar de wereld.
	var stuurt := _spel.mag_sturen() and fase != Fase.FEEST
	var voor := Input.get_axis("loop_achteruit", "loop_vooruit") if stuurt else 0.0
	var opzij := Input.get_axis("links", "rechts") if stuurt else 0.0
	var rennen := stuurt and Input.is_action_pressed("turbo")
	sp.pos = Vector2(u, y)
	sp.hoek = hoek
	if _spel.van_boven:
		sp.tik_richting(dt, Vector2(opzij, -voor).rotated(-richting()), rennen)
	else:
		_spel.draai_bij(sp, dt, voor)
		sp.tik_draaien(dt, voor, opzij, rennen)
	hoek = sp.hoek
	var q := sp.pos
	for o: Vector3 in DINGEN_IN_DE_WEG:
		var van := q - Vector2(o.x, o.y)
		if van.length() < o.z + Poppetje.STRAAL:
			q = Vector2(o.x, o.y) + (van.normalized() if van.length() > 0.01 else Vector2.DOWN) * (o.z + Poppetje.STRAAL)
	u = clampf(q.x, -11.8, 11.2)
	var rand := minf(LOOP, halve(u) - 0.6)
	y = clampf(q.y, -rand, rand)
	if z > 0.0 or vz > 0.0:
		z += vz * dt
		vz -= 11.0 * dt
		if z <= 0.0:
			z = 0.0
			vz = 0.0
			_spel.geluid.emit("krak", sp.pos, 0.3)
	_zet_neer()
	if fase == Fase.DEK and not _begroet and not slaapt and Vector2(u, y).distance_to(ZWARTNEUS) < 7.0:
		_begroet = true
		_spel.geluid.emit("spook", sp.pos, 0.5)
		_spel.melding.emit("Achter het stuurrad zweeft iemand. Hij gaapt heel hard")
	_tik_spoken(dt)
	if fase == Fase.FEEST:
		_tijd_feest += dt
		if _tijd_feest > 5.0:
			fase = Fase.DEK
			_spel.melding.emit("Sluip zachtjes naar het touw (E). Morgennacht vaart het schip weer")


func _zet_neer() -> void:
	var sp := _spel.speler
	var w := plaats(u, y, z)
	sp.pos = w[0]
	sp.hoogte = w[1]
	sp.hoek = wrapf(float(w[2]) + hoek, -PI, PI)
	sp.vz = 0.0
	sp.in_lucht = z > 0.15
	_laatst = sp.pos
	if boot:                                      # de boot sleept mee aan het touw
		boot.pos = plaats(TOUW.x - 1.0, BREED + 1.9, 0.0)[0]
		boot.hoek = w[2]
		boot.hoogte = 0.0
		boot.snelheid = 0.0
		_spel.wagenpark.verplaatst(boot)


# ---------------------------------------------------------------- de spoken

func _kijkt_naar(s: Spook) -> bool:
	var d := s.pos - Vector2(u, y)
	return d.length() < ZIET and (d.length() < 0.3 or Vector2.from_angle(hoek).dot(d.normalized()) > 0.64)


func _tempo() -> float:
	return 1.0 + 0.1 * mini(keer, 4)


func _tik_spoken(dt: float) -> void:
	var ik := Vector2(u, y)
	for s in spoken:
		s.tijd -= dt
		var zichtbaar := s.staat == Staat.SLUIP or s.staat == Staat.SCHAAM or s.staat == Staat.LACH
		s.groot = move_toward(s.groot, 1.0 if zichtbaar else 0.0, dt * 3.0)
		if fase != Fase.JACHT:
			continue
		if s.staat != Staat.WEG and s.staat != Staat.GEPAKT:
			s.hoek = lerp_angle(s.hoek, (ik - s.pos).angle(), minf(1.0, dt * 6.0))
		match s.staat:
			Staat.WEG:
				if s.tijd <= 0.0:
					_verschijn(s)
			Staat.SLUIP:
				if s.groot < 1.0:
					continue
				if _kijkt_naar(s):
					s.staat = Staat.SCHAAM
					s.tijd = 2.3 - 0.12 * mini(keer, 4)
					_spel.geluid.emit("piep", _spel.speler.pos, 0.25)
					continue
				s.pos = s.pos.move_toward(ik, 2.1 * _tempo() * dt)
				for a in spoken:                        # niet allemaal op een kluitje
					if a != s and a.staat == Staat.SLUIP and a.pos.distance_to(s.pos) < 1.0:
						s.pos += (s.pos - a.pos).limit_length(1.0) * dt
				if s.pos.distance_to(ik) < 0.75 and veilig_tijd <= 0.0 and z < 0.6:
					_boe(s)
					if not aan_dek():
						return
			Staat.SCHAAM:
				if not _kijkt_naar(s):
					s.staat = Staat.SLUIP
				elif s.tijd <= 0.0:
					_weg(s, 1.2)
					_spel.melding.emit(WEGWEZEN[_rng.randi() % WEGWEZEN.size()], true)
			Staat.LACH:
				if s.tijd <= 0.0:
					_weg(s, 1.5)


func _weg(s: Spook, hoe_lang: float) -> void:
	s.staat = Staat.WEG
	s.tijd = hoe_lang


## Ergens anders op het dek, niet vlakbij.
func _verschijn(s: Spook) -> void:
	for i in 30:
		s.pos = Vector2(_rng.randf_range(-7.0, 9.0), _rng.randf_range(-2.4, 2.4))
		if s.pos.distance_to(Vector2(u, y)) > 5.5 and absf(s.pos.y) < halve(s.pos.x) - 0.8:
			break
	s.hoek = (Vector2(u, y) - s.pos).angle()
	s.groot = 0.0
	s.staat = Staat.SLUIP


func _boe(s: Spook) -> void:
	moed -= 1
	veilig_tijd = 1.6
	s.staat = Staat.LACH
	s.tijd = 1.2
	vz = 3.0
	_spel.geluid.emit("boe", _spel.speler.pos, 0.9)
	if moed <= 0:
		_spel.missies.uitslag.emit("OVERBOORD!", "De spoken kieperen je van het schip. Klim er gerust weer op", false)
		_van_boord("")
	else:
		_spel.melding.emit(BOE[_rng.randi() % BOE.size()], true)


# ---------------------------------------------------------------- in beeld

func tekst() -> String:
	match fase:
		Fase.JACHT: return "Slaapspullen: %d van de 3   Kijk de spoken aan en druk dichtbij op E" % gevonden.count(true)
		Fase.TERUG: return "Breng alles naar Zwartneus, achter op het schip"
		Fase.FEEST: return "Ssssst..."
	return "Praat met de kapitein, achter op het schip" if fase == Fase.DEK and not slaapt else ""


func balk() -> Array:
	return [float(moed) / MOED, Color(0.45, 0.95, 0.7), "Moed"] if fase == Fase.JACHT else []


## Opslaan aan dek: straks begin je op het strand bij de steiger.
func veilig() -> Vector3:
	return Vector3(stoel.x, stoel.y, _spel.terrein.hoogte(stoel))
