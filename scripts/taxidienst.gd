class_name Taxidienst
extends Werkdienst
## De taxidienst: begin bij Taxi Toon (X op de kaart). Een passagier staat te zwaaien; stop ernaast, dan stapt hij in.
## Iedereen heeft een gekke wens (`PASSAGIERS`). Aan het eind krijg je een cijfer: elke harde klap kost een punt.

const LOON := 3000
const ERBIJ := 800
const MEEST := 11000
const PER_PUNT := 500                ## fooi per punt boven de 6
const TEMPO := 6.5                   ## m/s waarmee je het moet kunnen halen
const SNELLER := 0.3
const SNELST := 11.0
const STOP_VER := 13.0               ## zo dichtbij moet je stoppen (m)
const KNAL := 4.0                    ## m/s: vanaf hier voelt je passagier het
const PRAAT := ["Taxi nodig? O nee, chauffeur nodig!", "Mijn rug zegt nee, jouw rug zegt ja!", "Ik heb hier de raarste klanten.", "Eerste regel: niet omkijken."]
## [naam, wens, wat er in beeld staat, wat hij onderweg zegt, wat hij bij het uitstappen zegt]
const PASSAGIERS := [
	["Bruidegom Bart", "haast", "trouwt over een paar minuten. Snel!", "\"Heb jij toevallig twee ringen bij je?\"", "Ja, ik wil! Eh... uitstappen!"],
	["Bakker Bella", "taart", "heeft een taart van zes lagen op schoot", "\"Niet remmen. Niet sturen. Niet ademen.\"", "Nog vijf lagen! Ik had trek."],
	["Detective Doris", "volg", "roept: VOLG DIE AUTO!", "\"Dit wilde ik altijd al eens roepen!\"", "Verkeerde auto. Dank u!"],
	["Oma Raket", "hard", "wil weten hoe hard dit ding gaat", "\"Harder! Mijn gebit zit nog vast!\"", "Joehoe! Morgen weer?"],
	["Toerist Tobias", "toer", "wil alles op de foto", "\"Kijk, een lantaarnpaal! Wat typisch!\"", "Ik had de dop er nog op..."],
	["Zanger Zeno", "haast", "moet over een paar minuten het podium op", "\"LALALAAA! Stoor ik?\"", "Bedankt! Lalala-later!"],
	["Meneer Van Glas", "taart", "reist met een volle vissenkom", "\"Blub. Dat zei de vis, niet ik.\"", "Goudje is er nog! Een beetje draaierig."],
	["Postbode Piet", "volg", "gooide een brief in de verkeerde auto", "\"En het was nog wel een liefdesbrief!\"", "Laat maar, ik schrijf wel een nieuwe."],
	["Astronaut Arie", "hard", "oefent alvast voor de maan", "\"Vijf, vier, drie... waar zit de raketknop?\"", "Houston, we zijn er!"],
	["Graaf Flauwekul", "toer", "inspecteert zijn stad", "\"Dat is van mij. En dat. En dat ook.\"", "Stuur de rekening naar mijn kasteel."]]

var baas: Baas
var passagier: Voetganger            ## staat te zwaaien of stapt in, anders null
var aan_boord := false
var cijfer := 10
var _wie: Array
var _uiterlijk := []                 ## shirt, broek_nr, haar_nr, huid_nr: hij stapt er net zo uit
var _onderweg := -1.0                ## tot hij iets zegt
var _stond := Vector2.ZERO


func _init(spel: Spel) -> void:
	super(spel)
	baas = Baas.new(spel, Vector2(700, 840), Wagenpark.TAXI_GEEL, PRAAT)
	spel.gebotst.connect(_bij_klap)


func begin() -> void:
	if _spel.missies.actief:
		_spel.melding.emit("Taxi Toon: \"Maak eerst af waar je mee bezig bent!\"")
		return
	passagier = null
	aan_boord = false
	_start("taxidienst", "Taxidienst", "Taxi Toon", "Breng gekke passagiers weg. Bij drie missers is je dienst voorbij.",
		{"tekst": "Stap in de taxi van Toon", "soort": Auto.Soort.TAXI, "wijs": baas.plek[0], "klaar": "\"Niet omkijken! Stoppen kan met je telefoon.\"",
		"klaarzet": {"soort": Auto.Soort.TAXI, "kleur": Wagenpark.TAXI_GEEL, "plek": baas.plek[0], "hoek": baas.plek[1]}})


func _telling() -> String:
	return "%d %s weggebracht" % [ritten, "passagier" if ritten == 1 else "passagiers"]


func _nieuwe_rit() -> void:
	var ms := _spel.missies
	var soort := Auto.Soort.TAXI
	var vanaf: Vector2 = ms._op_straat(baas.plek[0]) if _spel.te_voet else _spel.auto.pos
	_wie = _volgende(PASSAGIERS)
	_uiterlijk = []
	cijfer = 10
	var p := _zoek_plek(vanaf)
	var bij := _zoek_plek(p)
	var doel := ms._op_straat(bij)
	var tempo := minf(TEMPO + SNELLER * ritten, SNELST)
	var kop := "Rit %d: " % (ritten + 1)
	missie.stappen.append({"tekst": kop + "haal %s op. Stop ernaast!" % _wie[0], "doel": p, "straal": 5.0, "soort": soort, "passagier": true, "begin": true,
		"tijd": ms._reistijd([vanaf, p], tempo, 30.0), "op": "%s is op een step gesprongen" % _wie[0]})
	var laatste := {"tekst": kop + "%s %s" % [_wie[0], _wie[2]], "doel": doel, "stop": true, "straal": 9.0, "soort": soort, "voorzichtig": 6,
		"kapot": "%s stapt uit: \"Ik ga wel lopen!\"" % _wie[0], "tijd": ms._reistijd([p, bij], tempo, 45.0), "op": "%s is in slaap gevallen. Te laat!" % _wie[0], "rit": true}
	match _wie[1]:
		"haast":
			laatste.tijd = ms._reistijd([p, bij], tempo + 2.0, 20.0)
		"taart":
			laatste.voorzichtig = 2
			laatste.kapot = "FLATS! Nu zit alles op de achterbank"
		"hard":
			missie.stappen.append({"tekst": kop + "%s %s. Rijd 100 km/u!" % [_wie[0], _wie[2]], "snelheid": 100.0, "soort": soort, "tijd": 60.0,
				"op": "%s vindt het saai en stapt uit" % _wie[0], "klaar": "JIEHAAA! Nu naar huis"})
			laatste.tekst = kop + "breng %s naar huis" % _wie[0]
		"volg":
			missie.stappen.append({"tekst": kop + "%s %s" % [_wie[0], _wie[2]], "soort": soort, "volg": 12.0, "volg_max": 45.0, "volg_kwijt": 20.0, "tijd": 90.0,
				"wagen": {"soort": Auto.Soort.GEWOON, "kleur": Color.from_hsv(_rng.randf(), 0.75, 0.85), "bij": MissiesBoef._verderop(ms, ms._op_straat(p), 35.0), "tempo": 1.05},
				"op": "Hij is weg! %s stapt teleurgesteld uit" % _wie[0], "klaar": "Hm. Toch de verkeerde auto..."})
			laatste.tekst = kop + "breng %s dan maar naar huis" % _wie[0]
		"toer":
			var langs := _bezienswaardig(p)
			missie.stappen.append({"tekst": kop + "%s %s. Rijd erlangs!" % [_wie[0], _wie[2]], "doelen": langs, "straal": 14.0, "soort": soort,
				"tijd": MissiesStad._rondje_tijd(ms, p, langs, tempo, 20.0), "op": "Het is al donker op de foto. %s stapt uit" % _wie[0], "klaar": "KLIK! Allemaal wazig. Prachtig!"})
			laatste.tekst = kop + "breng %s naar het hotel" % _wie[0]
			laatste.tijd = ms._reistijd([langs[1], doel], tempo, 45.0)
	missie.stappen.append(laatste)


## Twee bekende gebouwen, het dichtst bij waar hij instapt.
func _bezienswaardig(p: Vector2) -> Array[Vector2]:
	var alles: Array[Vector2] = [Kazerne.MIDDEN, _spel.politie.bureau_pos, _spel.gezond.ziekenhuis_pos, _spel.gebouwen.winkelcentrum.pos]
	alles.sort_custom(func(a, b): return a.distance_to(p) < b.distance_to(p))
	return [_spel.missies._op_straat(alles[1]), _spel.missies._op_straat(alles[2])]


## Missies: mag deze stap verder? Pas als de passagier zit.
func mag_door(s: Dictionary, dt: float) -> bool:
	if not s.has("passagier"):
		if aan_boord and _onderweg > 0.0:
			_onderweg -= dt
			if _onderweg <= 0.0:
				_spel.melding.emit(_wie[3])
		return true
	var vg := _spel.voetgangers
	var a := _spel.auto
	if passagier and passagier.weg_ermee:          # hij zit
		passagier = null
		aan_boord = true
		_onderweg = 6.0
		s.straal = 99.0
		_spel.geluid.emit("klik", a.pos, 0.8)
		return true
	if passagier and not vg.mensen.has(passagier):
		passagier = null
	if passagier == null:
		_zet_passagier(s.doel)
		return false
	var v := passagier
	var klaar := _spel.missies.in_goede_auto() and absf(a.snelheid) < 1.0 and v.pos.distance_to(a.pos) < STOP_VER
	if v.staat == Voetganger.Staat.INSTAP:
		if not klaar or a.pos.distance_to(_stond) > 1.0:
			v.staat = Voetganger.Staat.BOOS
			v.zeg("Hé, wacht op mij!")
		return false
	if v.staat == Voetganger.Staat.LIGT:
		return false
	v.staat = Voetganger.Staat.BOOS                # zwaaien
	v.tijd = 100.0 + fmod(_spel.speeltijd, 10.0)
	if v.pos.distance_to(_spel.speler_pos()) < 60.0:
		v.hoek = (_spel.speler_pos() - v.pos).angle()
		if v.roep == "":
			v.zeg("TAXI!")
	if klaar:
		_stond = a.pos
		v.vlucht = _deur(v.pos)
		v.tijd = 14.0
		v.staat = Voetganger.Staat.INSTAP
	return false


func _zet_passagier(p: Vector2) -> void:
	if p.distance_to(_spel.speler_pos()) > minf(70.0, _spel.voetgangers.afstand - 5.0) or not _spel.terrein.is_klaar(p):
		return
	passagier = _maak(p)
	_uiterlijk = [passagier.shirt, passagier.broek_nr, passagier.haar_nr, passagier.huid_nr]
	passagier.staat = Voetganger.Staat.BOOS
	passagier.tijd = 100.0


func _maak(p: Vector2) -> Voetganger:
	var v := Voetganger.new(_rng)
	var h := _spel.terrein.hoogte(p)
	v.pos = p + _spel._duw_speler(p, h)
	v.hoogte = h
	v.grond = h
	v.heeft_paraplu = false
	v.loop_snelheid = 2.6
	_spel.voetgangers.op_weg_bij(v, _spel.verkeer.banen.dichtstbij(p, Vector2.ZERO).weg)
	_spel.voetgangers.mensen.push_front(v)
	return v


## Naast de taxi, aan de kant van `p`.
func _deur(p: Vector2) -> Vector2:
	var a := _spel.auto
	return a.pos + a.rechts() * (1.0 if (p - a.pos).dot(a.rechts()) >= 0.0 else -1.0) * (a.breedte * 0.5 + 0.7)


## Hij stapt uit en loopt weg.
func _zet_uit(tekst: String) -> void:
	aan_boord = false
	var a := _spel.auto
	var rechts := a.pos + a.rechts() * 5.0
	var links := a.pos - a.rechts() * 5.0          # aan de kant van de stoep
	var v := _maak(_deur(rechts if _spel.wegen.afstand_tot_weg(rechts) >= _spel.wegen.afstand_tot_weg(links) else links))
	v.loop_snelheid = 1.5
	if not _uiterlijk.is_empty():
		v.shirt = _uiterlijk[0]
		v.broek_nr = _uiterlijk[1]
		v.haar_nr = _uiterlijk[2]
		v.huid_nr = _uiterlijk[3]
		v.broek = Voetganger.BROEKEN[v.broek_nr]
		v.haar = Voetganger.HAREN[v.haar_nr]
		v.huid = Voetganger.HUIDEN[v.huid_nr]
	v.zeg(tekst)


func _bij_klap(kracht: float) -> void:
	if aan_boord and bezig() and kracht > KNAL:
		cijfer = maxi(1, cijfer - 1)


func stap_klaar(s: Dictionary) -> void:
	if not s.has("rit"):
		return
	_zet_uit(_wie[4])
	var fooi := maxi(0, cijfer - 6) * PER_PUNT + (_fooi(_spel.missies.tijd_over) if _wie[1] == "haast" else 0)
	_betaal(mini(LOON + ERBIJ * ritten, MEEST) + fooi, "%s geeft je een %d!" % [_wie[0], cijfer])
	_nieuwe_rit()


func misser(waarom: String) -> bool:
	_laat_gaan("Bah! Slechte service!")
	return super(waarom)


func afgelopen() -> void:
	_laat_gaan("O, zijn we er al?")
	super()


func _laat_gaan(tekst: String) -> void:
	if aan_boord:
		_zet_uit(tekst)
	elif passagier:
		passagier.staat = Voetganger.Staat.LOOPT
	passagier = null
