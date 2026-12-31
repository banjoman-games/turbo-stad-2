class_name Races
extends Werkdienst
## Racen op Circuit Bochtvoort (Spel.races). Je begint bij Racebaas Vera (Q op de kaart). Er zijn drie bekers en daarna de
## legenderace, die elke keer sneller wordt. Ook zonder race wordt je rondetijd gemeten.
## De tegenstanders zijn gewone Auto's in het wagenpark die met dezelfde regels rijden als jij (Auto.tik).

enum Fase {NIETS, START, RACE, HULDE}

const LAMP := 0.8                    ## zoveel seconden per rode lamp
const PITTIJD := 3.0
const SLIJT := 0.14                  ## zoveel band kost een ronde
const PRAAT := ["Brons, zilver, goud. En dan de legenderace. Of niet, als je bang bent.", "Remmen is voor de bocht. IN de bocht is voor de ambulance.", "Die banden van jou zijn nog rond. Dat scheelt.", "De recordhouder is mijn oma. Op de fiets."]
## [naam, rondes, pitstop verplicht, tempo van de langzaamste en de snelste, prijs, beker]
const BEKERS := [
	["Bronzen Beker", 4, false, 0.60, 0.72, 5000, "beker1"],
	["Zilveren Beker", 6, true, 0.68, 0.80, 10000, "beker2"],
	["Gouden Beker", 8, true, 0.76, 0.88, 20000, "beker3"],
	["Legenderace", 8, true, 0.82, 0.93, 15000, ""]]
const NAMEN := ["Jij", "Bochten Bart", "Opa Gaspedaal", "Rally Rita", "Tante Toeter", "Snelle Jelle"]
const ROEP := ["\"Aan de kant, ik moet plassen!\"", "\"Mijn stuur zit los!\"", "\"Wie heeft mijn krentenbol op de baan gelegd?\"", "\"Links! Nee, andere links!\"", "\"Ik win! O nee, dat is de pitstraat.\""]

class Coureur:
	var nr := 0
	var auto: Auto
	var s := 0.0                     ## plek op de baan
	var totaal := 0.0                ## alle meters vanaf de startstreep (op de startplek onder nul)
	var kant := 0.0                  ## hier rijdt hij nu, naast het midden
	var baan := 0.0                  ## en hier rijdt hij het liefst
	var tempo := 1.0
	var banden := 1.0                ## 1 = nieuw, 0 = kaal
	var pit_ronde := 99              ## na deze ronde gaat hij de pits in
	var pit_nu := false
	var pit_klaar := false
	var pit_tijd := 0.0
	var vast := 0.0
	var klaar := 0                   ## op welke plek gefinisht (0 = nog niet)

var baas: Baas
var fase := Fase.NIETS
var tijd := 0.0                      ## van deze fase
var lampen := 0                      ## zoveel rode lampen branden er (-1 = groen)
var rijders: Array[Coureur] = []     ## 0 = jij
var gewonnen := 0                    ## zoveel bekers op rij (0..3), bewaard
var beste_ronde := 0.0               ## snelste ronde ooit (s), bewaard
var uitslag := 0                     ## jouw plek in de laatste race
var _beker := []
var _ronde_van := 0.0                ## hier begon deze ronde (speeltijd)
var _ronde_nu := 0
var _snelste := 0.0                  ## van deze race
var _vrij: Coureur                   ## je rondje zonder race
var _teller := 0
var _roep := 9.0
var _gezegd := -99.0
var _mensen: Array[Voetganger] = []
var _leen: Array[Auto] = []          ## de oefenauto's
var _grip := 1.0                     ## grip_hulp van jouw auto zonder slijtage


func _init(spel: Spel) -> void:
	super(spel)
	var p := Circuit.plek(Circuit.VERA)
	baas = Baas.new(spel, p, Color(0.9, 0.15, 0.15), PRAAT, [p, Circuit.HOEK + PI])
	baas.sta = p


func beker() -> Array:
	return BEKERS[mini(gewonnen, BEKERS.size() - 1)]


func rondes() -> int:
	return _beker[1] if not _beker.is_empty() else 0


func jij() -> Coureur:
	return rijders[0] if not rijders.is_empty() else null


func begin() -> void:
	if _spel.missies.actief:
		_spel.melding.emit("Vera: \"Maak eerst af waar je mee bezig bent!\"")
		return
	_ruim()
	_beker = beker()
	_start("race", _beker[0], "Racebaas Vera", "Win de race op Circuit Bochtvoort.", {"tekst": "Naar de start", "race_baan": true})
	uitslag = 0
	_snelste = 0.0
	var sneller := maxi(0, record - 3) * 0.01 if gewonnen >= 3 else 0.0
	for i in NAMEN.size():
		var c := Coureur.new()
		c.nr = i
		c.auto = Auto.new(Auto.Soort.RACEAUTO, Circuit.KLEUREN[i])
		var rij := NAMEN.size() - 1 if i == 0 else i - 1       # jij start achteraan
		c.totaal = -9.0 - rij * 7.0
		c.s = fposmod(c.totaal, Circuit.lengte)
		c.kant = 2.6 if rij % 2 == 0 else -2.6
		c.baan = _rng.randf_range(-3.0, 3.0)
		c.tempo = lerpf(_beker[3], _beker[4], (NAMEN.size() - 1 - i) / 4.0) + sneller
		c.pit_ronde = 1 + _rng.randi() % maxi(1, _beker[1] - 2) if _beker[2] else 99
		_op_de_baan(c)
		c.auto.van_speler = true
		_spel.wagenpark.voeg_toe(c.auto)
		rijders.append(c)
	rijders[0].auto.taai = true                    # een raceauto rijdt altijd nog naar de pits
	_spel._stap_in(rijders[0].auto)
	_spel.zoek_zichtbare()
	_spel.verplaatst.emit()
	fase = Fase.START
	tijd = 0.0
	lampen = 0
	_spel.melding.emit("%s: %d rondes%s" % [_beker[0], _beker[1], ". Je MOET een keer de pits in (het gele vak)" if _beker[2] else ""])


func _op_de_baan(c: Coureur) -> void:
	c.auto.pos = Circuit.plek(Circuit.op(c.s, c.kant))
	c.auto.hoek = Circuit.HOEK + Circuit.richting(c.s).angle()
	c.auto.hoogte = Circuit.VLOER
	c.auto.snelheid = 0.0


func _ruim() -> void:
	for c in rijders:
		if c.nr == 0:
			c.auto.grip_hulp = _grip
			c.auto.taai = false
		if c.auto != _spel.auto and _spel.wagenpark.is_van_ons(c.auto):
			_spel.wagenpark.verwijder(c.auto)
	rijders.clear()
	for v in _mensen:
		v.weg_ermee = true
	_mensen.clear()
	fase = Fase.NIETS
	lampen = 0


## Missies: gestopt. Na de finish gaat de huldiging gewoon door.
func afgelopen() -> void:
	missie = null
	if fase != Fase.HULDE:
		_ruim()
		_spel.melding.emit("Vera: \"Gestopt? Ik zet je motor wel uit.\"")


func mag_door(_s: Dictionary, _dt: float) -> bool:
	return false                                   # de race bepaalt zelf wanneer hij klaar is


func wijs(_s: Dictionary) -> Vector2:
	var c := jij()
	if c == null:
		return Vector2.INF
	if _spel.te_voet or _spel.auto != c.auto:
		return c.auto.pos
	return Vector2.INF


# ---------------------------------------------------------------- elke tik

func tik(dt: float) -> void:
	baas.tik(dt, bezig())
	_teller += 1
	var ver := _spel.speler_pos().distance_squared_to(Circuit.MIDDEN)
	if fase != Fase.NIETS and (ver > 90000.0 or fase != Fase.HULDE and not bezig()):
		var liep := bezig()
		_ruim()
		if liep:
			_spel.missies.stop()
		return
	if fase == Fase.NIETS:
		if ver < 40000.0:
			_oefen()
		return
	if not _spel.wagenpark.is_van_ons(jij().auto):  # jouw auto is weg (ontploft, opgeruimd)
		_ruim()
		_spel.missies.stop()
		return
	tijd += dt
	match fase:
		Fase.START:
			_tik_start()
		Fase.RACE:
			_tik_race(dt)
		Fase.HULDE:
			_tik_hulde(dt)


func _tik_start() -> void:
	for c in rijders:
		_op_de_baan(c)
		c.auto.zijslip = 0.0
		_spel.wagenpark.verplaatst(c.auto)
	var nu := clampi(int((tijd - 1.5) / LAMP) + 1, 0, 5) if tijd > 1.5 else 0
	if nu > lampen:
		lampen = nu
		_spel.geluid.emit("piep", _spel.speler_pos(), 0.8)
	missie.stappen[0].tekst = "%s\nWacht op groen..." % _beker[0]
	if tijd > 1.5 + LAMP * 5.7:
		fase = Fase.RACE
		tijd = 0.0
		lampen = -1
		_grip = jij().auto.grip_hulp
		_ronde_van = 0.0
		_ronde_nu = 0
		_spel.geluid.emit("startpiep", _spel.speler_pos(), 1.0)
		_spel.melding.emit("GAS!", true)


## Waar is hij nu op de baan? True = hij rijdt op (of vlak naast) de baan.
func _volg(c: Coureur) -> bool:
	var q := Circuit.eigen(c.auto.pos)
	var nieuw := Circuit.zoek(q, c.s)
	var erbij := wrapf(nieuw - c.s, -Circuit.lengte * 0.5, Circuit.lengte * 0.5)
	var naast := q.distance_to(Circuit.op(nieuw))
	if naast > 24.0:
		return false
	c.s = nieuw
	c.totaal += erbij
	c.banden = maxf(0.0, c.banden - maxf(0.0, erbij) / Circuit.lengte * SLIJT * (1.0 + minf(absf(c.auto.zijslip) * 0.12, 1.0)))
	return true


func _tik_race(dt: float) -> void:
	if tijd > 3.0:
		lampen = 0
	var ik := jij()
	for c in rijders:
		if c.nr > 0:
			_rijd(c, dt)
	var stuurt := not _spel.te_voet and _spel.auto == ik.auto
	_spel.gezond.leven = maxf(_spel.gezond.leven, 25.0)
	var erop := _volg(ik)
	ik.auto.grip_hulp = _grip * lerpf(0.3, 1.0, smoothstep(0.0, 0.55, ik.banden))
	if stuurt:
		_pit_speler(ik, dt)
	# Een ronde klaar?
	var ronde := floori(ik.totaal / Circuit.lengte)
	if ronde > _ronde_nu:
		_ronde_nu = ronde
		_meld_ronde(tijd - _ronde_van)
		_ronde_van = tijd
		if ronde == rondes() - 1:
			_spel.melding.emit("LAATSTE RONDE!", true)
		elif ronde >= rondes() and _beker[2] and not ik.pit_klaar:
			_spel.melding.emit("Zonder pitstop telt je finish niet! Nog een rondje, en dan de pits in", true)
	if _teller % 6 == 0:
		_schrijf(ik, erop, stuurt)
	_roep -= dt
	if _roep <= 0.0:
		_roep = _rng.randf_range(11.0, 18.0)
		var wie: Coureur = rijders[1 + _rng.randi() % 5]
		if wie.auto.pos.distance_to(ik.auto.pos) < 40.0:
			_spel.melding.emit("%s: %s" % [NAMEN[wie.nr], ROEP[_rng.randi() % ROEP.size()]])
	for c in rijders:
		if c.klaar == 0 and _is_klaar(c):
			c.klaar = 1 + rijders.filter(func(x): return x.klaar > 0).size()
			if c.nr == 0:
				_finish(c.klaar)
				return


func _is_klaar(c: Coureur) -> bool:
	return c.totaal >= rondes() * Circuit.lengte and (c.pit_klaar or not _beker[2])


## Jouw plek op dit moment.
func plaats() -> int:
	var ik := jij()
	var n := 1
	for c in rijders:
		if c != ik and (c.klaar > 0 or c.totaal > ik.totaal):
			n += 1
	return n


static func klok(t: float) -> String:
	return "%d:%04.1f" % [int(t / 60.0), fmod(t, 60.0)]


func _schrijf(ik: Coureur, erop: bool, stuurt: bool) -> void:
	var t := "Plek %d van %d    Ronde %d van %d\n%s" % [plaats(), rijders.size(), clampi(floori(ik.totaal / Circuit.lengte) + 1, 1, rondes()), rondes(), klok(tijd - _ronde_van)]
	if _snelste > 0.0:
		t += "   (snelste %s)" % klok(_snelste)
	if not stuurt:
		t += "\nStap weer in je raceauto!"
	elif not erop:
		t += "\nTerug naar de baan! Afsnijden telt niet"
	elif ik.auto.vooruit().rotated(-Circuit.HOEK).dot(Circuit.richting(ik.s)) < -0.5 and ik.auto.snelheid > 4.0:
		t += "\nJe rijdt de VERKEERDE kant op!"
	elif ik.pit_tijd > 0.0:
		t += "\nPitstop! Nog %d..." % ceili(PITTIJD - ik.pit_tijd)
	elif _beker[2] and not ik.pit_klaar:
		t += "\nPitstop: moet nog" + ("  (banden op!)" if ik.banden < 0.35 else "")
	elif ik.banden < 0.3:
		t += "\nJe banden zijn bijna op"
	missie.stappen[0].tekst = t


func _pit_speler(c: Coureur, dt: float) -> void:
	var d := (Circuit.eigen(c.auto.pos) - Circuit.box(0)).abs()
	if d.x > 3.2 or d.y > 2.6 or absf(c.auto.snelheid) > 1.0:
		c.pit_tijd = 0.0
		return
	if c.pit_klaar and c.banden > 0.95 and c.auto.schade <= 0.0:
		return
	if c.pit_tijd == 0.0:
		_spel.geluid.emit("klik", c.auto.pos, 0.8)
	c.pit_tijd += dt
	if c.pit_tijd >= PITTIJD:
		c.pit_tijd = 0.0
		c.pit_klaar = true
		c.banden = 1.0
		c.auto.schade = 0.0
		_spel.geluid.emit("startpiep", c.auto.pos, 0.7)
		_spel.melding.emit("Nieuwe banden! GAS! (het oude kauwgom zit er ook nog op)", true)


func _meld_ronde(t: float) -> void:
	if _snelste == 0.0 or t < _snelste:
		_snelste = t
	if beste_ronde == 0.0 or t < beste_ronde:
		beste_ronde = t
		_spel.melding.emit("Ronde %s: NIEUW BAANRECORD!" % klok(t), true)
	else:
		_spel.melding.emit("Ronde %s" % klok(t), true)


# ---------------------------------------------------------------- de tegenstanders

func _rijd(c: Coureur, dt: float) -> void:
	var a := c.auto
	if _spel._glijders.has(a):                     # aangereden: even glijden, dan weer door
		_volg(c)
		return
	if c.pit_tijd > 0.0:
		a.snelheid = 0.0
		c.pit_tijd -= dt
		if c.pit_tijd <= 0.0:
			c.pit_klaar = true
			c.banden = 1.0
		return
	if not _volg(c):
		c.vast += dt
	var x := Circuit.op(c.s).x
	var hier := Circuit.pit_kant(c.s)
	if not c.pit_klaar and not c.pit_nu and floori(c.totaal / Circuit.lengte) + 1 >= c.pit_ronde and x < -66.0 and x > -80.0 and Circuit.op(c.s).y < Circuit.RECHT_Y + 4.0 and c.totaal > 0.0:
		c.pit_nu = true
	if c.pit_nu and c.pit_klaar and hier == 0.0:
		c.pit_nu = false

	# Zit er iemand vlak voor hem, dan gaat hij erlangs.
	var wil := c.baan
	var top := Circuit.hoogste(c.s + a.snelheid * 0.12) * c.tempo
	if hier == 0.0 or not c.pit_nu:
		for ander in rijders:
			if ander == c:
				continue
			var voor := wrapf(ander.s - c.s, -Circuit.lengte * 0.5, Circuit.lengte * 0.5)
			if voor <= 0.0 or voor > 13.0:
				continue
			var zij := (Circuit.eigen(ander.auto.pos) - Circuit.op(ander.s)).dot(-Circuit.richting(ander.s).orthogonal())
			if absf(zij) > 7.0:
				continue
			if absf(zij - c.kant) < 2.7:
				wil = zij - 3.2 if zij > 0.0 else zij + 3.2
				if voor < 6.5 and absf(zij - c.kant) < 1.9:
					top = minf(top, maxf(ander.auto.snelheid - 1.0, 4.0))
	# Een klein beetje eerlijk: ver voor je rijdt hij iets rustiger, ver achter je iets harder.
	var verschil := c.totaal - jij().totaal
	top *= 1.0 - clampf(verschil / 120.0, -0.8, 1.0) * 0.12
	if c.pit_nu:
		wil = hier
		if hier < -9.0:
			top = minf(top, 15.0)
			var nog := Circuit.box(c.nr).x - x
			if not c.pit_klaar and nog > -1.0:
				top = minf(top, sqrt(maxf(0.0, nog) * 2.0 * 11.0))
				if nog < 0.8:
					c.pit_tijd = PITTIJD + _rng.randf_range(0.0, 1.2)
					return
	c.kant = move_toward(c.kant, wil, dt * (4.5 if not c.pit_nu else 12.0))

	var vooruit := 5.0 + a.snelheid * 0.32
	var mik := c.s + vooruit
	var doel := Circuit.plek(Circuit.op(mik, Circuit.pit_kant(mik) if c.pit_nu else c.kant))
	var hoek := angle_difference(a.hoek, (doel - a.pos).angle())
	top *= clampf(1.2 - absf(hoek) * 0.7, 0.3, 1.0)
	c.vast = c.vast + dt if absf(a.snelheid) < 1.0 else maxf(0.0, c.vast - dt * 2.0)
	if c.vast > 1.6:                               # de baanmannen tillen hem terug
		c.vast = 0.0
		c.kant = c.baan
		var p := Circuit.plek(Circuit.op(c.s, c.kant))
		if _spel.wagenpark.rond(p, 6.0).all(func(b): return b == a):
			_op_de_baan(c)
			a.snelheid = 5.0
	a.op_weg = true
	a.tik(dt, 1.0 if a.snelheid < top else 0.0, 1.0 if a.snelheid > top + 1.5 and a.snelheid > 1.0 else 0.0, clampf(hoek * 2.8, -1.0, 1.0), false)
	if (_teller + c.nr) % 2 == 0:
		var duw := _spel._muur_bij(a)
		if duw != Vector2.ZERO:
			a.pos += duw
			a.snelheid *= 0.8
		for kant: float in [1.0, -1.0]:
			_spel._bots_autos(a, a.pos + a.vooruit() * kant * (a.lengte * 0.5 - Spel.BOTS_STRAAL), true)
	a.schade = 0.0
	a.hoogte = Circuit.VLOER
	_spel.wagenpark.verplaatst(a)


# ---------------------------------------------------------------- finish en huldiging

func _finish(n: int) -> void:
	uitslag = n
	fase = Fase.HULDE
	tijd = 0.0
	var prijs: int = [_beker[5], _beker[5] / 2, _beker[5] / 4][n - 1] if n <= 3 else 0
	var nieuw := false
	if n == 1:
		record += 1
		if gewonnen < 3:
			nieuw = true
			gewonnen += 1
			_spel.meubels.dozen.append(_beker[6])
	jij().auto.grip_hulp = _grip
	jij().auto.schade = 0.0
	_spel.missies.stop()
	_spel.missies.uitslag.emit(["GEWONNEN!", "TWEEDE!", "DERDE!"][n - 1] if n <= 3 else "PLEK %d" % n, "%s   snelste ronde %s" % [_beker[0], klok(_snelste)], n <= 3)
	if prijs > 0:
		_spel.verdien(prijs, ["Vera: \"Wat een race! Ik heb mijn helm opgegeten.\"", "Vera: \"Tweede! De eerste verliezer, zegt mijn oma.\"", "Vera: \"Derde. Er is ook limonade.\""][n - 1])
	else:
		_spel.melding.emit("Vera: \"Je was heel goed te zien. Vooral van achteren.\"")
	if nieuw:
		_spel.melding.emit("%s gewonnen! Hij zit in een doos bij de deur van je huis" % _beker[0] if _spel.bezit.huis_van(_spel.team.wie) else "%s gewonnen! Koop een huis (W op de kaart) om hem in te zetten" % _beker[0])
		if gewonnen < 3:
			_spel.melding.emit("Volgende race: %s" % beker()[0])
	_spel.geluid.emit("juich", _spel.speler_pos(), 1.0)
	if n <= 3:
		_spel.geluid.emit("fanfare", _spel.speler_pos(), 0.8)
		_op_het_podium(n)


func _op_het_podium(n: int) -> void:
	var orde := rijders.duplicate()
	orde.sort_custom(func(a, b): return a.totaal > b.totaal if a.klaar == b.klaar else (a.klaar > 0 and (b.klaar == 0 or a.klaar < b.klaar)))
	orde.erase(jij())
	orde.insert(n - 1, jij())
	for i in 3:
		var p: Array = Circuit.PODIUM[i]
		var c: Coureur = orde[i]
		if c.nr == 0:
			_spel.zet_neer(Circuit.plek(p[0]), Circuit.HOEK - PI * 0.5)      # de camera kijkt dan naar het bord
			_spel.speler.hoogte = Circuit.VLOER + p[1]
			continue
		var v := _maak(Circuit.plek(p[0] + Vector2(0, 0)))
		v.pos = Circuit.plek(p[0])
		v.hoogte = Circuit.VLOER + p[1]
		v.grond = v.hoogte
		v.shirt = Circuit.KLEUREN[c.nr]
		v.hoek = Circuit.HOEK + PI * 0.5
		v.staat = Voetganger.Staat.WACHT
		v.zeg(["Mijn trofee!", "Volgende keer!", "Limonade?"][i])
		_mensen.append(v)


func _tik_hulde(dt: float) -> void:
	for c in rijders:
		if c.nr > 0:
			c.tempo = minf(c.tempo, 0.5)           # uitrijden
			c.pit_nu = false
			_rijd(c, dt)
	if tijd > 10.0:
		_ruim()


# ---------------------------------------------------------------- zonder race

## Leenauto's klaarzetten, en je rondetijd als je zomaar een rondje rijdt.
func _oefen() -> void:
	if _teller % 60 == 0:
		for i in Circuit.LEEN.size():
			var p := Circuit.plek(Circuit.LEEN[i])
			if _spel.wagenpark.rond(p, 4.5).is_empty() and _spel.speler_pos().distance_to(p) > 12.0:
				var a := Auto.new(Auto.Soort.RACEAUTO, Circuit.KLEUREN[2 + i * 2])
				a.pos = p
				a.hoek = Circuit.HOEK + PI * 0.5
				a.hoogte = Circuit.VLOER
				a.van_speler = true
				_spel.wagenpark.voeg_toe(a)
				_leen.append(a)
		for a: Auto in _leen.duplicate():          # ver weg achtergelaten: die komt niet meer terug
			if a != _spel.auto and a.pos.distance_to(_spel.speler_pos()) > 150.0:
				_leen.erase(a)
				if _spel.wagenpark.is_van_ons(a) and not _spel.bezit.voertuigen.has(a):
					_spel.wagenpark.verwijder(a)
	var auto := _spel.auto
	if _spel.te_voet or auto.vliegt or auto.vaart or auto.in_lucht or not Circuit.op_terrein(auto.pos):
		_vrij = null
		return
	if _vrij == null or _vrij.auto != auto:
		var q := Circuit.eigen(auto.pos)
		if q.distance_to(Circuit.op(Circuit.zoek(q))) > Circuit.BREED * 0.5:
			return
		_vrij = Coureur.new()
		_vrij.auto = auto
		_vrij.s = Circuit.zoek(q)
		_vrij.totaal = _vrij.s - Circuit.lengte
		_ronde_nu = -1
		return
	if not _volg(_vrij):
		return
	if _vrij.totaal < -Circuit.lengte:             # achteruit over de streep
		_vrij = null
		return
	var ronde := floori(_vrij.totaal / Circuit.lengte)
	if ronde > _ronde_nu:
		if ronde == 0:
			_spel.melding.emit("De klok loopt! Rijd een rondje")
		else:
			_snelste = 0.0
			_meld_ronde(_spel.speeltijd - _ronde_van)
		_ronde_nu = ronde
		_ronde_van = _spel.speeltijd


## Voor Balken: [hoe vol, kleur, tekst], of leeg.
func balk() -> Array:
	if fase != Fase.RACE or _spel.te_voet:
		return []
	var b := jij().banden
	return [b, Color(0.4, 0.8, 0.35) if b > 0.5 else Color(0.95, 0.7, 0.15) if b > 0.25 else Color(0.95, 0.3, 0.15), "Banden"]


# ---------------------------------------------------------------- opslaan

func laad(d: Dictionary) -> void:
	_ruim()
	_vrij = null
	_leen.clear()
	gewonnen = clampi(int(d.get("gewonnen", 0)), 0, 3)
	record = int(d.get("overwinningen", 0))
	beste_ronde = float(d.get("ronde", 0.0))
