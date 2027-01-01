class_name Voetgangers
extends RefCounted
## De mensen op straat. Ze bestaan alleen in de buurt van de speler: ver weg verdwijnen ze en
## verderop komen er nieuwe bij. In het centrum is het druk, buiten de stad kom je bijna niemand tegen.
## Ze lopen over de stoep langs de weg, tussen de geparkeerde auto's en de gevels.

const STOEP := 3.2                  ## afstand van de rand van de weg tot waar ze lopen
const HOEK_PUNTEN := 5              ## zoveel weg-punten voor het kruispunt gaan ze de hoek om (blijf van het plein af)
const CONTROLE := 6                 ## botsen en grondhoogte: elke 6e tik (om de beurt), dat scheelt veel rekenwerk
const SCHRIK := ["Hé, kijk uit je doppen!", "Aaah!", "Wegpiraat!", "Ben je helemaal...", "Dit is een stoep!", "Mamaaa!", "Oeps, opzij!"]
const BOOS := ["Au! Mijn nieuwe broek!", "Ik bel de politie!", "Rijbewijs gewonnen zeker?", "Dat kan ik ook, hoor!", "Mijn boodschappen!", "Volgende keer neem ik de bus."]
const VLAM_TIJD := 3.6              ## zo lang rent iemand rond met een brandende broek (s)
const AGENT_BLAUW := Color(0.12, 0.2, 0.5)
const HEET := ["MIJN BROEK! MIJN BROEK!", "Heet heet heet heet!", "Water! Of limonade!", "Dit is nog van mijn oma!", "Stop, drop en... wat was de derde?"]
const UIT := ["Pfff. Was toch al een lelijke broek.", "Ik ruik naar barbecue.", "Medium gebakken, dank je wel.", "Mijn moeder gaat hier iets van vinden."]
const AGENT_UIT := ["Mijn uniform! Dat was net gestreken!", "Dat komt in het rapport. Als het niet verbrand is.", "Ik wil overgeplaatst worden."]
const PARDON := ["Pardon!", "Ho ho!", "Rustig aan, joh.", "Loop eens door.", "Hallo daar!"]

var mensen: Array[Voetganger] = []
var maximaal := 28                  ## Main zet dit naar de kwaliteit
var afstand := 100.0                ## tot hier bestaan ze
var _spel: Spel
var _punten := PackedVector2Array() ## alle plekken langs wegen in en rond de stad...
var _punt_weg := PackedInt32Array() ## ...met de weg en het puntnummer
var _punt_nr := PackedInt32Array()
var _eindes := []                   ## [plek, weg-nummer, is_begin] van elke weg
var _rng := RandomNumberGenerator.new()
var _teller := 0


func _init(spel: Spel) -> void:
	_spel = spel
	_rng.seed = 77
	for w in spel.wegen.wegen.size():
		var weg := spel.wegen.wegen[w]
		if weg.soort == Wegen.Soort.BERGWEG:
			continue
		_eindes.append([weg.punten[0], w, true])
		_eindes.append([weg.punten[-1], w, false])
		for i in range(2, weg.punten.size() - 2, 3):
			_punten.append(weg.punten[i])
			_punt_weg.append(w)
			_punt_nr.append(i)


## Hoe druk is het hier? 1 = centrum.
static func drukte(p: Vector2) -> float:
	if VerreLanden.in_dorp(p, 10.0):
		return 0.45
	var r := p.distance_to(Terrein.STAD_MIDDEN)
	if r < Gebouwen.CENTRUM:
		return 1.0
	if r < Gebouwen.FLATS:
		return 0.75
	if p.distance_to(Terrein.HAVENSTAD) < Terrein.HAVENSTAD_STRAAL:
		return 0.3                          # havenwerkers
	return 0.5 if r < Terrein.STAD_STRAAL else 0.08


## Meteen mensen neerzetten, ook dichtbij (bij het begin en na het wisselen van kwaliteit).
func vul() -> void:
	for i in 400:
		if mensen.size() >= roundi(maximaal * _spel.klimaat.mensen_factor() * drukte(_spel.speler_pos())):
			return
		_probeer_nieuw(12.0)


func tik(dt: float) -> void:
	_teller += 1
	var p := _spel.speler_pos()
	if _teller % 10 == 0:
		for i in range(mensen.size() - 1, -1, -1):
			if mensen[i].weg_ermee or mensen[i].pos.distance_squared_to(p) > (afstand + 10.0) * (afstand + 10.0):
				mensen.remove_at(i)
		while mensen.size() > maximaal + 16:
			mensen.pop_back()
	if mensen.size() < roundi(maximaal * _spel.klimaat.mensen_factor() * drukte(p)):
		for i in 4:
			_probeer_nieuw(afstand * 0.65)
	elif _teller % 40 == 0 and mensen.size() > roundi(maximaal * _spel.klimaat.mensen_factor()) + 2:
		# Het gaat regenen of wordt nacht: iemand die ver weg loopt, gaat naar huis.
		for i in range(mensen.size() - 1, -1, -1):
			if mensen[i].staat == Voetganger.Staat.LOOPT and mensen[i].pos.distance_to(p) > afstand * 0.55:
				mensen.remove_at(i)
				break
	var nat := _spel.klimaat.regen > 0.25
	for v in mensen:
		v.paraplu_op = nat and v.heeft_paraplu and v.staat in [Voetganger.Staat.LOOPT, Voetganger.Staat.WACHT]
	for i in mensen.size():
		_tik_een(mensen[i], dt, (_teller + i) % CONTROLE == 0)
	_auto_gevaar(_spel.auto, _spel.auto.vooruit() * _spel.auto.snelheid)
	for a in _spel._glijders:
		_auto_gevaar(a, a.glij)


## Zet iemand op een willekeurige stoep neer, tussen vanaf en `afstand` meter van de speler.
func _probeer_nieuw(vanaf: float) -> void:
	var k := _rng.randi() % _punten.size()
	var d := _punten[k].distance_to(_spel.speler_pos())
	if d < vanaf or d > afstand or _rng.randf() > drukte(_punten[k]):
		return
	var v := Voetganger.new(_rng)
	v.weg = _punt_weg[k]
	v.punt = _punt_nr[k]
	v.kant = 1.0 if _rng.randf() < 0.5 else -1.0
	v.richting = 1 if _rng.randf() < 0.5 else -1
	v.pos = _stoep(v)
	if not _spel.terrein.is_klaar(v.pos) or _spel.wegen.afstand_tot_weg(v.pos) < 1.0:
		return
	v.hoogte = _spel.terrein.hoogte(v.pos)
	v.grond = v.hoogte
	if v.hoogte < 0.3 or _spel._duw_speler(v.pos, v.hoogte) != Vector2.ZERO:
		return
	var weg := _spel.wegen.wegen[v.weg]
	v.hoek = (weg.punten[v.punt + 1] - weg.punten[v.punt]).angle() + (0.0 if v.richting > 0 else PI)
	mensen.append(v)


## Iemand die net uit zijn auto is gezet: eerst mopperen, dan lopend verder.
func boze_bestuurder(p: Vector2, h: float, weg: int, tekst: String) -> void:
	var v := Voetganger.new(_rng)
	v.pos = p + _spel._duw_speler(p, h)
	v.hoogte = h
	v.grond = h
	op_weg_bij(v, weg)
	v.staat = Voetganger.Staat.BOOS
	v.tijd = 3.0
	v.hoek = (_spel.auto.pos - p).angle()
	v.zeg(tekst)
	mensen.push_front(v)          # vooraan: die verdwijnt niet als het te druk is


## Een agent stapt uit zijn politieauto en rent achter je aan.
func agent(a: Auto) -> Voetganger:
	var v := Voetganger.new(_rng)
	v.pos = a.pos - a.rechts() * (a.breedte * 0.5 + 0.8)
	v.pos += _spel._duw_speler(v.pos, a.hoogte)
	v.hoogte = a.hoogte
	v.grond = a.hoogte
	v.shirt = AGENT_BLAUW
	v.broek_nr = 1
	v.broek = Voetganger.BROEKEN[1]
	v.haar_nr = 0
	v.haar = Voetganger.HAREN[0]
	v.ren_snelheid = 5.7                  # net iets langzamer dan jij
	v.staat = Voetganger.Staat.AGENT
	op_weg_bij(v, _spel.verkeer.banen.dichtstbij(v.pos, Vector2.ZERO).weg)
	v.zeg(["Halt! Politie!", "Staan blijven!", "Hier komen jij!"][_rng.randi() % 3])
	mensen.push_front(v)
	return v


## Zijn broek vliegt in brand (hete peper). Hij rent een rondje, rolt zich uit en staat zwart van het roet weer op.
## Niet bij mensen die iets belangrijks doen (hulpdiensten, boeven van een missie, iemand die op je wacht).
func steek_aan(v: Voetganger, vonk := 0) -> bool:
	if not v.staat in [Voetganger.Staat.LOOPT, Voetganger.Staat.VLUCHT, Voetganger.Staat.BOOS, Voetganger.Staat.AGENT, Voetganger.Staat.WERK, Voetganger.Staat.BOER] or v.geblakerd or v.in_lucht:
		return false
	v.staat = Voetganger.Staat.BRAND
	v.tijd = VLAM_TIJD
	v.vonk = vonk
	v.vlucht = Vector2.from_angle((v.pos - _spel.speler_pos()).angle() + _rng.randf_range(-0.8, 0.8))
	v.zeg(HEET.pick_random())
	_spel.geluid.emit("vlam", v.pos, 0.6)
	return true


func _ren_brandend(v: Voetganger, dt: float) -> void:
	v.vlucht = v.vlucht.rotated((2.6 + sin(v.tijd * 7.0) * 3.0) * dt)      # slingerend, steeds een beetje linksom
	v.tik_richting(dt, v.vlucht, true)
	if v.vonk < 2 and _teller % 8 == 0:              # wie te dichtbij komt, doet mee
		for ander in mensen:
			if ander != v and ander.pos.distance_squared_to(v.pos) < 1.3 and steek_aan(ander, v.vonk + 1):
				v.vonk = 2
				break
	if v.tijd > 0.0 and not Terrein.is_water(v.grond):
		return
	v.blaker()
	v.staat = Voetganger.Staat.LIGT
	v.tijd = 2.2
	v.worp = v.vlucht * 2.0
	_spel.geluid.emit("plons" if Terrein.is_water(v.grond) else "landing", v.pos, 0.4)
	v.zeg("Pssssss...")


## Rennen naar `naar` (vanaf waar hij staat). Komt hij niet vooruit (auto of muur in de weg), dan loopt hij er omheen.
func _ren_achter(v: Voetganger, naar: Vector2, dt: float) -> void:
	if _teller % 30 == 0:
		if naar.length() > 1.1 and v.pos.distance_to(v.ijkpunt) < 0.8:
			if v.omweg > 0.0:
				v.omweg_kant = -v.omweg_kant       # deze kant lukt ook niet
			v.omweg = 1.1
		v.ijkpunt = v.pos
	v.omweg -= dt
	var kant := naar.normalized()
	if v.omweg > 0.0:
		kant = kant.orthogonal() * v.omweg_kant
	v.tik_richting(dt, kant if naar.length() > 0.8 else Vector2.ZERO, true)
	_klim(v, naar.normalized(), dt)


## Staat er een hek tussen hem en jou? Dan klimt hij eroverheen, net als jij.
func _klim(v: Voetganger, kant: Vector2, dt: float) -> void:
	var l := null if v.in_lucht else _spel.gebouwen.klimbaar(v.pos + kant * 0.6, v.hoogte)
	if l == null:
		v.klim = maxf(0.0, v.klim - dt * 0.5)
		return
	v.klim += dt
	v.omweg = 0.0
	if v.klim < 1.8:
		return
	v.klim = 0.0
	var af := Vector2.from_angle(l.hoek).orthogonal()
	var kant_nu := (v.pos - l.pos).dot(af)
	var over := v.pos - af * (kant_nu + signf(kant_nu) * (l.maat.y * 0.5 + Poppetje.STRAAL + 0.15))
	if _spel._duw_speler(over, v.hoogte).length() < 0.05:
		v.pos = over
		v.hoogte = l.top
		v.in_lucht = true
		v.vz = 0.5
		v.zeg("Hup!")


## Zoek op welk punt en aan welke kant van deze weg v staat, zodat hij vanaf daar kan gaan lopen.
func op_weg_bij(v: Voetganger, weg: int) -> void:
	v.weg = weg
	v.punt = 0
	var punten := _spel.wegen.wegen[weg].punten
	for i in punten.size():
		if punten[i].distance_squared_to(v.pos) < punten[v.punt].distance_squared_to(v.pos):
			v.punt = i
	v.kant = 1.0
	var a := _stoep(v)
	v.kant = -1.0
	if v.pos.distance_squared_to(a) < v.pos.distance_squared_to(_stoep(v)):
		v.kant = 1.0


## De plek op de stoep naast het weg-punt waar v naartoe loopt.
func _stoep(v: Voetganger) -> Vector2:
	var weg := _spel.wegen.wegen[v.weg]
	var n := weg.punten.size()
	var voor := weg.punten[mini(v.punt + 1, n - 1)] - weg.punten[maxi(v.punt - 1, 0)]
	return weg.punten[v.punt] + voor.orthogonal().normalized() * v.kant * (weg.breedte * 0.5 + STOEP)


func _tik_een(v: Voetganger, dt: float, controle: bool) -> void:
	v.tijd -= dt
	if v.roep != "":
		v.roep_tijd -= dt
		if v.roep_tijd <= 0.0:
			v.roep = ""
	match v.staat:
		Voetganger.Staat.LOOPT:
			var doel := _stoep(v)
			if v.licht >= 0:
				if not _spel.stoplichten.mag_lopen(v.licht, (doel - v.pos).angle()):
					v.tik_richting(dt, Vector2.ZERO, false)      # rood: wachten
					v.hoek = rotate_toward(v.hoek, (doel - v.pos).angle(), 3.0 * dt)
					return
				v.licht = -1
			if v.pos.distance_squared_to(doel) < 2.5:
				_volgend_punt(v)
				doel = _stoep(v)
			v.tik_richting(dt, (doel - v.pos).normalized(), false)
		Voetganger.Staat.VLUCHT:
			v.tik_richting(dt, v.vlucht, true)
			if v.tijd <= 0.0:
				v.staat = Voetganger.Staat.LOOPT
				if v.erf:
					_spel.boeren.bedaar(v, true)
		Voetganger.Staat.LIGT:
			v.pos += v.worp * dt
			v.worp = v.worp.move_toward(Vector2.ZERO, (3.0 if v.in_lucht else 14.0) * dt)
			v.snelheid = 0.0
			controle = controle or v.worp != Vector2.ZERO
			if v.tijd <= 0.0 and not v.in_lucht:
				v.staat = Voetganger.Staat.BOOS
				if v.plat:
					v.plat = false
					_spel.geluid.emit("klik", v.pos, 0.7)      # plop
				v.tijd = 2.0
				v.hoek = (_spel.speler_pos() - v.pos).angle()
				v.zeg((AGENT_UIT if v.ren_snelheid == 5.7 else UIT).pick_random() if v.geblakerd else BOOS[_rng.randi() % BOOS.size()])
		Voetganger.Staat.BRAND:
			_ren_brandend(v, dt)
			controle = controle or _teller % 2 == 0
		Voetganger.Staat.AGENT:
			_ren_achter(v, _spel.speler_pos() - v.pos, dt)
			controle = controle or _teller % 2 == 0
			var naar := _spel.speler_pos() - v.pos
			# Jij weer in een auto, of te ver weg: hij gaat terug (en verdwijnt).
			if not _spel.te_voet or naar.length() > 45.0 or _spel.politie.sterren() == 0:
				v.weg_ermee = true
		Voetganger.Staat.GEBETEN:                  # je hond hangt aan zijn broek
			_spel.huisdier.kracht.gebeten(v, dt)
			controle = controle or _teller % 2 == 0
		Voetganger.Staat.AAIT:                     # hij moet je kat aaien
			_spel.huisdier.kracht.aait(v, dt)
			controle = controle or _teller % 2 == 0
		Voetganger.Staat.WERK:
			_spel.boeren.werk(v, dt)
		Voetganger.Staat.BOER:
			_ren_achter(v, _spel.boeren.jaag(v, dt), dt)
			controle = controle or _teller % 2 == 0
		Voetganger.Staat.HULP:
			_spel.hulp.werk(v, dt)
			controle = controle or _teller % 2 == 0
		Voetganger.Staat.BOEF:
			if _spel.missies.is_boef(v):
				_spel.missies.boef.ren(dt)
			elif _spel.hondenles.zaak.is_van(v):
				_spel.hondenles.zaak.ren(dt)
			elif _spel.ontsnapping.is_van(v):
				_spel.ontsnapping.ren(v, dt)
			else:
				v.staat = Voetganger.Staat.LOOPT
			controle = controle or _teller % 2 == 0
		Voetganger.Staat.WACHT:
			v.tik_richting(dt, Vector2.ZERO, false)
		Voetganger.Staat.INSTAP:
			v.tik_richting(dt, (v.vlucht - v.pos).normalized(), false)
			if v.pos.distance_squared_to(v.vlucht) < 0.8:
				v.weg_ermee = true             # zit in de bus
			elif v.tijd <= 0.0:
				v.staat = Voetganger.Staat.LOOPT   # gemist!
				v.zeg("Hé, wacht op mij!")
		Voetganger.Staat.BOOS:
			v.tik_richting(dt, Vector2.ZERO, false)
			if v.tijd <= 0.0:
				v.staat = Voetganger.Staat.LOOPT
				if v.erf:                      # een boer laat het daar niet bij zitten
					_spel.boeren.maak_boos(v)

	if v.halte and v.staat == Voetganger.Staat.WACHT and controle and v.pos.distance_squared_to(_spel.speler_pos()) > afstand * afstand:
		v.halte.leeg = 99.0
	if controle or (v.staat == Voetganger.Staat.VLUCHT and _teller % 2 == 0):
		var duw := _spel._duw_speler(v.pos, v.hoogte)
		v.pos += duw
		# Komt hij al een tijdje niet vooruit? Dan keert hij om.
		v.vast = v.vast + 0.1 if duw.length() > 0.05 and v.staat in [Voetganger.Staat.LOOPT, Voetganger.Staat.WERK] else maxf(0.0, v.vast - 0.05)
		if v.vast > 1.5 and v.erf == null:
			v.vast = 0.0
			v.richting = -v.richting
			_volgend_punt(v)
		v.grond = _spel.grond_onder(v.pos, v.hoogte)
	if v.in_lucht:
		v.vz -= Spel.LUCHT_ZWAARTEKRACHT * dt
		v.hoogte += v.vz * dt
		if v.hoogte <= v.grond:
			v.in_lucht = false
			v.vz = 0.0
	else:
		v.hoogte = lerpf(v.hoogte, v.grond, 0.25)

	# Loopt de speler tegen hem aan, dan stapt hij opzij.
	if _spel.te_voet and not v.staat in [Voetganger.Staat.LIGT, Voetganger.Staat.GEBETEN, Voetganger.Staat.AAIT, Voetganger.Staat.BOEF, Voetganger.Staat.AGENT, Voetganger.Staat.BOER]:
		var weg := v.pos - _spel.speler.pos
		var d := weg.length()
		if d < 0.75 and absf(v.hoogte - _spel.speler.hoogte) < 1.5:
			v.pos += (weg / d if d > 0.001 else Vector2.RIGHT) * (0.75 - d)
			if v.roep == "":
				v.zeg(PARDON[_rng.randi() % PARDON.size()])


## Een punt verder langs de weg. Is de weg op, dan kiest hij bij het kruispunt een andere straat.
func _volgend_punt(v: Voetganger) -> void:
	v.punt += v.richting * 2
	var n := _spel.wegen.wegen[v.weg].punten.size()
	if v.punt >= HOEK_PUNTEN and v.punt < n - HOEK_PUNTEN or n < HOEK_PUNTEN * 3:
		if v.punt >= 0 and v.punt < n:
			return
	# Nog maar net op weg vanaf deze kant? Dan gewoon doorlopen.
	if v.punt >= 0 and v.punt < n and (v.punt < n / 2) == (v.richting > 0):
		return
	v.punt = clampi(v.punt, 0, n - 1)
	var hier := _spel.wegen.wegen[v.weg].punten[v.punt]
	var keuzes := _eindes.filter(func(e): return e[1] != v.weg and (e[0] as Vector2).distance_to(hier) < 18.0)
	if keuzes.is_empty():
		v.richting = -v.richting       # doodlopend: terug
		return
	# Voor elke straat: aan welke kant begint de stoep het dichtst bij waar hij nu staat?
	var plannen := []                  # [afstand, weg, punt, richting, kant]
	for e in keuzes:
		var m := _spel.wegen.wegen[e[1]].punten.size()
		v.weg = e[1]
		v.richting = 1 if e[2] else -1
		v.punt = mini(HOEK_PUNTEN - 1, m - 1) if e[2] else maxi(m - HOEK_PUNTEN, 0)
		for kant: float in [1.0, -1.0]:
			v.kant = kant
			plannen.append([v.pos.distance_to(_stoep(v)), v.weg, v.punt, v.richting, kant])
	# Meestal gewoon de hoek om (de dichtstbijzijnde stoep), soms oversteken.
	plannen.sort_custom(func(p, q): return p[0] < q[0])
	var plan: Array = plannen[0] if _rng.randf() < 0.75 else plannen[_rng.randi() % plannen.size()]
	v.weg = plan[1]
	v.punt = plan[2]
	v.richting = plan[3]
	v.kant = plan[4]
	# Moet hij hiervoor de weg over, en staat er een stoplicht? Dan wachten op groen.
	if plan[0] > 7.0:
		for k in _spel.wegen.kruispunten.size():
			if _spel.stoplichten.heeft(k) and _spel.wegen.kruispunten[k].pos.distance_to(hier) < 18.0:
				v.licht = k


## Rijdt deze auto op iemand af? Dan springt die opzij. Te laat? Dan valt hij om (en moppert).
func _auto_gevaar(a: Auto, snelheid: Vector2) -> void:
	var v_auto := snelheid.length()
	if v_auto < 2.5 or not _spel.botsen:
		return
	var voor := snelheid / v_auto
	for v in mensen:
		var weg := v.pos - a.pos
		if weg.length_squared() > 3600.0 or v.staat == Voetganger.Staat.LIGT or absf(v.hoogte - a.hoogte) > 2.0:
			continue
		if Spel._van_auto_af(a, v.pos).length() < Poppetje.STRAAL + 0.1:
			v.staat = Voetganger.Staat.LIGT
			v.tijd = 2.5
			v.worp = snelheid * 0.5
			v.vz = minf(2.0 + v_auto * 0.12, 6.0)
			v.in_lucht = true
			v.zeg("Oef!")
			_spel.geluid.emit("oef", v.pos, 0.7)
			if a == _spel.auto:
				a.snelheid *= 0.93
				_spel.politie.misdaad(1.0)
				_spel.hulp.omver(v, v_auto)
			continue
		var vooruit := weg.dot(voor)
		var opzij := weg.dot(voor.orthogonal())
		if vooruit > 0.0 and vooruit < v_auto * v.oplettend + 2.0 and absf(opzij) < a.breedte * 0.5 + 1.2 and not v.staat in [Voetganger.Staat.VLUCHT, Voetganger.Staat.AGENT, Voetganger.Staat.BOER, Voetganger.Staat.BRAND, Voetganger.Staat.GEBETEN, Voetganger.Staat.AAIT]:
			v.staat = Voetganger.Staat.VLUCHT
			v.tijd = 0.9
			v.vlucht = voor.orthogonal() * (1.0 if opzij >= 0.0 else -1.0)
			v.hoek = v.vlucht.angle()
			v.snelheid = 3.5               # een sprong: meteen vaart
			if _rng.randf() < 0.6:
				v.zeg(SCHRIK[_rng.randi() % SCHRIK.size()])
