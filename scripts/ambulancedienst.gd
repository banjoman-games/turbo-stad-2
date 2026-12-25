class_name Ambulancedienst
extends Werkdienst
## De ambulancedienst: begin bij Dokter Prik in het ziekenhuis, haal de ene patiënt na de andere op en breng ze heel terug.
## Hoe een dienst werkt, staat in Werkdienst.

const LOON := 3000                   ## eerste rit
const ERBIJ := 1000                  ## elke rit levert meer op...
const MEEST := 12000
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

var _patient: Array


func begin() -> void:
	if _spel.missies.actief:
		_spel.melding.emit("Dokter Prik: \"Maak eerst je missie af!\"")
		return
	_start("ambulancedienst", "Ambulancedienst", "Dokter Prik", "Haal patiënten op en breng ze heel naar het ziekenhuis. Bij drie missers is je dienst voorbij.",
		MissiesNood._stap_in(_spel.ambulanceplek, Auto.Soort.AMBULANCE, "Stap in de ambulance bij het ziekenhuis", "\"G = sirene. Stoppen? Loop het ziekenhuis weer in.\""))


## De rit is klaar als de patiënt in het ziekenhuis is.
func stap_klaar(s: Dictionary) -> void:
	if s.has("rit"):
		_betaal(mini(LOON + ERBIJ * ritten, MEEST) + _fooi(_spel.missies.tijd_over), "%s is er weer bovenop!" % _patient[0])
		_nieuwe_rit()


func _telling() -> String:
	return "%d %s geholpen" % [ritten, "patiënt" if ritten == 1 else "patiënten"]


## Twee stappen erbij: ophalen en terugbrengen.
func _nieuwe_rit() -> void:
	var ms := _spel.missies
	var soort := Auto.Soort.AMBULANCE
	var zh := ms._op_straat(_spel.gezond.ziekenhuis_pos)
	var vanaf := zh if _spel.te_voet else _spel.auto.pos
	_patient = _volgende(PATIENTEN)
	var p := _zoek_plek(zh)
	var tempo := minf(TEMPO + SNELLER * ritten, SNELST)
	var kop := "Rit %d: " % (ritten + 1)
	missie.stappen.append({"tekst": kop + "%s %s. Stop ernaast!" % [_patient[0], _patient[1]], "patient": p, "soort": soort, "sirene": true,
		"tijd": ms._reistijd([vanaf, p], tempo, 30.0), "op": "%s is zelf maar met de bus gegaan" % _patient[0], "klaar": _patient[2]})
	missie.stappen.append({"tekst": kop + "breng %s heel naar het ziekenhuis" % _patient[0], "doel": zh, "stop": true, "straal": 9.0, "soort": soort,
		"voorzichtig": _patient[3], "kapot": _patient[4], "tijd": ms._reistijd([p, zh], tempo, 20.0), "op": "%s vond het te lang duren en is uitgestapt" % _patient[0], "rit": true})
