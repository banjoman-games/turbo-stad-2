class_name Politie
extends RefCounted
## Sterren, achtervolgen, zoeken en arresteren.
## Doe je iets stouts terwijl iemand het ziet, dan krijg je sterren: per ster een politieauto.
## Ze zien je alleen als er geen gebouw tussen zit. Raken ze je kwijt, dan zoeken ze rond de laatste
## plek waar je gezien bent. Een bosje verbergt je, tenzij ze er bovenop staan.

signal gepakt

const MAX_STERREN := 5
const ZICHT := 75.0                 ## zo ver kijkt de politie (m)
const ZICHT_BOSJE := 6.0            ## in een bosje zien ze je pas van zo dichtbij
const GETUIGE := 40.0               ## zo dichtbij moet iemand staan om je te verraden
const PAK_TIJD := 1.6               ## zo lang moet je klemstaan voor ze je pakken
const TIPS := ["Ze zijn je kwijt!", "Pfff, ontsnapt!", "De politie geeft het op."]

class Wagen:
	var auto: Auto
	var route: Array = []           ## rijstroken naar het doel
	var s := 0.0
	var ziet := false
	var vast := 0.0
	var achteruit := 0.0
	var pogingen := 0
	var agent: Voetganger           ## uitgestapt om je te voet te pakken
	var rust := 0.0                  ## zo lang stapt er niemand uit (Dierkracht)
	var denk := 0.0                 ## wanneer hij weer een route zoekt
	var doel := Vector2.ZERO        ## waar de route heen gaat

var hitte := 0.0                    ## 1 = één ster
var wagens: Array[Wagen] = []
var gezien := false                 ## ziet iemand je nu?
var laatst_gezien := Vector2.ZERO
var kwijt := 0.0                    ## hoe lang ze je al kwijt zijn (s)
var bureau: Gebouwen.Gebouw
var bureau_pos := Vector2.ZERO      ## hier sta je weer na een arrestatie
var heli: Politieheli = null       ## vanaf drie sterren
var versperring: Versperring = null ## vanaf vier sterren
var _heli_over := 0.0               ## zo lang duurt het nog voor er weer een heli komt (s)
var _versperring_over := 0.0
var _klem := 0.0
var _tip_gegeven := false
var _spel: Spel
var _rng := RandomNumberGenerator.new()
var _teller := 0
var _route_gezocht := false         ## hoogstens één route per tik: dat scheelt hapers


func _init(spel: Spel) -> void:
	_spel = spel
	_rng.seed = 112
	_kies_bureau()


func sterren() -> int:
	return clampi(floori(hitte + 0.001), 0, MAX_STERREN)


## Zo lang moet je uit het zicht blijven.
func zoek_tijd() -> float:
	return 8.0 + 4.0 * sterren()


func wis() -> void:
	hitte = 0.0
	kwijt = 0.0
	_klem = 0.0
	gezien = false
	heli = null
	_heli_over = 0.0
	_versperring_over = 0.0
	_ruim_versperring_op()
	for w in wagens:
		_spel.wagenpark.verwijder(w.auto)
		_spel.zichtbaar.erase(w.auto)
	wagens.clear()


## Een misdaad. `ernst` 1 = een hele ster. Zonder getuige gebeurt er niets.
func misdaad(ernst: float, altijd_gezien := false) -> void:
	if _spel.treintje.rijdt_zelf():                # geen sterren, maar een passagier minder
		_spel.treintje.brokken()
		return
	if not _spel.botsen or not _spel.bediening:
		return
	if _spel.politiedienst.bezig():                # je bent nu zelf agent
		_spel.politiedienst.boete()
		return
	if _spel.havendienst.bezig():
		_spel.havendienst.boete()
		return
	if _spel.busdienst.bezig():                    # een bus is zo groot, een ster per tikje is flauw
		_spel.busdienst.boete()
		return
	if not altijd_gezien and not _is_getuige():
		return
	var oud := sterren()
	hitte = minf(hitte + ernst * _spel.team.ster_factor(), MAX_STERREN)
	if sterren() > oud:
		laatst_gezien = _spel.speler_pos()
		kwijt = 0.0
		if oud == 0:
			_spel.melding.emit("De politie komt eraan!")
		elif oud < 3 and not _tip_gegeven:
			_tip_gegeven = true
			_spel.melding.emit("Tip: met andere kleren of een ander kapsel herkennen ze je niet")


## Je ziet er anders uit: per ding (shirt, broek, kapsel, haarkleur) een ster minder.
func vermomd(dingen: int) -> void:
	if sterren() == 0 or dingen <= 0:
		return
	hitte = maxf(0.0, sterren() - dingen)
	_spel.melding.emit("Niemand herkent je nog!" if sterren() == 0 else "Je lijkt wel iemand anders: nog %d %s" % [sterren(), "ster" if sterren() == 1 else "sterren"])


func _is_getuige() -> bool:
	var p := _spel.speler_pos()
	for v in _spel.voetgangers.mensen:
		if v.pos.distance_squared_to(p) < GETUIGE * GETUIGE and vrij_zicht(v.pos, p):
			return true
	for b in _spel.verkeer.bestuurders:
		if b.auto.pos.distance_squared_to(p) < GETUIGE * GETUIGE and vrij_zicht(b.auto.pos, p):
			return true
	return not wagens.is_empty() and gezien


## Staat er geen gebouw tussen a en b? (Op ooghoogte; heuvels tellen ook.)
func vrij_zicht(a: Vector2, b: Vector2) -> bool:
	var ha := _spel.terrein.hoogte(a) + 1.6
	var hb := (_spel.speler.hoogte if _spel.te_voet else _spel.auto.hoogte) + 1.2
	var n := ceili(a.distance_to(b) / 3.0)
	for i in range(1, n):
		var t := float(i) / n
		var p := a.lerp(b, t)
		var h := lerpf(ha, hb, t)
		if _spel.gebouwen.botsing(p, 0.1, h - 0.3) != Vector2.ZERO or _spel.terrein.hoogte(p) > h + 0.5:
			return false
	return true


func _ziet(p: Vector2) -> bool:
	var d := p.distance_to(_spel.speler_pos())
	if _spel.gadgets.in_rook(_spel.speler_pos()):
		return false
	if d > (ZICHT_BOSJE if _spel.in_bosje and not gezien else ZICHT * _spel.klimaat.zicht_factor()):          # in het donker en in de mist zien ze minder
		return false
	return vrij_zicht(p, _spel.speler_pos())


# ---------------------------------------------------------------- elke tik

func tik(dt: float) -> void:
	_teller += 1
	_tik_heli(dt)
	_tik_versperring(dt)
	if sterren() == 0:
		hitte = maxf(0.0, hitte - 0.015 * dt)      # kleine foutjes worden langzaam vergeten
		if not wagens.is_empty():
			_naar_huis()
		return
	_route_gezocht = false
	# Kijken kost rekenwerk: elke wagen om de 12 tikken, om de beurt.
	for i in wagens.size():
		if (_teller + i * 5) % 12 == 0:
			var w := wagens[i]
			w.ziet = _ziet(w.auto.pos) or (w.agent != null and _ziet(w.agent.pos))
	gezien = wagens.any(func(w): return w.ziet) or (heli != null and heli.ziet) or (versperring != null and versperring.ziet)
	# Net uit het zicht? Dan weten ze nog even welke kant je op ging.
	if gezien or (kwijt < 2.5 and not wagens.is_empty() and not _spel.in_bosje and laatst_gezien.distance_to(_spel.speler_pos()) < 45.0):
		laatst_gezien = _spel.speler_pos()
	# Zolang ze nog onderweg zijn, loopt de zoektijd maar langzaam.
	var dichtbij := wagens.any(func(w): return w.auto.pos.distance_to(laatst_gezien) < 60.0)
	kwijt = 0.0 if gezien else kwijt + dt * (1.0 if dichtbij else 0.5)
	if kwijt > zoek_tijd():
		hitte = 0.0
		_spel.melding.emit(TIPS[_rng.randi() % TIPS.size()])
		return
	if wagens.size() < sterren() and _teller % 30 == 0:
		_nieuwe_wagen()
	for w in wagens.duplicate():
		_rijd(w, dt)
	_arresteer(dt)


## Bij drie sterren komt de heli. Na een tijdje moet hij tanken: dat is je kans!
func _tik_heli(dt: float) -> void:
	_heli_over -= dt
	var stap := _spel.missies.stap()
	if heli:
		heli.lok = stap.get("lok", false)
		heli.jaagt = stap.get("jacht", false)
	if heli == null:
		if sterren() >= Politieheli.VANAF and _heli_over <= 0.0:
			heli = Politieheli.new(_spel, _spel.speler_pos() + Vector2.from_angle(_rng.randf() * TAU) * 140.0)
			if not (stap.has("lok") or stap.has("jacht")):
				_spel.melding.emit("De politieheli! Verstop je in een bosje")
		return
	if not heli.weg and sterren() < Politieheli.VANAF:
		heli.weg = true
	elif not heli.weg and heli.moet_tanken():
		heli.weg = true
		_heli_over = Politieheli.TANKTIJD
		_spel.melding.emit("De politieheli moet even tanken!")
	if _teller % 12 == 7:
		heli.kijk()
	if not heli.tik(dt, laatst_gezien):
		_spel.zichtbaar.erase(heli.auto)
		heli = null


func _tik_versperring(dt: float) -> void:
	_versperring_over -= dt
	if versperring:
		if not versperring.tik(_teller % 12 == 3) or sterren() == 0:
			_ruim_versperring_op()
			_versperring_over = 12.0
	elif sterren() >= Versperring.VANAF and _versperring_over <= 0.0 and _teller % 30 == 11:
		versperring = Versperring.probeer(_spel)


func _ruim_versperring_op() -> void:
	if versperring:
		versperring.ruim_op()
		versperring = null


func _nieuwe_wagen() -> void:
	var p := _spel.speler_pos()
	for poging in 12:
		var plek: Array = _spel.verkeer.plekken[_rng.randi() % _spel.verkeer.plekken.size()]
		var q: Vector2 = plek[2]
		var d := q.distance_to(p)
		if d < 50.0 or d > 105.0 or not _spel.terrein.is_klaar(q) or not _spel.wagenpark.rond(q, 7.0).is_empty() or (d < 90.0 and vrij_zicht(q, p)):
			continue
		var w := Wagen.new()
		w.auto = Auto.new(Auto.Soort.POLITIE, Color(0.95, 0.95, 0.97))
		w.auto.zwaailicht = true
		w.auto.pos = q
		w.auto.hoek = ((plek[0] as Rijbanen.Pad).op(plek[1] + 1.0) - q).angle()
		w.auto.hoogte = _spel.terrein.hoogte(q)
		w.auto.snelheid = 8.0
		_spel.wagenpark.voeg_toe(w.auto)
		wagens.append(w)
		return


## De speler steelt deze politieauto: hij rijdt niet meer vanzelf.
func gestolen(a: Auto) -> void:
	a.zwaailicht = false
	if versperring:
		versperring.autos.erase(a)
	for w in wagens:
		if w.auto == a:
			wagens.erase(w)
			return


func _weg(w: Wagen) -> void:
	if w.agent:
		w.agent.weg_ermee = true
	_spel.wagenpark.verwijder(w.auto)
	_spel.zichtbaar.erase(w.auto)
	wagens.erase(w)


## Geen sterren meer: de politie rijdt als gewoon verkeer verder.
func _naar_huis() -> void:
	gezien = false
	for w in wagens:
		w.auto.zwaailicht = false
		if w.agent:
			w.agent.weg_ermee = true
		_spel.verkeer.neem_over(w.auto)
	wagens.clear()


## Deze agent heeft even genoeg gehad: zo lang stapt er niemand anders uit zijn auto.
func even_niet(v: Voetganger, seconden: float) -> void:
	for w in wagens:
		if w.agent == v:
			w.rust = seconden


# ---------------------------------------------------------------- rijden

func _rijd(w: Wagen, dt: float) -> void:
	w.rust -= dt
	var a := w.auto
	var speler := _spel.speler_pos()
	var d := a.pos.distance_to(speler)
	if d > 190.0 or (d > 125.0 and not w.ziet and not vrij_zicht(a.pos, speler)) or (w.pogingen > 3 and not w.ziet and d > 40.0):
		_weg(w)                                    # verdwaald: er komt een andere
		return
	if _spel._glijders.has(a):
		return
	if w.agent:
		a.snelheid = move_toward(a.snelheid, 0.0, 12.0 * dt)
		var bezig: bool = w.agent.staat in [Voetganger.Staat.AGENT, Voetganger.Staat.LIGT, Voetganger.Staat.BOOS, Voetganger.Staat.BRAND, Voetganger.Staat.GEBETEN, Voetganger.Staat.AAIT]
		if w.agent.weg_ermee or not bezig or not _spel.voetgangers.mensen.has(w.agent):
			w.agent = null
		return
	# Jij te voet en dichtbij? Dan stapt de agent uit.
	if _spel.te_voet and w.ziet and d < 14.0:
		a.snelheid = move_toward(a.snelheid, 0.0, 25.0 * dt)
		if absf(a.snelheid) < 1.0 and w.rust <= 0.0:
			w.agent = _spel.voetgangers.agent(a)
		_verplaats(w, dt, 0.0, 1.0, 0.0)
		return

	var doel := speler
	var top := 26.0 + 2.5 * sterren()
	if w.ziet and d < 45.0:
		if not _spel.te_voet:
			doel += _spel.auto.vooruit() * _spel.auto.snelheid * 0.35
			if absf(_spel.auto.snelheid) < 3.0 and d < 9.0:
				top = 0.0                          # klemgezet: ernaast stoppen
		w.route.clear()
	else:
		w.denk -= dt
		var oud := w.route.is_empty() or (kwijt < 3.0 and w.doel.distance_to(laatst_gezien) > 25.0)
		if oud and w.denk <= 0.0 and not _route_gezocht:
			_route_gezocht = true
			_zoek_route(w)
			w.denk = 1.5 + _rng.randf()
		if not w.route.is_empty():
			var pad: Rijbanen.Pad = w.route[0]
			if _teller % 6 == 0:
				w.s = pad.dichtstbij(a.pos)
			doel = pad.op(w.s + 6.0 + a.snelheid * 0.45)
			top = minf(top, pad.snelheid_op(w.s) * 1.9 + 3.0)
			if w.s > pad.lengte - 5.0:
				w.route.remove_at(0)
				w.s = 0.0
	var verschil := angle_difference(a.hoek, (doel - a.pos).angle())
	var wens := top * clampf(1.15 - absf(verschil) * 0.8, 0.22, 1.0)
	if w.achteruit > 0.0:
		w.achteruit -= dt
		_verplaats(w, dt, 0.0, 1.0, -signf(verschil))
		return
	# Komt hij niet vooruit, dan even achteruit.
	w.vast = w.vast + dt if absf(a.snelheid) < 1.2 and top > 1.0 else maxf(0.0, w.vast - dt)
	if w.vast > 1.0:
		w.vast = 0.0
		w.achteruit = 1.3
		w.pogingen += 1
	elif a.snelheid > 12.0:
		w.pogingen = 0
	_verplaats(w, dt, 1.0 if a.snelheid < wens else 0.0, 0.8 if a.snelheid > wens + 2.0 else 0.0, clampf(verschil * 2.4, -1.0, 1.0))


## Rijden met dezelfde regels als jouw auto (Auto.tik), maar altijd op de grond.
func _verplaats(w: Wagen, dt: float, gas: float, rem: float, sturen: float) -> void:
	var a := w.auto
	var oud := a.pos
	if a.snelheid < 0.5 and rem > 0.0 and w.achteruit <= 0.0:
		rem = 0.0
		a.snelheid = 0.0
	a.op_weg = true
	a.tik(dt, gas, rem, sturen, false)
	if (_teller + wagens.find(w)) % 2 == 0:            # botsen om de tik
		var duw := _spel._muur_bij(a)
		if duw != Vector2.ZERO:
			a.pos += duw
			a.snelheid *= 0.8
		for kant: float in [1.0, -1.0]:
			_spel._bots_autos(a, a.pos + a.vooruit() * kant * (a.lengte * 0.5 - Spel.BOTS_STRAAL), true)
	var g := _spel.grond_onder(a.pos, a.hoogte)
	if Terrein.is_water(g + 0.3):
		a.pos = oud
		a.snelheid *= -0.3
		return
	a.hoogte = lerpf(a.hoogte, g, 0.5)
	_spel.wagenpark.verplaatst(a)


## De route over de weg naar waar je bent (of het laatst was).
func _zoek_route(w: Wagen) -> void:
	var doel := laatst_gezien
	if not gezien:                                 # zoeken: steeds een andere plek in de buurt
		doel += Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(10.0, 60.0)
	w.doel = doel
	var banen := _spel.verkeer.banen
	var van := banen.dichtstbij(w.auto.pos, w.auto.vooruit())
	var naar := banen.dichtstbij(doel, Vector2.ZERO)
	if van == null or naar == null:
		return
	w.route = [van]
	w.s = van.dichtstbij(w.auto.pos)
	if van != naar:
		w.route.append_array(banen.zoek(van, -1, naar, true))


# ---------------------------------------------------------------- pakken

func _arresteer(dt: float) -> void:
	var klem := false
	if _spel.reist() or _spel.gadgets.in_rook(_spel.speler_pos()):
		pass                                       # daar kom je niet bij, en in de rook grijpen ze mis
	elif _spel.te_voet:
		for w in wagens:
			if w.agent and w.agent.staat == Voetganger.Staat.AGENT and w.agent.pos.distance_to(_spel.speler.pos) < 1.1 and absf(w.agent.hoogte - _spel.speler.hoogte) < 1.5:
				klem = true
	elif absf(_spel.auto.snelheid) < 2.0 and not (_spel.auto.vliegt and _spel.auto.in_lucht):
		for w in wagens:
			if w.auto.pos.distance_to(_spel.auto.pos) < 8.0 and absf(w.auto.snelheid) < 5.0 and w.ziet:
				klem = true
		if versperring and versperring.ziet and versperring.pos.distance_to(_spel.auto.pos) < 8.0:
			klem = true
	_klem = _klem + dt if klem else maxf(0.0, _klem - dt)
	if _klem > (PAK_TIJD if not _spel.te_voet else 0.7):
		_klem = 0.0
		gepakt.emit()                              # Spel ruimt ons op als het beeld zwart is


# ---------------------------------------------------------------- het bureau

func _kies_bureau() -> void:
	var beste := INF
	for g in _spel.gebouwen.gebouwen:
		if g.soort != Gebouwen.Soort.FLAT or g.vorm != Gebouwen.Vorm.BLOK:
			continue
		var d := g.pos.distance_to(Terrein.STAD_MIDDEN)
		if d < beste:
			beste = d
			bureau = g
	bureau.kleur = Color(0.32, 0.45, 0.72)
	bureau_pos = _spel.voordeur(bureau)
	for a in _spel.wagenpark.rond(bureau_pos, 4.0):
		_spel.wagenpark.verwijder(a)
