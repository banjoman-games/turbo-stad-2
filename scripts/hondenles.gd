class_name Hondenles
extends RefCounted
## De lessen van Hondenschool De Slimme Snuit (Spel.hondenles). Je zet de Woef-o-matic op en dan BEN je je eigen hond (of
## kat, of pinguïn): speuren met je neus, de hindernisbaan en parachutespringen. Heb je geen dier bij je, dan leen je Snuf.
## Bij speuren en de baan loopt gewoon Spel.speler (onzichtbaar, sneller) en staat het dier op zijn plek; bij de parachute
## wordt hij hier bewogen. Per les 0..3 botjes per dier (`cijfers`), en die helpen echt: zie Ontsnapping en Dierkracht.

enum Fase {NIETS, AF, LES, UIT}
enum Les {SPEUREN, BAAN, CHUTE, ZAAK}        ## ZAAK = geen les maar de Frikandellenroof (Frikandelzaak)

const LESSEN := ["SPEUREN", "HINDERNISBAAN", "PARACHUTE", "DE FRIKANDELLENROOF"]
const LEERT := ["Je dier ruikt boeven van verder weg", "Je dier rent harder achter boeven aan", "Je dier landt sneller en precies op het licht"]
const SNEL := 9.5
const PER_BOTJE := 400                      ## euro voor elk nieuw botje
const VOOR_DIPLOMA := 2500
const ZICHT := 8.0                          ## zo ver zie je de geur (m)
const ZICHT_SNUIF := 26.0                   ## en na het snuffelen
const STAP := 1.5                           ## tussen twee geurwolkjes
const LANG := 110                           ## zoveel wolkjes
const SPEUR_TIJD := 110.0
const SPEUR_GOED := [32.0, 55.0]            ## sneller dan dit: 3 of 2 botjes
const BAAN_TIJD := 90.0
const BAAN_GOED := [17.0, 25.0]
const HOOG := 165.0                         ## hier springt hij uit de ballon (m boven het veld)
const OPEN := 75.0                          ## lager dan dit mag de parachute open
const RING := 3.4                           ## straal van een ring in de lucht
const CHUTE_GOED := [80, 50]                ## punten voor 3 of 2 botjes
const PRAAT := ["Zet de Woef-o-matic op en je BENT je hond!", "Zit! Nee, niet jij. Je hond.", "Wie zijn huiswerk opeet, krijgt een tien.", "Vandaag: snuffelen. Morgen: nog meer snuffelen.", "Blaffen in de klas mag. Graag zelfs."]
const VONDSTEN := [["sok", "DE SOK VAN JUF!", "Juf Kluif: \"Die zocht ik al sinds dinsdag. Ruik maar. Of nee.\""], ["broodje", "HET BROODJE!", "Juf Kluif: \"Van Inspecteur Snor. Er is al een hap uit. Van wie?\""],
	["olaf", "OEFENBOEF OLAF!", "Olaf: \"Wéér gevonden! En ik zat zo goed in die struik.\""]]

var fase := Fase.NIETS
var les := Les.SPEUREN
var tijd := 0.0                             ## in deze fase (s)
var klok := 0.0                             ## van de les
var straf := 0.0
var donker := 0.0
var baas: Baas
var zaak: Frikandelzaak
var hond: Dieren.Dier
var lijf: Poppetje                          ## jij, op de tegel, met de helm op
var cijfers := {}                           ## dier-id ("snuf" = het leendier) -> [botjes per les]
var diploma := false                        ## ooit alle drie de lessen gehaald
# speuren
var spoor := PackedVector2Array()
var hoogtes := PackedFloat32Array()
var nu := 0                                 ## tot dit wolkje gevolgd, of de proef van de baan
var geur := 1.0
var snuif := 0.0                            ## > 0: staat te snuffelen
var ruikt := 0.0                            ## > 0: ziet het spoor van ver
var gaten: Array[Vector2i] = []
var zijspoor := PackedVector2Array()        ## ruikt naar worst
var worst := 0                              ## 0 = ligt er, 1 = opgegeten
var vondst := 0
var gevonden := false
# baan
var om: Array[int] = []                     ## proeven die fout gingen (lat eraf)
# parachute
var ringen: Array[Array] = []               ## [plek, hoogte, 0 = komt nog / 1 = erdoor / 2 = gemist]
var scherm := false
var wind := Vector2.ZERO
var geland := -1.0                          ## afstand tot het midden
var _v := Vector2.ZERO
var _vz := 0.0
var _vorig := Vector2.ZERO
var _nat := false
var _smak := 0.0
var _kwijt := false
var _eigen := false
var _sp: Poppetje
var _laatst := Vector2.INF
var _olaf: Voetganger
var _spel: Spel
var _rng := RandomNumberGenerator.new()


func _init(spel: Spel) -> void:
	_spel = spel
	_rng.randomize()
	var q := Hondenschool.plek(Hondenschool.JUF)
	var h := Hondenschool.HOEK - PI * 0.5
	baas = Baas.new(spel, q, Color(0.95, 0.5, 0.2), PRAAT, [q - Vector2.from_angle(h).orthogonal() * 5.0, h])
	zaak = Frikandelzaak.new(spel)


func bewaar() -> Dictionary:
	return {"cijfers": cijfers.duplicate(true), "diploma": diploma, "zaak": zaak.bewaar()}


func begin(d: Dictionary) -> void:
	_klaar()
	cijfers.clear()
	var c: Dictionary = d.get("cijfers", {})
	for id: String in c:
		if c[id] is Array and c[id].size() == 3:
			cijfers[id] = [clampi(int(c[id][0]), 0, 3), clampi(int(c[id][1]), 0, 3), clampi(int(c[id][2]), 0, 3)]
	diploma = bool(d.get("diploma", false))
	zaak.begin(d.get("zaak", {}))


# ---------------------------------------------------------------- wat andere bestanden vragen

func bezig() -> bool:
	return fase != Fase.NIETS


## Hangt hij in de lucht (of net geland)? Dan beweegt Spel de speler niet.
func zweeft() -> bool:
	return bezig() and les == Les.CHUTE


## Niet springen: voor de start, bij het snuffelen en na afloop.
func vast() -> bool:
	return bezig() and (fase != Fase.LES or snuif > 0.0 or _smak > 0.0 or les == Les.CHUTE)


## Beweegt dit bestand het huisdier?
func stuurt() -> bool:
	return bezig() and _eigen


func veilig() -> Vector3:
	if les == Les.ZAAK:
		return zaak.veilig()
	var p := Hondenschool.plek(Hondenschool.TEGEL[les] + Vector2(0, 2.2))
	return Vector3(p.x, p.y, Hondenschool.VLOER)


## Hoe goed is dit dier in een les? ("snuf" = de leenhond)
func botjes(id: String, welke: int) -> int:
	return cijfers[id][welke] if cijfers.has(id) else 0


func totaal(id: String) -> int:
	return botjes(id, 0) + botjes(id, 1) + botjes(id, 2)


## Wie nu les krijgt: het dier dat meeloopt, anders Snuf.
func leerling() -> String:
	return _spel.huisdier.mee if _spel.huisdier.mee != "" and _spel.huisdier.dier != null else "snuf"


func naam() -> String:
	return "Snuf" if leerling() == "snuf" else _spel.huisdier.naam()


## Alle negen botjes: dan draagt hij een cape.
func cape() -> bool:
	return _spel.huisdier.dier != null and totaal(_spel.huisdier.mee) == 9


func meeste() -> int:
	var n := 0
	for id: String in cijfers:
		n = maxi(n, totaal(id))
	return n


static func teken_botjes(n: int) -> String:
	return "●".repeat(n) + "○".repeat(3 - n)


func zicht() -> float:
	return ZICHT_SNUIF if ruikt > 0.0 else ZICHT + (1.5 * botjes(leerling(), Les.SPEUREN) if les == Les.ZAAK else 0.0)      # goed geleerd


func geurkleur() -> Color:
	return Color(0.95, 0.62, 0.2) if les == Les.ZAAK else Hondenschool.PAARS


## Zie je dit wolkje? In een gat alleen na het snuffelen.
func te_ruiken(i: int) -> bool:
	if i <= nu or i >= spoor.size():
		return false
	if ruikt <= 0.0:
		for g in gaten:
			if i >= g.x and i < g.y:
				return false
	return spoor[i].distance_squared_to(_spel.speler.pos) < zicht() * zicht()


## Waar je nu heen moet op de baan (eigen meters).
func volgende() -> Vector2:
	if les != Les.BAAN or not bezig() or nu >= Hondenschool.PROEVEN.size():
		return Vector2.INF
	return Hondenschool.plek_van(nu) + Vector2(0, Hondenschool.PROEVEN[nu][2] * 1.2)


# ---------------------------------------------------------------- de knop E

func _tegel() -> int:
	var s := _spel.speler
	if not _spel.te_voet or _spel.reist() or s.in_lucht or _spel.missies.actief or s.pos.distance_squared_to(Hondenschool.MIDDEN) > 900.0 or absf(s.hoogte - Hondenschool.VLOER) > 1.0:
		return -1
	var q := Hondenschool.eigen(s.pos)
	for i in 3:
		if q.distance_to(Hondenschool.TEGEL[i]) < 1.5:
			return i
	return -1


func hint() -> String:
	match fase:
		Fase.NIETS:
			var i := _tegel()
			if i >= 0:
				return "E = les %s met %s  %s" % [LESSEN[i].to_lower(), naam(), teken_botjes(botjes(leerling(), i))]
			return "Ga op een gekleurde tegel staan en kies een les" if baas.naast() else ""
		Fase.AF:
			if les == Les.ZAAK:
				return "Volg de vette lucht! E = snuffelen   F = springen"
			return ["E = snuffelen   Volg de paarse wolkjes!", "F = springen   Je rent vanzelf hard", "Stuur door de ringen, en open op tijd je parachute"][les]
		Fase.LES:
			if les == Les.ZAAK:
				return "Snuf snuf snuf..." if snuif > 0.0 else "Brrr! Saus in je snoet!" if _smak > 0.0 else zaak.hint()
			if les == Les.SPEUREN:
				return "Snuf snuf snuf..." if snuif > 0.0 else "Smak smak smak..." if _smak > 0.0 else "E = snuffelen"
			if les == Les.BAAN:
				match Hondenschool.PROEVEN[nu][0]:
					Hondenschool.Proef.LAT: return "F = springen: over de lat!"
					Hondenschool.Proef.MODDER: return "Modder! F = springen"
					Hondenschool.Proef.PAAL: return "Slalom: volg de pijl langs de paal"
					Hondenschool.Proef.SLOOT: return "F = springen: over de sloot!"
					Hondenschool.Proef.TUNNEL: return "De tunnel in!"
				return "Naar de finish!"
			return "Stuur naar het rode midden   wind: %s" % ("zacht" if wind.length() < 2.0 else "hard") if scherm else ("%d m   E = parachute open" if _boven() <= OPEN else "%d m   Stuur door de ringen!") % roundi(_boven())
	return ""


func doe() -> bool:
	if fase == Fase.LES:
		if les in [Les.SPEUREN, Les.ZAAK] and snuif <= 0.0 and _smak <= 0.0 and not _spel.speler.in_lucht:
			if les == Les.ZAAK:
				zaak.doe()
			else:
				snuffel(1.1)
		elif les == Les.CHUTE and not scherm:
			_open()
		return true
	if bezig():
		return true
	var i: int = Les.ZAAK if zaak.baas.naast() else _tegel()
	if i < 0:
		return false
	if _spel.politie.sterren() > 0:
		_spel.melding.emit("Frans: \"Eerst de politie kwijt. Die eten alles op!\"" if i == Les.ZAAK else "Juf Kluif: \"Eerst de politie kwijt. Anders leren ze het verkeerde.\"")
	elif _spel.optreden.bezig() or _spel.optocht.bezig() or _spel.ontsnapping.bezig() or _spel.treinroof.bezig() or _spel.slee.rit != Slee.Rit.NIETS:
		_spel.melding.emit("Juf Kluif: \"Maak eerst af waar je mee bezig bent!\"")
	elif _spel.huisdier.dier and (_spel.huisdier.dier.staat == Dieren.Staat.ROL or _spel.huisdier.dier.pos.distance_to(_spel.speler.pos) > 25.0):
		_spel.melding.emit("Juf Kluif: \"Wacht even op %s.\"" % _spel.huisdier.naam())
	else:
		begin_les(i)
	return true


# ---------------------------------------------------------------- begin en eind

func begin_les(welke: int) -> void:
	les = welke as Les
	var s := _spel.speler
	_sp = s
	_eigen = leerling() != "snuf"
	if _eigen:
		hond = _spel.huisdier.dier
		_spel.huisdier.kracht.stop()
		_spel.huisdier.kunst = ""
		_spel.huisdier.graaft = 0.0
	else:
		hond = Dieren.Dier.new()
		hond.soort = Dieren.Soort.HOND
		hond.maat = 1.1
		hond.kleur = Color(0.45, 0.28, 0.13)
		hond.vast = true
		hond.blok = true
		_spel.dieren.lijst.append(hond)
	hond.mee = false
	hond.rol = 0.0
	hond.kantel = 0.0
	lijf = Poppetje.new()
	lijf.zet_uiterlijk(s.uiterlijk())
	lijf.huid = s.huid
	lijf.vorm = s.vorm
	lijf.extra = s.extra
	if les == Les.ZAAK:
		lijf.pos = s.pos
		lijf.hoogte = s.hoogte
		lijf.hoek = (zaak.baas.sta - s.pos).angle()
	else:
		lijf.pos = Hondenschool.plek(Hondenschool.TEGEL[les])
		lijf.hoogte = Hondenschool.VLOER
		lijf.hoek = Hondenschool.HOEK - PI * 0.5
	fase = Fase.AF
	tijd = 0.0
	klok = 0.0
	straf = 0.0
	nu = 0
	snuif = 0.0
	ruikt = 0.0
	_smak = 0.0
	_nat = false
	_kwijt = false
	geur = 1.0
	om.clear()
	s.klimt = null
	s.snelheid = 0.0
	s.vz = 0.0
	s.in_lucht = false
	match les:
		Les.SPEUREN:
			_maak_spoor()
			_zet(spoor[0], (spoor[3] - spoor[0]).angle(), hoogtes[0])
			ruikt = 5.0
		Les.BAAN:
			_zet(Hondenschool.plek(Hondenschool.BAAN_IN), Hondenschool.HOEK, Hondenschool.VLOER)
		Les.CHUTE:
			_maak_lucht()
		Les.ZAAK:
			zaak.start()
			var naar := (spoor[3] - s.pos).normalized()
			var p := s.pos + naar * 1.4                # naast jezelf, niet tussen je benen
			_zet(p + _spel._duw_speler(p, s.hoogte), naar.angle(), s.hoogte)
	_vorig = Hondenschool.eigen(s.pos)
	_volg(0.0)
	_spel.geluid.emit("woef", s.pos, 0.8)
	_spel.melding.emit("De Woef-o-matic zoemt... Nu ben JIJ %s!" % naam(), true)


func _zet(p: Vector2, hoek: float, hoogte: float) -> void:
	var s := _spel.speler
	s.pos = p
	s.hoek = hoek
	s.hoogte = hoogte
	_spel.kijk = 0.0
	_laatst = p


func _maak_spoor() -> void:
	vondst = (vondst + 1 + _rng.randi() % 2) % 3
	gevonden = false
	worst = 0
	for poging in 60:
		if _probeer_spoor():
			break
	hoogtes.clear()
	for p in spoor:
		hoogtes.append(_spel.terrein.hoogte(p))
	var n := spoor.size()
	gaten = [Vector2i(roundi(n * 0.28), roundi(n * 0.28) + 9), Vector2i(roundi(n * 0.7), roundi(n * 0.7) + 11)]
	# Halverwege ruikt het opeens heel erg naar worst.
	zijspoor.clear()
	var m := n / 2
	var voor := (spoor[m + 1] - spoor[m - 1]).normalized()
	for kant: float in [1.0, -1.0]:
		var rij := PackedVector2Array()
		for i in range(1, 9):
			var q := spoor[m] + voor.rotated(kant * 0.95) * i * STAP
			if not _vrij(q):
				break
			rij.append(q)
		if rij.size() == 8:
			zijspoor = rij
			break


func _vrij(p: Vector2) -> bool:
	var h := _spel.terrein.hoogte(p)
	return h > 1.2 and h < 60.0 and not Hondenschool.op_terrein(p, 2.0) and _spel.wegen.afstand_tot_weg(p) > 5.0 and _spel.gebouwen.vrij(p, 1.5) \
			and _spel._duw_speler(p, h) == Vector2.ZERO


## Een slingerend spoor door de wei. Loopt het dood, dan nog een keer.
func _probeer_spoor() -> bool:
	spoor.clear()
	var p := Hondenschool.plek(Hondenschool.ACHTER - Vector2(0, 3.0))
	var h := PI * 0.5 + _rng.randf_range(-0.3, 0.3)      # de wei in
	var bocht := 0.0
	while spoor.size() < LANG:
		if spoor.size() % 7 == 0:
			bocht = _rng.randf_range(-0.2, 0.2)
		if p.distance_to(Hondenschool.MIDDEN) > 130.0:       # terug naar school
			bocht = signf(angle_difference(h, (Hondenschool.MIDDEN - p).angle())) * 0.2
		var goed := false
		for extra: float in [0.0, 0.25, -0.25, 0.5, -0.5, 0.8, -0.8]:
			var q := p + Vector2.from_angle(h + bocht + extra) * STAP
			if not (_vrij(q) or spoor.size() < 3) or absf(_spel.terrein.hoogte(q) - _spel.terrein.hoogte(p)) > 0.7:
				continue
			var ver := true
			for i in spoor.size() - 14:
				if spoor[i].distance_squared_to(q) < 100.0:
					ver = false
					break
			if ver:
				h += bocht + extra
				spoor.append(p)
				p = q
				goed = true
				break
		if not goed:
			return spoor.size() > LANG * 3 / 4
	return true


func _maak_lucht() -> void:
	scherm = false
	geland = -1.0
	wind = Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(1.2, 2.8)
	_v = Vector2.ZERO
	_vz = 0.0
	ringen.clear()
	var doel := Hondenschool.plek(Hondenschool.DOEL)
	var p := doel + Vector2.from_angle(_rng.randf() * TAU) * 22.0
	_zet(p, (doel - p).angle(), Hondenschool.VLOER + HOOG)
	for i in 6:
		p += ((doel - p) * 0.14 + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(2.5, 5.5)).limit_length(6.5)
		ringen.append([p, Hondenschool.VLOER + HOOG - 24.0 - i * 18.0, 0])


func _boven() -> float:
	return _spel.speler.hoogte - Hondenschool.VLOER


## Van de Frikandelzaak: een nieuw spoor, met een gat erin.
func zet_spoor(nieuw: PackedVector2Array) -> void:
	spoor = nieuw
	hoogtes.clear()
	for p in spoor:
		hoogtes.append(_spel.terrein.hoogte(p))
	zijspoor.clear()
	var n := spoor.size()
	gaten = [Vector2i(roundi(n * 0.45), roundi(n * 0.45) + 9)] as Array[Vector2i]
	nu = 0
	geur = 1.0
	_kwijt = false
	ruikt = 4.0


func snuffel(duur: float) -> void:
	snuif = duur
	_spel.geluid.emit("snuffel", _spel.speler.pos, 0.9)


## Even niets kunnen (saus in je snoet, uitgegleden).
func verblind(duur: float) -> void:
	snuif = 0.0
	_smak = duur


func klaar_met_zaak() -> void:
	fase = Fase.UIT
	tijd = 0.0


## Alles terug zoals het was. De speler blijft staan waar hij is.
func _klaar() -> void:
	if zaak:
		zaak.wis()
	if _olaf:
		_olaf.weg_ermee = true
	_olaf = null
	if hond:
		hond.kantel = 0.0
		hond.snelheid = 0.0
		if not _eigen:
			_spel.dieren.lijst.erase(hond)
		elif _spel.huisdier.dier == hond:
			_spel.huisdier.los()
	hond = null
	_eigen = false
	lijf = null
	if _sp:
		_sp.loop_snelheid = 2.2
		_sp.zet_conditie(_sp.conditie)
	_sp = null
	fase = Fase.NIETS
	donker = 0.0
	spoor.clear()
	hoogtes.clear()
	zijspoor.clear()
	ringen.clear()
	_laatst = Vector2.INF


## Stoppen mag altijd. Is de speler nog in de les, dan staat hij weer naast zijn tegel.
func stop() -> void:
	if not bezig():
		return
	var terug := _spel.speler == _sp and _spel.te_voet and _spel.speler.pos.distance_to(_laatst) < 20.0
	var v := veilig()
	_klaar()
	if terug:
		_spel.zet_neer(Vector2(v.x, v.y) + (_spel._duw_speler(Vector2(v.x, v.y) + Vector2(1.6, 0), v.z) + Vector2(1.6, 0) if les == Les.ZAAK else Vector2.ZERO), Hondenschool.HOEK - PI * 0.5)
		if _spel.huisdier.dier:
			_spel.huisdier._spring_naar()


func _uitslag(n: int, titel: String, uitleg: String) -> void:
	fase = Fase.UIT
	tijd = 0.0
	var id := leerling()
	if not cijfers.has(id):
		cijfers[id] = [0, 0, 0]
	var erbij: int = maxi(0, n - cijfers[id][les])
	cijfers[id][les] = maxi(cijfers[id][les], n)
	_spel.geluid.emit("fanfare" if n > 0 else "toet", _spel.speler.pos, 0.8)
	_spel.missies.uitslag.emit(titel, "%s   %s" % [teken_botjes(n), uitleg], n > 0)
	if erbij > 0:
		_spel.verdien(erbij * PER_BOTJE, "van Juf Kluif")
		_spel.melding.emit("%s!" % LEERT[les])
	var c: Array = cijfers[id]
	if not diploma and c.min() > 0:
		diploma = true
		_spel.verdien(VOOR_DIPLOMA, "voor het diploma")
		_spel.meubels.dozen.append("diploma")
		_spel.melding.emit("GESLAAGD! Het DIPLOMA zit in een doos voor in je huis")
	if erbij > 0 and totaal(id) == 9:
		_spel.melding.emit("Negen botjes! %s" % ("Snuf is nu de beste politiehond van het land" if id == "snuf" else "%s krijgt een SUPERCAPE" % naam()))


# ---------------------------------------------------------------- elke tik

func tik(dt: float) -> void:
	baas.tik(dt, false)
	zaak.baas.tik(dt, false)
	if zaak.baas.v and zaak.baas.v.naam != "Frituur-Frans":
		zaak.baas.v.naam = "Frituur-Frans"
	if baas.v and baas.v.naam != "Juf Kluif":
		baas.v.naam = "Juf Kluif"
	if fase == Fase.NIETS:
		return
	var s := _spel.speler
	# Weg, gewisseld, gepakt of in een missie: dan is de les voorbij.
	if s != _sp or not _spel.te_voet or _spel.missies.actief or _spel.zit_vast() or _eigen and _spel.huisdier.dier != hond or s.pos.distance_to(_laatst) > 20.0 or _spel.politie.sterren() > 0:
		stop()
		return
	tijd += dt
	match fase:
		Fase.AF:
			if tijd >= 3.0:
				fase = Fase.LES
				tijd = 0.0
				_spel.geluid.emit("fluit", s.pos, 0.7)
			elif int(tijd) != int(tijd - dt):
				_spel.geluid.emit("startpiep", s.pos, 0.6)
		Fase.LES:
			klok += dt
			match les:
				Les.SPEUREN:
					_speur(dt)
				Les.BAAN:
					_tik_baan()
				Les.CHUTE:
					_tik_lucht(dt)
				Les.ZAAK:
					zaak.tik(dt)
					_smak = maxf(0.0, _smak - dt)
					if zaak.deel != Frikandelzaak.Deel.SPOOR:
						snuif = maxf(0.0, snuif - dt)
		Fase.UIT:
			donker = clampf(minf((tijd - 3.6) * 3.0, (5.0 - tijd) * 3.0), 0.0, 1.0)
			if tijd > 4.3:
				stop()
				return
	_snelheid()
	_volg(dt)
	_laatst = s.pos


## Zo hard mag de speler nu (hij rent als een hond).
func _snelheid() -> void:
	var s := _spel.speler
	var v := SNEL + (0.35 * botjes(leerling(), Les.BAAN) if les == Les.ZAAK else 0.0)
	if fase != Fase.LES or snuif > 0.0 or _smak > 0.0:
		v = 0.0
	elif les == Les.BAAN and not s.in_lucht:
		var q := Hondenschool.eigen(s.pos)
		if Hondenschool.MODDER.has_point(q) or Hondenschool.SLOOT.has_point(q):
			v *= 0.4
	v /= maxf(1.0, s.wiel_factor)
	s.loop_snelheid = v
	s.ren_snelheid = v


## Het dier staat precies waar de speler is.
func _volg(dt: float) -> void:
	var s := _spel.speler
	if not _spel.dieren.lijst.has(hond):
		_spel.dieren.lijst.append(hond)
	hond.staat = Dieren.Staat.LOOP
	hond.pos = s.pos
	hond.hoek = s.hoek
	hond.hoogte = s.hoogte
	hond.grond = s.hoogte                          # (in de lucht is hij geen vogel)
	hond.vz = 0.0
	hond.snelheid = absf(s.snelheid)
	hond.stap += s.snelheid * dt
	var neus := 0.0
	if zweeft():
		hond.stap += dt * (4.0 if geland < 0.0 else 0.0)      # zwemmen in de lucht
		hond.snelheid = 3.0 if geland < 0.0 else 0.0
		neus = 0.25 if scherm and geland < 0.0 else 0.0
	elif snuif > 0.0 or _smak > 0.0:
		neus = -0.32
		hond.stap += dt * 2.0
	elif s.in_lucht:
		neus = clampf(s.vz * 0.09, -0.4, 0.45)
	elif fase == Fase.UIT:
		neus = 0.45 if hond.soort != Dieren.Soort.PINGUIN else 0.0
	hond.kantel = move_toward(hond.kantel, neus, dt * 5.0)


# ---------------------------------------------------------------- les 1: speuren

## Het spoor volgen: tot welk wolkje ben je, en hoe sterk ruik je het nog?
func neus(dt: float) -> void:
	var p := _spel.speler.pos
	ruikt = maxf(0.0, ruikt - dt)
	if snuif > 0.0:
		snuif -= dt
		if snuif <= 0.0:
			ruikt = 4.0
	var ver := INF
	for i in range(maxi(0, nu - 5), mini(spoor.size(), nu + 9)):
		var d := p.distance_to(spoor[i])
		ver = minf(ver, d)
		if i > nu and d < (3.4 if les == Les.ZAAK else 2.6):      # in de stad staat er weleens een fietsenrek voor
			nu = i
			_kwijt = false
	geur = clampf(geur + dt * (0.8 if ver < 4.0 else -0.22), 0.0, 1.0)
	if geur <= 0.0 and not _kwijt:
		_kwijt = true
		_spel.melding.emit("Je bent het spoor kwijt! Loop terug en druk op E = snuffelen", true)


func _speur(dt: float) -> void:
	var p := _spel.speler.pos
	neus(dt)
	_smak = maxf(0.0, _smak - dt)
	if worst == 0 and not zijspoor.is_empty() and p.distance_to(zijspoor[-1]) < 1.3:
		worst = 1
		_smak = 2.5
		_spel.geluid.emit("hap", p, 0.9)
		_spel.melding.emit("Een WORST! Heel lekker. Maar daar zochten we niet naar", true)
	# Bij de laatste struik springt Olaf tevoorschijn.
	if nu >= spoor.size() - 2 and p.distance_to(spoor[-1]) < 2.4:
		gevonden = true
		if VONDSTEN[vondst][0] == "olaf":
			_roep_olaf()
		_spel.geluid.emit("woef", p, 1.0)
		_uitslag(3 if klok < SPEUR_GOED[0] else 2 if klok < SPEUR_GOED[1] else 1, VONDSTEN[vondst][1], "%s in %d seconden" % [naam(), roundi(klok)])
		_spel.melding.emit(VONDSTEN[vondst][2])
	elif klok > SPEUR_TIJD:
		_uitslag(0, "HET SPOOR IS KOUD", "Juf Kluif: \"Morgen weer een neus.\"")


func _roep_olaf() -> void:
	var v := Voetganger.new(_rng)
	v.naam = "Olaf"
	v.pos = spoor[-1] + (spoor[-1] - _spel.speler.pos).normalized() * 0.9
	v.hoogte = _spel.terrein.hoogte(v.pos)
	v.grond = v.hoogte
	v.extra = "masker"
	v.shirt = Color(0.85, 0.7, 0.3)                # een dik gevoerd pak: daar bijt je niet doorheen
	v.broek = v.shirt
	v.heeft_paraplu = false
	v.hoek = (_spel.speler.pos - v.pos).angle()
	v.staat = Voetganger.Staat.WACHT
	_spel.voetgangers.op_weg_bij(v, _spel.verkeer.banen.dichtstbij(v.pos, Vector2.ZERO).weg)
	_spel.voetgangers.mensen.push_front(v)
	v.zeg("Ik was een struik!")
	_olaf = v


# ---------------------------------------------------------------- les 2: de hindernisbaan

func _fout(i: int, erbij: float, tekst_: String, geluid: String) -> void:
	om.append(i)
	straf += erbij
	_spel.geluid.emit(geluid, _spel.speler.pos, 0.9)
	_spel.melding.emit("%s  +%d sec" % [tekst_, roundi(erbij)], true)


func _tik_baan() -> void:
	var s := _spel.speler
	var q := Hondenschool.eigen(s.pos)
	var hoog := s.hoogte - Hondenschool.VLOER
	if Hondenschool.SLOOT.has_point(q) and hoog < 0.25 and not _nat:
		_nat = true
		_fout(nu, 2.0, "PLONS!", "plons")
	var pr: Array = Hondenschool.PROEVEN[nu]
	var x: float = pr[1]
	var rij := Hondenschool.RIJ_1 if nu < Hondenschool.HEEN else Hondenschool.RIJ_2
	var over := _vorig.x < x and q.x >= x if nu < Hondenschool.HEEN else _vorig.x > x and q.x <= x
	if over and absf(q.y - rij) < 2.8:
		match pr[0]:
			Hondenschool.Proef.LAT:
				if hoog < Hondenschool.LAT * 0.8:
					_fout(nu, 2.0, "KLENG! De lat ligt eraf.", "klap")
					s.snelheid *= 0.4
			Hondenschool.Proef.PAAL:
				if (q.y - rij) * pr[2] < 0.0:
					_fout(nu, 1.0, "Verkeerde kant van de paal!", "boing")
		if pr[0] == Hondenschool.Proef.FINISH:
			var t := klok + straf
			_uitslag(3 if t < BAAN_GOED[0] else 2 if t < BAAN_GOED[1] else 1, "FINISH!", "%s seconden%s" % [("%.1f" % t).replace(".", ","), ", foutloos!" if om.is_empty() else ", %d keer fout" % om.size()])
			_vorig = q
			return
		nu += 1
		_spel.geluid.emit("klik", s.pos, 0.6)
	_vorig = q
	if klok > BAAN_TIJD:
		_uitslag(0, "TE LAAT!", "Juf Kluif: \"De bel is al gegaan. Twee keer.\"")


# ---------------------------------------------------------------- les 3: parachutespringen

func _open() -> void:
	if _boven() > OPEN:
		_spel.melding.emit("Nog veel te hoog! Eerst door de ringen", true)
		return
	scherm = true
	_spel.geluid.emit("zoef", _spel.speler.pos, 0.9)


func _tik_lucht(dt: float) -> void:
	var s := _spel.speler
	var stuur := Vector2.ZERO
	if _spel.mag_sturen():
		stuur = Vector2(Input.get_axis("links", "rechts"), -Input.get_axis("loop_achteruit", "loop_vooruit")).limit_length(1.0)
	if not _spel.van_boven:                        # in 3D: vooruit = waar de camera heen kijkt
		stuur = stuur.rotated(s.hoek + _spel.kijk + PI * 0.5)
	if not scherm and _boven() < 24.0:
		_open()
		_spel.melding.emit("Juf trok aan het noodtouwtje. Pfff!", true)
	_v = _v.lerp(stuur * (6.5 if scherm else 10.5) + (wind if scherm else Vector2.ZERO), minf(1.0, dt * (2.5 if scherm else 4.0)))
	_vz = move_toward(_vz, 4.6 if scherm else 17.0, dt * (30.0 if scherm else 14.0))
	s.pos += _v * dt
	var oud := s.hoogte
	s.hoogte -= _vz * dt
	s.snelheid = 0.0
	for i in ringen.size():
		var r := ringen[i]
		if r[2] == 0 and oud > r[1] and s.hoogte <= r[1]:
			r[2] = 1 if s.pos.distance_to(r[0]) < RING else 2
			_spel.geluid.emit("geld" if r[2] == 1 else "toet", s.pos, 0.7 if r[2] == 1 else 0.3)
	var g := maxf(_spel.grond_onder(s.pos, s.hoogte + 0.5), 0.0)
	if s.hoogte > g:
		return
	s.hoogte = g
	geland = s.pos.distance_to(Hondenschool.plek(Hondenschool.DOEL))
	_spel.geluid.emit("landing", s.pos, 0.6)
	_spel.geluid.emit("woef", s.pos, 1.0)
	var p := punten()
	_uitslag(3 if p >= CHUTE_GOED[0] else 2 if p >= CHUTE_GOED[1] else 1, "IN DE ROOS!" if geland < Hondenschool.DOEL_RINGEN[2] else "GELAND!", "%d punten: %d ringen, %s m van het midden" % [p, raak(), ("%.1f" % geland).replace(".", ",")])


func raak() -> int:
	return ringen.filter(func(r): return r[2] == 1).size()


## Tien per ring, en hoogstens veertig voor de landing.
func punten() -> int:
	return raak() * 10 + maxi(0, roundi(40.0 - 4.0 * maxf(0.0, geland - 1.0)))


# ---------------------------------------------------------------- in beeld

func tekst() -> String:
	if fase == Fase.AF:
		return "%s: nog %d..." % [LESSEN[les], ceili(3.0 - tijd)]
	if fase != Fase.LES:
		return "Frituur-Frans telt de frikandellen" if les == Les.ZAAK else "Juf Kluif kijkt je na"
	if les == Les.ZAAK:
		return zaak.tekst()
	match les:
		Les.SPEUREN:
			return "Speuren   %d%% gevolgd   %d s" % [roundi(100.0 * nu / maxf(1.0, spoor.size() - 1)), int(klok)]
		Les.BAAN:
			return "Hindernisbaan   %d van %d   %s s" % [nu, Hondenschool.PROEVEN.size(), ("%.1f" % (klok + straf)).replace(".", ",")]
	return "Parachute   ringen: %d van 6   %d m hoog" % [raak(), roundi(maxf(0.0, _boven()))]


func balk() -> Array:
	if fase == Fase.LES and les == Les.ZAAK:
		return zaak.balk()
	if fase == Fase.LES and les == Les.SPEUREN:
		return [geur, Hondenschool.PAARS, "Geur"]
	return []
