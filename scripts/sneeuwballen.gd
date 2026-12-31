class_name Sneeuwballen
extends RefCounted
## Het sneeuwballengevecht naast de skipiste (Spel.sneeuwballen), tegen de IJsbende van Bibber-Bas. Drie rondes. Twee keer
## raak en ze zijn een sneeuwpop; jij hebt vijf warme wanten. De tegenstanders duiken weg achter hun muur.

enum Fase {NIETS, AF, VECHT, WON, POP}

## [tegenstanders, zo lang tussen twee worpen (s), zo ver gooien ze mis (m), prijs]
const RONDES := [[3, 2.4, 1.3, 250], [4, 2.0, 1.0, 750], [5, 1.7, 0.8, 2000]]
const NAMEN := ["Rillende Rik", "Koude Karin", "IJspegel Ivo", "Sneeuwvlok Suus", "Mammoet Mo"]
const WANTEN := 5
const HARD := 21.0                   ## zo hard vliegt een bal (m/s)
const TREK := 9.8
const GOOI_RUST := 0.42
const MIK := 0.38                    ## zo ruim helpt het mikken (rad)
const DUIK := 0.95                   ## zo diep zakken ze achter hun muur
const RAAK := ["BRRR!", "In mijn NEK!", "KOUD KOUD KOUD!", "Mijn oor!", "Mama!"]
const UITDAGING := ["Te warm aangekleed, jij?", "Mijn oma gooit harder! Echt, vraag maar.", "Durf je? Of heb je koude voetjes?", "Zonder wanten huilen is ook goed hoor!"]

class Bal:
	var pos: Vector2
	var hoogte: float
	var v: Vector2
	var vz: float
	var van_mij: bool

class Tegen:
	var v: Voetganger
	var muur: Array
	var opzij := 0.0
	var tijd := 1.0
	var staand := false
	var gegooid := false
	var raak := 0
	var diep := 1.0                  ## 1 = helemaal weggedoken
	var pop := false                 ## hij is nu een sneeuwpop

var fase := Fase.NIETS
var tijd := 0.0
var ronde := 0
var wanten := WANTEN
var ballen: Array[Bal] = []
var tegen: Array[Tegen] = []
var plofjes: Array[Vector3] = []     ## net uit elkaar gespat: (x, y, hoogte); de weergave haalt ze op
var record := 0                      ## zoveel rondes gewonnen in een keer, bewaard
var _rust := 0.0
var _bas: Voetganger
var _praat := 4.0
var _laatst := Vector2.INF
var _spel: Spel
var _rng := RandomNumberGenerator.new()


func _init(spel: Spel) -> void:
	_spel = spel
	_rng.randomize()


func bewaar() -> Dictionary:
	return {"record": record}


func begin(d: Dictionary) -> void:
	stop()
	_bas = null
	record = int(d.get("record", 0))


func bezig() -> bool:
	return fase != Fase.NIETS


## De speler is een sneeuwpop (of er wordt afgeteld): hij kan niet lopen.
func vast() -> bool:
	return fase == Fase.AF or fase == Fase.POP


func stop() -> void:
	for t in tegen:
		if t.v:
			t.v.weg_ermee = true
	tegen.clear()
	ballen.clear()
	fase = Fase.NIETS


# ---------------------------------------------------------------- de knop E

func _bij_bas() -> bool:
	var sp := _spel.speler
	return fase == Fase.NIETS and _spel.te_voet and not _spel.reist() and not sp.in_lucht and sp.pos.distance_to(Skipiste.plek(Skipiste.BIBBER)) < 2.6 and absf(sp.hoogte - Skipiste.VLOER) < 1.5


func hint() -> String:
	match fase:
		Fase.VECHT:
			return "E = sneeuwbal gooien"
		Fase.NIETS:
			return "E = sneeuwballengevecht tegen de IJsbende" if _bij_bas() else ""
	return ""


func doe() -> bool:
	if fase == Fase.VECHT:
		_gooi()
		return true
	if fase != Fase.NIETS:
		return true
	if not _bij_bas():
		return false
	if _spel.missies.actief or _spel.politie.sterren() > 0:
		_spel.melding.emit("Bibber-Bas: \"Maak eerst je andere ruzie af!\"")
		return true
	var sp := _spel.speler
	sp.pos = Skipiste.plek(Skipiste.START)
	sp.hoogte = Skipiste.VLOER
	sp.hoek = -PI * 0.5
	sp.snelheid = 0.0
	wanten = WANTEN
	_spel.melding.emit("Bibber-Bas: \"IJsbende, AANVALLEN! Wie een sneeuwpop wordt, is af.\"")
	_begin_ronde(0)
	return true


func _begin_ronde(nr: int) -> void:
	stop()
	ronde = nr
	fase = Fase.AF
	tijd = 0.0
	_laatst = _spel.speler.pos
	for i: int in RONDES[nr][0]:
		var t := Tegen.new()
		t.muur = Skipiste.MUREN[3 + i]
		var v := Voetganger.new(_rng)
		v.naam = NAMEN[i]
		v.shirt = [Color(0.3, 0.7, 0.95), Color(0.95, 0.4, 0.6), Color(0.5, 0.85, 0.75), Color(0.75, 0.6, 0.95), Color(0.95, 0.75, 0.25)][i]
		v.heeft_paraplu = false
		v.staat = Voetganger.Staat.WACHT
		v.hoogte = Skipiste.VLOER - DUIK
		v.grond = Skipiste.VLOER
		t.v = v
		t.tijd = 0.6 + i * 0.5
		_zet(t)
		_spel.voetgangers.op_weg_bij(v, _spel.verkeer.banen.dichtstbij(v.pos, Vector2.ZERO).weg)
		_spel.voetgangers.mensen.push_front(v)
		tegen.append(t)


func _zet(t: Tegen) -> void:
	t.v.pos = Skipiste.plek(t.muur[0] + Vector2(t.opzij, -1.05))
	t.v.hoogte = Skipiste.VLOER - DUIK * t.diep
	t.v.snelheid = 0.0


# ---------------------------------------------------------------- gooien

## Mikken gaat een beetje vanzelf: op wie het dichtst bij je kijkrichting staat.
func _gooi() -> void:
	if _rust > 0.0:
		return
	_rust = GOOI_RUST
	var sp := _spel.speler
	var kijk := sp.hoek + _spel.kijk
	var doel: Tegen = null
	var beste := MIK
	for t in tegen:
		if t.pop:
			continue
		var scheef := absf(angle_difference(kijk, (t.v.pos - sp.pos).angle())) + 0.12 * t.diep      # liever wie nu rechtop staat
		if scheef < beste:
			beste = scheef
			doel = t
	var naar := sp.pos + Vector2.from_angle(kijk) * 16.0
	if doel:
		naar = doel.v.pos
	sp.hoek = (naar - sp.pos).angle()
	sp.gooit = 1.0
	_werp(sp.pos, sp.hoogte, naar, Skipiste.VLOER + 1.35, true)


func _werp(van: Vector2, vloer: float, naar: Vector2, hoog: float, van_mij: bool) -> void:
	var b := Bal.new()
	var kant := van.direction_to(naar)
	b.pos = van + kant * 0.5
	b.hoogte = vloer + 1.55
	var t := maxf(0.1, b.pos.distance_to(naar) / HARD)
	b.v = kant * HARD
	b.vz = (hoog - b.hoogte) / t + 0.5 * TREK * t
	b.van_mij = van_mij
	ballen.append(b)
	_spel.geluid.emit("zoef", van, 0.35)


func _tik_ballen(dt: float) -> void:
	for b in ballen.duplicate():
		b.pos += b.v * dt
		b.vz -= TREK * dt
		b.hoogte += b.vz * dt
		if _botst(b):
			plofjes.append(Vector3(b.pos.x, b.pos.y, b.hoogte))
			if plofjes.size() > 20:
				plofjes.pop_front()
			ballen.erase(b)


func _botst(b: Bal) -> bool:
	if b.hoogte < Skipiste.VLOER:
		return true
	var q := Skipiste.eigen(b.pos)
	if b.hoogte < Skipiste.VLOER + Skipiste.MUUR_HOOG:
		for m: Array in Skipiste.MUREN:
			if Rect2(m[0] - m[1] * 0.5, m[1]).grow(0.08).has_point(q):
				return true
	if b.van_mij:
		for t in tegen:
			if not t.pop and t.v.pos.distance_to(b.pos) < 0.5 and b.hoogte > t.v.hoogte and b.hoogte < t.v.hoogte + 1.85:
				_raak(t)
				return true
	elif fase == Fase.VECHT:
		var sp := _spel.speler
		if sp.pos.distance_to(b.pos) < 0.45 and b.hoogte > sp.hoogte and b.hoogte < sp.hoogte + 1.8:
			_au()
			return true
	return not Skipiste.VELD.grow(12.0).has_point(q)


func _raak(t: Tegen) -> void:
	t.raak += 1
	_spel.geluid.emit("plof", t.v.pos, 0.6)
	if t.raak < 2:
		t.v.zeg(RAAK.pick_random())
		t.staand = false                           # snel weer weg
		t.tijd = 1.2
		return
	t.pop = true
	t.v.weg_ermee = true
	_spel.geluid.emit("beh", t.v.pos, 0.5)
	_spel.melding.emit("%s is nu een sneeuwpop!" % t.v.naam, true)
	if tegen.all(func(x): return x.pop):
		_ronde_gewonnen()


func _au() -> void:
	wanten -= 1
	_spel.geluid.emit("oef", _spel.speler.pos, 0.7)
	if wanten > 0:
		_spel.melding.emit("%s Nog %d warme want%s" % [RAAK.pick_random(), wanten, "en" if wanten > 1 else ""], true)
		return
	fase = Fase.POP
	tijd = 0.0
	ballen.clear()
	_spel.missies.uitslag.emit("SNEEUWPOP!", "Iemand steekt een wortel op je neus", false)


func _ronde_gewonnen() -> void:
	fase = Fase.WON
	tijd = 0.0
	ballen.clear()
	record = maxi(record, ronde + 1)
	_spel.geluid.emit("fanfare", _spel.speler.pos, 0.7)
	_spel.verdien(RONDES[ronde][3], "ronde %d gewonnen van de IJsbende" % (ronde + 1))
	if ronde == RONDES.size() - 1:
		_spel.missies.uitslag.emit("KAMPIOEN!", "De hele IJsbende staat stil. Heel stil.", true)


# ---------------------------------------------------------------- elke tik

func tik(dt: float) -> void:
	_tik_bas(dt)
	_rust = maxf(0.0, _rust - dt)
	var sp := _spel.speler
	sp.gooit = maxf(0.0, sp.gooit - dt * 4.0)
	if fase == Fase.NIETS:
		return
	tijd += dt
	var q := Skipiste.eigen(sp.pos)
	if not _spel.te_voet or _spel.binnen.kamer or _spel.reist() or _spel.zit_vast() or sp.pos.distance_to(_laatst) > 3.0:
		stop()
		return
	if not Skipiste.VELD.grow(4.0).has_point(q):
		stop()
		_spel.melding.emit("Je loopt weg van een sneeuwballengevecht. De IJsbende bibbert van het lachen")
		return
	if q.y < Skipiste.STREEP:                      # niet over de streep
		sp.pos.y = Skipiste.plek(Vector2(0, Skipiste.STREEP)).y
	_laatst = sp.pos
	for t in tegen:
		if not t.pop:
			if not _spel.voetgangers.mensen.has(t.v):
				stop()                             # alles is opnieuw begonnen
				return
			t.v.staat = Voetganger.Staat.WACHT
			if fase == Fase.VECHT:
				_tik_tegen(t, dt)
			t.diep = move_toward(t.diep, 0.0 if t.staand else 1.0, dt * 4.5)
			_zet(t)
			t.v.hoek = (sp.pos - t.v.pos).angle()
	_tik_ballen(dt)
	match fase:
		Fase.AF:
			sp.snelheid = 0.0
			if tijd > 1.6:
				fase = Fase.VECHT
				_spel.geluid.emit("startpiep", sp.pos, 0.9)
				_spel.melding.emit("Ronde %d: GOOIEN!" % (ronde + 1), true)
		Fase.WON:
			if tijd > 3.0:
				if ronde + 1 < RONDES.size():
					wanten = mini(WANTEN, wanten + 2)
					_begin_ronde(ronde + 1)
				else:
					stop()
		Fase.POP:
			sp.snelheid = 0.0
			if tijd > 3.5:
				stop()
				_spel.melding.emit("Je bent ontdooid. Bibber-Bas: \"Nog een keer?\"")


func _tik_tegen(t: Tegen, dt: float) -> void:
	t.tijd -= dt
	var r: Array = RONDES[ronde]
	if t.staand and not t.gegooid and t.tijd < 0.9 and t.diep <= 0.0:
		t.gegooid = true
		var sp := _spel.speler
		var ver := t.v.pos.distance_to(sp.pos)
		var naar := sp.pos + Vector2.from_angle(sp.hoek) * sp.snelheid * ver / HARD * 0.7      # hij gooit waar jij straks bent
		naar += Vector2(_rng.randf_range(-r[2], r[2]), _rng.randf_range(-r[2], r[2]) * 0.5)
		_werp(t.v.pos, t.v.hoogte, naar, sp.hoogte + 1.2, false)
	if t.tijd > 0.0:
		return
	t.staand = not t.staand
	t.gegooid = false
	if t.staand:
		t.opzij = _rng.randf_range(-1.1, 1.1)      # hij komt steeds ergens anders boven
		t.tijd = 1.9
	else:
		t.tijd = r[1] * _rng.randf_range(0.6, 1.3)


func tekst() -> String:
	if fase == Fase.NIETS or fase == Fase.POP:
		return ""
	return "Ronde %d van %d   IJsbende: %d   Warme wanten: %d" % [ronde + 1, RONDES.size(), tegen.filter(func(t): return not t.pop).size(), wanten]


## Bibber-Bas staat naast het veld te rillen.
func _tik_bas(dt: float) -> void:
	var vg := _spel.voetgangers
	var plek := Skipiste.plek(Skipiste.BIBBER)
	var ver := _spel.speler_pos().distance_to(plek)
	if _bas == null:
		if ver < minf(60.0, vg.afstand) and _spel.terrein.is_klaar(plek):
			_bas = Voetganger.new(_rng)
			_bas.pos = plek
			_bas.hoogte = Skipiste.VLOER
			_bas.grond = _bas.hoogte
			_bas.hoek = PI * 0.5
			_bas.shirt = Color(0.25, 0.75, 0.95)
			_bas.heeft_paraplu = false
			_bas.staat = Voetganger.Staat.WACHT
			vg.op_weg_bij(_bas, _spel.verkeer.banen.dichtstbij(plek, Vector2.ZERO).weg)
			vg.mensen.push_front(_bas)
		return
	if ver > 90.0 or not vg.mensen.has(_bas):
		_bas.weg_ermee = true
		_bas = null
		return
	if _bas.staat == Voetganger.Staat.LOOPT:
		_bas.staat = Voetganger.Staat.WACHT
	if _bas.staat == Voetganger.Staat.WACHT and ver < 14.0:
		_bas.hoek = lerp_angle(_bas.hoek, (_spel.speler_pos() - plek).angle() + sin(Time.get_ticks_msec() * 0.03) * 0.06, minf(1.0, dt * 6.0))
		_praat -= dt
		if _praat <= 0.0 and fase == Fase.NIETS:
			_praat = 6.0
			_bas.zeg(UITDAGING.pick_random())
