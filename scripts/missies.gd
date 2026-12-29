class_name Missies
extends RefCounted
## Het missiesysteem. Een missie is een rijtje stappen (Dictionary's); Missies loopt ze één voor één af.
##
## Wat er in een stap kan staan:
##   tekst     wat je moet doen (in beeld)
##   doel      Vector2: hier moet je heen (krijgt een lichtzuil, een plek op de kaart en een route)
##   straal    hoe dichtbij is goed genoeg (standaard 6 m)
##   stop      true: je moet daar ook stilstaan
##   soort     Auto.Soort: je moet in zo'n auto zitten
##   te_voet   true: je moet lopen
##   boven     zo hoog moet je minstens staan (m), bv. op een dak
##   wacht     zoveel seconden bij het doel blijven (een kluis kraken)
##   sprong    zoveel seconden in de lucht zijn
##   sterren   zoveel sterren krijg je aan het begin van deze stap
##   ontsnap   true: klaar als de politie je kwijt is
##   tijd      seconden vanaf deze stap (loopt door tot een stap met een nieuwe tijd; 0 = klok uit)
##   voorzichtig  zo vaak mag je hard botsen (met `kapot` = wat er misgaat als het te vaak is)
##   klaar     melding als de stap gelukt is
##   doelen    [Vector2, ...]: allemaal langsgaan, de volgorde maakt niet uit (in plaats van doel)
##   vliegend  true: het doel telt ook in de lucht (anders moet je landen). Met `boven` = minstens zo hoog
##   snelheid  zo hard moet je rijden (km/u), overal of bij het doel
##   trein     true: je moet in de trein zitten
##   geen_sterren  true: krijg je een ster, dan is de missie mislukt
##   uur, weer     zet de klok (0..24) of het weer (Klimaat.Weer) aan het begin van deze stap
##   dier, aai     Dieren.Soort en aantal: bij `doel` lopen er zoveel. Klaar als je ze allemaal hebt geaaid
##   wagen     {soort, kleur, bij, tempo, naar}: er gaat een auto rijden (zie Doelwit). Hij blijft tot een stap
##             met een nieuwe `wagen` of het eind van de missie. Zolang een stap ram/volg/schaduw heeft, wijst de zuil naar hem.
##   ram       zo vaak moet je hem hard raken (of 4 seconden klemrijden)
##   volg      zoveel seconden bij hem blijven (binnen `volg_max` m, standaard 60)
##   schaduw   true: volg hem tot hij er is, niet dichterbij dan `volg_min` (12 m) en niet verder dan `volg_max` (90 m)
##   race      true: jij moet bij het doel zijn voordat de wagen bij zijn `naar` is
##
##   blus      [Vector2, ...]: vuurtjes; langzaam erlangs rijden met de brandweerauto (zie Noodklus)
##   patient   Vector2: daar ligt iemand; stop ernaast, dan haalt de dokter hem op
##   vuilnis   [Vector2, ...]: hier liggen zakken; stop ernaast, dan gooit je maat ze erin
##   boef      Vector2: daar begint een boef te rennen (INF = hij springt uit `wagen`). Klaar als je hem te voet pakt (zie Boef)
##   passagier  true: bij `doel` staat iemand te zwaaien die instapt (zie Taxidienst)
##   bezorg, naar_klant, laden  alleen voor de bezorgdienst van Shitea (zie Bezorgdienst)
##   halte, eruit, wakker  alleen voor de busdienst (zie Busdienst)
##   bak, zet  alleen voor de havendienst: nummer van de container, en het vak waar hij heen moet (zie Havendienst)
##   op        bij een dienst: tekst als de tijd op is of als hij ontsnapt. `rit` = laatste stap van een rit, `begin` = eerste
##   volg_kwijt  zoveel seconden mag je bij `volg` te ver weg zijn (standaard 6)
##   sirene    true: de sirene gaat aan (het doel, de vuurtjes enz. vragen ook een `soort`)
##
##   praat     ["...", ...]: wat er onderweg gezegd wordt, om de paar seconden een (zie ook missies_praat.gd)
##   geef      {gadget: aantal}: zoveel heb je er aan het begin van deze stap minstens in je rugzak
##   knal      [[plek, hoek], ...]: hier staan auto's (`knal_auto` = {soort, kleur}) die allemaal kapot moeten
##   volhouden  zoveel seconden uit handen van de politie blijven
##   til       {soort, kleur, plek, hoek}: til deze auto op met de magneet. `til_trein` true: een trein
##   draag     true: het doel telt alleen met wat je hebt opgetild. Met `neer`: het moet daar op de grond staan
##
##   punt      true: tussenpunt. Gaat het later mis, dan kun je vanaf hier verder (via de telefoon)
##   wie       wissel naar dit teamlid (id uit Team). Met `plek` (en `hoek`): hij of zij staat daar al klaar, te voet
##   klaarzet  {soort, kleur, plek, hoek}: zet dit voertuig klaar (als er nog geen staat)
##   wijs      Vector2: daar komt de lichtzuil, maar je hoeft er niet te zijn (bv. bij een klaargezet voertuig)
##   rust      true: de politie laat je met rust
##   lok       true: de politieheli ziet je altijd en blijft achter je aan
##   jacht     true: de politieheli vliegt je achterna; zit hij 7 s vlak bij je, dan is het mislukt
##   team, stenen, open, schat, barst, feest   alleen voor de eindmissie, zie Kraak: waar het team staat te wachten,
##             alle stenen kapot, de kluis open, wie de schat heeft, of de vulkaan uitbarst, confetti
##
## En in de missie zelf: vak (groep in de telefoon), land (VerreLanden.Land), wie (je speelt als dit teamlid),
## na (id van de missie die je eerst gedaan moet hebben), poppetje (speel je ermee vrij)
## en heel_team (je hebt alle zes de poppetjes nodig).

const LOON := 200                    ## een klus van "80" levert € 16.000 op: gevaarlijk werk wordt goed betaald

class Missie:
	var id: String
	var naam: String
	var van: String
	var uitleg: String
	var beloning: int                ## in euro's (in de lijst staat hij gedeeld door LOON)
	var poppetje := ""              ## dit teamlid speel je ermee vrij (zie Team)
	var stappen: Array[Dictionary] = []
	var vak := "Turbo Stad"
	var land := VerreLanden.Land.THUIS
	var wie := ""
	var na := ""
	var heel_team := false
	var dienst: Werkdienst      ## een dienst gaat door tot je stopt; hij maakt zelf steeds nieuwe stappen

signal uitslag(titel: String, tekst: String, gelukt: bool)   ## groot in beeld (Hud)
signal veranderd                    ## andere stap, begonnen of gestopt

var lijst: Array[Missie] = []
var gedaan := {}                    ## id -> true
var verder := {}                    ## id -> nummer van de stap met het laatste tussenpunt
var actief: Missie
var nr := 0
var tijd_over := 0.0                ## 0 = geen klok
var botsingen := 0
var gewacht := 0.0
var route := PackedVector2Array()   ## weg naar het doel, voor de kaart
var wagen: Doelwit                  ## de auto waar het om draait, of null
var _afstanden := {}                ## [van, naar] -> meters (de laatste paar)
var boef: Boef                      ## rent te voet weg, of null
var dieren: Array = []              ## de dieren van deze stap die je nog moet aaien
var nood: Noodklus                  ## vuurtjes, patiënt en vuilniszakken van deze stap
var knallen: Array[Auto] = []       ## die nog kapot moeten (`knal`)
var lading: Auto                    ## de auto van `til`; null met `_trein` = het is een trein
var _trein := false
var _praat: Array = []
var _praat_tijd := 0.0
var over: Array = []                ## nog te bezoeken `doelen`
var _kwijt := 0.0
var _dichtbij := 0.0
var _klem := 0.0
var _mag_botsen := -1
var _route_tijd := 0.0
var _spel: Spel


func _init(spel: Spel) -> void:
	_spel = spel
	nood = Noodklus.new(spel)
	spel.gestunt.connect(_bij_stunt)
	spel.gebotst.connect(_bij_botsing)
	spel.politie.gepakt.connect(func(): mislukt("Je bent gepakt!"))
	spel.gezond.knock_out.connect(func(): mislukt("Je ging knock-out!"))
	spel.dieren.geaaid.connect(func(d):
		d.vast = false                             # geaaid: weer een gewoon dier
		dieren.erase(d))
	_schrijf_missies()


# ---------------------------------------------------------------- de missies zelf

func _nieuw(id: String, naam: String, van: String, beloning: int, uitleg: String, stappen: Array[Dictionary]) -> Missie:
	var m := Missie.new()
	m.id = id
	m.naam = naam
	m.van = van
	m.beloning = beloning * LOON
	m.uitleg = uitleg
	m.stappen = stappen
	lijst.append(m)
	return m


func _schrijf_missies() -> void:
	var platzak := _op_straat(_spel.gebouwen.bord_pos)
	var gym := _op_straat(_spel.winkels.winkels[Winkels.Soort.SPORTSCHOOL].pos)

	var pizza: Array[Dictionary] = [{"tekst": "Haal de waarschuwingen op bij City Platzak", "doel": platzak, "stop": true, "klaar": "Drie pizza's met ananas. Dubbel ananas. Gino meent het."}]
	var klanten := ["meneer Mozzarella", "de familie Salami", "juf Ananas"]
	var adressen := _adressen(3, platzak)
	for i in 3:
		pizza.append({"tekst": "Bezorg een ananaspizza bij %s" % klanten[i], "doel": adressen[i], "stop": true, "klaar": ["\"ANANAS?! Ik betaal! IK BETAAL!\"", "\"Niet waar de kinderen bij zijn!\"", "\"Zeg tegen Gino dat het me spijt. En dat ik nooit meer slaap.\""][i]})
	pizza[1]["tijd"] = _reistijd([platzak] + adressen, 7.0, 15.0)
	_nieuw("pizza", "Een Pizza met een Boodschap", "Gino van de pizza", 80, "Drie klanten willen niet betalen. Dan sturen wij in mijn familie een waarschuwing. Met ananas erop. Breng je ze rond terwijl ze nog warm zijn?", pizza)

	var race: Array[Dictionary] = []
	var banen := _spel.buslijn.route
	for i in range(1, banen.size(), 2):
		race.append({"tekst": "Poortje %d van %d" % [race.size() + 1, banen.size() / 2], "doel": banen[i].punten[banen[i].punten.size() / 2], "straal": 9.0})
	race.push_front({"tekst": "Rijd naar de start", "doel": banen[0].punten[2], "stop": true, "klaar": "3, 2, 1... GAS!"})
	race[1]["tijd"] = 190.0
	race[-1]["klaar"] = "Gehaald! Jelle kijkt naar zijn portemonnee. Dan naar jou. Dan rent hij naar zijn auto."
	race.append({"tekst": "Jelle wil niet betalen! Ram zijn auto", "tijd": 0.0, "wagen": {"soort": Auto.Soort.SPORT, "kleur": Color(0.2, 0.85, 0.3), "bij": MissiesBoef._verderop(self, race[-1].doel, 32.0), "tempo": 1.4}, "ram": 3,
		"praat": ["Jelle: \"Ik betaal morgen! Morgen is ook een dag!\"", "Jelle: \"Deze auto is van mijn MOEDER!\""], "klaar": "\"Goed, goed! Hier! Zeg niks tegen mijn moeder.\""})
	_nieuw("race", "Weddenschap met Jelle", "Snelle Jelle", 140, "Rijd de route van lijn 1 in ruim twee minuten en je krijgt mijn spaargeld. Het lukt toch niemand. De vorige zit nu in een bos. Als struik.", race)

	var halte: Vector2 = _spel.buslijn.haltes[3].pos
	_nieuw("taxi", "Vluchttaxi voor Tante Truus", "Tante Truus", 100, "Joehoe! Ik kom zo de bank uit, met een grote tas. Vraag maar niks, lieverd. Taxi graag, motor laten draaien. En heb je een pepermuntje?", [
		{"tekst": "Regel een taxi", "soort": Auto.Soort.TAXI, "klaar": "Hebbes, een taxi!"},
		{"tekst": "Haal Tante Truus op bij de bushalte", "doel": _op_straat(halte), "soort": Auto.Soort.TAXI, "stop": true, "klaar": "\"Deur dicht, gas erop! Is dat een sirene? Gezellig!\""},
		{"tekst": "Schud de politie af, met Truus achterin", "soort": Auto.Soort.TAXI, "sterren": 2, "ontsnap": true, "klaar": "\"Keurig. Je oom Gerard reed altijd tegen een boom.\""},
		{"tekst": "Breng Truus naar Bas Biceps Gym (niet te vaak botsen!)", "doel": gym, "soort": Auto.Soort.TAXI, "stop": true, "voorzichtig": 4, "klaar": "\"Hier, je fooi. Niet strijken, de inkt is nog nat.\""}])

	_nieuw("bus", "Buslading", "Een onbekend nummer", 160, "Psst. Ik heb een stadsbus nodig. Er zit iets onder stoel 14. Kijk niet onder stoel 14. Zet hem buiten de stad neer, en neem geen politie mee.", [
		{"tekst": "Steel een stadsbus", "soort": Auto.Soort.BUS, "klaar": "Er zitten nog mensen in. Eentje vraagt of je ook in Niksveld stopt."},
		{"tekst": "Schud de politie af", "sterren": 2, "ontsnap": true, "klaar": "Ze zijn weg. Er piept iets onder stoel 14."},
		{"tekst": "Zet de bus op de afgesproken plek", "doel": _buiten_de_stad(), "soort": Auto.Soort.BUS, "stop": true, "straal": 9.0, "klaar": "\"Eindelijk! Mijn hamster! Hij heet Bom. Daarom rende iedereen steeds weg.\""}])

	_nieuw("sprong", "De Sprong van Mount Puf", "Stuntvrouw Sjaan", 200, "Boven op Mount Puf is de mooiste schans van het land: de rand. Ik sprong er acht keer af. De eerste zeven tellen niet, zegt mijn dokter.", [
		{"tekst": "Rijd naar de top van Mount Puf", "doel": _top(), "straal": 14.0, "klaar": "Wat een uitzicht! Beneden zie je Sjaans oude auto's liggen. Alle zeven."},
		{"tekst": "Maak een sprong van minstens 1,2 seconde", "sprong": 1.2, "tijd": 120.0, "klaar": "WOEHOE! Je leeft nog! De boswachter heeft alles gezien."},
		{"tekst": "Schud de politie af: vliegen zonder vliegtuig mag niet", "sterren": 2, "ontsnap": true, "tijd": 0.0, "praat": ["Politieradio: \"Verdachte viel van een berg. Met opzet. Ja, ik snap het ook niet.\""], "klaar": "\"Een tien! En je hebt al je botten nog. Slordig, maar knap.\""}])
	_schrijf_teammissies(platzak, gym)
	MissiesStad.schrijf(self)
	MissiesBoef.schrijf(self)
	MissiesReis.schrijf(self)
	MissiesNood.schrijf(self)
	MissiesKaas.schrijf(self)
	MissiesKraak.schrijf(self)
	MissiesPraat.vul(self)


## Met deze vijf speel je de rest van het team vrij.
func _schrijf_teammissies(platzak: Vector2, gym: Vector2) -> void:
	var toren: Gebouwen.Gebouw                  # een brede ronde toren met een plat dak
	for g in _spel.gebouwen.gebouwen:
		if g.soort == Gebouwen.Soort.HOOGBOUW and g.lagen.size() == 1 and g.lagen[0].top > 40.0 and (toren == null or g.lagen[0].maat.x > toren.lagen[0].maat.x):
			toren = g
	_nieuw("pien", "De Kat in de Wolken", "Pien Propeller", 200, "Mijn kat Propellertje heeft een wolkenkrabber veroverd. Hij gooit bloempotten naar beneden. Er zijn al drie hoeden gesneuveld. Leen een heli op het vliegveld en haal hem eraf, voor hij het hele gebouw heeft.", [
		{"tekst": "Ga naar het vliegveld", "doel": Vector2(2245, 1000), "straal": 28.0, "klaar": "\"Neem er maar eentje mee. Tik de sleutel eerst schoon, er zat een meeuw op.\""},
		{"tekst": "Stap in een heli", "soort": Auto.Soort.HELI, "klaar": "Spatie = omhoog. Op naar de stad!"},
		{"tekst": "Land op het dak van de toren", "doel": toren.pos, "straal": toren.lagen[0].maat.x * 0.5, "boven": toren.lagen[0].top - 1.0, "soort": Auto.Soort.HELI, "stop": true, "klaar": "Miauw! Hij springt op je schoot. Hij heeft het gebouw opgegeven. Voor nu."},
		{"tekst": "Vlieg de kat terug naar het vliegveld", "doel": Vector2(2245, 1000), "straal": 45.0, "soort": Auto.Soort.HELI, "stop": true, "klaar": "\"Propellertje! Heb je iemand pijn gedaan?\" De kat kijkt weg. De kat zegt niks."}])
	_team("pien")

	var vissen: Array[Dictionary] = [
		{"tekst": "Ga naar de steiger in de haven van Containerdam", "doel": _spel.gebouwen.steigers[0].begin - Vector2(0, 4), "straal": 12.0, "klaar": "\"Daar drijft mijn pensioen! Eh, mijn vis!\""},
		{"tekst": "Pak een speedboot", "soort": Auto.Soort.BOOT, "klaar": "Volle kracht vooruit!"}]
	var zee: Array[Vector2] = [Vector2(1815, 1500), Vector2(1700, 1600), Vector2(1500, 1620), Vector2(1300, 1700), Vector2(1450, 1800), Vector2(1650, 1750)]
	for i in zee.size():
		vissen.append({"tekst": "Vis kist %d van %d op" % [i + 1, zee.size()], "doel": zee[i], "straal": 11.0, "soort": Auto.Soort.BOOT, "klaar": ["Hebbes! Deze kist tikt niet. Goed teken.", "Plons, binnen! Er zwemt een vis omheen. Hij komt zijn neef halen.", "Die stinkt. Dat is dus wél vis.", "Nog twee! Een meeuw maakt aantekeningen.", "Nog eentje! De meeuw belt iemand.", "Alles aan boord!"][i]})
	vissen[2]["tijd"] = 140.0
	vissen.append({"tekst": "Breng de vis terug naar de haven", "doel": Vector2(1815, 1445), "straal": 16.0, "soort": Auto.Soort.BOOT, "stop": true, "tijd": 75.0, "klaar": "Kees doet een kist open. Truien. Zelfgebreid. \"Als de jongens dit horen, ben ik mijn baard kwijt.\""})
	_nieuw("kees", "Kabeljauw Overboord", "Kapitein Kees Kabeljauw", 180, "Blubberende bliksem! Iemand heeft mijn kisten in zee gekieperd. Er zit \"kabeljauw\" in. Meer hoef je niet te weten. Vis ze op, voor de meeuwen gaan praten.", vissen)
	_team("kees")

	var kluis := _spel.voordeur(_gebouw_bij(Vector2(610, 850), Gebouwen.Soort.HOOGBOUW))
	_nieuw("sanne", "Kluis zonder Sleutel", "Sanne Slot", 220, "Er staat een kluis in de stad en die is van mij. Echt waar. Ik ben alleen de sleutel kwijt. En de code. En het bewijs. Kraak jij hem even? O ja, het alarm doet het nog.", [
		{"tekst": "Ga te voet naar de kluis", "doel": kluis, "straal": 3.0, "te_voet": true, "klaar": "Klik... klik... klik..."},
		{"tekst": "Blijf staan en kraak de kluis", "doel": kluis, "straal": 3.0, "te_voet": true, "wacht": 8.0, "klaar": "TRIIIING! Het alarm!"},
		{"tekst": "Schud de politie af", "sterren": 3, "ontsnap": true, "klaar": "Pfoe, ze zijn weg. De buit ruikt naar pindakaas."},
		{"tekst": "Breng de buit naar Sanne bij City Platzak", "doel": platzak, "straal": 9.0, "stop": true, "klaar": "Iemand grist de buit uit je raampje en rent weg!"},
		{"tekst": "Stap uit en pak de dief van de dief", "boef": MissiesBoef._verderop(self, platzak, 15.0), "klaar": "\"Ik dacht dat er geld in zat! Het is een BOTERHAM!\""},
		{"tekst": "Breng de buit nu echt naar Sanne", "doel": platzak, "straal": 9.0, "klaar": "\"Mijn broodtrommel! Drie jaar oud. Hij beweegt. Ik ben trots op hem.\""}])
	_team("sanne")

	var rondje: Array[Dictionary] = [{"tekst": "Ga te voet naar Bas Biceps Gym", "doel": _spel.winkels.winkels[Winkels.Soort.SPORTSCHOOL].pos, "straal": 4.0, "te_voet": true, "klaar": "\"Rennen! Met spatie of Shift!\""}]
	var hoeken := _loophoeken(gym, 5)
	for i in hoeken.size():
		rondje.append({"tekst": "Ren naar poortje %d van %d" % [i + 1, hoeken.size()], "doel": hoeken[i], "straal": 5.0, "te_voet": true})
	rondje.append({"tekst": "Ren terug naar de sportschool", "doel": rondje[0].doel, "straal": 4.0, "te_voet": true, "klaar": "\"Niet slecht, spaghetti-arm! HÉ! Wie rent daar weg met mijn eiwitpoeder?!\""})
	var meters := 0.0
	for i in rondje.size() - 1:
		meters += _afstand(rondje[i].doel, rondje[i + 1].doel)
	rondje[1]["tijd"] = ceilf(meters / 4.2 / 5.0) * 5.0 + 15.0
	rondje.append({"tekst": "Pak de poederdief te voet", "boef": MissiesBoef._verderop(self, gym, 18.0), "tijd": 0.0, "klaar": "Het is Kevin. \"Ik wilde alleen maar... sterk zijn...\" Bas huilt een beetje. Van de uien, zegt hij."})
	_nieuw("bas", "Rennen of Kevin Worden", "Bas Biceps", 150, "Jij? Bij mij in het team? Eerst een rondje om de sportschool. Op je eigen benen. De vorige gaf op. We zeggen zijn naam niet meer. Hij heette Kevin.", rondje)
	_team("bas")

	var huis := _op_straat(_gebouw_bij(Vector2(400, 700), Gebouwen.Soort.HUIS).pos)
	_nieuw("oma", "Oma's Gehaktballen", "Oma Snelvoet", 150, "Lieverd, slager Henk verkoopt mij geen gehakt meer. Sinds het Incident. Haal jij het, op een scooter? Zeg niet dat het voor mij is. En ren als hij naar zijn mes kijkt.", [
		{"tekst": "Regel een scooter (bij een bushalte of winkel)", "soort": Auto.Soort.SCOOTER, "klaar": "Tuf tuf!"},
		{"tekst": "Haal het gehakt op bij City Platzak", "doel": platzak, "soort": Auto.Soort.SCOOTER, "stop": true, "klaar": "\"Voor wie is dit?\" vraagt Henk. Je zweet. \"VOOR HAAR?!\" Henk belt de politie!"},
		{"tekst": "Schud de politie af met twee kilo gehakt", "sterren": 2, "ontsnap": true, "praat": ["Politieradio: \"Verdachte rijdt op een scooter en ruikt naar ui.\""], "klaar": "Weg zijn ze. Drie honden volgen je nog wel."},
		{"tekst": "Breng het gehakt naar oma in Rijtjesdorp (niet botsen!)", "doel": huis, "soort": Auto.Soort.SCOOTER, "stop": true, "kapot": "Het gehakt ligt op straat. Het is nu gehakt gehakt.", "voorzichtig": 2, "tijd": _reistijd([platzak, huis], 7.0, 90.0), "klaar": "\"Wat ben jij een schat! Vraag nooit naar het Incident.\" Je ziet een klein gehaktballetje achter tralies."}])
	_team("oma")


## De laatst geschreven missie levert dit poppetje op.
func _team(id: String) -> void:
	lijst[-1].poppetje = id


func _gebouw_bij(p: Vector2, soort: int) -> Gebouwen.Gebouw:
	var beste: Gebouwen.Gebouw
	for g in _spel.gebouwen.gebouwen:
		if g.soort == soort and g != _spel.politie.bureau and g != _spel.gezond.ziekenhuis and (beste == null or g.pos.distance_to(p) < beste.pos.distance_to(p)):
			beste = g
	return beste


## Kruispunten rondom p, op volgorde van de klok: een rondje om het blok.
func _loophoeken(p: Vector2, aantal: int) -> Array[Vector2]:
	var kan := _spel.wegen.kruispunten.filter(func(k): return k.pos.distance_to(p) < 140.0).map(func(k): return k.pos)
	kan.sort_custom(func(a, b): return a.distance_to(p) < b.distance_to(p))
	kan = kan.slice(0, aantal)
	kan.sort_custom(func(a, b): return (a - p).angle() < (b - p).angle())
	var uit: Array[Vector2] = []
	uit.assign(kan)
	return uit


## Het punt midden op de dichtstbijzijnde rijstrook: daar kun je met een auto komen.
func _op_straat(p: Vector2) -> Vector2:
	var pad := _spel.verkeer.banen.dichtstbij(p, Vector2.ZERO)
	return pad.op(clampf(pad.dichtstbij(p), 0.0, pad.lengte))


## Adressen in verschillende hoeken van de woonwijken.
func _adressen(aantal: int, vanaf: Vector2) -> Array[Vector2]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var uit: Array[Vector2] = []
	var huizen := _spel.gebouwen.gebouwen.filter(func(g): return g.soort == Gebouwen.Soort.HUIS and g.pos.distance_to(Terrein.STAD_MIDDEN) < Terrein.STAD_STRAAL)
	for poging in 500:
		if uit.size() == aantal:
			break
		var p := _op_straat(huizen[rng.randi() % huizen.size()].pos)
		if p.distance_to(vanaf) > 110.0 and uit.all(func(q): return q.distance_to(p) > 110.0):
			uit.append(p)
	return uit


## Hoeveel tijd is eerlijk? De lengte van de route bij een gemiddelde snelheid, plus wat extra per stop.
func _reistijd(punten: Array, snelheid: float, per_stop: float) -> float:
	var meters := 0.0
	for i in punten.size() - 1:
		meters += _afstand(punten[i], punten[i + 1])
	return ceilf((meters / snelheid + per_stop * (punten.size() - 1)) / 5.0) * 5.0


## De kortste weg in meters. Je mag beide kanten op wegrijden en van beide kanten aankomen.
func _afstand(a: Vector2, b: Vector2) -> float:
	if _afstanden.has([a, b]):
		return _afstanden[[a, b]]
	var banen := _spel.verkeer.banen
	var kortst := INF
	var pa := banen.dichtstbij(a, Vector2.ZERO)
	var pb := banen.dichtstbij(b, Vector2.ZERO)
	var keuzes := []                               # [minstens zo ver, van, naar, meters zonder de route ertussen]
	for van: Rijbanen.Pad in [pa, pa.tegen]:
		for naar: Rijbanen.Pad in [pb, pb.tegen]:
			if van == naar:
				var m := naar.dichtstbij(b) - van.dichtstbij(a)
				if m >= 0.0:
					kortst = minf(kortst, m)
			else:
				var m := van.lengte - van.dichtstbij(a) + naar.dichtstbij(b)
				keuzes.append([m + van.punten[-1].distance_to(naar.punten[0]) * 0.9 - 12.0, van, naar, m])
	keuzes.sort_custom(func(p, q): return p[0] < q[0])
	for k in keuzes:
		if k[0] >= kortst:
			break                                  # kan nooit korter: zoeken kost veel tijd
		var m: float = k[3]
		for p: Rijbanen.Pad in banen.zoek(k[1], -1, k[2], true).slice(0, -1):
			m += p.lengte + 12.0
		kortst = minf(kortst, m)
	if _afstanden.size() > 60:
		_afstanden.clear()
	_afstanden[[a, b]] = kortst
	return kortst


func _buiten_de_stad() -> Vector2:
	var beste := Vector2.ZERO
	var fout := INF
	for s in _spel.verkeer.banen.stroken:
		var p := s.punten[s.punten.size() / 2]
		var d := absf(p.distance_to(Terrein.STAD_MIDDEN) - Terrein.STAD_STRAAL - 130.0)
		if d < fout:
			fout = d
			beste = p
	return beste


## Het hoogste punt van alle wegen.
func _top() -> Vector2:
	var beste := Vector2.ZERO
	var hoogst := -INF
	for w in _spel.wegen.wegen:
		if w.soort == Wegen.Soort.BERGWEG:
			for i in range(0, w.punten.size(), 4):
				var h := _spel.terrein.bereken(w.punten[i].x, w.punten[i].y)
				if h > hoogst:
					hoogst = h
					beste = w.punten[i]
	return beste


# ---------------------------------------------------------------- spelen

func stap() -> Dictionary:
	return actief.stappen[nr] if actief else {}


## De volgende missie die je nog niet gedaan hebt, of null.
func volgende() -> Missie:
	for m in lijst:
		if not gedaan.has(m.id) and slot(m) == "":
			return m
	return null


## Waarom kan deze missie nu nog niet? "" = hij kan.
func slot(m: Missie) -> String:
	if _spel.zit_vast():
		return "Eerst de gevangenis uit"
	if m.na and not gedaan.has(m.na):
		for v in lijst:
			if v.id == m.na:
				return "Doe eerst: %s" % v.naam
	var nog := Team.LEDEN.size() - _spel.team.vrij.size()
	if m.heel_team and nog > 0:
		return "Hiervoor heb je het hele team nodig (nog %d)" % nog
	if m.wie and not _spel.team.vrij.has(m.wie):
		return "Hiervoor heb je %s nodig" % _spel.team.naam(m.wie)
	if m.land != _spel.klimaat.land:
		return "Vlieg eerst naar %s" % VerreLanden.NAMEN[m.land] if m.land else "Vlieg eerst terug naar Turbo Stad"
	return ""


## Waar moet je nu heen? Vector2.INF = nergens speciaal.
func wijs() -> Vector2:
	var s := stap()
	if wagen and (s.has("ram") or s.has("volg") or s.has("schaduw")):
		return wagen.auto.pos
	if actief and actief.dienst and actief.dienst.wijs(s) != Vector2.INF:
		return actief.dienst.wijs(s)
	var p := _spel.speler_pos()
	if boef:
		return boef.v.pos
	if s.has("knal"):
		return _dichtste(knallen.map(func(a): return a.pos), p)
	if in_goede_auto() and (s.has("til") or s.has("til_trein") or s.has("draag") and not _hangt() and _waar_lading().distance_to(s.doel) > s.straal):
		return _waar_lading()
	if s.has("rit") and not in_goede_auto() and _spel.auto.soort == s.soort:
		return _spel.auto.pos                      # eerst terug naar je wagen
	if nood.nog() > 0 and in_goede_auto():
		return nood.wijs(p)
	if s.has("aai") and not dieren.is_empty() and p.distance_to(s.doel) < 40.0:
		return _dichtste(dieren.map(func(d): return d.pos), p)
	if s.has("doelen"):
		return _dichtste(over, p)
	if s.has("wijs") and not in_goede_auto():
		return s.wijs
	if nood.nog() > 0:                             # uitgestapt: terug naar de wagen
		return _spel.auto.pos if _spel.auto.soort == s.soort else nood.wijs(p)
	return s.get("doel", Vector2.INF)


static func _dichtste(punten: Array, p: Vector2) -> Vector2:
	var beste := Vector2.INF
	for q: Vector2 in punten:
		if q.distance_squared_to(p) < beste.distance_squared_to(p):
			beste = q
	return beste


## `vanaf` = nummer van de stap met een tussenpunt (zie `verder`).
func begin(m: Missie, vanaf := 0) -> void:
	_spel.binnen.uit()
	if actief:
		stop()
	if m.wie and _spel.team.wie != m.wie:
		_spel.team.wissel(m.wie)
	actief = m
	nr = clampi(vanaf, 0, m.stappen.size() - 1)
	tijd_over = 0.0
	_mag_botsen = -1
	_spel.vul_aan()                                # misschien heb je een heli of boot nodig
	if m.heel_team:
		_spel.kraak.herstel()
		_spel.kraak.actief = true
		for i in nr:                               # wat er in de overgeslagen stappen gebeurd is
			_zet_toneel(m.stappen[i])
			if m.stappen[i].has("stenen"):
				_spel.kraak.ruim_stenen()
	_begin_stap()
	uitslag.emit(m.naam, m.van, true)


## De dingen van de eindmissie die blijven zoals ze zijn tot een andere stap ze verandert.
func _zet_toneel(s: Dictionary) -> void:
	var k := _spel.kraak
	k.schat = s.get("schat", k.schat)
	if s.get("open", false) and not k.deur:
		k.deur = true
		_spel.geluid.emit("kluis", Kraak.KLUIS, 1.0)
	k.barst = s.get("barst", k.barst)


## Zet een voertuig klaar, tenzij er al zo een staat.
func _zet_klaar(g: Dictionary) -> void:
	for a in _spel.wagenpark.rond(g.plek, 4.0):
		if a.soort == g.soort and _spel.verkeer.van(a) == null:
			a.van_speler = true                    # dan is instappen geen stelen
			return
		if not a.van_speler:
			var b := _spel.verkeer.van(a)
			if b:
				_spel.verkeer.weg_ermee(b)
			else:
				_spel.wagenpark.verwijder(a)
	var a := Auto.new(g.soort, g.kleur)
	a.van_speler = true
	a.pos = g.plek
	a.hoek = g.hoek
	a.hoogte = 0.0 if a.vaart else _spel.grond_onder(a.pos, _spel.terrein.hoogte(a.pos))
	_spel.wagenpark.voeg_toe(a)
	_spel.zoek_zichtbare()


func _begin_stap() -> void:
	var s := stap()
	if s.has("punt"):
		verder[actief.id] = nr
	if s.has("wie") and _spel.team.wie != s.wie:
		_spel.team.wissel(s.wie)
	if s.get("rust", false):
		_spel.politie.hitte = 0.0
	if s.has("plek"):
		_spel.zet_neer(s.plek, s.get("hoek", _spel.speler.hoek))
	if s.has("klaarzet"):
		_zet_klaar(s.klaarzet)
	if actief.heel_team:
		_zet_toneel(s)
		_spel.kraak.team_bij = s.get("team", Vector2.INF)
		if s.has("feest"):
			_spel.kraak.vier(s.doel, _spel.speler.hoogte)
	if s.has("tijd"):
		tijd_over = s.tijd
	if s.has("sterren") and _spel.politie.sterren() < s.sterren:
		_spel.politie.misdaad((s.sterren - _spel.politie.hitte) / _spel.team.ster_factor(), true)
	_mag_botsen = s.get("voorzichtig", -1)
	botsingen = 0
	gewacht = 0.0
	_kwijt = 0.0
	_dichtbij = 0.0
	_klem = 0.0
	over = s.get("doelen", []).duplicate()
	_praat = s.get("praat", []).duplicate()
	_praat_tijd = 5.0
	for id: String in s.get("geef", {}):
		_spel.gadgets.heb[id] = maxi(_spel.gadgets.aantal(id), s.geef[id])
		_spel.gadgets.gekozen = id
	knallen.clear()
	for plek: Array in s.get("knal", []):
		knallen.append(_zet_doelauto(s.knal_auto, plek[0], plek[1]))
	if s.has("til"):
		lading = _zet_doelauto(s.til, s.til.plek, s.til.hoek)
		_trein = false
	elif s.has("til_trein"):
		lading = null
		_trein = true
	if s.has("uur"):
		_spel.klimaat.uur = s.uur
	if s.has("weer"):
		_spel.klimaat.zet_weer(s.weer)
	_boef_weg()
	if s.has("boef"):
		_zet_boef(s.boef)
	if s.has("begin"):
		_wagen_weg()
	if s.has("wagen"):
		_wagen_weg()
		wagen = Doelwit.new(_spel, s.wagen)
	_dieren_weg()
	if s.has("aai"):
		_zet_dieren(s)
	nood.begin(s)
	if s.get("sirene", false) and in_goede_auto() and _spel.auto.heeft_sirene():
		_spel.auto.zwaailicht = true
	route = PackedVector2Array()
	_route_tijd = 0.0
	veranderd.emit()


## Een geparkeerde auto om op te blazen of op te tillen.
func _zet_doelauto(g: Dictionary, plek: Vector2, hoek: float) -> Auto:
	for a in _spel.wagenpark.rond(plek, 4.0):
		var b := _spel.verkeer.van(a)
		if b:
			_spel.verkeer.weg_ermee(b)
		elif a != _spel.auto and not a.van_speler:
			_spel.wagenpark.verwijder(a)
			_spel.zichtbaar.erase(a)
	var a := Auto.new(g.soort, g.kleur)
	a.pos = plek
	a.hoek = hoek
	a.hoogte = _spel.terrein.bereken(plek.x, plek.y)
	_spel.wagenpark.voeg_toe(a)
	return a


# ---------------------------------------------------------------- aan de magneet

func _trein_los() -> Treinkraan.Los:
	var k := _spel.magneet.kraan
	return k.hangt if k.hangt else k.losse[0] if not k.losse.is_empty() else null


## Hangt wat je moet dragen nu aan de magneet?
func _hangt() -> bool:
	return _spel.magneet.kraan.hangt != null if _trein else lading != null and _spel.magneet.draagt(lading)


## Is het er nog? (Niet in zee gevallen, en de trein niet terug op het spoor.)
func _lading_weg() -> bool:
	if _trein:
		var los := _trein_los()
		return los == null or los.staat == Treinkraan.Staat.TERUG
	return lading == null or not _spel.wagenpark.is_van_ons(lading)


func _waar_lading() -> Vector2:
	if not _trein:
		return lading.pos if lading else Vector2.INF
	var los := _trein_los()
	if los:
		return los.trein.lagen[1].pos
	return _dichtste(_spel.spoor.treinen.map(func(t): return t.lagen[1].pos), _spel.speler_pos())


## De stappen `til`, `til_trein`, `draag` en `neer`. True = gelukt.
func _tik_lading(s: Dictionary) -> bool:
	if s.has("til") or s.has("til_trein"):
		if s.has("til") and _lading_weg():
			mislukt("die auto is er niet meer")
			return false
		return _hangt()
	if _lading_weg():
		mislukt("de trein staat weer op de rails" if _trein else "de auto ligt in zee. Gelukkig kon hij zwemmen")
		return false
	if not s.has("neer"):
		return _hangt() and _waar_lading().distance_to(s.doel) <= s.straal
	var staat := _trein_los().staat == Treinkraan.Staat.LIGT if _trein else not lading.in_lucht and not _hangt()
	return staat and _waar_lading().distance_to(s.doel) <= s.straal


## Is dit de boef die je nu moet pakken?
func is_boef(v: Voetganger) -> bool:
	return boef != null and boef.v == v


func _zet_boef(p: Vector2) -> void:
	if p == Vector2.INF and wagen:                 # hij springt uit de vluchtauto
		var a := wagen.auto
		if wagen.rijdt():
			_spel.verkeer._laat_los(wagen.bestuurder)
			_spel.verkeer.bestuurders.erase(wagen.bestuurder)
		a.snelheid = 0.0
		var kant := a.rechts() * (a.breedte * 0.5 + 0.8)
		p = a.pos + (kant if (a.pos + kant).distance_to(_spel.speler_pos()) > (a.pos - kant).distance_to(_spel.speler_pos()) else -kant)
	boef = Boef.new(_spel, p)


func _boef_weg() -> void:
	if boef:
		boef.laat_los()
		boef = null


func _wagen_weg() -> void:
	if wagen:
		wagen.laat_los()
		wagen = null


func _dieren_weg() -> void:
	for d in dieren:
		d.vast = false
	dieren.clear()


## Precies `aai` dieren rond het doel, op plekken waar ze kunnen staan.
func _zet_dieren(s: Dictionary) -> void:
	for i in 400:
		if dieren.size() >= s.aai:
			return
		var p: Vector2 = s.doel + Vector2.from_angle(i * 2.4) * (1.5 + i * 0.06)
		if (i % 7 == 0 or i > 60) and _spel.dieren._past(s.dier, p):
			var d := _spel.dieren.maak(s.dier, p)
			d.vast = true
			dieren.append(d)
			_spel.dieren.lijst.append(d)


func stop() -> void:
	nood.ruim_op()
	for a in knallen:
		if _spel.wagenpark.is_van_ons(a) and a != _spel.auto and a.pos.distance_to(_spel.speler_pos()) > 60.0:
			_spel.wagenpark.verwijder(a)
	knallen.clear()
	lading = null
	_trein = false
	_praat = []
	_boef_weg()
	_wagen_weg()
	_dieren_weg()
	if actief and actief.heel_team:
		_spel.kraak.herstel()
		_spel.kraak.uit_de_grot()
		_spel.politie.hitte = 0.0                  # meteen verder kunnen vanaf het tussenpunt
	var dienst := actief.dienst if actief else null
	actief = null
	tijd_over = 0.0
	route = PackedVector2Array()
	veranderd.emit()
	if dienst:
		dienst.afgelopen()


func mislukt(waarom: String) -> void:
	if actief:
		var punt: int = verder.get(actief.id, 0)
		var verder_kan := "\nJe kunt verder vanaf het laatste punt (T = telefoon)" if punt > 0 else ""
		if actief.dienst:
			_spel.melding.emit("Dienst voorbij: " + waarom + verder_kan)
		else:
			uitslag.emit("MISSIE MISLUKT", waarom.left(1).to_upper() + waarom.substr(1) + verder_kan, false)
		stop()


## Bij een dienst is een fout niet meteen het einde: op naar de volgende patiënt.
func _fout(waarom: String, bij_dienst: String) -> void:
	if actief == null or actief.dienst == null:
		mislukt(waarom)
	elif actief.dienst.misser(bij_dienst):
		actief.stappen.resize(nr + 1)
		actief.dienst._nieuwe_rit()
		nr += 1
		_begin_stap()
	else:
		stop()


func _stap_klaar() -> void:
	var s := stap()
	if actief.dienst:
		actief.dienst.stap_klaar(s)
	nr += 1
	if nr < actief.stappen.size():
		if s.has("klaar"):
			_spel.melding.emit(s.klaar)
		_begin_stap()
		return
	var m := actief
	var eerste := not gedaan.has(m.id)
	gedaan[m.id] = true
	verder.erase(m.id)
	stop()
	uitslag.emit("MISSIE GESLAAGD!", "%s\nRespect +%d" % [m.naam, 10 if eerste else 1], true)
	_spel.verdien(m.beloning if eerste else m.beloning / 4, s.get("klaar", ""))
	if m.poppetje and not _spel.team.vrij.has(m.poppetje):
		_spel.team.speel_vrij(m.poppetje)
		_spel.melding.emit("Nieuw in je team: %s!  (wisselen: T = telefoon)" % _spel.team.naam(m.poppetje))
		if _spel.team.vrij.size() == Team.LEDEN.size():
			_spel.melding.emit("Het team is compleet! Oma heeft een plan: kijk bij De Vulkaankraak")
	if m.heel_team:
		if eerste:
			_spel.gouden_auto()
		_spel.uitgespeeld.emit()


func tik(dt: float) -> void:
	if actief == null or not _spel.mag_sturen():
		return
	if tijd_over > 0.0:
		tijd_over -= dt
		if tijd_over <= 0.0:
			_fout("de tijd is op", stap().get("op", ""))
			return
	var s := stap()
	_praat_tijd -= dt
	if _praat_tijd <= 0.0 and not _praat.is_empty():
		_praat_tijd = 8.0
		_spel.melding.emit(_praat.pop_front())
	if wijs() != Vector2.INF:
		_werk_route_bij(dt, wijs())
	if s.get("geen_sterren", false) and _spel.politie.sterren() > 0:
		mislukt("de politie heeft je door")
		return
	if s.get("jacht", false) and _is_ingehaald(dt):
		mislukt("de politieheli heeft jullie ingehaald!")
		return
	if s.has("stenen") and _spel.kraak.stenen_over() > 0:
		return
	if actief.dienst and not actief.dienst.mag_door(s, dt):
		return
	if wagen:
		wagen.tik(dt)
		if s.get("race", false) and wagen.aangekomen():
			mislukt("de ander was eerder!")
			return
		if (s.has("ram") or s.has("volg") or s.has("schaduw")) and not _tik_wagen(s, dt):
			return
	if boef and not boef.tik(dt):
		if boef.ontsnapt():
			_fout("hij is ontsnapt", s.get("op", ""))
		return
	if nood.totaal > 0:
		nood.tik(dt)
		if nood.nog() > 0:
			return
	if s.has("doelen"):
		for q: Vector2 in over.duplicate():
			if _er_is(s, q):
				over.erase(q)
				if not over.is_empty():
					_spel.melding.emit("Nog %d te gaan" % over.size())
		if not over.is_empty():
			return
	if s.has("aai") and not dieren.is_empty():
		return
	if s.has("knal"):
		for a in knallen.duplicate():
			if a.is_kapot() or not _spel.wagenpark.is_van_ons(a):
				knallen.erase(a)
				if not knallen.is_empty():
					_spel.melding.emit("WOESJ! Nog %d te gaan" % knallen.size())
		if not knallen.is_empty():
			return
	if s.has("volhouden"):
		gewacht += dt
		if gewacht < s.volhouden:
			return
	if s.has("til") or s.has("til_trein") or s.has("draag"):
		if _tik_lading(s):
			_stap_klaar()
		return
	if s.get("trein", false) and _spel.trein == null:
		return
	if s.has("snelheid") and (_spel.te_voet or _spel.auto.km_u() < s.snelheid):
		return
	if s.has("sprong"):
		return                                     # wacht op _bij_stunt
	if s.has("soort") and not in_goede_auto():
		return
	if s.has("aai"):
		_stap_klaar()
		return
	if s.has("ontsnap") and _spel.politie.sterren() > 0:
		return
	if s.has("doel") and not _er_is(s, s.doel):
		return
	if s.get("te_voet", false) and (not _spel.te_voet or _spel.reist()):
		return
	if s.has("boven") and (_spel.speler.hoogte if _spel.te_voet else _spel.auto.hoogte) < s.boven:
		return
	if s.has("wacht"):
		gewacht += dt * _spel.team.kraak_factor()
		if gewacht < s.wacht:
			return
	if s.get("stop", false) and not _spel.te_voet and absf(_spel.auto.snelheid) > 1.5:
		return
	_stap_klaar()


## Zit de politieheli al een tijdje vlak achter je?
func _is_ingehaald(dt: float) -> bool:
	var h := _spel.politie.heli
	var p := _spel.speler_pos()
	var hoog := _spel.speler.hoogte if _spel.te_voet else _spel.auto.hoogte
	var d := INF if h == null else Vector3(h.auto.pos.x, h.auto.hoogte, h.auto.pos.y).distance_to(Vector3(p.x, hoog, p.y))
	_dichtbij = _dichtbij + dt if d < 24.0 else maxf(0.0, _dichtbij - dt)
	return _dichtbij > 7.0


## Ben je bij plek q, op de manier die deze stap vraagt?
func _er_is(s: Dictionary, q: Vector2) -> bool:
	if _spel.speler_pos().distance_to(q) > s.get("straal", 6.0):
		return false
	if _spel.reist() and not s.get("trein", false):
		return false                               # eerst uitstappen
	if s.has("doelen"):                            # bij `doel` kijkt tik() hier zelf naar
		if not in_goede_auto() or (s.get("te_voet", false) and not _spel.te_voet):
			return false
		if s.has("boven") and (_spel.speler.hoogte if _spel.te_voet else _spel.auto.hoogte) < s.boven:
			return false
	# Eroverheen vliegen telt niet: eerst landen.
	return s.get("vliegend", false) or _spel.te_voet or not (_spel.auto.vliegt and _spel.auto.in_lucht)


## De boef rammen, of iemand volgen. Geeft true als het gelukt is.
func _tik_wagen(s: Dictionary, dt: float) -> bool:
	var d := wagen.auto.pos.distance_to(_spel.speler_pos())
	if s.has("ram"):
		# Klemgereden telt ook: hij staat stil en jij staat er vlak naast.
		_klem = _klem + dt if d < 7.0 and absf(wagen.auto.snelheid) < 1.0 and wagen.raak > 0 else 0.0
		if wagen.raak >= s.ram or _klem > 4.0 or not wagen.rijdt():
			wagen.bestuurder.aangekomen = true     # hij geeft het op
			return true
	elif not wagen.rijdt():
		_fout("hij is gestopt", s.get("op", ""))
		return false
	if wagen.aangekomen():
		if s.get("schaduw", false):
			return true
		_fout("hij is ontsnapt", s.get("op", ""))
		return false
	var ver: float = s.get("volg_max", 220.0 if s.has("ram") else 90.0 if s.has("schaduw") else 60.0)
	_kwijt = _kwijt + dt if d > ver else 0.0
	if _kwijt > s.get("volg_kwijt", 6.0):                               # even te ver mag: hij rijdt eerst van je weg
		_fout("je bent hem kwijt", s.get("op", ""))
		return false
	if s.get("schaduw", false):
		_dichtbij = _dichtbij + dt if d < s.get("volg_min", 12.0) else maxf(0.0, _dichtbij - dt * 0.5)
		if _dichtbij > 3.0:
			mislukt("hij heeft je gezien")
		return false
	if s.has("volg"):
		if d <= ver:
			gewacht += dt
		return gewacht >= s.volg
	return false


func in_goede_auto() -> bool:
	return not stap().has("soort") or (not _spel.te_voet and _spel.auto.soort == stap().soort)


## Wat staat er in beeld?
func tekst() -> String:
	var s := stap()
	if s.is_empty():
		return ""
	if (s.has("bak") or s.has("doel") or s.has("doelen") or s.has("ram") or s.has("snelheid") or s.has("sprong") or s.has("til") or s.has("til_trein") or nood.totaal > 0) and not in_goede_auto():
		return "Stap weer in: %s" % Auto.NAMEN[s.soort]
	var t: String = s.tekst
	if s.get("te_voet", false) and not _spel.te_voet:
		t += "  (te voet)"
	if s.has("wacht") and gewacht > 0.0:
		t += "  %d%%" % mini(99, int(100.0 * gewacht / s.wacht))
	if nood.totaal > 1:
		t += "  (%d van %d)" % [nood.totaal - nood.nog(), nood.totaal]
	if s.has("doelen"):
		t += "  (%d van %d)" % [s.doelen.size() - over.size(), s.doelen.size()]
	if s.has("knal"):
		t += "  (%d van %d)" % [s.knal.size() - knallen.size(), s.knal.size()]
	if s.has("volhouden"):
		t += "\nNog %d seconden" % ceili(s.volhouden - gewacht)
	if s.has("draag") and not _hangt() and in_goede_auto() and _waar_lading().distance_to(s.doel) > s.straal:
		t = "Hij is gevallen! Pak hem weer op (G = magneet)"
	if s.has("aai"):
		t += "  (%d van %d)" % [s.aai - dieren.size(), s.aai]
	if boef and boef.kwijt > 1.0:
		t += "\nJe raakt hem kwijt!"
	if wagen:
		if s.has("ram"):
			t += "  (%d van %d keer geraakt)" % [wagen.raak, s.ram]
		elif s.has("volg"):
			t += "  %d%%" % mini(99, int(100.0 * gewacht / s.volg))
		if _dichtbij > 0.5:
			t += "\nNiet zo dichtbij!"
		elif _kwijt > 1.0:
			t += "\nJe raakt hem kwijt!"
	if s.has("stenen") and _spel.kraak.stenen_over() > 0:
		t += "  (nog %d)" % _spel.kraak.stenen_over()
	if s.has("jacht") and _dichtbij > 0.3:
		t += "\nHij zit vlak achter je! Vol gas!"
	if _mag_botsen >= 0 and botsingen > 0:
		t += "  (gebotst: %d van %d)" % [botsingen, _mag_botsen]
	return t


func _bij_stunt(seconden: float) -> void:
	if actief and stap().has("sprong") and in_goede_auto():
		if seconden >= stap().sprong:
			_stap_klaar()
		elif seconden > 0.5:
			_spel.melding.emit("%.1f seconde. Nog iets langer!" % seconden)


func _bij_botsing(kracht: float) -> void:
	if actief and _mag_botsen >= 0 and kracht > 4.0:
		botsingen += 1
		if botsingen > _mag_botsen:
			var au: String = stap().get("kapot", "\"Ik ben misselijk, ik ga wel lopen!\"")
			_fout(au, au)


## Zit je nog op de route naar dit doel? Dan alleen het gereden stuk eraf halen: zoeken kost veel meer.
func _volgt_route(p: Vector2, doel: Vector2) -> bool:
	if route.size() < 3 or route[-1].distance_to(doel) > 12.0:
		return false
	for i in range(1, mini(route.size(), 14)):         # het stuk dat je in een seconde kunt rijden
		if route[i].distance_to(p) < 9.0:
			route = route.slice(i)
			route[0] = p
			return route.size() > 1
	return false


## De route over de weg, voor de minikaart. Een keer per seconde is genoeg.
func _werk_route_bij(dt: float, doel: Vector2) -> void:
	_route_tijd -= dt
	if _route_tijd > 0.0:
		return
	_route_tijd = 1.0
	var p := _spel.speler_pos()
	if _volgt_route(p, doel):
		return
	if not _spel.te_voet and (_spel.auto.vaart or _spel.auto.vliegt):       # recht eropaf
		route = PackedVector2Array([p, doel])
		return
	var banen := _spel.verkeer.banen
	var paden := banen.kortste(p, _spel.auto.vooruit() if not _spel.te_voet else Vector2.ZERO, doel)
	var s: float = paden[0].dichtstbij(p)
	var eind: float = paden[-1].dichtstbij(doel)
	route = PackedVector2Array([p])
	for i in paden.size():
		var pad: Rijbanen.Pad = paden[i]
		var tot := eind if i == paden.size() - 1 else pad.lengte
		var x := s if i == 0 else 0.0
		while x < tot:
			route.append(pad.op(x))
			x += 8.0
	route.append(doel)
