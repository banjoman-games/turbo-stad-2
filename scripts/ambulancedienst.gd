class_name Ambulancedienst
extends RefCounted
## De ambulancedienst: begin bij Dokter Prik in het ziekenhuis, haal de ene patiënt na de andere op en breng ze heel terug.
## Het is een Missie die nooit af is: na elke rit komen er twee stappen bij (`_nieuwe_rit`). Drie missers = einde.
## Hij staat niet in Missies.lijst, dus hij telt niet mee bij "alle missies gedaan".

const MISSERS := 3
const LOON := 3000                   ## eerste rit
const ERBIJ := 1000                  ## elke rit levert meer op...
const MEEST := 12000
const FOOI := 60                     ## per seconde die je over hebt
const TEMPO := 7.5                   ## m/s: zo rustig mag je rijden in de eerste rit
const SNELLER := 0.45                ## ...en elke rit moet het wat harder
const SNELST := 12.0
## [naam, wat er is, wat hij zegt als hij instapt, zo vaak mag je botsen, wat er dan misgaat]
const PATIENTEN := [
	["Meneer Knoop", "heeft zijn vinger in een fles", "\"Er zat nog limonade in. Zonde.\"", 4, "Nu zit zijn andere hand in de fles!"],
	["Oma Wiebel", "viel van haar skateboard", "\"Het was een kickflip, jongen.\"", 4, "Oma skatet zelf wel verder!"],
	["Bakker Bol", "heeft een deegrol op zijn hoofd", "\"Ik zie allemaal broodjes draaien.\"", 3, "Nu heeft hij twee bulten!"],
	["Juf Jansen", "heeft zich verslikt in een krijtje", "\"Uche! Vijf min voor dat krijtje.\"", 4, "Juf geeft jou een onvoldoende en stapt uit!"],
	["Professor Potlood", "zit vast in zijn eigen uitvinding", "\"Niet op de rode knop drukken!\"", 2, "KNAL! Iemand kwam op de rode knop..."],
	["Tante Tosti", "heeft een tosti-ijzer om haar arm", "\"Hij is wel lekker warm.\"", 3, "Nu is haar tosti gevallen. Ze is woedend!"],
	["Goochelaar Hopla", "heeft zichzelf doorgezaagd", "\"Mijn benen komen zo, denk ik.\"", 1, "Zijn benen lagen ineens op straat!"],
	["Buurjongen Bas", "at elf hamburgers", "\"Ik ga heel even niet praten.\"", 2, "O nee. Dat moet je zelf schoonmaken!"],
	["Mevrouw Muis", "schrok van een kaasje", "\"Het keek me aan!\"", 4, "Ze is van schrik uit het raam gesprongen!"],
	["Voetballer Vlug", "kreeg een bal op zijn neus", "\"Wad het wel een doelpund?\"", 3, "Hij wilde een rode kaart voor je rijstijl!"]]

var missie: Missies.Missie
var ritten := 0
var missers := 0
var verdiend := 0
var record := 0                      ## meeste patiënten in één dienst (bewaard)
var _rij: Array = []                 ## wie er nog komt
var _laatste := Vector2.ZERO
var _patient: Array
var _spel: Spel
var _rng := RandomNumberGenerator.new()


func _init(spel: Spel) -> void:
	_spel = spel
	_rng.seed = 50


func bezig() -> bool:
	return missie != null and _spel.missies.actief == missie


func begin() -> void:
	var ms := _spel.missies
	if ms.actief:
		_spel.melding.emit("Dokter Prik: \"Maak eerst je missie af!\"")
		return
	_rng.seed = hash(_spel.speeltijd)              # elke dienst anders
	_rij.clear()
	ritten = 0
	missers = 0
	verdiend = 0
	_laatste = Vector2.ZERO
	var soort := Auto.Soort.AMBULANCE
	missie = Missies.Missie.new()
	missie.id = "ambulancedienst"
	missie.naam = "Ambulancedienst"
	missie.van = "Dokter Prik"
	missie.uitleg = "Haal patiënten op en breng ze heel naar het ziekenhuis. Bij drie missers is je dienst voorbij."
	missie.dienst = self
	missie.stappen = [MissiesNood._stap_in(_spel.ambulanceplek, soort, "Stap in de ambulance bij het ziekenhuis", "\"G = sirene. Stoppen? Loop het ziekenhuis weer in.\"")]
	_nieuwe_rit()
	ms.begin(missie)


## Missies: deze stap is gelukt. De rit is klaar als de patiënt in het ziekenhuis is.
func stap_klaar(s: Dictionary) -> void:
	if not s.has("rit"):
		return
	ritten += 1
	var fooi := roundi(_spel.missies.tijd_over * FOOI / 100.0) * 100
	var loon := mini(LOON + ERBIJ * (ritten - 1), MEEST) + fooi
	verdiend += loon
	_spel.verdien(loon, "%s is er weer bovenop!" % _patient[0])
	_nieuwe_rit()


## De tijd is op of er is te vaak gebotst. True = de dienst gaat verder met een andere patiënt.
func misser(waarom: String) -> bool:
	missers += 1
	if missers >= MISSERS:
		_spel.melding.emit(waarom)
		return false
	_spel.melding.emit("%s\nMisser %d van %d" % [waarom, missers, MISSERS])
	return true


## Missies.stop(): gestopt, gepakt of drie missers.
func afgelopen() -> void:
	missie = null
	if ritten == 0:
		_spel.melding.emit("Dokter Prik: \"Jammer! Tot een andere keer.\"")
		return
	var tekst := "Dienst voorbij: %d %s geholpen, %s verdiend" % [ritten, "patiënt" if ritten == 1 else "patiënten", Winkels.euro(verdiend)]
	if ritten > record:
		record = ritten
		tekst += "\nNieuw record!"
	_spel.melding.emit(tekst)


## Twee stappen erbij: ophalen en terugbrengen.
func _nieuwe_rit() -> void:
	var ms := _spel.missies
	var soort := Auto.Soort.AMBULANCE
	var zh := ms._op_straat(_spel.gezond.ziekenhuis_pos)
	var vanaf := zh if _spel.te_voet else _spel.auto.pos
	if _rij.is_empty():
		_rij = PATIENTEN.duplicate()
		for i in range(_rij.size() - 1, 0, -1):    # schudden met onze eigen rng
			var k := _rng.randi() % (i + 1)
			var r: Array = _rij[i]
			_rij[i] = _rij[k]
			_rij[k] = r
	_patient = _rij.pop_back()
	var p := _zoek_plek(zh)
	var tempo := minf(TEMPO + SNELLER * ritten, SNELST)
	var kop := "Rit %d: " % (ritten + 1)
	missie.stappen.append({"tekst": kop + "%s %s. Stop ernaast!" % [_patient[0], _patient[1]], "patient": p, "soort": soort, "sirene": true,
		"tijd": ms._reistijd([vanaf, p], tempo, 30.0), "op": "%s is zelf maar met de bus gegaan" % _patient[0], "klaar": _patient[2]})
	missie.stappen.append({"tekst": kop + "breng %s heel naar het ziekenhuis" % _patient[0], "doel": zh, "stop": true, "straal": 9.0, "soort": soort,
		"voorzichtig": _patient[3], "kapot": _patient[4], "tijd": ms._reistijd([p, zh], tempo, 20.0), "op": "%s vond het te lang duren en is uitgestapt" % _patient[0], "rit": true})


## Een stoep in de stad, met een goede weg naar het ziekenhuis, en elke keer ergens anders.
func _zoek_plek(zh: Vector2) -> Vector2:
	var plekken := _spel.verkeer.plekken
	var beste := MissiesNood._stoepen(_spel.missies, [Vector2(620, 860)])[0]      # voor het geval dat
	for poging in 300:
		var q: Vector2 = plekken[_rng.randi() % plekken.size()][2]
		var d := q.distance_to(zh)
		if d < 110.0 or d > 330.0 or not Terrein.in_stad(q) or q.distance_to(_laatste) < 90.0:
			continue
		var p := MissiesNood._stoepen(_spel.missies, [q])[0]
		if _spel.wegen.afstand_tot_weg(p) > 0.5 and _spel.missies._afstand(zh, p) < 600.0 and _spel.missies._afstand(p, zh) < 600.0:
			beste = p
			break
	_laatste = beste
	return beste
