class_name Frikandelzaak
extends RefCounted
## De Frikandellenroof (Spel.hondenles.zaak): driehonderd frikandellen van Frituur-Frans zijn gestolen. Met de Woef-o-matic
## op ben jij de speurhond (Hondenles met Les.ZAAK: die beweegt het dier en tekent het geurspoor). Drie keer: volg de vette
## lucht over de stoep, besnuffel de verdachten en grijp wie naar saus ruikt. Ondertussen koelen de frikandellen af.

enum Deel {SPOOR, RIJ, VLUCHT, PAUZE}

const WARM := 210.0                         ## zo lang blijven ze warm (s)
const PRIJS := 7500
const PRIJS_WEER := 3000
const LANG := 145.0                         ## lengte van een spoor (m)
const RUIK := 2.3                           ## zo dicht bij iemand kun je snuffelen
const HAP := 1.5
const RUIM := 0.75                          ## zo veel ruimte wil je naast je (m)
const POGINGEN := 10                        ## zoveel sporen bedenken, en dan het beste kiezen
const SNEL := 8.2                           ## van een rover
const MOE := 6.5
const ADEM := 7.0
const KWIJT := 50.0
const ROVERS := [
	{"naam": "Mayo Mees", "ruikt": "MAYONAISE! Heel veel mayonaise", "saus": Color(0.98, 0.95, 0.78), "shirt": Color(0.95, 0.9, 0.7), "kapsel": 3, "zeg": ["Glij maar lekker uit!", "Mayo voor iedereen!", "Ik heb ze alleen vastgehouden!"], "op": "Mayo Mees geeft honderd frikandellen terug. Er zit mayo op zijn sokken"},
	{"naam": "Curry Cor", "ruikt": "CURRYSAUS! Pittig spoor", "saus": Color(0.85, 0.3, 0.1), "shirt": Color(0.8, 0.3, 0.15), "kapsel": 2, "zeg": ["Te heet voor jou!", "Ze smeekten om curry!", "Wegwezen, Cor!"], "op": "Curry Cor geeft er honderd terug. Min een. Die zat al in zijn mond"},
	{"naam": "Uien Ursula", "ruikt": "UITJES! Je ogen gaan ervan tranen", "saus": Color(0.93, 0.9, 0.98), "shirt": Color(0.75, 0.55, 0.85), "kapsel": 1, "zeg": ["Huil maar, hondje!", "Speciaal is ook een recht!", "Nooit zonder uitjes!"], "op": "Uien Ursula geeft de laatste honderd terug. Iedereen huilt. Door de uitjes"}]
const ANDERS := ["zeep en goed gedrag", "drie soorten parfum", "vis. Van gisteren", "pepermunt en een leugentje", "oude kaas", "kat. Verdacht, maar geen saus", "natte krant", "wc-eend", "bloemen en benzine",
	"een hond. O wacht, dat ben jij", "pannenkoeken. Bijna goed!", "niets. Helemaal niets. Eng", "zweetvoeten, maat 46", "appeltaart van oma"]
const BEVEND := ["Brave hond! Brave hond?", "Ik heb niks gedaan!", "Hihi, dat kietelt!", "Niet aan mijn broek!", "Ik heb alleen een boterham bij me.", "Wat een natte neus!"]
const PRAAT := ["Mijn frikandellen! Driehonderd stuks! WEG!", "Ze worden koud! Hoor je me? KOUD!", "Een speurhond, daar heb ik wat aan.", "Zonder frikandel is het leven een broodje niks.", "Het waren er drie. Mayo, curry en uitjes. Speciaal dus."]

class Plas:
	var pos := Vector2.ZERO
	var hoogte := 0.0
	var kleur := Color.WHITE
	var tijd := 0.0

var baas: Baas
var deel := Deel.SPOOR
var ronde := 0                              ## welke rover (0..2)
var rij: Array[Voetganger] = []             ## de verdachten
var geroken: Array[bool] = []
var dader := 0                              ## nummer in de rij
var gepakt: Array[Voetganger] = []          ## zitten geboeid te wachten
var rover: Voetganger                       ## op de vlucht
var plassen: Array[Plas] = []
var dozen: Array[Plas] = []                 ## teruggevonden (ook een plek met een hoogte)
var tijd := 0.0                             ## in dit deel
var klok := 0.0
var keer := 0
var record := 0.0                           ## warmste frikandellen (0..1)
var _plannen := []                          ## sporen om uit te kiezen
var _half := {}                             ## de poging waar we nog aan rekenen
var _van := Vector2.ZERO                    ## het volgende spoor begint hier
var _lang := LANG
var _door := true                           ## na de pauze: naar de volgende rover (false = dezelfde opnieuw)
var _stil := 0.0                            ## zo lang kom je al niet verder op het spoor
var _nu := 0
var _kwijt := 0.0
var _plas := 0.0
var _roep := 0.0
var _vast := 0.0
var _oud := Vector2.INF
var _les: Hondenles:                        ## niet zelf bewaren: twee RefCounteds die elkaar vasthouden, gaan nooit weg
	get: return _spel.hondenles
var _spel: Spel
var _rng := RandomNumberGenerator.new()


func _init(spel: Spel) -> void:
	_spel = spel
	_rng.randomize()
	# Voor de ingang van City Platzak, waar geen auto's staan.
	var r := spel.gebouwen.bord_richting
	var sta := spel.gebouwen.bord_pos + r * 4.0
	baas = Baas.new(spel, sta, Color(0.95, 0.95, 0.92), PRAAT, [sta - r.orthogonal() * 5.0, r.angle()])


func bewaar() -> Dictionary:
	return {"keer": keer, "record": record}


func begin(d: Dictionary) -> void:
	keer = int(d.get("keer", 0))
	record = float(d.get("record", 0.0))


func bezig() -> bool:
	return _les.bezig() and _les.les == Hondenles.Les.ZAAK


func is_van(v: Voetganger) -> bool:
	return v == rover and v != null


func warmte() -> float:
	return clampf(1.0 - klok / (WARM - 15.0 * mini(keer, 4)), 0.0, 1.0)


func veilig() -> Vector3:
	return Vector3(baas.sta.x, baas.sta.y, _spel.terrein.hoogte(baas.sta))


# ---------------------------------------------------------------- begin en eind

func start() -> void:
	klok = 0.0
	ronde = 0
	dozen.clear()
	plassen.clear()
	# De Hobbelslak stopt voor een hond, en dan staat hij dwars over het spoor.
	if _spel.treintje.staat in [Treintje.Staat.RIJDT, Treintje.Staat.STATION] and not _spel.treintje.mee:
		_spel.treintje.aan_de_kant()
	_nieuw_spoor(baas.sta, LANG)
	_spel.melding.emit("Frans: \"Snuffel maar! Alles met een luchtje is verdacht.\"")


## Alles weg (Hondenles._klaar).
func wis() -> void:
	for v in rij:
		v.extra = ""
		if v.staat == Voetganger.Staat.WACHT:
			v.staat = Voetganger.Staat.LOOPT
	rij.clear()
	for v in gepakt:
		v.weg_ermee = true
	gepakt.clear()
	geroken.clear()
	if rover and rover.staat == Voetganger.Staat.BOEF:
		rover.weg_ermee = true
	rover = null
	plassen.clear()
	dozen.clear()


## Over de stoep, zoals een voetganger loopt. Meteen: alleen achter het zwarte beeld. Anders een poging per tik (PAUZE).
func _nieuw_spoor(van: Vector2, lang: float) -> void:
	_plannen.clear()
	_half.clear()
	while _plannen.size() < POGINGEN:
		_plan(van, lang, 1000000)
	_kies_spoor()


## Werk hoogstens zoveel microseconden aan een poging. Klaar: in _plannen als [klem, hoe ver van huis, spoor].
func _plan(van: Vector2, lang: float, mag: int) -> void:
	var eind := Time.get_ticks_usec() + mag
	if _half.is_empty():
		_half = _wandel(van, lang)
	var ruw: PackedVector2Array = _half.ruw
	var spoor: PackedVector2Array = _half.spoor
	while _half.i < ruw.size() and Time.get_ticks_usec() < eind:
		var p := _vrij(ruw[_half.i])               # een wolkje, niet in een muur
		_half.i += 1
		if spoor.is_empty() or spoor[-1].distance_to(p) > 0.6:
			if not spoor.is_empty() and (_krap(spoor[-1].lerp(p, 0.5)) or _krap(p)):
				_half.klem += 1
			spoor.append(p)
	_half.spoor = spoor
	if _half.i >= ruw.size():
		_plannen.append([_half.klem + (99 if spoor.size() < 20 else 0), _half.ver, spoor])
		_half = {}


## Loop een stuk over de stoep, zoals een voetganger.
func _wandel(van: Vector2, lang: float) -> Dictionary:
	var vg := _spel.voetgangers
	var g := Voetganger.new(_rng)
	g.pos = van
	vg.op_weg_bij(g, _spel.verkeer.banen.dichtstbij(van, Vector2.ZERO).weg)
	g.richting = 1 if _plannen.size() % 2 == 0 else -1
	var ruw := PackedVector2Array()
	var m := 0.0
	var rest := 0.0
	while m < lang and ruw.size() < 400:
		var a := g.pos
		g.pos = vg._stoep(g)
		vg._volgend_punt(g)
		var l := g.pos.distance_to(a)
		while rest < l:                            # om de STAP meter
			ruw.append(a.lerp(g.pos, rest / l))
			rest += Hondenles.STAP
		rest -= l
		m += maxf(l, 0.1)
	var d := g.pos.distance_to(van) - maxf(0.0, g.pos.distance_to(Terrein.STAD_MIDDEN) - 170.0) * 3.0
	if _spel.wegen.afstand_tot_weg(g.pos) < 1.5:
		d -= 60.0
	return {"ruw": ruw, "spoor": PackedVector2Array(), "i": 0, "klem": 0, "ver": d}


## Het verste spoor waar je ook echt langs kunt.
func _kies_spoor() -> void:
	_plannen.sort_custom(func(a, b): return a[0] < b[0] if a[0] != b[0] else a[1] > b[1])
	_les.zet_spoor(_plannen[0][2])
	_plannen.clear()
	deel = Deel.SPOOR
	tijd = 0.0


## p, opgeschoven tot hij nergens meer tegenaan staat (als dat lukt).
func _vrij(p: Vector2) -> Vector2:
	for i in 3:
		var duw := _spel._duw_speler(p, _spel.terrein.hoogte(p))
		if duw == Vector2.ZERO:
			break
		p += duw
	return p


## Is het hier te smal: aan twee kanten iets vlakbij (een auto strak tegen een muur)?
func _krap(p: Vector2) -> bool:
	var h := _spel.terrein.hoogte(p)
	var muur := _spel.gebouwen.botsing(p, RUIM, h) != Vector2.ZERO
	var boom := _spel.natuur.botsing(p, RUIM, h) != Vector2.ZERO
	if muur and boom:
		return true
	var autos := 0
	for a in _spel.wagenpark.rond(p, 8.0):
		if absf(h - a.hoogte) < 1.5 and Spel._van_auto_af(a, p).length() < RUIM:
			autos += 1
	return autos > 0 and (muur or boom or autos > 1)


## Hoeveel verdachten, en bij welk wolkje de rij begint: ze staan op het laatste stuk van het spoor (daar kun je langs).
func _hoeveel() -> int:
	return 3 + mini(ronde, 1)


func _rij_begin() -> int:
	return _les.spoor.size() - 1 - 2 * _hoeveel()


func _zet_rij() -> void:
	var vg := _spel.voetgangers
	rij.clear()
	geroken.clear()
	var n := _hoeveel()
	dader = _rng.randi() % n
	if dader == 0 and _rng.randf() < 0.6:          # niet te vaak meteen de eerste
		dader = n - 1
	for i in n:
		var v := Voetganger.new(_rng)
		var nr := _rij_begin() + 2 * (i + 1)
		var p := _les.spoor[nr]
		var voor := (p - _les.spoor[nr - 2]).normalized()
		v.hoogte = _spel.terrein.hoogte(p)
		v.pos = p + _spel._duw_speler(p, v.hoogte)
		v.grond = v.hoogte
		v.heeft_paraplu = false
		v.oplettend = 2.0
		v.hoek = (-voor).angle() + _rng.randf_range(-0.5, 0.5)
		v.staat = Voetganger.Staat.WACHT
		if i == dader:
			v.naam = ROVERS[ronde].naam
			v.kapsel = ROVERS[ronde].kapsel
			v.shirt = ROVERS[ronde].shirt
		vg.op_weg_bij(v, _spel.verkeer.banen.dichtstbij(v.pos, Vector2.ZERO).weg)
		vg.mensen.push_front(v)
		rij.append(v)
		geroken.append(false)
	rij[0].zeg("Is dat een politiehond?")


func _bij() -> int:
	var beste := -1
	var d := RUIK
	if deel == Deel.RIJ:
		for i in rij.size():
			var q := rij[i].pos.distance_to(_spel.speler.pos)
			if not geroken[i] and q < d:
				d = q
				beste = i
	return beste


func _gewonnen() -> void:
	keer += 1
	var w := warmte()
	record = maxf(record, w)
	_les.klaar_met_zaak()
	_spel.geluid.emit("fanfare", _spel.speler.pos, 0.8)
	_spel.missies.uitslag.emit("ALLE FRIKANDELLEN TERUG!", "%s redt de snackbar. Ze zijn nog %d%% warm" % [_les.naam(), roundi(w * 100.0)], true)
	_spel.verdien(PRIJS if keer == 1 else PRIJS_WEER, "van Frituur-Frans")
	_spel.melding.emit("Frans: \"Driehonderd! Nou ja, 298. %s heeft vast geholpen met tellen.\"" % _les.naam())
	if keer == 1:
		_spel.meubels.dozen.append("speciaal")
		_spel.melding.emit("Je krijgt een GOUDEN SPECIAAL! Hij zit in een doos voor in je huis")


# ---------------------------------------------------------------- de knop E

func doe() -> void:
	var i := _bij()
	if i < 0:
		_les.snuffel(1.1)
		return
	_les.snuffel(0.7)
	geroken[i] = true
	var v := rij[i]
	v.hoek = (_spel.speler.pos - v.pos).angle()
	if i != dader:
		v.zeg(BEVEND[_rng.randi() % BEVEND.size()])
		v.staat = Voetganger.Staat.LOOPT           # onschuldig: loopt door, en staat dan niet meer in de weg
		_spel.melding.emit("Snuf... Ruikt naar %s" % ANDERS[_rng.randi() % ANDERS.size()], true)
		return
	_spel.melding.emit("Snuf... %s! Grijp %s!" % [ROVERS[ronde].ruikt, ROVERS[ronde].naam], true)
	_spel.geluid.emit("woef", _spel.speler.pos, 1.0)
	rover = v
	rover.staat = Voetganger.Staat.BOEF
	rover.extra = "masker"
	rover.zeg("O o.")
	_ga_weg()
	_les.verblind(1.5)                             # eerst een klodder in je snoet
	_mors(_spel.speler.pos)
	deel = Deel.VLUCHT
	tijd = 0.0
	_kwijt = 0.0
	_plas = 3.0
	_roep = 2.0
	_vast = 0.0
	for k in rij.size():
		if k != dader:
			rij[k].staat = Voetganger.Staat.LOOPT
			rij[k].zeg(["Zie je wel!", "Ik wist het!", "Die rook al raar."][k % 3])


func hint() -> String:
	match deel:
		Deel.SPOOR:
			return "E = snuffelen"
		Deel.RIJ:
			return "E = deze verdachte besnuffelen" if _bij() >= 0 else "Ga dicht bij een verdachte staan"
		Deel.VLUCHT:
			return "Rennen! Pas op voor de saus"
	return "Goed zo!" if _door else "Snuf... waar is hij heen?"


func tekst() -> String:
	var w := "%d van de 300   %d%% warm" % [gepakt.size() * 100, roundi(warmte() * 100.0)]
	match deel:
		Deel.SPOOR:
			return "Volg de lucht   " + w
		Deel.RIJ:
			return "Wie ruikt naar saus?   " + w
		Deel.VLUCHT:
			return "Grijp %s!   %s" % [ROVERS[ronde].naam, w]
	return w


func balk() -> Array:
	var w := warmte()
	return [w, Color(0.35, 0.6, 1.0).lerp(Color(1.0, 0.45, 0.1), w), "Warm"]


# ---------------------------------------------------------------- elke tik

func tik(dt: float) -> void:
	tijd += dt
	klok += dt
	if warmte() <= 0.0:
		_les.klaar_met_zaak()
		_spel.geluid.emit("toet", _spel.speler.pos, 0.8)
		_spel.missies.uitslag.emit("KOUD!", "Frans: \"Koude frikandellen... Die neemt zelfs een meeuw niet mee.\"", false)
		return
	match deel:
		Deel.SPOOR:
			_les.neus(dt)
			_help_verder(dt)
			if rij.is_empty() and _les.nu > _rij_begin() - 15:
				_zet_rij()
			if _les.nu >= _rij_begin():
				deel = Deel.RIJ
				tijd = 0.0
				_spel.melding.emit("Hier houdt het spoor op. Een van hen ruikt naar saus!", true)
		Deel.RIJ:
			_les.ruikt = 0.0
		Deel.VLUCHT:
			_jaag(dt)
		Deel.PAUZE:
			if _door and ronde == ROVERS.size() - 1:
				if tijd > 2.2:
					_gewonnen()
			elif _plannen.size() < POGINGEN:
				_plan(_van, _lang, 2500)
			elif tijd > 2.2:
				if _door:
					ronde += 1
					_spel.melding.emit("De volgende lucht! Daarheen!", true)
				rij.clear()
				geroken.clear()
				_kies_spoor()
	_hou_rij_vast()
	_tik_plassen(dt)


## Staat er een bus dwars op het spoor? Dan ruik je eroverheen: na een tijdje telt een wolkje verderop ook.
func _help_verder(dt: float) -> void:
	_stil = _stil + dt if _les.nu == _nu else 0.0
	_nu = _les.nu
	if _stil < 6.0:
		return
	for i in range(mini(_nu + 6, _les.spoor.size() - 1), _nu, -1):
		if _les.spoor[i].distance_to(_spel.speler.pos) < 8.0:
			_les.nu = i
			_stil = 3.0
			return


## Verdachten lopen niet weg, ook niet als ze opzij sprongen voor een auto.
func _hou_rij_vast() -> void:
	var vg := _spel.voetgangers
	for v: Voetganger in rij + gepakt:
		var i := rij.find(v)
		if v.geboeid or i >= 0 and not geroken[i] and deel in [Deel.SPOOR, Deel.RIJ]:
			if not vg.mensen.has(v) and not v.weg_ermee and not v.geboeid:
				vg.mensen.push_front(v)
			if v.staat in [Voetganger.Staat.LOOPT, Voetganger.Staat.BOOS]:
				v.staat = Voetganger.Staat.WACHT


func _mors(p: Vector2) -> void:
	var q := Plas.new()
	q.pos = p
	q.hoogte = _spel.grond_onder(p, _spel.terrein.hoogte(p) + 0.5)
	q.kleur = ROVERS[ronde].saus
	plassen.append(q)
	_spel.geluid.emit("slurp", p, 0.8)


func _tik_plassen(dt: float) -> void:
	for i in range(plassen.size() - 1, -1, -1):
		var q := plassen[i]
		q.tijd += dt
		if q.tijd > 14.0:
			plassen.remove_at(i)
		elif q.tijd > 1.8 and not _spel.speler.in_lucht and q.pos.distance_to(_spel.speler.pos) < 1.1:
			plassen.remove_at(i)
			_les.verblind(0.8)
			_spel.geluid.emit("boing", _spel.speler.pos, 0.7)
			_spel.melding.emit("Uitgegleden! Lekker is het wel", true)


func _jaag(dt: float) -> void:
	_roep -= dt
	_plas -= dt
	var vg := _spel.voetgangers
	if not vg.mensen.has(rover):
		_ontsnapt()
		return
	if rover.staat in [Voetganger.Staat.LOOPT, Voetganger.Staat.BOOS]:
		rover.staat = Voetganger.Staat.BOEF
		rover.licht = -1
	var weg := rover.pos - _spel.speler.pos
	_kwijt = _kwijt + dt if weg.length() > KWIJT else 0.0
	if _kwijt > 3.0 or tijd > 30.0:                # of hij rent al een hele tijd rondjes
		_ontsnapt()
		return
	if _roep <= 0.0:
		_roep = 3.6
		rover.zeg(ROVERS[ronde].zeg[_rng.randi() % 3])
	if _plas <= 0.0 and weg.length() < 20.0:
		_plas = 3.2
		_mors(rover.pos)
	if tijd > 1.5 and weg.length() < HAP and absf(rover.hoogte - _spel.speler.hoogte) < 1.5:
		_hap()


func _hap() -> void:
	var v := rover
	v.staat = Voetganger.Staat.WACHT
	v.geboeid = true
	gepakt.append(v)
	v.zeg("AU! MIJN BROEK!")
	rover = null
	_spel.geluid.emit("krak", v.pos, 1.0)
	_spel.geluid.emit("hap", v.pos, 0.9)
	_spel.melding.emit("HAP! %s" % ROVERS[ronde].op, true)
	var d := Plas.new()
	d.pos = v.pos + v.vooruit().orthogonal() * 0.9
	d.pos += _spel._duw_speler(d.pos, v.hoogte)
	d.hoogte = v.hoogte
	dozen.append(d)
	_pauze(LANG, true)


## Even niets, en ondertussen het volgende spoor uitrekenen.
func _pauze(lang: float, door: bool) -> void:
	deel = Deel.PAUZE
	tijd = 0.0
	_van = _spel.speler.pos
	_lang = lang
	_door = door
	_plannen.clear()
	_half.clear()


func _ontsnapt() -> void:
	if rover:
		rover.weg_ermee = true
	rover = null
	_spel.melding.emit("%s is weg! Zoek het spoor opnieuw" % ROVERS[ronde].naam, true)
	_pauze(60.0, false)


## Van jou vandaan over de stoep.
func _ga_weg() -> void:
	var hier := rover.punt
	var n := _spel.wegen.wegen[rover.weg].punten.size()
	var ver := -INF
	var beste := hier
	for r: int in [1, -1]:
		rover.punt = clampi(hier + r * 4, 0, n - 1)
		var d := _spel.voetgangers._stoep(rover).distance_to(_spel.speler.pos)
		if rover.punt != hier and d > ver:
			ver = d
			beste = rover.punt
			rover.richting = r
	rover.punt = beste


## Vanuit Voetgangers: een stukje rennen.
func ren(dt: float) -> void:
	var v := rover
	var vg := _spel.voetgangers
	v.ren_snelheid = SNEL if tijd < ADEM else MOE
	var doel := vg._stoep(v)
	if v.pos.distance_squared_to(doel) < 3.0:
		vg._volgend_punt(v)
		v.licht = -1
		doel = vg._stoep(v)
	_vast = _vast + dt if _oud != Vector2.INF and v.pos.distance_to(_oud) < 1.0 * dt else maxf(0.0, _vast - dt)
	_oud = v.pos
	if _vast > 2.0:
		_vast = 0.0
		v.richting = -v.richting
		vg._volgend_punt(v)
	vg._ren_achter(v, doel - v.pos, dt)
