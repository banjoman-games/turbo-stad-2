class_name Dierendienst
extends Werkdienst
## De dierendienst: begin bij Oppasser Zoë bij de poort van de dierentuin (O op de kaart). Er is steeds een dier ontsnapt:
## vang het te voet en breng het terug. Een rit = een dier. Vier soorten gedrag (`DIEREN`):
## glad = glipt twee keer uit je armen, snel = rent hard maar wordt moe, volgt = te zwaar om te dragen, maar loopt achter je aan,
## jaagt = rent achter JOU aan (en likt). Het dier is een `Dieren.Dier` met `blok` = true: wij bewegen het zelf.

const LOON := 3500
const ERBIJ := 600
const MEEST := 11000
const PAK := 1.5                     ## zo dichtbij is gepakt (m)
const SCHRIKT := 15.0
const VOLGT := 45.0                  ## verder weg kan hij je niet meer zien
const THUIS := 11.0                  ## zo dicht bij de poort is terug
const ADEM := 6.0                    ## zo lang kan een snel dier hard rennen (s)
const PRAAT := ["Heb jij toevallig een pinguïn gezien? Zwart-wit, zo groot?", "Alle hekken zijn op slot! Nou ja, bijna alle.", "Ik telde vanochtend vier apen. Nu tel ik drie apen en een briefje.", "De leeuw doet niks. Hij likt alleen."]
## [naam, soort, gedrag, maat, waar hij mee bezig is, wat je leest als je hem hebt, wat Zoë zegt]
const DIEREN := [
	["Piet Pinguïn", Dieren.Soort.PINGUIN, "glad", 1.1, "zoekt een winkel met ijs", "Hebbes! Hij ruikt naar vis. Jij nu ook", "Piet! Je hebt je pak vies gemaakt!"],
	["Aap Abel", Dieren.Soort.AAP, "snel", 1.0, "geeft rijles aan voetgangers", "Gevangen! Hij heeft al vier portemonnees en een toeter", "Geef die toeter terug, Abel. NU."],
	["Olifantje Olaf", Dieren.Soort.OLIFANT, "volgt", 0.5, "drinkt alle plassen leeg", "Olaf pakt je hand. Met zijn neus", "Olaf! Niet weer de brandweer nadoen!"],
	["Leeuw Lodewijk", Dieren.Soort.LEEUW, "jaagt", 0.95, "wil met iemand spelen", "Hij vindt je LEUK! Rennen maar, naar de dierentuin!", "Zie je wel? Hij likt alleen."],
	["Pinguïn Petra", Dieren.Soort.PINGUIN, "glad", 1.0, "staat in de rij voor de bus", "Hebbes! Ze had al een kaartje gekocht", "Petra wil naar het strand. Elke. Dag."],
	["Gekke Gijs", Dieren.Soort.AAP, "snel", 0.85, "gooit bananen naar taxi's", "Gevangen! Hij klapt voor zichzelf", "Dat is geen aap, dat is een... o jawel."],
	["Kleine Fientje", Dieren.Soort.OLIFANT, "volgt", 0.42, "verstopt zich achter een paaltje", "Fientje loopt mee. Heel stiekem, denkt ze", "Ik had haar nog niet eens gemist. Zo goed verstopt ze zich!"],
	["Schaap Sjonnie", Dieren.Soort.SCHAAP, "snel", 1.0, "zegt dat hij een leeuw is", "Gevangen! \"Bèèèrul\", zegt Sjonnie", "Sjonnie woont hier niet eens. Laat maar staan."],
	["Leeuwin Loes", Dieren.Soort.LEEUW, "jaagt", 0.85, "zoekt iemand om te likken", "Ze heeft jou gekozen! Rennen, naar de poort!", "Je haar zit leuk. Zo... nat."],
	["Ploeter Pim", Dieren.Soort.PINGUIN, "glad", 0.9, "glijdt op zijn buik door de straat", "Hebbes! Je jas is nu een zwembad", "Pim, jij krijgt een belletje om."]]

var baas: Baas
var dier: Dieren.Dier                ## het ontsnapte dier, of null
var wie := []                        ## de regel uit DIEREN
var heeft := false                   ## gevangen (in je armen), of hij loopt achter je aan
var _glips := 0
var _glij := 0.0
var _adem := ADEM
var _moe := 0.0
var _rust := 0.0
var _kant := 0.0                     ## die kant glijdt of vlucht hij op
var _om := 0.0                       ## zo lang loopt hij ergens omheen
var _om_kant := 1.0
var _vast := 0.0
var _teller := 0
var _gezegd := 0.0
var _begin := Vector2.ZERO
var _sporen: Array[Vector2] = []     ## waar jij liep: een dier dat je volgt, stapt in jouw voetsporen


func _init(spel: Spel) -> void:
	super(spel)
	var p := Dierentuin.plek(Vector2(3.4, 28.5))
	baas = Baas.new(spel, p, Color(0.35, 0.55, 0.25), PRAAT, [p, Dierentuin.HOEK - PI * 0.5])
	baas.sta = p


static func poort() -> Vector2:
	return Dierentuin.plek(Dierentuin.POORT_IN)


func begin() -> void:
	if _spel.missies.actief:
		_spel.melding.emit("Zoë: \"Maak eerst af waar je mee bezig bent!\"")
		return
	_ruim()
	_start("dierendienst", "Dierendienst", "Oppasser Zoë", "Vang de ontsnapte dieren en breng ze terug. Bij drie missers is je dienst voorbij.",
		{"tekst": "Zoë zoekt haar lijstje", "klaar": "Zoë: \"Rustig aan doen, anders schrikken ze. En niet laten vallen!\""})


func _telling() -> String:
	return "%d %s teruggebracht" % [ritten, "dier" if ritten == 1 else "dieren"]


## Een plek naast de weg, zo ver van de poort.
func _zoek(van: float, tot: float) -> Vector2:
	var banen := _spel.verkeer.plekken
	var beste := Dierentuin.plek(Vector2(60, 47))
	for poging in 400:
		var q: Vector2 = banen[_rng.randi() % banen.size()][2]
		var d := q.distance_to(poort())
		if d < van or d > tot or q.distance_to(_laatste) < 60.0:
			continue
		var p := MissiesNood._stoepen(_spel.missies, [q])[0]
		var h := _spel.terrein.bereken(p.x, p.y)
		if h > 1.0 and not Dierentuin.op_terrein(p, 6.0) and _spel.wegen.afstand_tot_weg(p) > 0.5 and _spel._duw_speler(p, h) == Vector2.ZERO:
			beste = p
			break
	_laatste = beste
	return beste


func _nieuwe_rit() -> void:
	_ruim()
	wie = _volgende(DIEREN)
	var lopend: bool = wie[2] in ["volgt", "jaagt"]
	var p := _zoek(75.0, 170.0) if lopend else _zoek(120.0, 260.0 + minf(ritten * 30.0, 240.0))
	_begin = p
	dier = _spel.dieren.maak(wie[1], p)
	dier.vast = true
	dier.blok = true
	dier.maat = wie[3]
	_spel.dieren.lijst.append(dier)
	_glips = 2 if wie[2] == "glad" else 1 if wie[2] == "snel" else 0
	_adem = ADEM
	_moe = 0.0
	_glij = 0.0
	_rust = 0.0
	_om = 0.0
	_vast = 0.0
	_sporen.clear()
	heeft = false
	var ms := _spel.missies
	var kop := "Dier %d: " % (ritten + 1)
	var streng := maxf(0.65, 1.0 - ritten * 0.03)
	missie.stappen.append_array([
		{"tekst": kop + "%s %s. Vangen! (te voet)" % [wie[0], wie[4]] if not lopend else kop + "%s %s. Loop ernaartoe" % [wie[0], wie[4]], "haal": true,
			"tijd": (ms._reistijd([_spel.speler_pos(), p], 7.0, 75.0)) * streng, "op": "%s was sneller, en belt zelf een taxi" % wie[0], "klaar": wie[5]},
		{"tekst": kop + ("breng %s naar de poort. Niet te snel, anders ben je je maatje kwijt" if lopend else "breng %s terug naar de poort") % wie[0], "breng": true, "rit": true,
			"tijd": ((p.distance_to(poort()) * 1.6 / 2.2 + 60.0) if lopend else ms._reistijd([p, poort()], 7.0, 60.0)) * streng, "op": "Te laat! %s is weer weg" % wie[0]}])


func wijs(s: Dictionary) -> Vector2:
	if dier and (s.has("haal") or s.has("breng") and dier.pos.distance_to(_spel.speler_pos()) > VOLGT):
		return dier.pos
	return poort() if s.has("breng") else Vector2.INF


func hint() -> String:
	if dier and not heeft and not _spel.te_voet and dier.pos.distance_to(_spel.speler_pos()) < 22.0:
		return "Stap uit om te vangen   (E)"
	return ""


func mag_door(s: Dictionary, _dt: float) -> bool:
	if s.has("haal"):
		return heeft
	if s.has("breng"):
		var p := _spel.speler_pos()
		var laag := not _spel.reist() and (_spel.te_voet or not _spel.auto.in_lucht)
		return laag and p.distance_to(poort()) < THUIS and (_draagbaar() or dier.pos.distance_to(poort()) < THUIS + 7.0)
	return true


func stap_klaar(s: Dictionary) -> void:
	if not s.has("rit"):
		return
	_spel.geluid.emit(Dieren.GEGEVENS[wie[1]].geluid, _spel.speler_pos(), 0.9)
	var loon := mini(LOON + ERBIJ * ritten, MEEST) + _fooi(minf(_spel.missies.tijd_over, 60.0))
	_betaal(loon, "Zoë: \"%s\"" % wie[6])
	_nieuwe_rit()


func misser(waarom: String) -> bool:
	_ruim()
	return super(waarom)


func afgelopen() -> void:
	_ruim()
	super()


func _ruim() -> void:
	if dier:
		_spel.dieren.lijst.erase(dier)
		if heeft and _draagbaar():
			_spel.speler.draagt = 0
	dier = null
	heeft = false


func _draagbaar() -> bool:
	return wie[2] in ["glad", "snel"]


# ---------------------------------------------------------------- het dier (elke tik vanuit Spel)

func tik(dt: float) -> void:
	baas.tik(dt, bezig())
	if dier == null:
		return
	if not bezig():                                # geladen of iets anders begonnen
		_ruim()
		return
	if not _spel.dieren.lijst.has(dier):           # Dieren is opnieuw begonnen
		_spel.dieren.lijst.append(dier)
	_teller += 1
	_gezegd -= dt
	if heeft and _draagbaar():
		_draag()
		return
	if dier.staat == Dieren.Staat.ROL:             # omver gereden: hij staat zo weer op
		return
	var naar := _spel.speler_pos() - dier.pos
	var ver := naar.length()
	if ver > 160.0:
		dier.snelheid = 0.0
		return
	var te_pakken := _spel.te_voet and not _spel.reist() and ver < PAK and absf(_spel.speler.hoogte - dier.hoogte) < 1.6
	if _draagbaar():
		_vlucht(naar, ver, dt)
		if te_pakken and _glij <= 0.0:
			_grijp(naar)
	else:
		_volg(naar, ver, dt)


func _grijp(naar: Vector2) -> void:
	if _glips > 0:
		_glips -= 1
		_glij = 1.1
		_kant = (-naar).angle() + _rng.randf_range(-0.7, 0.7)
		_adem = maxf(_adem, 2.5)
		_moe = 0.0
		_spel.geluid.emit("boing", dier.pos, 0.5)
		_spel.melding.emit("FLOEP! Hij glipt uit je handen" if wie[2] == "glad" else "Mis! Je hebt alleen een plukje haar")
		return
	heeft = true
	_spel.geluid.emit(Dieren.GEGEVENS[wie[1]].geluid, dier.pos, 0.9)
	_draag()


## In je armen, of op het dak van de auto.
func _draag() -> void:
	var s := _spel.speler
	dier.snelheid = 0.0
	if _spel.te_voet:
		s.draagt = 1
		dier.pos = s.pos + Vector2.from_angle(s.hoek) * 0.42
		dier.hoogte = s.hoogte + 0.85
		dier.hoek = s.hoek + PI * 0.5
	else:
		var a := _spel.auto
		dier.pos = a.pos - a.vooruit() * 0.3
		dier.hoogte = a.hoogte + (2.9 if a.soort in [Auto.Soort.BUS, Auto.Soort.BRANDWEER, Auto.Soort.VUILNIS] else 0.8 if a.tweewieler or a.open else 1.45)
		dier.hoek = a.hoek + (sin(_teller * 0.05) * 0.3)
	dier.grond = dier.hoogte


func _vlucht(naar: Vector2, ver: float, dt: float) -> void:
	if _glij > 0.0:                                # op zijn buik ervandoor
		_glij -= dt
		_beweeg(_kant, 7.5, dt, true)
		return
	if ver > SCHRIKT + (5.0 if dier.snelheid > 0.5 else 0.0):
		_adem = minf(ADEM, _adem + dt * 0.5)
		_beweeg(dier.hoek, 0.0, dt)
		return
	var v := 3.7
	if wie[2] == "snel":
		if _moe > 0.0:
			_moe -= dt
			v = 2.2
			if _moe <= 0.0:
				_adem = ADEM * 0.6
		else:
			_adem -= dt
			v = _spel.speler.ren_snelheid * 0.97
			if _adem <= 0.0:
				_moe = 5.0
				dier.roep = "Pff... pff..."
				dier.roep_tijd = 2.0
	# Weg van jou, maar niet eindeloos ver van waar hij begon.
	var weg := -naar.normalized()
	var terug := _begin - dier.pos
	if terug.length() > 45.0:
		weg = (weg + terug.normalized() * 1.1).normalized()
		if weg.dot(-naar.normalized()) < -0.2:     # hij schiet opzij langs je heen
			weg = naar.orthogonal().normalized() * signf(naar.orthogonal().dot(terug) + 0.01)
	_beweeg(weg.angle(), v, dt)


func _volg(naar: Vector2, ver: float, dt: float) -> void:
	if not heeft:
		_beweeg(naar.angle(), 0.0, dt)
		if ver < 6.0:
			heeft = true
			_spel.geluid.emit(Dieren.GEGEVENS[wie[1]].geluid, dier.pos, 1.0)
		return
	if ver > VOLGT:
		_beweeg(naar.angle(), 0.0, dt)
		if _gezegd <= 0.0:
			_gezegd = 12.0
			_spel.melding.emit("%s kan je niet bijhouden. Ga even terug!" % wie[0])
		return
	_rust -= dt
	var kant := _spoor(ver)
	if wie[2] == "jaagt":
		if _rust <= 0.0 and _spel.te_voet and ver < 1.5:
			_rust = 5.0
			_spel.geluid.emit("brul", dier.pos, 0.5)
			_spel.melding.emit("LIIIIK! Je hele gezicht is nat")
			dier.roep = "♥"
			dier.roep_tijd = 2.0
		_beweeg(kant, 0.0 if _rust > 2.0 or ver < 1.3 else minf(6.0, 2.0 + ver * 0.6), dt)
	else:
		_beweeg(kant, 0.0 if ver < 3.0 else clampf(ver * 0.8, 1.2, 5.6), dt)


## Die kant op: dichtbij recht op je af, verder weg langs de weg die jij nam.
func _spoor(ver: float) -> float:
	var p := _spel.speler_pos()
	if _sporen.is_empty() or _sporen[-1].distance_to(p) > 1.2:
		_sporen.append(p)
	if ver < 4.0:
		_sporen.clear()
		return (p - dier.pos).angle()
	# Het verste voetspoor dat vlakbij is, telt; alles daarvoor is al gedaan.
	for i in range(_sporen.size() - 1, -1, -1):
		if _sporen[i].distance_to(dier.pos) < 1.4:
			_sporen = _sporen.slice(i + 1)
			break
	return ((_sporen[0] if not _sporen.is_empty() else p) - dier.pos).angle()


## Een stukje lopen; botst hij ergens tegenaan, dan loopt hij eromheen.
func _beweeg(hoek: float, v: float, dt: float, meteen := false) -> void:
	var d := dier
	d.snelheid = v if meteen else move_toward(d.snelheid, v, dt * 12.0)
	if _om > 0.0:
		_om -= dt
		hoek += _om_kant * 1.4
	if v > 0.0:
		d.hoek = rotate_toward(d.hoek, hoek, dt * 8.0)
	if d.snelheid > 0.0:
		var oud := d.pos
		var stap := Vector2.from_angle(d.hoek) * d.snelheid * dt
		d.pos += stap
		d.stap += d.snelheid * dt
		if _teller % 2 == 0:
			var h := _spel.terrein.hoogte(d.pos)
			if h < 0.3:                            # geen zee in
				d.pos = oud - stap * 3.0
				_kies_om()
			else:
				var duw := _spel._duw_speler(d.pos, h)
				d.pos += duw
				d.grond = h
				_vast = _vast + dt * 2.0 if duw.length() > d.snelheid * dt * 0.7 else maxf(0.0, _vast - dt)
				if _vast > 0.25:
					_kies_om()
	d.hoogte = lerpf(d.hoogte, d.grond, minf(1.0, dt * 12.0))


func _kies_om() -> void:
	_vast = 0.0
	if _om <= 0.0:
		_om_kant = -_om_kant
	_om = 0.9
