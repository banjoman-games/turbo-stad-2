class_name Achtbaanrit
extends RefCounted
## De trein van De Maagomkeerder (Spel.achtrit): hij rijdt vanzelf zijn rondjes, en jij kunt achterin mee. In de grote val
## maakt een camera een foto: welk gezicht je trekt, hangt af van de knop die je dan indrukt. Een foto is geen plaatje maar
## een recept (wie, kleren, gezicht); AchtbaanFoto maakt er een plaatje van. Gekochte foto's hangen in je huis.

const PRIJS := 12
const FOTO_PRIJS := 10
const RUST := 14.0                   ## zo lang staat de trein stil
const ZIET := 60.0
const MAX_FOTOS := 3
const ACTIEF := 750.0                ## verder weg staat alles stil

enum Gezicht {STEEN, GIL, TONG, SCHEEL, BANG}
const TITELS := ["\"Is hij al begonnen?\"", "\"AAAAAAAAAH!\"", "\"Bleeeeh!\"", "\"Ik zie twee zeeën\"", "\"Zeg maar als het voorbij is\""]
const PRAAT := [["TOP", "Looping Loes door de luidspreker: \"Boven! Mooi uitzicht hè? Tot ZOOOO!\""], ["LUS", "Je bent nu ondersteboven. Je kleingeld ook"]]
const EINDE := ["Je maag komt met de volgende trein", "Loes: \"Nog een keer? Niemand zegt ooit ja. Jij wel?\"", "Je kapsel is nu een ander kapsel", "Je benen doen het nog. Bijna"]
const LOES := ["Beugel dicht, ogen open, broodje weg!", "Ik ben Looping Loes. Ik durf er zelf niet in.", "Hij is veilig, hoor. De vorige was minder.", "Honderd meter naar beneden. Gratis erbij!"]
const GASTEN := ["Ik ga er niet in. Ik ga er WEL in. Ik ga er niet in.", "Mijn pet ligt nog in zee.", "Is dit de rij voor de wc?", "Ik ben al zes keer geweest. Ik ben nu groen."]
## [eigen plek, hoogte, kijkrichting]; de eerste is Loes
const MENSEN := [[Achtbaan.LOES, 1.2, -1.2], [Vector2(-9, -9), 0.0, 1.2], [Vector2(-3.4, -8.4), 0.0, 1.9], [Vector2(-2.6, -9.4), 0.0, 2.4], [Vector2(12.2, -5.0), 0.0, -1.2], [Vector2(-15, -4), 0.0, 0.3], [Vector2(7.4, -1.2), 1.2, 1.5]]

var mee := false                     ## de speler zit erin
var rijdt := false
var s := Achtbaan.STOP               ## waar de voorste wagen is
var v := 0.0
var wacht := RUST
var ritten := 0                      ## bewaard
var fotos: Array = []                ## gekocht, dus thuis aan de muur (bewaard)
var laatste := {}                    ## de foto van je laatste rit
var gekocht := false                 ## die heb je al
var flits := 0.0                     ## 1 = net geflitst
var _geflitst := false
var _top := 0.0
var _laatst := Vector2.INF
var _mensen: Array[Voetganger] = []
var _er_zijn := false
var _praat := 3.0
var _spel: Spel
var _rng := RandomNumberGenerator.new()

signal foto_klaar(foto: Dictionary)  ## de rit is voorbij: laat zien!


func _init(spel: Spel) -> void:
	_spel = spel
	_rng.seed = 89


func bewaar() -> Dictionary:
	return {"ritten": ritten, "fotos": fotos.duplicate(true)}


func begin(d: Dictionary) -> void:
	_los()
	ritten = int(d.get("ritten", 0))
	fotos.clear()
	for f: Dictionary in d.get("fotos", []):
		if Team.LEDEN.has(f.get("wie", "")):
			fotos.append({"wie": f.wie, "kleren": f.get("kleren", {}), "gezicht": clampi(int(f.get("gezicht", 0)), 0, TITELS.size() - 1)})
	laatste = {}


## Plek en stand van wagen i (0 = voorop).
func wagen(i: int) -> Transform3D:
	return Achtbaan.stand(s - i * Achtbaan.WAGEN)


## Iedereen gilt vanaf de grote val tot aan de remmen.
func gilt() -> bool:
	return rijdt and s > Achtbaan.top_s - 2.0 and v > 9.5


# ---------------------------------------------------------------- de knop E

func _bij(p: Vector2, h: float, ver: float) -> bool:
	var sp := _spel.speler
	return _spel.te_voet and not _spel.reist() and not sp.in_lucht and Achtbaan.eigen(sp.pos).distance_to(p) < ver and absf(sp.hoogte - Achtbaan.VLOER - h) < 0.6


func _bij_trein() -> bool:
	return _bij(Achtbaan.IN, Achtbaan.PERRON_HOOG, 2.0)


func _bij_foto() -> bool:
	return _bij(Achtbaan.FOTO_IN, 0.0, 2.2)


## Nog zoveel seconden tot de trein weer binnen is.
func komt_over() -> float:
	return maxf(0.0, Achtbaan.duur() - Achtbaan.t_op(s)) if rijdt else 0.0


func hint() -> String:
	if mee:
		if not rijdt:
			return "De beugel klikt dicht..."
		var over := Achtbaan.t_op(Achtbaan.foto_s) - Achtbaan.t_op(s)
		if over > 0.0 and over < 5.0:
			return "FOTO over %d!   Druk een richting in = gek gezicht" % ceili(over)
		return "%d km/u   %d m hoog" % [roundi(v * 3.6), roundi(_spel.speler.hoogte)]
	if _bij_trein():
		return "Achtbaan: de trein is er over %d s" % ceili(komt_over()) if rijdt else "E = in De Maagomkeerder (%s)" % Winkels.euro(PRIJS)
	if _bij_foto():
		if laatste.is_empty():
			return "Foto's: eerst een ritje maken"
		return "Deze foto hangt al in je huis" if gekocht else "E = foto kopen voor thuis (%s)" % Winkels.euro(FOTO_PRIJS)
	return ""


func doe() -> bool:
	if mee:
		_spel.melding.emit("De beugel zit vast. Dat wil je echt niet anders")
		return true
	if _bij_foto():
		_koop_foto()
		return true
	if not _bij_trein():
		return false
	if rijdt:
		_spel.melding.emit("Loes: \"Geduld! Hoor je ze gillen? Dan komt hij eraan\"")
	elif _spel.politie.sterren() > 0:
		_spel.melding.emit("Loes: \"Eerst die agenten kwijtraken. Die worden zo snel misselijk\"")
	elif not _spel.betaal(PRIJS):
		_spel.melding.emit("Niet genoeg geld. Je maag zucht van opluchting")
	else:
		mee = true
		wacht = 2.5
		_top = 0.0
		_geflitst = false
		laatste = {}
		var sp := _spel.speler
		sp.zit = true
		sp.stuurt = true
		sp.schaatsen = false
		_zet_speler()
		_spel.geluid.emit("dingdong", sp.pos, 0.7)
		_spel.melding.emit("Loes: \"Armen en benen binnenboord! Gillen mag\"")
	return true


func _koop_foto() -> void:
	if laatste.is_empty() or gekocht:
		_spel.melding.emit("De fotomevrouw kijkt naar je. Je hebt nog iets in je haar")
	elif not _spel.betaal(FOTO_PRIJS):
		_spel.melding.emit("Niet genoeg geld. Je gezicht blijft gratis")
	else:
		fotos.append(laatste)
		if fotos.size() > MAX_FOTOS:
			fotos.pop_front()
		gekocht = true
		_spel.geluid.emit("geld", _spel.speler.pos, 0.6)
		_spel.melding.emit("Gekocht! Hij hangt in je huis aan de muur%s" % ("" if not _spel.bezit.huizen.is_empty() else ". O ja: koop eerst een huis (W op de kaart)"))


# ---------------------------------------------------------------- elke tik

func tik(dt: float) -> void:
	var ver := _spel.speler_pos().distance_to(Achtbaan.MIDDEN)
	if mee and (not _spel.te_voet or _spel.binnen.kamer or _spel.speler.pos.distance_to(_laatst) > 0.5):
		_los()                                     # iemand heeft de speler ergens anders neergezet
	flits = maxf(0.0, flits - dt * 2.5)
	_tik_mensen(dt, ver)
	if ver > ACTIEF:
		return
	if not rijdt:
		v = 0.0
		if mee or not _bij_trein():                # sta je ervoor, dan wacht hij op je
			wacht -= dt
		if wacht <= 0.0:
			rijdt = true
			_spel.geluid.emit("toet", Achtbaan.MIDDEN, 0.5)
	else:
		var was := s
		v = Achtbaan.v_op(s)
		s += v * dt
		if s >= Achtbaan.lengte:
			s -= Achtbaan.lengte
			was -= Achtbaan.lengte
		if was < Achtbaan.top_s and s >= Achtbaan.top_s or was < Achtbaan.lus_s.x and s >= Achtbaan.lus_s.x:
			var t := wagen(1).origin
			_spel.geluid.emit("gil", Vector2(t.x, t.z), 1.0 if mee else 0.7)
			if mee:
				_spel.melding.emit(PRAAT[0 if s < Achtbaan.foto_s else 1][1])
		if was < Achtbaan.STOP and s >= Achtbaan.STOP and was < Achtbaan.top_s and v < 3.5 and _onderweg:
			_aangekomen()
		_onderweg = _onderweg or s > 60.0
	if mee:
		_top = maxf(_top, v)
		_zet_speler()
		if not _geflitst and rijdt and s >= Achtbaan.foto_s and s < Achtbaan.foto_s + 20.0:
			_maak_foto()


var _onderweg := false


func _aangekomen() -> void:
	s = Achtbaan.STOP
	v = 0.0
	rijdt = false
	_onderweg = false
	wacht = RUST
	if not mee:
		return
	_los()
	_zet(Achtbaan.IN + Vector2(0.0, -0.4), Achtbaan.PERRON_HOOG)
	ritten += 1
	_spel.missies.uitslag.emit("%d km/u" % roundi(_top * 3.6), "Je hebt het overleefd!" if ritten == 1 else "Rit nummer %d" % ritten, true)
	_spel.melding.emit(EINDE[_rng.randi() % EINDE.size()])
	if not laatste.is_empty():
		foto_klaar.emit(laatste)
		_spel.melding.emit("Je foto hangt bij het fotohokje, naast het station")


func _maak_foto() -> void:
	_geflitst = true
	flits = 1.0
	var g := Gezicht.STEEN
	if _spel.mag_sturen():
		var voor := Input.get_axis("loop_achteruit", "loop_vooruit")
		var opzij := Input.get_axis("links", "rechts")
		if absf(opzij) > 0.4:
			g = Gezicht.TONG if opzij < 0.0 else Gezicht.SCHEEL
		elif absf(voor) > 0.4:
			g = Gezicht.GIL if voor > 0.0 else Gezicht.BANG
	laatste = {"wie": _spel.team.wie, "kleren": _spel.speler.uiterlijk(), "gezicht": g}
	gekocht = false
	_spel.geluid.emit("klik", _spel.speler.pos, 1.0)


## De speler zit achterin, aan de linkerkant.
func _zet_speler() -> void:
	var t := wagen(Achtbaan.WAGENS - 1) * Transform3D(Basis.IDENTITY, STOEL)
	var sp := _spel.speler
	sp.pos = Vector2(t.origin.x, t.origin.z)
	sp.hoogte = t.origin.y
	if Vector2(t.basis.x.x, t.basis.x.z).length() > 0.3 and t.basis.y.y > 0.0:
		sp.hoek = atan2(t.basis.x.z, t.basis.x.x)
	sp.snelheid = 0.0
	sp.vz = 0.0
	sp.in_lucht = false
	sp.stoel = t
	sp.in_stoel = true
	sp.juicht = gilt()
	_laatst = sp.pos


const STOEL := Vector3(-0.35, 0.75, -0.42)          ## de heup van iemand op de linkerstoel, vanaf het midden van de wagen


func _zet(p: Vector2, h: float) -> void:
	var sp := _spel.speler
	sp.pos = Achtbaan.plek(p)
	sp.hoogte = Achtbaan.VLOER + h
	sp.hoek = PI                                   # naar de uitgang
	sp.snelheid = 0.0
	sp.vz = 0.0
	sp.in_lucht = false


func _los() -> void:
	if not mee:
		return
	mee = false
	var sp := _spel.speler
	sp.zit = false
	sp.stuurt = false
	sp.in_stoel = false
	sp.juicht = false


# ---------------------------------------------------------------- mensen

func _tik_mensen(dt: float, ver: float) -> void:
	var vg := _spel.voetgangers
	if not _er_zijn:
		if ver < minf(ZIET, vg.afstand) and _spel.terrein.is_klaar(Achtbaan.MIDDEN) and _spel.terrein.is_klaar(Achtbaan.plek(Achtbaan.TERREIN.position)):
			_er_zijn = true
			for i in mini(MENSEN.size(), roundi(vg.maximaal * 0.2 * _spel.klimaat.mensen_factor()) + 2):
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
	if _praat <= 0.0 and not _mensen.is_empty() and not mee:
		_praat = 4.0
		var i := _rng.randi() % _mensen.size()
		if _mensen[i].pos.distance_to(_spel.speler_pos()) < 14.0 and _mensen[i].staat == Voetganger.Staat.WACHT:
			_mensen[i].zeg(LOES[_rng.randi() % LOES.size()] if i == 0 else GASTEN[_rng.randi() % GASTEN.size()])


func _maak(m: Array, loes: bool) -> Voetganger:
	var w := Voetganger.new(_rng)
	w.pos = Achtbaan.plek(m[0])
	w.hoogte = Achtbaan.VLOER + m[1]
	w.grond = w.hoogte
	w.hoek = m[2]
	if loes:
		w.shirt = Achtbaan.PAARS
	w.heeft_paraplu = false
	w.staat = Voetganger.Staat.WACHT
	_spel.voetgangers.op_weg_bij(w, _spel.verkeer.banen.dichtstbij(w.pos, Vector2.ZERO).weg)
	_spel.voetgangers.mensen.push_front(w)
	return w
