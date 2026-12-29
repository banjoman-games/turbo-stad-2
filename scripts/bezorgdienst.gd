class_name Bezorgdienst
extends Werkdienst
## De bezorgdienst van Shitea: begin bij Jan Doos, naast zijn gele busje op de parkeerplaats (J op de kaart).
## Rijd naar de klant, stap uit, pak de doos achter uit het busje (E) en breng hem naar de voordeur (E).
## Elke klant heeft iets geks (`KLANTEN`). Na `LADING` dozen is het busje leeg: dan laad je bij onder de winkel.

enum Fase {BUS, DEUR, BOUW}

const LOON := 3500
const ERBIJ := 900
const MEEST := 12000
const PER_PUNT := 500                ## fooi per punt boven de 6
const BOUWLOON := 2000               ## extra als je het in elkaar zet
const TEMPO := 6.5                   ## m/s waarmee je het moet kunnen halen
const SNELLER := 0.3
const SNELST := 11.0
const LADING := 3
const LAADPLEK := Vector2(14.0, -18.0)   ## eigen meters van Shitea: op de weg onder de winkel
const LOOPTIJD := 60.0               ## s: doos pakken en naar de deur
const BIJ := 2.0                     ## zo dicht bij de achterkant of de deur werkt E (m)
const SCHROEVEN := 10                ## zo vaak op E om iets in elkaar te zetten
const KNAL := 4.0                    ## m/s: vanaf hier rammelt het achterin
const STAAT := Vector2(5.5, 4.1)     ## het busje van Jan, eigen meters van Shitea
const DOOS := Vector3(0.5, 0.55, 1.05)
const PRAAT := ["Sterke armen? Mooi. Ik heb vooral een sterke stoel.", "Het past altijd. Behalve als het niet past.", "Handleiding? Die is voor mensen met tijd.", "Ik ben Jan Doos. Nee, zo heet ik echt."]
## [naam, wens, meubel (Meubels.LIJST), wat er in beeld staat, wat de klant bij de deur zegt]
const KLANTEN := [
	["Oma Truus", "zwaar", "stonk", "bestelde een gouden wc. Loodzwaar!", "Zet maar in de woonkamer, lieverd. Ik kijk graag tv."],
	["Graaf Dracu-Lars", "bouw", "snurk", "wil zijn bed graag kant-en-klaar", "Eindelijk weer eens goed liggen. Tot vannacht!"],
	["Meneer Keurig", "breekbaar", "blub", "bestelde een aquarium. Niet schudden!", "De vis is zeeziek. Ik wist niet dat dat kon."],
	["Student Stefan", "bouw", "krakk", "heeft geen schroevendraaier. En geen zin", "Top! Nu nog een kamer eromheen."],
	["DJ Dreun", "haast", "disko", "geeft over een paar minuten een feest", "De buren zijn ook uitgenodigd. Horen doen ze het toch."],
	["Mevrouw Prikkebeen", "buren", "prik", "wacht op haar cactus", "Ik stond bij de buren te gluren. Aan de overkant is het saai."],
	["Professor Plof", "breekbaar", "glup", "bestelde een lamp met echte lava", "Hij lekt niet? Jammer. Dan was hij goedkoper."],
	["Kleine Kees", "haast", "plons", "heeft zijn zwembroek al aan", "Het is veel te koud, zegt mama. Mama weet niks van zwemmen."],
	["Tante To", "buren", "snor", "bestelde een kleed van echte snor", "Ik was even melk lenen. De buurman deed niet open, dus ik ben naar binnen."],
	["Kunstkenner Kwast", "breekbaar", "frikandel", "kocht een kunstwerk van € 25.000", "Prachtig. Dit gaat over de dood. Of over mayonaise."],
	["Boze Bob", "bouw", "wiebel", "zette zijn vorige tafel zelf in elkaar", "Hij staat recht! Mijn vorige was meer een glijbaan."],
	["De familie Bank", "zwaar", "plof", "bestelde een bank voor zes personen", "Achterin riep iemand om hulp. Ligt dat aan mij?"]]
const WEG := "Daar gaan de dozen! Bij Shitea staat een nieuw busje"
const TIJDENS := ["Dit is deel F. Of deel E op zijn kop.", "Stap 4: zie stap 3. Stap 3: zie stap 4.", "Er zit een foto van een huilende man in de handleiding."]

var baas: Baas
var fase := Fase.BUS
var klant: Voetganger                ## staat in de deur, anders null
var cijfer := 10
var werkstuk := []                   ## [meubel, plek, hoek, hoogte, zoveel van de blokken (0..1)], of leeg
var _wie: Array
var _bus: Auto                       ## hier zitten de dozen in
var _deur := {}                      ## {pos, naar, hoogte}: de voordeur waar het heen moet
var _buren := {}                     ## of leeg
var _over := LADING
var _geschroefd := 0
var _klant_tijd := 0.0
var _sprong := false
var _bezorgd := false                ## afgeleverd: de stap is klaar
var _huizen: Array[Dictionary] = []


func _init(spel: Spel) -> void:
	super(spel)
	baas = Baas.new(spel, Vector2.ZERO, Shitea.GEEL, PRAAT, [Shitea.plek(STAAT), Shitea.HOEK - PI * 0.5])
	baas.sta = Shitea.plek(Vector2(2.7, 5.6))
	spel.gebotst.connect(_bij_klap)


func begin() -> void:
	if _spel.missies.actief:
		_spel.melding.emit("Jan Doos: \"Maak eerst af waar je mee bezig bent!\"")
		return
	_ruim_op()
	_over = LADING
	_bus = null
	_start("bezorgdienst", "Bezorgdienst", "Jan Doos", "Breng meubels van Shitea naar gekke klanten. Bij drie missers is je dienst voorbij.",
		{"tekst": "Stap in het gele busje van Jan", "soort": Auto.Soort.BESTEL, "wijs": baas.plek[0], "klaar": "\"Drie dozen achterin. Stoppen kan met je telefoon.\"",
		"klaarzet": _busje()})


func _busje() -> Dictionary:
	return {"soort": Auto.Soort.BESTEL, "kleur": Shitea.GEEL, "plek": baas.plek[0], "hoek": baas.plek[1]}


func _telling() -> String:
	return "%d %s bezorgd" % [ritten, "meubel" if ritten == 1 else "meubels"]


func meubel() -> String:
	return Meubels.LIJST[_wie[2]].naam


# ---------------------------------------------------------------- een nieuwe klant

func _nieuwe_rit() -> void:
	var ms := _spel.missies
	var soort := Auto.Soort.BESTEL
	var nieuw := _bus != null and not _bus_is_er()  # kapot of weg: bij Shitea staat een ander busje klaar
	if nieuw:
		_bus = null
	var vanaf: Vector2 = ms._op_straat(baas.plek[0]) if _bus == null else _bus.pos
	var tempo := minf(TEMPO + SNELLER * ritten, SNELST)
	if _over == 0:
		_over = LADING
		var laad := Shitea.plek(LAADPLEK)
		missie.stappen.append({"tekst": "Het busje is leeg! Laad nieuwe dozen: rijd onder Shitea door", "doel": laad, "stop": true, "straal": 7.0, "soort": soort, "laden": true,
			"tijd": ms._reistijd([vanaf, laad], tempo, 60.0), "op": "De heftruck is naar huis. Jan gooit de dozen zelf wel", "klaar": "BONK! BONK! BONK! Drie dozen erin. Deze kant boven... ongeveer"})
		vanaf = laad
	_over -= 1
	_wie = _volgende(KLANTEN)
	cijfer = 10
	fase = Fase.BUS
	_geschroefd = 0
	_deur = _zoek_huis(vanaf)
	_buren = _zoek_buren() if _wie[1] == "buren" else {}
	var straat := ms._op_straat(_deur.pos)
	var kop := "Doos %d: " % (ritten + 1)
	var rit := {"tekst": kop + "%s %s" % [_wie[0], _wie[3]], "doel": straat, "stop": true, "straal": 13.0, "soort": soort, "naar_klant": true,
		"voorzichtig": 2 if _wie[1] == "breekbaar" else 6, "kapot": "KRAK! RINKEL! %s is nu een puzzel" % meubel(),
		"tijd": ms._reistijd([vanaf, straat], tempo + (2.0 if _wie[1] == "haast" else 0.0), 20.0 if _wie[1] == "haast" else 40.0),
		"op": "%s heeft al iets bij een andere winkel gekocht" % _wie[0]}
	if nieuw:
		rit.klaarzet = _busje()
		rit.tijd += ms._reistijd([_spel.speler_pos(), vanaf], 3.0, 30.0)
	missie.stappen.append(rit)
	missie.stappen.append({"tekst": kop + _wat_nu(), "kop": kop, "bezorg": true, "te_voet": true, "rit": true,
		"tijd": LOOPTIJD + (25.0 if _wie[1] in ["zwaar", "bouw"] else 0.0), "op": "%s wil de doos niet meer" % _wie[0]})


## Alle huizen waar je bij de voordeur kunt komen, en waar niets anders te doen is.
func _alle_huizen() -> Array[Dictionary]:
	if _huizen.is_empty():
		for g in _spel.gebouwen.gebouwen:
			if g.soort != Gebouwen.Soort.HUIS or g.deur == null or not Terrein.in_stad(g.pos):
				continue
			var p := g.deur.pos + g.deur.naar * 1.1
			if p.distance_to(_spel.missies._op_straat(p)) > 24.0 or _spel.natuur.botsing(p, 0.6, g.deur.hoogte) != Vector2.ZERO or not _spel.gebouwen.vrij(p, 0.5) \
					or _spel.winkels.winkels.any(func(w): return w.pos.distance_to(p) < 8.0) or _spel.bureaus.lijst.any(func(b): return b.pos.distance_to(p) < 12.0):
				continue
			_huizen.append({"pos": p, "naar": g.deur.naar, "hoogte": g.deur.hoogte})
	return _huizen


func _zoek_huis(vanaf: Vector2) -> Dictionary:
	var alle := _alle_huizen()
	var beste := alle[0]
	for poging in 200:
		var h := alle[_rng.randi() % alle.size()]
		var d: float = h.pos.distance_to(vanaf)
		if d < 100.0 or d > 350.0 + poging or h.pos.distance_to(_laatste) < 90.0:
			continue
		beste = h
		if _spel.missies._afstand(vanaf, _spel.missies._op_straat(h.pos)) < 700.0 + poging:
			break
	_laatste = beste.pos
	return beste


## Een ander huis, zo dichtbij mogelijk.
func _zoek_buren() -> Dictionary:
	var beste := {}
	for h in _alle_huizen():
		if h.pos != _deur.pos and h.pos.distance_to(_deur.pos) < (beste.pos.distance_to(_deur.pos) if beste else 70.0):
			beste = h
	return beste


# ---------------------------------------------------------------- lopen met een doos

## Hier zitten de deuren van het busje.
func achterkant() -> Vector2:
	return _bus.pos - _bus.vooruit() * (_bus.lengte * 0.5 + 0.6)


func _bus_is_er() -> bool:
	return _bus != null and _spel.wagenpark.is_van_ons(_bus) and not _bus.is_kapot()


func _bezorgt() -> bool:
	return bezig() and _spel.missies.stap().has("bezorg")


## Heeft de speler nu een doos vast? 0 = nee, 1 = ja, 2 = een zware (dan kun je niet rennen).
func draagt() -> int:
	return 0 if not _bezorgt() or fase != Fase.DEUR else 2 if _wie[1] == "zwaar" else 1


func _bij(p: Vector2, h: float) -> bool:
	return _spel.speler.pos.distance_to(p) < BIJ and absf(_spel.speler.hoogte - h) < 1.5


func _kan() -> bool:
	return _bezorgt() and _spel.te_voet and not _spel.reist() and not _spel.speler.in_lucht and not _spel.speler.rolt and not _spel.speler.zwemt


func _wat_nu() -> String:
	match fase:
		Fase.BUS:
			return "pak de doos achter uit het busje"
		Fase.BOUW:
			return "zet %s in elkaar" % meubel()
	return "breng %s naar de voordeur%s" % [meubel(), ". Niet springen!" if _wie[1] == "breekbaar" else ""]


func _zet_fase(f: Fase) -> void:
	fase = f
	_spel.speler.draagt = draagt()
	var s := _spel.missies.stap()
	s.tekst = s.kop + _wat_nu()
	_spel.missies.route = PackedVector2Array()


## Wat staat er onderin beeld? "" = niets bijzonders.
func hint() -> String:
	if not _kan():
		return ""
	match fase:
		Fase.BUS:
			return "E = doos pakken" if _bus_is_er() and _bij(achterkant(), _bus.hoogte) else ""
		Fase.BOUW:
			return "E = schroeven   (%d van %d)" % [_geschroefd, SCHROEVEN] if _bij_werk() else ""
	if _bij(_deur.pos, _deur.hoogte):
		return "E = aanbellen"
	return "E = doos terugzetten" if _bus_is_er() and _bij(achterkant(), _bus.hoogte) else "%s   (%s)" % [meubel(), "loodzwaar" if _wie[1] == "zwaar" else "breekbaar" if _wie[1] == "breekbaar" else "doos"]


func _bij_werk() -> bool:
	return _spel.speler.pos.distance_to(werkstuk[1]) < BIJ + 2.0


## De knop E. True = wij hebben er iets mee gedaan.
func doe() -> bool:
	if not _kan():
		return false
	match fase:
		Fase.BUS:
			if not _bus_is_er() or not _bij(achterkant(), _bus.hoogte):
				return false
			_spel.geluid.emit("deur", _bus.pos, 0.8)
			_zet_fase(Fase.DEUR)
		Fase.DEUR:
			if _bij(_deur.pos, _deur.hoogte):
				_bel_aan()
			elif _bus_is_er() and _bij(achterkant(), _bus.hoogte):
				_spel.geluid.emit("deur", _bus.pos, 0.8)
				_zet_fase(Fase.BUS)
			else:
				_spel.melding.emit("Je hebt je handen vol!")
		Fase.BOUW:
			if not _bij_werk():
				return false
			_schroef()
	return true


func _bel_aan() -> void:
	_spel.geluid.emit("dingdong", _deur.pos, 1.0)
	if not _buren.is_empty():
		_deur = _buren
		_buren = {}
		_spel.missies.tijd_over += 40.0
		_spel.melding.emit("Niemand thuis. Op de deur hangt een briefje: \"Ben bij de buren\"")
		_zet_fase(Fase.DEUR)
		return
	_zet_klant()
	if _wie[1] == "bouw":
		var naar: Vector2 = _deur.naar
		var opzij := naar.orthogonal() * 2.3       # naast de deur, op het gras
		if not _spel.gebouwen.vrij(_deur.pos + opzij, 0.9) or not _spel.wagenpark.rond(_deur.pos + opzij, 2.6).is_empty():
			opzij = -opzij
		var p: Vector2 = _deur.pos + opzij + naar * 0.2
		werkstuk = [_wie[2], p, naar.angle(), _spel.grond_onder(p, _deur.hoogte), 0.0]
		_spel.missies.tijd_over = maxf(_spel.missies.tijd_over, 25.0)
		_zeg("Kun jij hem even in elkaar zetten?")
		_zet_fase(Fase.BOUW)
	else:
		fase = Fase.BUS
		_bezorgd = true


func _schroef() -> void:
	_geschroefd += 1
	werkstuk[4] = float(_geschroefd) / SCHROEVEN
	_spel.geluid.emit("klik", werkstuk[1], 0.9)
	if _geschroefd >= SCHROEVEN:
		_spel.melding.emit("Klaar! Er is één schroef over. Niets zeggen.")
		_bezorgd = true
	elif _geschroefd % 3 == 0:
		_spel.melding.emit(TIJDENS[_geschroefd / 3 - 1])


func _zet_klant() -> void:
	_klant_weg()
	var v := Voetganger.new(_rng)
	v.pos = _deur.pos - _deur.naar * 0.65
	v.hoogte = _deur.hoogte
	v.grond = v.hoogte
	v.hoek = _deur.naar.angle()
	v.heeft_paraplu = false
	v.staat = Voetganger.Staat.WACHT
	_spel.voetgangers.op_weg_bij(v, _spel.verkeer.banen.dichtstbij(v.pos, Vector2.ZERO).weg)
	_spel.voetgangers.mensen.push_front(v)
	klant = v
	_klant_tijd = INF


func _zeg(tekst: String) -> void:
	if klant:
		klant.zeg(tekst)


func _klant_weg() -> void:
	if klant:
		klant.weg_ermee = true                     # weer naar binnen
	klant = null
	werkstuk = []


## Elke tik vanuit Spel: ook als de dienst voorbij is, loopt de klant nog naar binnen.
func tik(dt: float) -> void:
	baas.tik(dt, bezig())
	_spel.speler.draagt = draagt()
	if klant:
		if not _spel.voetgangers.mensen.has(klant):
			klant = null
			werkstuk = []
			return
		if klant.staat == Voetganger.Staat.LOOPT:  # opzij gesprongen of omgevallen: hij blijft hier
			klant.staat = Voetganger.Staat.WACHT
		_klant_tijd -= dt
		if _klant_tijd <= 0.0:
			_klant_weg()


# ---------------------------------------------------------------- wat Missies vraagt

func wijs(s: Dictionary) -> Vector2:
	if s.has("bezorg"):
		match fase:
			Fase.BUS:
				return achterkant() if _bus_is_er() else _deur.pos
			Fase.BOUW:
				return Vector2.INF             # je staat er al: de lichtzuil zit dan alleen in de weg
		return _deur.pos
	if s.has("soort") and not s.has("wijs") and not _spel.missies.in_goede_auto():
		return _bus.pos if _bus_is_er() else baas.plek[0]
	return Vector2.INF


func mag_door(s: Dictionary, _dt: float) -> bool:
	if s.has("soort"):
		if _spel.missies.in_goede_auto() and not _spel.auto.is_kapot():
			_bus = _spel.auto                      # een ander busje mag ook
		elif _bus != null and not _bus_is_er():
			_mis(WEG)
			return false
		return true
	if fase == Fase.BUS and not _bezorgd and not _bus_is_er():
		_mis(WEG)
		return false
	if draagt() > 0:
		if _spel.speler.zwemt:
			_mis("De doos is nat. %s is nu een spons" % meubel())
			return false
		if _wie[1] == "breekbaar":
			if _spel.speler.in_lucht and not _sprong:
				cijfer = maxi(1, cijfer - 2)
				_spel.geluid.emit("krak", _spel.speler.pos, 0.8)
				_spel.melding.emit("RINKEL! Dat klonk duur")
			_sprong = _spel.speler.in_lucht
	return _bezorgd


func _mis(waarom: String) -> void:
	_spel.missies._fout(waarom, waarom)


func stap_klaar(s: Dictionary) -> void:
	if s.has("laden"):
		_spel.geluid.emit("rommel", _spel.auto.pos, 0.9)
	if not s.has("rit"):
		return
	_bezorgd = false
	_zeg(_wie[4])
	_klant_tijd = 7.0
	_spel.melding.emit("%s: \"%s\"" % [_wie[0], _wie[4]])
	var fooi := maxi(0, cijfer - 6) * PER_PUNT + (BOUWLOON if _wie[1] == "bouw" else 0) + (_fooi(_spel.missies.tijd_over) if _wie[1] == "haast" else 0)
	_betaal(mini(LOON + ERBIJ * ritten, MEEST) + fooi, "%s geeft je een %d!" % [_wie[0], cijfer])
	_nieuwe_rit()


func _bij_klap(kracht: float) -> void:
	if bezig() and kracht > KNAL and _spel.missies.stap().has("naar_klant") and _spel.auto == _bus and not _spel.te_voet:
		cijfer = maxi(1, cijfer - 1)


func misser(waarom: String) -> bool:
	_ruim_op()
	return super(waarom)


func afgelopen() -> void:
	if klant and _klant_tijd == INF or _bezorgd:
		_ruim_op()
	fase = Fase.BUS
	_spel.speler.draagt = 0
	super()


func _ruim_op() -> void:
	_klant_weg()
	_bezorgd = false
	_sprong = false
	fase = Fase.BUS
	_spel.speler.draagt = 0
