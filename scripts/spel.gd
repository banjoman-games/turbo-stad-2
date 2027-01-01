class_name Spel
extends Node
## De spellogica. Hier gebeurt alles; de weergaven (2D en 3D) lezen alleen uit Spel.
## Draait 60 keer per seconde in _physics_process.

signal melding(tekst: String)
signal geluid(naam: String, plek: Vector2, sterkte: float)   ## een los geluid (zie Geluid)
signal winkel_in(winkel: Winkels.Winkel)
signal gestunt(seconden: float)    ## geland na zoveel seconden in de lucht
signal gebotst(kracht: float)      ## de auto van de speler raakt iets (m/s)
signal geraakt(auto: Auto, kracht: float)   ## de speler rijdt tegen deze auto
signal geheim_veranderd            ## het geheime eiland of de schat is gevonden
signal uitgespeeld                 ## de eindmissie is gelukt: tijd voor het eindscherm
signal ontploft(plek: Vector2, hoogte: float)   ## boem! (zie Ontploffing)
signal verplaatst                  ## de speler staat ineens ergens anders (camera meteen mee)

const START_GELD := 500
const REISTIJD := 2.0              ## zo lang duurt een vlucht op de klok (uur)
const STUNT_TIJD := 0.9            ## zo lang moet je in de lucht zijn voor een stuntbonus (s)
const EIGEN_RISICO := 385          ## zoveel kost een ritje naar het ziekenhuis hoogstens (€)
const ZWAARTEKRACHT := 9.8
const LUCHT_ZWAARTEKRACHT := 13.0  ## iets sterker dan echt: sprongen voelen dan strakker
const HELLING_INVLOED := 0.75      ## hoe sterk een helling de auto afremt of versnelt (1 = echt)
const LOSKOMEN := 0.08             ## zoveel meter moet de grond onder de auto wegvallen om te gaan vliegen
const HARDE_KLAP := 9.0            ## landen sneller dan dit (m/s omlaag) kost snelheid
const ZWARE_LANDING := 13.0        ## harder landen dan dit geeft schade
const DEUK_KLAP := 5.0             ## harder botsen dan dit ook (m/s)
const PIJN_KLAP := 13.0            ## en vanaf hier voelt de bestuurder het zelf
const BOTS_STRAAL := 1.1           ## de auto botst als twee cirkels (voor en achter) met deze straal
const VAL_KLAP := 8.0              ## harder botsen met een fiets of scooter = eraf vallen (m/s)
const BOSJE_SNELHEID := 7.0        ## door een bosje ploeg je langzaam (m/s)
const INSTAP_AFSTAND := 2.0        ## zo dicht moet je bij de auto staan (m vanaf de carrosserie)
const ROL_REM := 9.0               ## zo snel rol je uit (m/s per s)
const ROL_SNELST := 26.0           ## harder rol je nooit
const ROL_PIJN := 1.3              ## leven per m/s die de auto harder reed dan UITSTAP_SNELHEID
const UITSTAP_SNELHEID := 3.0      ## alleen uitstappen als de auto (bijna) stilstaat (m/s)
const GLIJ_REM := 9.0              ## zo snel stopt een weggeduwde auto (m/s per seconde)
const STUITER := 0.35              ## hoeveel van de botssnelheid terugkaatst (0 = plof, 1 = superbal)

var terrein := Terrein.new()
var wegen := Wegen.new(terrein)
var auto := Auto.new()             ## de auto waar de speler in zit, of het laatst in zat
var wagenpark: Wagenpark
var zichtbaar := {}                ## Auto -> true: de auto's in de buurt, voor de weergaven
var auto_afstand := 150.0          ## tot hier zijn auto's zichtbaar (Main zet dit naar de kwaliteit)
var _glijders: Array[Auto] = []    ## aangereden auto's die nog wegglijden
var _zoek_teller := 0
var gebouwen: Gebouwen
var natuur: Natuur
var speler := Poppetje.new()
var voetgangers: Voetgangers
var dieren: Dieren
var huisdier: Huisdier
var skien: Skien                   ## de skipiste in Brrrland
var treintje: Treintje             ## stap 101: pretparktreintje de Hobbelslak
var hondenles: Hondenles           ## stap 104: de lessen van de hondenschool
var ontsnapping: Ontsnapping       ## stap 103: de Klunsbende zoeken met de politieheli
var treinroof: Treinroof           ## stap 102: de Klunsbende op het dak van de Hobbelslak
var optocht: Optocht               ## stap 100: de grote optocht door de stad
var oudjaar: Oudjaar               ## vuurwerk, aftellen en oliebollen op het Knalplein
var kamelen: Kamelen               ## kameelrijden en de kamelenrace in Zandbak
var kraam: Kraam                   ## stap 111: bakken in De Vette Hap
var zeepkist: Zeepkist             ## stap 110: de zeepkistenrace van Mount Puf
var boomhut: Boomhut               ## stap 109: je eigen boomhut in Verstopwoud
var schatjacht: Schatjacht         ## stap 107: de schatkaart in vier stukken
var tempel: Tempel                 ## stap 106: geheim! Nergens in het spel uitleggen
var piramide: Piramide             ## de zalen in de grote piramide
var slee: Slee                     ## de hondenslee en de race op het Glibbermeer
var sneeuwballen: Sneeuwballen     ## en het sneeuwballengevecht ernaast
var kamperen: Kamperen             ## tent, vissen en marshmallows op de camping
var optreden: Optreden             ## meedoen met de hondenshow
var verkeer: Verkeer
var stoplichten: Stoplichten
var buslijn: Buslijn
var politie: Politie
var spoor: Spoor
var trein: Spoor.Trein = null      ## hier zit de speler in (te_voet blijft dan true)
var bus: Verkeer.Bestuurder = null ## of in deze bus van lijn 1
var meerit: Auto = null            ## of in deze brandweerwagen (Dienst)
var klimaat := Klimaat.new()
var winkels: Winkels
var missies: Missies
var bezit: Bezit
var binnen: Binnen                 ## de kamer waar je in rondloopt; `binnen.kamer` null = buiten
var team: Team
var gevangenis: Gevangenis
var boeren: Boeren
var hulp: Hulpdiensten            ## ambulance, brandweer en vuilniswagen
var ambulancedienst: Ambulancedienst
var politiedienst: Politiedienst
var vuilnisdienst: Vuilnisdienst
var taxidienst: Taxidienst
var bezorgdienst: Bezorgdienst
var busdienst: Busdienst
var treindienst: Treindienst
var verblijven: Verblijven          ## de dieren in de dierentuin
var dierendienst: Dierendienst
var races: Races                    ## racen op het circuit
var attracties: Attracties          ## de kermis
var zwempret: Zwempret              ## het zwembad
var achtrit: Achtbaanrit            ## de achtbaan
var spook: Spookrit                 ## het spookhuis op de kermis
var havendienst: Havendienst
var gezond: Gezondheid              ## leven, pijn en het ziekenhuis
var lucht: Luchtverkeer             ## andere vliegtuigen in de lucht
var knal: Ontploffing               ## een kapotte auto brandt en ontploft
var inbraak: Inbraak                ## inbreken in huizen (I op de kaart)
var arrest: Arrestatie              ## handboeien om en met het busje mee
var meubels: Meubels                ## Shitea en je eigen meubels
var magneet: Magneet                ## onder de helikopter, voor containers
var gadgets: Gadgets                ## de rugzak: parachutes, rookbommen, springschoenen...
var kraak: Kraak                    ## de grot, de uitbarsting en het team van de eindmissie
var geld := START_GELD
var geheim := 0                     ## 0 = nog niet gevonden, 1 = eiland gevonden, 2 = ook de schat
var _lucht_tijd := 0.0             ## hoe lang de auto al vliegt (stuntbonus)
var lantaarns: Lantaarns
var fietsplekken: Array = []       ## [plek, hoek]: hier staan fietsen en scooters
var leenplekken: Array[Vector2] = []   ## hier staan de sneeuwscooters en buggy's
var bureaus: Politiebureaus         ## alle politiebureaus; het eerste is dat van Inspecteur Snor
var bureauplek := Vector2.INF       ## hier staat de politieauto bij het bureau
var bureauhoek := 0.0
var ambulanceplek := [Vector2.INF, 0.0]   ## en hier een ambulance, bij het ziekenhuis
var gepakt_tijd := 0.0             ## > 0: je bent net gepakt (het beeld is zwart)
var gepakt_tekst := "GEPAKT!"      ## dat staat er dan in beeld
var _moet_naar_bureau := false
var _moet_naar_ziekenhuis := false
var _rol_pijn := 0.0                ## de klap als je uit een rijdende auto op straat komt
var te_voet := false               ## false = de speler zit in de auto
var van_boven := false             ## Main zet dit in 2D aan: dan loop je de kant op die je indrukt
var in_bosje := false              ## de speler (of zijn auto) staat in een bosje: daar kun je je verstoppen
var kijk := 0.0                    ## zoveel is de camera opzij gedraaid (Kijken; radialen, 0 = recht achter je)
var bediening := true              ## false in het startmenu: de stad leeft, maar jij doet even niet mee
var speeltijd := 0.0
var botsen := true                 ## de meetstand zet dit uit, zodat de testauto overal door kan
var _laatste_land := Vector2.ZERO  ## om na een plons terug te zetten
var _laatste_hoogte := 0.0         ## ...en hoe hoog dat was (een dak of een steiger)


func _init() -> void:
	terrein.wegen = wegen    # vanaf nu houdt het landschap rekening met de wegen
	gebouwen = Gebouwen.new(terrein, wegen)
	spoor = gebouwen.spoor
	natuur = Natuur.new(terrein, wegen, gebouwen)
	wagenpark = Wagenpark.new(wegen, gebouwen)
	voetgangers = Voetgangers.new(self)
	dieren = Dieren.new(self)
	verkeer = Verkeer.new(self)
	stoplichten = Stoplichten.new(wegen, verkeer.banen)
	buslijn = Buslijn.new(self)
	lantaarns = Lantaarns.new(wegen, gebouwen)
	politie = Politie.new(self)
	politie.gepakt.connect(_gepakt)
	winkels = Winkels.new(self)
	gevangenis = Gevangenis.new(self)
	boeren = Boeren.new(self)
	hulp = Hulpdiensten.new(self)
	gezond = Gezondheid.new(self)
	gezond.knock_out.connect(_knock_out)
	gebouwen.garage.doelpunt.connect(func(n: int):
		melding.emit(["GOAL!!! De keeper staat nog in de file.", "GOAL! Je juicht. Beneden denkt iemand dat het onweert.", "GOAL! De scheids zit in de ballenbak.", "GOAL! Dat was nummer %d." % n].pick_random())
		geluid.emit("geld", speler_pos(), 0.7))
	gadgets = Gadgets.new(self)
	magneet = Magneet.new(self)
	inbraak = Inbraak.new(self)
	knal = Ontploffing.new(self)
	lucht = Luchtverkeer.new(self)
	arrest = Arrestatie.new(self)
	bezit = Bezit.new(self)
	meubels = Meubels.new(self)
	team = Team.new(self)
	team.gewisseld.connect(bezit.kleur_huizen)      # elk poppetje heeft zijn eigen huis
	binnen = Binnen.new(self)
	speler = team.maak("tim")
	kraak = Kraak.new(self)
	_zoek_fietsplekken()
	_zoek_leenplekken()
	_zoek_bureauplek()
	ambulancedienst = Ambulancedienst.new(self)
	politiedienst = Politiedienst.new(self)
	vuilnisdienst = Vuilnisdienst.new(self)
	taxidienst = Taxidienst.new(self)
	havendienst = Havendienst.new(self)
	bezorgdienst = Bezorgdienst.new(self)
	missies = Missies.new(self)                      # na de vaste plekken: de ambulance hoort bij een missie
	bureaus = Politiebureaus.new(self)               # als laatste: een gebouw dat nog nergens voor gebruikt wordt
	attracties = Attracties.new(self)
	zwempret = Zwempret.new(self)
	achtrit = Achtbaanrit.new(self)
	spook = Spookrit.new(self)
	busdienst = Busdienst.new(self)                  # kiest een stuk stoep dat nog vrij is
	treindienst = Treindienst.new(self)
	verblijven = Verblijven.new(self)
	dierendienst = Dierendienst.new(self)
	races = Races.new(self)
	huisdier = Huisdier.new(self)                    # kiest ook een gebouw dat nog vrij is
	optreden = Optreden.new(self)
	kamperen = Kamperen.new(self)
	skien = Skien.new(self)
	sneeuwballen = Sneeuwballen.new(self)
	slee = Slee.new(self)
	kamelen = Kamelen.new(self)
	oudjaar = Oudjaar.new(self)
	optocht = Optocht.new(self)
	treintje = Treintje.new(self)
	treinroof = Treinroof.new(self)
	ontsnapping = Ontsnapping.new(self)
	hondenles = Hondenles.new(self)
	piramide = Piramide.new(self)
	tempel = Tempel.new(self)
	schatjacht = Schatjacht.new(self)
	boomhut = Boomhut.new(self)
	zeepkist = Zeepkist.new(self)
	kraam = Kraam.new(self)


func _ready() -> void:
	auto.pos = wegen.start_pos
	auto.hoek = wegen.start_hoek
	auto.hoogte = terrein.hoogte(auto.pos)
	_laatste_land = auto.pos
	_laatste_hoogte = auto.hoogte
	for a in wagenpark.rond(auto.pos, 8.0):    # de startplek vrijhouden
		wagenpark.verwijder(a)
	auto.van_speler = true
	wagenpark.voeg_toe(auto)
	wagenpark.vul_vliegveld()
	wagenpark.vul_steigers()
	wagenpark.vul_fietsen(fietsplekken)
	wagenpark.vul_verre_landen(leenplekken)
	bureaus.vul_autos()
	Shitea.vul_autos(self)
	wagenpark.vul_bureau(ambulanceplek[0], ambulanceplek[1], Auto.Soort.AMBULANCE)
	wagenpark.vul_bureau(vuilnisdienst.baas.plek[0], vuilnisdienst.baas.plek[1], Auto.Soort.VUILNIS)
	wagenpark.vul_bureau(taxidienst.baas.plek[0], taxidienst.baas.plek[1], Auto.Soort.TAXI)
	wagenpark.vul_bureau(bezorgdienst.baas.plek[0], bezorgdienst.baas.plek[1], Auto.Soort.BESTEL)
	wagenpark.vul_bureau(busdienst.baas.plek[0], busdienst.baas.plek[1], Auto.Soort.BUS)
	wagenpark.vul_bureau(Kazerne.wagenplek(0)[0], Kazerne.wagenplek(0)[1], Auto.Soort.BRANDWEER, Kazerne.VLOER)
	zoek_zichtbare()


## Bij de haltes, de winkels, het vliegveld en de haven: steeds drie plekken naast elkaar.
func _zoek_fietsplekken() -> void:
	var bij: Array[Vector2] = [wegen.start_pos, Vliegveld.TERMINAL, Terrein.HAVENSTAD, Haven.KADE.position]
	for h in buslijn.haltes:
		bij.append(h.pos)
	for w in winkels.winkels:
		if not w.soort in [Winkels.Soort.HUIS, Winkels.Soort.TICKETS, Winkels.Soort.INBRAAK, Winkels.Soort.MEUBELS, Winkels.Soort.PIRAMIDE]:
			bij.append(w.pos)
	for st in spoor.stations:
		bij.append(spoor.pos(st.s, 14.0))
	for midden in bij:
		for i in 24 * 16:                          # steeds grotere kringen
			var hoek := i * TAU / 16.0
			var p := midden + Vector2.from_angle(hoek) * (4.0 + i / 16)
			var opzij := Vector2.from_angle(hoek).orthogonal() * 0.95
			if [-1.0, 0.0, 1.0].all(func(k: float) -> bool: return _fiets_past(p + opzij * k)):
				for k: float in [-1.0, 0.0, 1.0]:
					fietsplekken.append([p + opzij * k, hoek])
				break


## In de verre landen: bij het vliegveld (twee), het dorp, het meer en de berg.
func _zoek_leenplekken() -> void:
	for land in VerreLanden.LANDEN:
		for q: Vector2 in [VerreLanden.TERMINAL + Vector2(15, -12), VerreLanden.TERMINAL + Vector2(15, -18), VerreLanden.DORP + Vector2(0, 28),
				VerreLanden.MEER + Vector2(-72, -8), VerreLanden.BERG + Vector2(-88, 20)]:
			var midden := VerreLanden.plek(land, q)
			for i in 20 * 12:
				var p := midden + Vector2.from_angle(i * TAU / 12.0) * (i / 12) * 1.5
				var h := terrein.bereken(p.x, p.y)
				if wegen.afstand_tot_weg(p) > 2.5 and h > 1.0 and gebouwen.vrij(p, 2.4) and natuur.botsing(p, 2.0, h) == Vector2.ZERO \
						and wagenpark.rond(p, 5.0).is_empty() and leenplekken.all(func(l): return l.distance_to(p) > 5.0):
					leenplekken.append(p)
					break


func _zoek_bureauplek() -> void:
	var p := stoepplek(politie.bureau_pos)
	bureauplek = p[0]
	bureauhoek = p[1]
	ambulanceplek = stoepplek(gezond.ziekenhuis_pos)


## Een vrije parkeerplek langs de stoeprand, zo dicht mogelijk bij `bij`: [plek, hoek].
func stoepplek(bij: Vector2) -> Array:
	var pad := verkeer.banen.dichtstbij(bij, Vector2.ZERO)
	var s := pad.dichtstbij(bij)
	for i in 30:                                   # langs de stoeprand, steeds iets verder van de deur
		var ver := s + (i / 2 + 2) * 2.0 * (1.0 if i % 2 == 0 else -1.0)
		if ver < 3.0 or ver > pad.lengte - 3.0:
			continue
		var voor := (pad.op(ver + 1.0) - pad.op(ver - 1.0)).normalized()
		var kant := signf((bij - pad.op(ver)).dot(voor.orthogonal()))
		for opzij: float in [3.8, 8.8]:            # die laatste als de deur aan de overkant ligt
			var p := pad.op(ver) + voor.orthogonal() * kant * opzij
			if wegen.afstand_tot_weg(p) > 0.9 and gebouwen.vrij(p, 2.0) and natuur.botsing(p, 2.0, terrein.bereken(p.x, p.y)) == Vector2.ZERO and wagenpark.rond(p, 4.5).is_empty() \
					and winkels.winkels.all(func(w): return w.pos.distance_to(p) > 8.0):      # anders opent E de winkel
				return [p, voor.angle()]
	return [Vector2.INF, 0.0]


func _fiets_past(p: Vector2) -> bool:
	var d := wegen.afstand_tot_weg(p)
	if d < 1.4 or d > 12.0 or not gebouwen.vrij(p, 1.0) or not wagenpark.rond(p, 3.4).is_empty():
		return false
	if winkels.winkels.any(func(w): return w.pos.distance_to(p) < 2.5 or w.parkeer.any(func(q): return q[0].distance_to(p) < 5.0)) or fietsplekken.any(func(f): return f[0].distance_to(p) < 6.0):
		return false
	var h := terrein.bereken(p.x, p.y)
	return h > 0.6 and natuur.botsing(p, 1.0, h) == Vector2.ZERO and not natuur.in_bosje(p)


var _mocht_sturen := true
var _vorige_frame := 0               ## stond het spel stil (menu), dan zit hier een gat

func _physics_process(dt: float) -> void:
	if bediening:
		speeltijd += dt
	# De knop waarmee je net een menu sloot (A of B), mag niet ook nog springen of instappen betekenen.
	var frame := Engine.get_physics_frames()
	var vers := _mocht_sturen and frame - _vorige_frame <= 1
	_vorige_frame = frame
	_mocht_sturen = mag_sturen()
	if vers and mag_sturen() and Input.is_action_just_pressed("in_uitstappen"):
		wissel_in_uit()
	if vers and mag_sturen() and Input.is_action_just_pressed("spring"):
		hup()
	if spook.bezig:                            # in het spookhuis staat de straat ook stil
		spook.tik(dt)
		klimaat.tik(dt)
		return
	if binnen.kamer:                           # de straat staat stil zolang je binnen bent
		binnen.tik(dt)
		klimaat.tik(dt)
		gezond.rust(dt)
		gepakt_tijd = maxf(0.0, gepakt_tijd - dt)
		return
	if mag_sturen() and Input.is_action_just_pressed("gadget"):
		if not te_voet and auto.heeft_sirene():
			auto.zwaailicht = not auto.zwaailicht
		elif treintje.rijdt_zelf():
			treintje.fluit()
		elif ontsnapping.in_heli():
			ontsnapping.knop()
		elif not te_voet and auto.soort == Auto.Soort.HELI:
			magneet.knop()
		elif hondenles.bezig():
			pass                                   # een hond heeft geen rugzak
		else:
			gadgets.gebruik()
	gadgets.tik(dt)
	team.tik(dt)
	_tik_auto(dt)
	magneet.tik(dt)
	wagenpark.verplaatst(auto)
	_tik_glijders(dt)
	_zoek_teller += 1
	if _zoek_teller % 15 == 0:
		zoek_zichtbare()
		_kijk_geheim()
	treindienst.tik(dt)
	spoor.tik(dt, speler_pos())
	if trein:
		_tik_reis()
	elif te_voet and not schatjacht.vast() and not boomhut.vast() and not boomhut.glijdt() and not zeepkist.bezig() and not kraam.bakt and bus == null and meerit == null and attracties.rit == Attracties.Rit.NIETS and zwempret.rit == Zwempret.Rit.NIETS and not achtrit.mee and not speler.slaapt and not kamperen.vast() and skien.rit == Skien.Rit.NIETS and not sneeuwballen.vast() and slee.rit == Slee.Rit.NIETS and kamelen.rit == Kamelen.Rit.NIETS and not oudjaar.vast() and not optocht.op_wagen and not treintje.mee and not treinroof.op_dak() and not hondenles.zweeft():
		_tik_speler(dt)
	stoplichten.tijd += dt
	vuilnisdienst.baas.tik(dt, vuilnisdienst.bezig())
	taxidienst.baas.tik(dt, taxidienst.bezig())
	havendienst.baas.tik(dt, havendienst.bezig())
	bezorgdienst.tik(dt)
	busdienst.baas.tik(dt, busdienst.bezig())
	voetgangers.tik(dt)
	dieren.tik(dt)
	huisdier.tik(dt)
	optreden.tik(dt)
	kamperen.tik(dt)
	skien.tik(dt)
	sneeuwballen.tik(dt)
	slee.tik(dt)
	kamelen.tik(dt)
	oudjaar.tik(dt)
	optocht.tik(dt)
	boeren.tik(dt)
	hulp.tik(dt)
	knal.tik(dt)
	lucht.tik(dt)
	if VerreLanden.van(speler_pos()) != klimaat.land:
		klimaat.naar_land(VerreLanden.van(speler_pos()))
	klimaat.tik(dt)
	winkels.tik(dt)
	Auto.weg_grip = klimaat.grip() * (0.35 if VerreLanden.op_ijs(auto.pos) else 1.0)
	verkeer.tik(dt)
	buslijn.tik(dt)
	treintje.tik(dt)
	treinroof.tik(dt)
	ontsnapping.tik(dt)
	hondenles.tik(dt)
	tempel.tik()
	schatjacht.tik(dt)
	boomhut.tik(dt)
	zeepkist.tik(dt)
	kraam.tik(dt)
	if bus:
		_tik_busrit()
	if meerit:
		speler.pos = meerit.pos
		speler.hoogte = meerit.hoogte
		speler.hoek = meerit.hoek
	attracties.tik(dt)
	zwempret.tik(dt)
	achtrit.tik(dt)
	verblijven.tik(dt)
	dierendienst.tik(dt)
	races.tik(dt)
	if gepakt_tijd <= 0.0 and not arrest.bezig():
		politie.tik(dt)
	if gepakt_tijd > 0.0:
		gepakt_tijd -= dt
		if gepakt_tijd <= 1.0 and _moet_naar_bureau:
			_naar_bureau()
		if gepakt_tijd <= 1.0 and _moet_naar_ziekenhuis:
			_naar_ziekenhuis()
	arrest.tik(dt)
	if binnen.kamer:                           # net in de cel op het bureau gezet
		return
	gezond.tik(dt)
	gevangenis.tik(dt)
	gebouwen.kazerne.tik(self, dt)
	gebouwen.garage.tik(self, dt)
	gebouwen.hekken.tik(dt, self)
	missies.tik(dt)
	kraak.tik(dt)
	inbraak.tik(dt)
	var p := speler.pos if te_voet else auto.pos
	in_bosje = not reist() and not (speler.in_lucht if te_voet else auto.in_lucht) and natuur.in_bosje(p)
	in_bosje = in_bosje or (not reist() and (team.onzichtbaar() or gadgets.in_rook(p)))


## Ben je op het geheime eiland, of zelfs bij de schatkist?
func _kijk_geheim() -> void:
	if geheim == 2 or not mag_sturen():
		return
	var d := speler_pos().distance_to(Eilanden.GEHEIM)
	if geheim == 0 and d < Eilanden.GEHEIM_STRAAL:
		geheim = 1
		melding.emit("Ontdekt: het geheime eiland %s!" % Eilanden.GEHEIM_NAAM)
		geheim_veranderd.emit()
	elif geheim == 1 and te_voet and d < 2.5:
		geheim = 2
		verdien(100000, "een schatkist!")
		geheim_veranderd.emit()


## Doet jouw toetsenbord mee? Niet in het startmenu en niet als je net gepakt bent.
func mag_sturen() -> bool:
	return bediening and gepakt_tijd <= 0.0 and not arrest.houdt_vast()


## Gepakt: even zwart beeld, en dan zit je in de gevangenis.
func _gepakt() -> void:
	geluid.emit("gepakt", speler_pos(), 0.7)
	if arrest.begin():
		return
	gepakt_tekst = "GEPAKT!"
	gepakt_tijd = 3.0
	_moet_naar_bureau = true


## Je leven is op: zwart beeld, en je wordt wakker in het ziekenhuis.
func _knock_out() -> void:
	gepakt_tekst = "KNOCK-OUT!"
	gepakt_tijd = 3.0
	geluid.emit("gepakt", speler_pos(), 0.5)
	_moet_naar_ziekenhuis = true


func _naar_ziekenhuis() -> void:
	gevangenis.weg()
	arrest.stop()
	_moet_naar_ziekenhuis = false
	politie.wis()
	var rekening := mini(geld, EIGEN_RISICO)
	geld -= rekening
	gezond.beter()
	zet_neer(gezond.ziekenhuis_pos, (gezond.ziekenhuis_pos - gezond.ziekenhuis.pos).angle())
	binnen.ga_ziekenhuis()
	melding.emit("De ambulance bracht je hierheen. Zuster Pleister: \"Zo, weer zo goed als nieuw!\"" + ("  Rekening: %s" % Winkels.euro(rekening) if rekening > 0 else ""))


func _naar_bureau() -> void:
	_moet_naar_bureau = false
	var aantal := politie.sterren()
	politie.wis()
	gevangenis.opsluiten(aantal)


## Zet de speler te voet op plek p (ook op een dak); de camera springt mee.
func zet_neer(p: Vector2, hoek: float) -> void:
	binnen.uit()
	_auto_aan_de_grond()
	trein = null
	bus = null
	meerit = null
	speler.slaapt = false
	te_voet = true
	speler.pos = p
	speler.hoogte = grond_onder(p, 300.0)
	speler.hoek = hoek
	speler.snelheid = 0.0
	speler.vz = 0.0
	speler.in_lucht = false
	speler.zwemt = false
	speler.klimt = null
	speler.parachute = false
	speler.rolt = false
	zoek_zichtbare()
	verplaatst.emit()


## De prijs voor de eindmissie: een gouden sportwagen voor de deur van City Platzak.
func gouden_auto() -> void:
	var a := Auto.new(Auto.Soort.SPORT, Color(1.0, 0.78, 0.15))
	a.zet_upgrades({"motor": Auto.MAX_UPGRADE, "remmen": Auto.MAX_UPGRADE, "banden": Auto.MAX_UPGRADE})
	var p := stoepplek(gebouwen.bord_pos)
	a.pos = p[0] if p[0] != Vector2.INF else wegen.start_pos
	a.hoek = p[1]
	a.hoogte = terrein.hoogte(a.pos)
	wagenpark.voeg_toe(a)
	bezit.neem(a)
	zoek_zichtbare()
	melding.emit("Voor de deur staat een cadeau: de Gouden Frikandelwagen!")


## Weggehaald? Dan staat er weer een nieuwe klaar: vliegtuigen, boten, fietsen, sneeuwscooters, de politieauto.
func vul_aan() -> void:
	wagenpark.vul_vliegveld()
	wagenpark.vul_steigers()
	wagenpark.vul_fietsen(fietsplekken)
	wagenpark.vul_verre_landen(leenplekken)
	bureaus.vul_autos()
	Shitea.vul_autos(self)
	wagenpark.vul_bureau(ambulanceplek[0], ambulanceplek[1], Auto.Soort.AMBULANCE)
	wagenpark.vul_bureau(vuilnisdienst.baas.plek[0], vuilnisdienst.baas.plek[1], Auto.Soort.VUILNIS)
	wagenpark.vul_bureau(taxidienst.baas.plek[0], taxidienst.baas.plek[1], Auto.Soort.TAXI)
	wagenpark.vul_bureau(bezorgdienst.baas.plek[0], bezorgdienst.baas.plek[1], Auto.Soort.BESTEL)
	wagenpark.vul_bureau(busdienst.baas.plek[0], busdienst.baas.plek[1], Auto.Soort.BUS)
	wagenpark.vul_bureau(Kazerne.wagenplek(0)[0], Kazerne.wagenplek(0)[1], Auto.Soort.BRANDWEER, Kazerne.VLOER)
	boeren.vul_trekkers()
	magneet.kraan.herstel()


## Met het vliegtuig naar een ander land (Reisscherm roept dit aan als het beeld helemaal bedekt is).
func reis(land: int) -> void:
	binnen.uit()
	_auto_aan_de_grond()
	bus = null
	meerit = null
	te_voet = true
	speler.pos = VerreLanden.aankomst(land)
	speler.hoogte = terrein.hoogte(speler.pos)
	speler.hoek = PI if land == VerreLanden.Land.THUIS else 0.0
	speler.snelheid = 0.0
	speler.vz = 0.0
	speler.in_lucht = false
	speler.parachute = false
	speler.rolt = false
	klimaat.uur += REISTIJD
	if klimaat.uur >= 24.0:
		klimaat.uur -= 24.0
		klimaat.dag += 1
	klimaat.naar_land(land)
	vul_aan()
	_vul_omgeving()
	verplaatst.emit()


## De speler staat opeens ergens anders: verkeer, mensen en dieren horen nu daar.
func _vul_omgeving() -> void:
	for b in verkeer.bestuurders.duplicate():
		verkeer.weg_ermee(b)
	voetgangers.mensen.clear()
	politie.laatst_gezien = speler.pos
	lucht.opnieuw()
	zoek_zichtbare()
	voetgangers.vul()
	dieren.opnieuw()
	verkeer.vul()
	zoek_zichtbare()


## Verder spelen met een ander poppetje: je begint bij hem thuis. Heeft hij geen huis, dan loopt hij ergens op straat.
## (Tijdens een missie wissel je gewoon op de plek waar je bent.)
func wissel_poppetje(id: String) -> void:
	if zit_vast() or not team.wissel(id):
		return
	var huis := bezit.huis_van(id)
	if missies.actief:
		melding.emit("Je bent nu %s" % team.naam(id))
		return
	zet_neer(huis.pos if huis else _ergens_op_straat(), randf() * TAU)
	if VerreLanden.van(speler.pos) != klimaat.land:
		klimaat.naar_land(VerreLanden.van(speler.pos))
	_vul_omgeving()
	if huis:
		binnen.thuis(huis)
		melding.emit("Welkom thuis, %s!" % team.naam(id))
	else:
		melding.emit("%s loopt ergens in %s. Een eigen huis koop je bij een W op de kaart" % [team.naam(id), Gebieden.naam(speler.pos)])


## Waarom kun je nu niet snel naar huis? "" = het kan.
func niet_naar_huis() -> String:
	var huis := bezit.huis_van(team.wie)
	if huis == null:
		return "koop eerst een huis"
	if zit_vast():
		return "je zit vast"
	if missies.actief or hulp.dienst.bezig():
		return "eerst dit afmaken"
	if politie.sterren() > 0:
		return "eerst de politie kwijt"
	if inbraak.binnen():
		return "eerst dit huis uit"
	if binnen.kamer and binnen.winkel == huis:
		return "je bent er al"
	if spook.bezig or reist():
		return "eerst uitstappen"
	if speler.in_lucht if te_voet else auto.in_lucht:
		return "eerst landen"
	return ""


## Snel reizen (telefoon): je staat meteen in je eigen huis. Reed je, dan staat je auto voor de deur.
func naar_huis() -> void:
	if niet_naar_huis() != "":
		return
	var huis := bezit.huis_van(team.wie)
	var a := auto
	var mee := not te_voet and not a.vliegt and not a.vaart and not a.is_kapot() and VerreLanden.van(a.pos) == VerreLanden.van(huis.pos)
	zet_neer(huis.pos, 0.0)
	mee = mee and bezit.zet_klaar(a, huis)
	klimaat.uur += 0.5
	if klimaat.uur >= 24.0:
		klimaat.uur -= 24.0
		klimaat.dag += 1
	if VerreLanden.van(huis.pos) != klimaat.land:
		klimaat.naar_land(VerreLanden.van(huis.pos))
	vul_aan()
	_vul_omgeving()
	binnen.thuis(huis)
	melding.emit("Thuis! Je auto staat voor de deur" if mee else "Oost west, thuis best!")


## Zit je in de cel op het bureau of in de gevangenis?
func zit_vast() -> bool:
	return gevangenis.zit or arrest.bezig()


## Een vrij plekje op een stoep in de stad.
func _ergens_op_straat() -> Vector2:
	for poging in 400:
		var weg: Wegen.Weg = wegen.wegen.pick_random()
		if weg.punten.size() < 12:
			continue
		var i := randi_range(4, weg.punten.size() - 6)
		if VerreLanden.van(weg.punten[i]) != VerreLanden.Land.THUIS or Voetgangers.drukte(weg.punten[i]) < 0.3:
			continue                       # alleen waar het gezellig druk is, en nooit in een ver land
		var voor := (weg.punten[i + 1] - weg.punten[i]).normalized()
		var p := weg.punten[i] + voor.orthogonal() * (weg.breedte * 0.5 + 2.6) * (1.0 if randf() < 0.5 else -1.0)
		var h := terrein.bereken(p.x, p.y)
		if h > 0.8 and wegen.afstand_tot_weg(p) > 1.2 and gebouwen.vrij(p, 0.8) and _duw_speler(p, h) == Vector2.ZERO:
			return p
	return wegen.start_pos


# ---------------------------------------------------------------- geld

func verdien(bedrag: int, waarmee: String) -> void:
	geld += bedrag
	melding.emit("+ %s  %s" % [Winkels.euro(bedrag), waarmee])
	geluid.emit("geld", speler_pos(), 0.6)


## Betaal als je genoeg hebt; geeft terug of het gelukt is.
func betaal(bedrag: int) -> bool:
	if bedrag > geld:
		return false
	geld -= bedrag
	geluid.emit("geld", speler_pos(), 0.6)
	return true


## Het vrije plekje rond een gebouw dat het dichtst bij de straat ligt.
func voordeur(g: Gebouwen.Gebouw) -> Vector2:
	if g.deur:
		var stoep := g.deur.pos + g.deur.naar * 1.1
		if natuur.botsing(stoep, 0.6, g.deur.hoogte) == Vector2.ZERO:
			return stoep
	var beste := g.pos
	var kortst := INF
	var l := g.lagen[0]
	for i in 24:
		var p := l.pos + Vector2.from_angle(i * TAU / 24.0) * (l.maat.length() * 0.5 + 1.0)
		var d := wegen.afstand_tot_weg(p)
		if d > 1.0 and (d < kortst or beste == g.pos) and gebouwen.vrij(p, 0.6) and natuur.botsing(p, 0.6, terrein.bereken(p.x, p.y)) == Vector2.ZERO:
			kortst = d
			beste = p
	return beste


# ---------------------------------------------------------------- opslaan en laden

func bewaar() -> Dictionary:
	if _moet_naar_bureau:
		_naar_bureau()             # niet ontsnappen door snel op te slaan
	if _moet_naar_ziekenhuis:
		_naar_ziekenhuis()
	var mijn := ontsnapping.eigen_auto()
	if mijn == null:
		mijn = treintje.eigen_auto()
	# Vlieg je boven zee? Dan begin je straks weer waar je het laatst op het land stond.
	var boven_zee := mijn.in_lucht and Terrein.is_water(terrein.hoogte(mijn.pos) - 0.3)
	var plek := _laatste_land if boven_zee else mijn.pos
	var voeten := Vector3(speler.pos.x, speler.pos.y, speler.hoogte)
	if trein:                      # straks begin je op het perron van het dichtstbijzijnde station
		voeten = spoor.perron(spoor.dichtste_station(trein.s), 1.0)
	if bus:                        # of bij de volgende halte
		var h := buslijn.volgende_halte(bus)
		voeten = Vector3(h.pos.x, h.pos.y, terrein.hoogte(h.pos))
	if meerit:                     # of voor de deur van de kazerne
		var k := Kazerne.plek(Vector2(-7.0, 9.5))
		voeten = Vector3(k.x, k.y, terrein.hoogte(k) + 0.5)
	if attracties.rit != Attracties.Rit.NIETS:      # of naast het reuzenrad
		var k := Kermis.plek(Kermis.RAD_IN)
		voeten = Vector3(k.x, k.y, Kermis.VLOER)
	if zwempret.rit != Zwempret.Rit.NIETS or speler.duikt:      # of bij de kleedhokjes
		var k := Zwembad.plek(Zwembad.KLEED_IN)
		voeten = Vector3(k.x, k.y, Zwembad.VLOER)
	if skien.rit != Skien.Rit.NIETS:      # of beneden bij de skilift
		voeten = Skien.veilig()
	if slee.rit != Slee.Rit.NIETS:        # of bij Slee-Sjaan
		voeten = Slee.veilig()
	if kamelen.rit != Kamelen.Rit.NIETS:  # of bij Kamelen-Kamiel
		voeten = kamelen.veilig()
	if optocht.op_wagen:           # of op het Knalplein
		voeten = optocht.veilig()
	if treintje.mee or treintje.rijdt_zelf():      # of op het station van de Hobbelslak
		voeten = treintje.veilig()
	if ontsnapping.in_heli():      # of bij de gevangenispoort
		voeten = ontsnapping.veilig()
	if hondenles.bezig():          # of bij Juf Kluif
		voeten = hondenles.veilig()
	if treinroof.op_dak():         # of op het perron bij de kermis
		voeten = treinroof.veilig()
	if boomhut.glijdt():           # of onder de boomhut
		voeten = boomhut.veilig()
	if zeepkist.bezig():           # of bij Monteur Moer
		voeten = Zeepkist.veilig()
	if kraam.bakt:                 # of bij Tante Bep
		voeten = Kraam.veilig()
	if achtrit.mee:                # of op het perron van de achtbaan
		var k := Achtbaan.plek(Achtbaan.IN)
		voeten = Vector3(k.x, k.y, Achtbaan.VLOER + Achtbaan.PERRON_HOOG)
	return {
		"versie": 1,
		"speeltijd": speeltijd,
		"sterren": politie.hitte,
		"geld": geld,
		"echte_prijzen": true,
		"leven": gezond.leven,
		"gevangenis": gevangenis.bewaar(),
		"gadgets": gadgets.bewaar(),
		"containers": magneet.bewaar(),
		"inbraak": inbraak.bewaar(),
		"meubels": meubels.bewaar(),
		"geheim": geheim,
		"missies": missies.gedaan.keys(),
		"ambulance_record": ambulancedienst.record,
		"politie_record": politiedienst.record,
		"vuilnis_record": vuilnisdienst.record,
		"taxi_record": taxidienst.record,
		"bezorg_record": bezorgdienst.record,
		"bus_record": busdienst.record,
		"trein_record": treindienst.record,
		"dier_record": dierendienst.record,
		"race": {"gewonnen": races.gewonnen, "overwinningen": races.record, "ronde": races.beste_ronde},
		"kermis": attracties.bewaar(),
		"huisdieren": huisdier.bewaar(),
		"hondenshow": optreden.bewaar(),
		"camping": kamperen.bewaar(),
		"skien": skien.bewaar(),
		"sneeuwballen": sneeuwballen.bewaar(),
		"slee": slee.bewaar(),
		"kamelen": kamelen.bewaar(),
		"oudjaar": oudjaar.bewaar(),
		"optocht": optocht.bewaar(),
		"treintje": treintje.bewaar(),
		"treinroof": treinroof.bewaar(),
		"ontsnapping": ontsnapping.bewaar(),
		"hondenles": hondenles.bewaar(),
		"piramide": piramide.bewaar(),
		"tempel": tempel.bewaar(),
		"schatjacht": schatjacht.bewaar(),
		"boomhut": boomhut.bewaar(),
		"zeepkist": zeepkist.bewaar(),
		"kraam": kraam.bewaar(),
		"zwembad": zwempret.bewaar(),
		"achtbaan": achtrit.bewaar(),
		"spookhuis": spook.bewaar(),
		"haven_record": havendienst.record,
		"brandweer_record": hulp.dienst.record,
		"missiepunt": missies.verder.duplicate(),
		"uiterlijk": speler.uiterlijk(),
		"uur": klimaat.uur,
		"dag": klimaat.dag,
		"weer": klimaat.weer,
		"gebied": Gebieden.naam(speler_pos()),
		"te_voet": te_voet or treintje.rijdt_zelf() or ontsnapping.in_heli(),
		"speler": [voeten.x, voeten.y, voeten.z, speler.hoek],
		"auto": Bezit.auto_bewaar(mijn).merged({"plek": [plek.x, plek.y, _laatste_hoogte if boven_zee else mijn.hoogte, mijn.hoek]}, true),
		"bezit": bezit.bewaar(),
		"team": team.bewaar(),
	}


## Begin een spel: met de gegevens uit bewaar(), of met {} helemaal opnieuw.
func begin(d: Dictionary) -> void:
	inbraak.wis()
	arrest.stop()
	binnen.uit()
	inbraak.begin(d.get("inbraak", {}))
	meubels.begin(d.get("meubels", {}))
	for b in verkeer.bestuurders.duplicate():
		verkeer.weg_ermee(b)
	trein = null
	bus = null
	politie.wis()
	politie.hitte = clampf(d.get("sterren", 0.0), 0.0, Politie.MAX_STERREN)
	gepakt_tijd = 0.0
	_moet_naar_bureau = false
	_moet_naar_ziekenhuis = false
	gezond.beter()
	gezond.leven = clampf(d.get("leven", Gezondheid.MAX), 1.0, Gezondheid.MAX)
	in_bosje = false
	voetgangers.mensen.clear()
	boeren.opnieuw()
	hulp.opnieuw()
	_glijders.clear()
	for a in wagenpark.autos.duplicate():
		if a.van_speler:                   # de auto's van het vorige potje
			wagenpark.verwijder(a)
	speeltijd = d.get("speeltijd", 0.0)
	klimaat.uur = clampf(d.get("uur", Klimaat.START_UUR), 0.0, 23.99)
	klimaat.dag = int(d.get("dag", 1))
	klimaat.zet_weer(clampi(int(d.get("weer", 0)), 0, 4) as Klimaat.Weer)
	var a_d: Dictionary = d.get("auto", {})
	auto = Bezit.auto_laad(a_d)
	var plek: Array = a_d.get("plek", [])
	if plek.size() == 4:
		auto.pos = Vector2(plek[0], plek[1])
		auto.hoogte = 0.0 if auto.vaart else grond_onder(auto.pos, plek[2])
		auto.hoek = plek[3]
	else:
		auto.pos = wegen.start_pos
		auto.hoek = wegen.start_hoek
		auto.hoogte = terrein.hoogte(auto.pos)
	auto.van_speler = true
	for a in wagenpark.rond(auto.pos, 5.0):
		wagenpark.verwijder(a)
	wagenpark.voeg_toe(auto)
	bezit.begin(d.get("bezit", {}))
	vul_aan()
	_laatste_land = auto.pos
	_laatste_hoogte = auto.hoogte
	politie.laatst_gezien = auto.pos
	team.begin(d.get("team", {}), d.get("uiterlijk", {}))
	bezit.begin_huizen(d.get("bezit", {}))
	geld = int(d.get("geld", START_GELD))
	if d.has("geld") and not d.has("echte_prijzen"):       # een vak van voor de realistische prijzen: spaargeld omrekenen
		geld *= Missies.LOON
	geheim = clampi(int(d.get("geheim", 0)), 0, 2)
	geheim_veranderd.emit()
	missies.stop()
	kraak.herstel()
	missies.verder = {}
	ambulancedienst.record = int(d.get("ambulance_record", 0))
	politiedienst.record = int(d.get("politie_record", 0))
	vuilnisdienst.record = int(d.get("vuilnis_record", 0))
	taxidienst.record = int(d.get("taxi_record", 0))
	bezorgdienst.record = int(d.get("bezorg_record", 0))
	busdienst.record = int(d.get("bus_record", 0))
	treindienst.record = int(d.get("trein_record", 0))
	dierendienst.record = int(d.get("dier_record", 0))
	races.laad(d.get("race", {}))
	attracties.begin(d.get("kermis", {}))
	optreden.begin(d.get("hondenshow", {}))
	kamperen.begin(d.get("camping", {}))
	skien.begin(d.get("skien", {}))
	sneeuwballen.begin(d.get("sneeuwballen", {}))
	slee.begin(d.get("slee", {}))
	kamelen.begin(d.get("kamelen", {}))
	oudjaar.begin(d.get("oudjaar", {}))
	optocht.begin(d.get("optocht", {}))
	treinroof.begin(d.get("treinroof", {}))
	ontsnapping.begin(d.get("ontsnapping", {}))
	hondenles.begin(d.get("hondenles", {}))
	treintje.begin(d.get("treintje", {}))
	piramide.begin(d.get("piramide", {}))
	tempel.begin(d.get("tempel", {}))
	schatjacht.begin(d.get("schatjacht", {}))
	boomhut.begin(d.get("boomhut", {}))
	zeepkist.begin(d.get("zeepkist", {}))
	kraam.begin(d.get("kraam", {}))
	huisdier.begin(d.get("huisdieren", {}))
	zwempret.begin(d.get("zwembad", {}))
	achtrit.begin(d.get("achtbaan", {}))
	spook.begin(d.get("spookhuis", {}))
	havendienst.record = int(d.get("haven_record", 0))
	havendienst.geleverd.clear()
	havendienst.vlak = {}
	hulp.dienst.record = int(d.get("brandweer_record", 0))
	var punten: Dictionary = d.get("missiepunt", {})
	for id: String in punten:
		missies.verder[id] = int(punten[id])
	missies.gedaan.clear()
	for id: String in d.get("missies", []):
		missies.gedaan[id] = true
	_lucht_tijd = 0.0
	speler.rolt = false
	_rol_pijn = 0.0
	var s: Array = d.get("speler", [])
	te_voet = d.get("te_voet", false) and s.size() == 4
	if te_voet:
		speler.pos = Vector2(s[0], s[1])
		speler.hoogte = grond_onder(speler.pos, s[2])
		speler.hoek = s[3]
		speler.peil = Zwembad.peil(speler.pos)
		speler.hoogte = maxf(speler.hoogte, speler.peil + DRIJF)
		speler.zwemt = grond_onder(speler.pos, speler.hoogte) < speler.peil + DRIJF
	kraak.uit_de_grot()
	gevangenis.begin(d.get("gevangenis", {}))
	gadgets.begin(d.get("gadgets", {}))
	magneet.begin(d.get("containers", []))
	klimaat.land = VerreLanden.van(speler_pos())
	klimaat.zet_weer(klimaat.weer)              # nu pas weten we in welk land
	zoek_zichtbare()
	voetgangers.vul()
	dieren.opnieuw()
	verkeer.vul()
	zoek_zichtbare()


# ---------------------------------------------------------------- te voet

## Waar de speler nu is: het poppetje, of de auto waar hij in zit. Voor camera's en later de politie.
func speler_pos() -> Vector2:
	return speler.pos if te_voet else auto.pos


## Zwemmen: dieper dan dit kun je niet staan, dus blijf je drijven (hoogte van je voeten).
const SPRING := 5.2                  ## omhoog bij een sprong (m/s): ruim een meter hoog
const DRIJF := -1.15
const KANT := 3.2                   ## zo hoog mag een steiger of kade zijn om eruit te klimmen

## In ondiep water loop je langzaam, in diep water zwem je. Kapitein Kees is het snelst.
func _tik_water(s: Poppetje, rennen: bool) -> void:
	s.peil = Zwembad.peil(s.pos)
	var g := grond_onder(s.pos, s.hoogte) - s.peil
	s.zwemt = g < DRIJF
	if g > -0.15:
		return
	s.schaatsen = false
	s.wiel_factor = lerpf(1.0, 0.5 if rennen else 0.8, clampf(-g, 0.0, 1.0)) * (1.35 if team.wie == "kees" else 1.0)


## Zwem je tegen een steiger of kade aan, dan klim je erop.
func _klim_op_de_kant(s: Poppetje) -> void:
	var in_bad := Zwembad.bad(s.pos) >= 0 and s.hoogte < s.peil        # daar mag je ook uit als je kunt staan
	if not (s.zwemt or in_bad) or s.snelheid < 0.5:
		return
	for ver: float in [0.7, 1.2, 1.7, 2.2]:
		var q := s.pos + s.vooruit() * ver
		var top := gebouwen.dak(q, s.peil + (0.5 if in_bad else KANT))
		if top > s.peil + 0.1 and _duw_speler(q, top).length() < 0.01:
			s.pos = q
			s.hoogte = top
			s.zwemt = false
			geluid.emit("plons", q, 0.3)
			return


## Heel ver uit de kust en moe? De reddingsboot brengt je naar het dichtstbijzijnde strand.
func _roep_reddingsboot() -> void:
	if politie.sterren() > 0:
		melding.emit("Nu niet: de reddingsboot is vrienden met de politie")
		return
	geluid.emit("toeter", speler.pos, 0.6)
	_spoel_aan()
	melding.emit("De reddingsboot zet je op het strand. \"Volgende keer zwembandjes om!\"")


## De dichtstbijzijnde auto waar je nu in kunt stappen, of null.
func instap_auto() -> Auto:
	if not te_voet or reist():
		return null
	var beste: Auto = null
	var beste_d := INSTAP_AFSTAND
	for a in wagenpark.rond(speler.pos, 16.0):
		var d := _van_auto_af(a, speler.pos).length()
		if a.vaart:
			d -= 2.5                               # vanaf het strand een klein stukje waden
		if d < INSTAP_AFSTAND and not treintje.is_trein(a) and (a != ontsnapping.heli or ontsnapping.bezig()) and not a.in_lucht and absf(a.snelheid) < 5.0 and absf(speler.hoogte - a.hoogte) < 1.5:
			if a == auto and missies.actief and a.soort == missies.stap().get("soort", -1):
				d -= 10.0                              # je eigen wagen van de missie gaat voor
			if d < beste_d:
				beste = a
				beste_d = d
	return beste


func _stap_in(a: Auto) -> void:
	auto.snelheid = 0.0                    # de vorige auto blijft staan waar hij staat
	auto.onbemand = false
	a.onbemand = false
	auto.zijslip = 0.0
	auto.turbo_actief = false
	_glijders.erase(a)
	a.glij = Vector2.ZERO
	a.glij_draai = 0.0
	auto = a
	_laatste_land = a.pos
	_laatste_hoogte = terrein.hoogte(a.pos) if is_nan(a.hoogte) else a.hoogte
	boeren.gestolen(a)
	var bestuurder := verkeer.van(a)
	if bestuurder:                         # er zit iemand in: eruit!
		verkeer.stap_uit(bestuurder)
	if not a.van_speler:
		a.van_speler = true
		politie.gestolen(a)
		if bestuurder == null and team.steelt_stil():
			melding.emit("Gekraakt: %s! Niemand merkte iets" % a.naam())
		var ernst := 1.0 if bestuurder else 0.3 if a.tweewieler else 0.6
		if bestuurder != null or not team.steelt_stil():
			politie.misdaad(ernst + (0.5 if a.soort == Auto.Soort.POLITIE else 0.0), bestuurder != null)
			melding.emit("Gestolen: %s!" % a.naam())
	te_voet = false
	speler.snelheid = 0.0
	geluid.emit("klik" if a.tweewieler else "deur", a.pos, 0.6)
	if a.soort == Auto.Soort.PASSAGIER:
		melding.emit("Omroep: \"Hier spreekt uw piloot. Eh... wie bent U?\" (vaart maken, dan spatie = omhoog)")
	elif a.soort == Auto.Soort.VLIEGTUIG:
		melding.emit("Eerst vaart maken op de baan, dan spatie = omhoog, Shift = omlaag")
	elif a.heeft_sirene():
		melding.emit("G = sirene")
	elif a.vliegt and a != ontsnapping.heli:
		melding.emit("Spatie = omhoog, Shift = omlaag, G = magneet")


func wissel_in_uit() -> void:
	if spook.bezig:
		spook.doe()
		return
	if binnen.kamer:
		binnen.doe()
		return
	if arrest.doe():
		return
	if gevangenis.zit and not gevangenis.vlucht:
		gevangenis.betaal_borg()
		return
	if trein and treindienst.bezig():
		treindienst.doe()
		return
	if trein:
		_verlaat_trein()
		return
	if bus:
		_verlaat_bus()
		return
	if hondenles.doe() or tempel.doe() or schatjacht.doe() or boomhut.doe() or zeepkist.doe() or kraam.doe() or hulp.dienst.doe() or bezorgdienst.doe() or optreden.doe() or kamperen.doe() or skien.doe() or sneeuwballen.doe() or slee.doe() or kamelen.doe() or optocht.doe() or treinroof.doe() or ontsnapping.doe() or treintje.doe() or oudjaar.doe() or attracties.doe() or zwempret.doe() or achtrit.doe():
		return
	if te_voet and speler.rolt and gadgets.ruimte() < 8.0:
		return                                     # eerst uitrollen
	if te_voet and speler.in_lucht:
		gadgets.open_parachute()
		return
	if not te_voet and auto.vliegt and auto.in_lucht:
		_spring()
		return
	var klaar := spoor.instap(speler.pos, speler.hoogte) if te_voet else null
	if klaar:
		_neem_trein(klaar)
		return
	var lijn1 := open_bus()
	if lijn1:
		_neem_bus(lijn1)
		return
	var winkel := winkels.bij(speler.pos, speler.hoogte) if te_voet else null
	if winkel and winkel.soort == Winkels.Soort.INBRAAK:
		if politie.sterren() > 0:
			melding.emit("Eerst de politie afschudden!")
		else:
			inbraak.probeer(winkel)
	elif winkel:
		var omkleden := winkel.soort in [Winkels.Soort.KLEDING, Winkels.Soort.KAPPER] or (winkel.soort == Winkels.Soort.HUIS and bezit.van_mij(winkel))
		if politie.sterren() > 0 and not omkleden:
			melding.emit("Eerst de politie afschudden!")
		elif politie.sterren() > 0 and politie.gezien:
			melding.emit("Niet nu, ze zien je! Eerst uit het zicht")
		else:
			binnen.ga(winkel)
	elif bij_ziekenhuis():
		if politie.sterren() > 0:
			melding.emit("Eerst de politie afschudden!")
		else:
			if ambulancedienst.bezig():        # klaar met werken
				missies.stop()
			binnen.ga(null)
	elif bij_bureau():
		if politie.sterren() > 0:
			melding.emit("Daar naar binnen? Met al die sterren?")
		else:
			if politiedienst.bezig():
				missies.stop()
			binnen.ga_bureau()
	elif vuilnisdienst.baas.naast() or taxidienst.baas.naast() or havendienst.baas.naast() or bezorgdienst.baas.naast() or busdienst.baas.naast() or treindienst.baas.naast() or dierendienst.baas.naast() or races.baas.naast():
		if politie.sterren() > 0:
			melding.emit("\"Raak eerst die agenten maar kwijt!\"")
		elif taxidienst.baas.naast():
			taxidienst.begin()
		elif havendienst.baas.naast():
			havendienst.begin()
		elif bezorgdienst.baas.naast():
			bezorgdienst.begin()
		elif busdienst.baas.naast():
			busdienst.begin()
		elif treindienst.baas.naast():
			treindienst.begin()
		elif dierendienst.baas.naast():
			dierendienst.begin()
		elif races.baas.naast():
			races.begin()
		else:
			vuilnisdienst.begin()
	elif te_voet:
		var a := instap_auto()
		var dier := dieren.aaibaar()
		if a:
			_stap_in(a)
		elif verblijven.doe():
			pass
		elif dier:
			dieren.aai(dier)
		elif huisdier.doe():
			pass
		elif speler.zwemt:
			_roep_reddingsboot()
	elif auto.in_lucht or absf(auto.snelheid) > UITSTAP_SNELHEID:
		_rol_eruit()
	else:
		_stap_uit()


## Sta je voor de deur van het ziekenhuis?
func bij_bureau() -> bool:
	return te_voet and not reist() and bureaus.bij_deur(speler.pos) != null


func bij_ziekenhuis() -> bool:
	return te_voet and not reist() and speler.pos.distance_to(gezond.ziekenhuis_pos) < Winkels.BIJ_DE_DEUR


# ---------------------------------------------------------------- de trein

func _neem_trein(t: Spoor.Trein) -> void:
	if politie.sterren() > 0:
		melding.emit("Eerst de politie afschudden!")
		return
	trein = t
	speler.snelheid = 0.0
	speler.vz = 0.0
	speler.in_lucht = false
	geluid.emit("dingdong", speler.pos, 0.7)
	if betaal(Spoor.PRIJS):
		melding.emit("Kaartje gekocht: %s. Volgende halte: %s" % [Winkels.euro(Spoor.PRIJS), spoor.stations[t.doel].naam])
	else:
		melding.emit("Geen geld voor een kaartje... Volgende halte: %s" % spoor.stations[t.doel].naam)
	_tik_reis()


func _tik_reis() -> void:
	speler.pos = trein.lagen[1].pos
	speler.hoogte = spoor.hoogte(trein.s) + Spoor.VLOER
	speler.hoek = wrapf(spoor.hoek(trein.s) + (0.0 if trein.richting > 0 else PI), -PI, PI)


func _verlaat_trein() -> void:
	if trein.station < 0:
		melding.emit("Wacht tot de trein stilstaat bij %s" % spoor.stations[trein.doel].naam)
		return
	var plek := spoor.perron(trein.station, spoor.opzij(trein.s, trein.richting))
	speler.pos = Vector2(plek.x, plek.y)
	speler.hoogte = plek.z
	trein = null
	geluid.emit("dingdong", speler.pos, 0.7)


# ---------------------------------------------------------------- de bus

## Zit de speler als passagier in de trein, de bus of de brandweerwagen?
func reist() -> bool:
	return trein != null or bus != null or meerit != null or attracties.rit != Attracties.Rit.NIETS or zwempret.rit != Zwempret.Rit.NIETS or achtrit.mee or skien.rit != Skien.Rit.NIETS or slee.rit != Slee.Rit.NIETS or kamelen.rit != Kamelen.Rit.NIETS or optocht.op_wagen or treintje.mee or treinroof.op_dak() or boomhut.glijdt() or zeepkist.bezig() or kraam.bakt or hondenles.zweeft()


## Een bus met open deuren waar je nu in kunt. (Moet je voor een missie een bus hebben? Dan steel je hem.)
func open_bus() -> Verkeer.Bestuurder:
	if not te_voet or reist() or speler.in_lucht or missies.stap().get("soort", -1) == Auto.Soort.BUS:
		return null
	return buslijn.instap(speler.pos)


func _neem_bus(b: Verkeer.Bestuurder) -> void:
	if politie.sterren() > 0:
		melding.emit("Chauffeur: \"Geen boeven in mijn bus!\"")
		return
	bus = b
	speler.snelheid = 0.0
	speler.vz = 0.0
	b.schrik = minf(b.schrik, 2.0)               # iedereen zit: rijden maar
	geluid.emit("deur", speler.pos, 0.7)
	var halte := buslijn.volgende_halte(b).naam
	if betaal(Buslijn.PRIJS):
		melding.emit("Piep! %s. Volgende halte: %s" % [Winkels.euro(Buslijn.PRIJS), halte])
	else:
		melding.emit("Geen geld? Vooruit, ga maar zitten. Volgende halte: %s" % halte)
	_tik_busrit()


func _tik_busrit() -> void:
	speler.pos = bus.auto.pos
	speler.hoogte = bus.auto.hoogte
	speler.hoek = bus.auto.hoek
	if not verkeer.bestuurders.has(bus):         # aangereden en gestrand
		melding.emit("De bus is stuk. Iedereen eruit!")
		_zet_naast_bus()


func _verlaat_bus() -> void:
	if buslijn.staat_stil(bus):
		_zet_naast_bus()
	else:
		geluid.emit("dingdong", speler.pos, 0.5)
		melding.emit("PING! Uitstappen kan bij %s" % buslijn.volgende_halte(bus).naam)


func _zet_naast_bus() -> void:
	zet_naast(bus.auto)


## Een passagier stapt uit, naast deze auto.
func zet_naast(a: Auto) -> void:
	bus = null
	meerit = null
	geluid.emit("deur", a.pos, 0.7)
	for r: float in [1.0, 1.8, 2.6]:
		for kant: float in [1.0, -1.0]:              # rechts is de stoep
			for langs: float in [3.5, 0.0, -3.0]:
				var p := a.pos + a.rechts() * (a.breedte * 0.5 + r) * kant + a.vooruit() * langs
				var h := grond_onder(p, a.hoogte)
				if absf(h - a.hoogte) < 1.5 and not Terrein.is_water(h) and _duw_speler(p, h) == Vector2.ZERO:
					speler.pos = p
					speler.hoogte = h
					speler.hoek = (a.rechts() * kant).angle()
					return
	zet_neer(stoepplek(a.pos)[0], a.hoek)


## Eerst links (de kant van de bestuurder), anders rechts, achter of voor de auto.
func _stap_uit(netjes := true) -> void:
	if auto.heeft_sirene():
		auto.zwaailicht = false
	var opzij := auto.rechts() * (auto.breedte * 0.5 + 0.7)
	var langs := auto.vooruit() * (auto.lengte * 0.5 + 0.7)
	var plekken: Array[Vector2] = [-opzij, opzij, -langs, langs]
	if auto.vaart:                             # uit de boot: naar een steiger of strand dichtbij
		for r: float in [2.0, 3.0, 4.0, 5.0, 6.0, 7.0]:
			for i in 16:
				plekken.append(Vector2.from_angle(auto.hoek + i * TAU / 16.0) * r)
	for o: Vector2 in plekken:
		var p := auto.pos + o
		var h := grond_onder(p, auto.hoogte)
		if absf(h - auto.hoogte) > (1.9 if auto.vaart else 1.0) or Terrein.is_water(h) or _duw_speler(p, h) != Vector2.ZERO:
			continue
		speler.pos = p
		speler.hoogte = h
		speler.hoek = auto.hoek
		speler.snelheid = 0.0
		speler.vz = 0.0
		speler.in_lucht = false
		te_voet = true
		if netjes:
			geluid.emit("klik" if auto.tweewieler else "deur", p, 0.6)
		return
	if auto.vaart and terrein.hoogte(auto.pos - opzij) < DRIJF:       # dan maar het water in
		speler.pos = auto.pos - opzij
		speler.hoogte = DRIJF
		speler.hoek = (-opzij).angle()
		speler.snelheid = 0.0
		speler.vz = 0.0
		speler.in_lucht = false
		speler.zwemt = true
		te_voet = true
		geluid.emit("plons", speler.pos, 0.7)
		return
	melding.emit("Vaar eerst naar een strand of steiger" if auto.vaart else "Geen plek om uit te stappen")


## In een voertuig is de springknop (A) ook boost.
func wil_boost() -> bool:
	return mag_sturen() and not te_voet and (Input.is_action_pressed("turbo") or Input.is_action_pressed("spring"))


## Een sprongetje, buiten en binnen.
func hup() -> void:
	if treinroof.spring():
		return
	var s := binnen.loper if binnen.kamer else speler
	if spook.bezig or schatjacht.vast() or boomhut.vast() or zeepkist.bezig() or kraam.bakt or hondenles.vast() or kamperen.vast() or sneeuwballen.vast() or oudjaar.vast() or s.in_lucht or s.rolt or not binnen.kamer and (not te_voet or reist() or s.zwemt or s.klimt):
		return
	s.vz = SPRING
	s.in_lucht = true
	s.springt = true


## Uit een vliegtuig of heli springen kan altijd. Het toestel zakt daarna vanzelf naar de grond.
func _spring() -> void:
	var opzij := auto.rechts() * (auto.breedte * 0.5 + 1.5)
	for p: Vector2 in [auto.pos - opzij, auto.pos + opzij, auto.pos - auto.vooruit() * (auto.lengte * 0.5 + 1.5)]:
		if _duw_speler(p, auto.hoogte) != Vector2.ZERO:
			continue
		speler.pos = p
		speler.hoogte = auto.hoogte
		speler.hoek = auto.hoek
		speler.snelheid = auto.snelheid * 0.6
		speler.vz = minf(auto.vz, 0.0)
		speler.in_lucht = true
		speler.parachute = false
		te_voet = true
		geluid.emit("deur", p, 0.6)
		if gadgets.ruimte() > 15.0:
			melding.emit("Geronimo!" if gadgets.aantal("parachute") > 0 else "Geronimo! O jee... geen parachute!")
		return
	melding.emit("Hier kun je er niet uit")


## Uit een rijdende auto: je rolt over de straat en de auto rijdt zonder jou door.
func _rol_eruit() -> void:
	var opzij := auto.rechts() * (auto.breedte * 0.5 + 0.8)
	for kant: Vector2 in [-opzij, opzij]:              # het liefst aan de kant van het stuur
		var p := auto.pos + kant
		if _duw_speler(p, auto.hoogte).length() > 0.05:
			continue
		var v := auto.vooruit() * auto.snelheid + auto.rechts() * auto.zijslip
		speler.pos = p
		speler.hoogte = auto.hoogte + 0.3
		speler.rol_v = (v * 0.85).limit_length(ROL_SNELST) + kant.normalized() * 2.5
		speler.hoek = speler.rol_v.angle()
		speler.rol_hoek = 0.0
		speler.rolt = true
		speler.snelheid = 0.0
		speler.vz = 2.0 + maxf(auto.vz, 0.0) * (1.0 if auto.in_lucht else 0.0)
		speler.in_lucht = true
		speler.springt = false
		speler.parachute = false
		_rol_pijn = (v.length() - UITSTAP_SNELHEID) * ROL_PIJN
		te_voet = true
		auto.onbemand = true
		if auto.heeft_sirene():
			auto.zwaailicht = false
		gezond._veilig = 2.0                           # je eigen auto rijdt je niet meteen omver
		geluid.emit("deur", p, 0.8)
		melding.emit(["Ik stap hier uit!", "Geen tijd om te stoppen!", "Koprooool!"][randi() % 3])
		zoek_zichtbare()
		return
	melding.emit("Hier kun je er niet uit")


## Koprollend over de grond. Botsen, vallen en water regelt _tik_speler, net als bij het lopen.
func _tik_rol(s: Poppetje, dt: float) -> void:
	if s.parachute:
		s.rolt = false
		return
	if s.in_lucht:
		s.vz -= LUCHT_ZWAARTEKRACHT * dt
	else:
		if _rol_pijn > 0.0:                            # de eerste klap op de straat
			geluid.emit("landing", s.pos, 0.7)
			gezond.pijn(_rol_pijn)
			_rol_pijn = 0.0
		s.rol_v = s.rol_v.move_toward(Vector2.ZERO, ROL_REM * dt)
	var duw := _duw_speler(s.pos + s.rol_v * dt, s.hoogte)
	if duw.length() > 0.01:                            # tegen een muur, boom of auto
		var n := duw.normalized()
		var vn := s.rol_v.dot(n)
		if vn < 0.0:
			s.rol_v -= n * vn * 1.3
			if vn < -5.0:
				geluid.emit("klap", s.pos, 0.5)
				gezond.pijn((-vn - 5.0) * ROL_PIJN)
	s.pos += s.rol_v * dt
	if s.rol_v.length() > 1.0:
		s.hoek = s.rol_v.angle()
	var draai := clampf(s.rol_v.length() * 1.6, 7.0, 15.0) * dt
	if s.rol_v.length() < 1.5 and not s.in_lucht and s.rol_hoek + draai >= TAU:
		s.rolt = false                                 # weer op je voeten
		s.rol_hoek = 0.0
		return
	s.rol_hoek = fposmod(s.rol_hoek + draai, TAU)


## In zee gevallen: je spoelt aan op het dichtstbijzijnde strand.
func _spoel_aan() -> void:
	var grens := VerreLanden.GEBIED[VerreLanden.van(speler.pos)].grow(-10.0)
	var r := 3.0
	while r < 2600.0:
		for i in 24:
			var p := speler.pos + Vector2.from_angle(i * TAU / 24.0) * r
			if not grens.has_point(p):
				continue
			var h := terrein.bereken(p.x, p.y)
			if h > 0.6 and not Eilanden.is_lava(p, h) and _duw_speler(p, h) == Vector2.ZERO:
				zet_neer(p, (p - speler.pos).angle())
				return
		r += maxf(3.0, r * 0.06)
	zet_neer(_laatste_land, 0.0)


## De voeten raken iets na een val van v m/s.
func _speler_landt(g: float, v: float) -> void:
	var zacht := speler.parachute
	speler.parachute = false
	var van_knal := knal.gelanceerd
	knal.gelanceerd = false
	speler.peil = Zwembad.peil(speler.pos)
	if speler.duikt:
		zwempret.geland(Terrein.is_water(g - speler.peil), v)
		speler.zwemt = g - speler.peil < DRIJF
	elif Terrein.is_water(g - speler.peil):
		speler.rolt = false
		_rol_pijn = 0.0
		geluid.emit("plons", speler.pos, 0.8)
		speler.zwemt = g - speler.peil < DRIJF
		if v > 5.0:
			melding.emit("Plons!")
		gezond.val(v * 0.6)                        # water is zachter dan straat
	elif Eilanden.is_lava(speler.pos, g):
		_spoel_aan()
		melding.emit("Au, heet! Dat was lava")
		gezond.pijn(40.0)
	elif zacht:
		speler.snelheid = minf(speler.snelheid, 3.0)
		geluid.emit("landing", speler.pos, 0.3)
		melding.emit("Zachte landing!")
	elif van_knal:
		knal.landing(v)
	else:
		gezond.val(v - (Gadgets.VEREN_HULP if gadgets.draagt("veren") else 0.0))


## Loop je terwijl de camera opzij kijkt, dan draait het poppetje snel die kant op (de camera blijft staan).
func draai_bij(s: Poppetje, dt: float, voor: float) -> void:
	if absf(voor) > 0.1:
		var d := clampf(kijk, -12.0 * dt, 12.0 * dt)
		s.hoek = wrapf(s.hoek + d, -PI, PI)
		kijk -= d


func _tik_speler(dt: float) -> void:
	var s := speler
	var oud := s.pos
	if not s.rolt and _tik_klim(s, dt):
		return
	s.springt = s.springt and s.in_lucht and not s.parachute and s.vz > -8.0
	var gleed := s.glijdt
	s.glijdt = s.in_lucht and not s.rolt and (gebouwen.kazerne.glijd(s, dt) or boomhut.ladder_af(s, dt))
	if s.rolt:
		_tik_rol(s, dt)
	elif s.glijdt:
		s.springt = false
		if not gleed and gebouwen.kazerne.bij_paal(s.pos):
			melding.emit("Wieeee!")
	elif s.duikt:
		zwempret.tik_duik(s, dt)
		s.pos += s.vooruit() * s.snelheid * dt
	elif s.in_lucht and not s.springt:
		gadgets.tik_lucht(s, dt)
		s.pos += s.vooruit() * s.snelheid * dt
	else:
		if s.springt:
			s.vz -= LUCHT_ZWAARTEKRACHT * dt
		var rennen := mag_sturen() and Input.is_action_pressed("turbo")
		var voor := Input.get_axis("loop_achteruit", "loop_vooruit") if mag_sturen() else 0.0
		var opzij := Input.get_axis("links", "rechts") if mag_sturen() else 0.0
		if not s.springt:
			_tik_water(s, rennen)
		if van_boven:
			s.tik_richting(dt, Vector2(opzij, -voor), rennen)
		else:
			draai_bij(s, dt, voor)
			s.tik_draaien(dt, voor, opzij, rennen)
	if team.is_sterk() and s.snelheid > 3.0:
		_duw_auto_weg(s)
	s.pos += _duw_speler(s.pos, s.hoogte)
	var grens := VerreLanden.GEBIED[VerreLanden.van(oud)].grow(-5.0)
	s.pos = s.pos.clamp(grens.position, grens.end)

	if s.in_lucht:
		s.zwemt = false
	else:
		_klim_op_de_kant(s)
	s.peil = Zwembad.peil(s.pos)
	var g := maxf(grond_onder(s.pos, s.hoogte), s.peil + DRIJF)
	# Door lava lopen kan niet, en in een hoek geklemd kom je nooit door een muur.
	if not s.in_lucht and Eilanden.is_lava(s.pos, g) or _duw_speler(s.pos, s.hoogte).length() > 0.05:
		s.pos = oud
		s.snelheid = 0.0
		s.rol_v = Vector2.ZERO
		s.peil = Zwembad.peil(oud)
		g = maxf(grond_onder(oud, s.hoogte), s.peil + DRIJF)
	if not s.in_lucht and g >= s.hoogte - 0.6:
		s.hoogte = g
		s.vz = 0.0
		if s.rolt and g < s.peil - 0.4:     # het water in gerold
			_speler_landt(g, 0.0)
		return
	s.in_lucht = true                          # van een dak gestapt, gesprongen of omver
	if s.vz > 0.0 and s.hoogte + s.vz * dt + 1.55 > gebouwen.plafond(s.pos, s.hoogte):
		s.vz = 0.0                             # hoofd gestoten
	s.hoogte += s.vz * dt
	if s.hoogte <= maxf(g, s.peil) and s.vz <= 0.0:
		var v := -s.vz
		s.in_lucht = false
		s.hoogte = g
		s.vz = 0.0
		_speler_landt(g, v)


## Loop tegen een hek en blijf lopen: hup, eroverheen. Laat je los, dan glijd je weer naar beneden.
func _tik_klim(s: Poppetje, dt: float) -> bool:
	if s.in_lucht or s.zwemt or not te_voet:
		s.klimt = null
		return false
	var kijk := s.vooruit()
	var duwt := mag_sturen() and Input.get_axis("loop_achteruit", "loop_vooruit") > 0.3
	if van_boven:
		var d := Vector2(Input.get_axis("links", "rechts"), Input.get_axis("loop_vooruit", "loop_achteruit"))
		duwt = mag_sturen() and d.length() > 0.3
		kijk = d.normalized() if duwt else kijk
	if s.klimt == null:
		if not duwt:
			return false
		s.klimt = gebouwen.klimbaar(s.pos + kijk * 0.5, s.hoogte)
	var l := s.klimt
	if l == null:
		return false
	var af := Vector2.from_angle(l.hoek).orthogonal()      # van het hek naar jou toe
	if (s.pos - l.pos).dot(af) < 0.0:
		af = -af
	var grond := grond_onder(s.pos, s.hoogte)
	if l.top <= l.bodem or kijk.dot(-af) < 0.35 and s.hoogte <= grond + 0.05:
		s.klimt = null
		return false
	s.snelheid = 0.0
	s.hoek = rotate_toward(s.hoek, (-af).angle(), 8.0 * dt)
	if duwt and kijk.dot(-af) > -0.2:
		s.hoogte += dt * (2.4 if Input.is_action_pressed("turbo") else 1.6)
		s.stap += dt * 2.0
	else:
		s.hoogte = maxf(grond, s.hoogte - 3.0 * dt)
		if s.hoogte <= grond:
			s.klimt = null
		return true
	if s.hoogte < l.top - 0.15:
		return true
	# Bovenaan: been eroverheen en naar beneden springen.
	s.klimt = null
	var over := s.pos - af * ((s.pos - l.pos).dot(af) + l.maat.y * 0.5 + Poppetje.STRAAL + 0.15)
	var h := grond_onder(over, l.top)
	if _duw_speler(over, h).length() > 0.05:               # daar staat iets: weer terug
		s.hoogte = l.top - 0.5
		s.in_lucht = true
		return true
	s.pos = over
	s.hoogte = l.top + 0.05
	s.vz = 0.8
	s.snelheid = 1.4
	s.in_lucht = true
	return true


## Bas rent tegen een stilstaande auto: die schuift opzij. Een bus gaat maar langzaam.
func _duw_auto_weg(s: Poppetje) -> void:
	for a in wagenpark.rond(s.pos, 6.0):
		if a.vaart or a.in_lucht or absf(a.snelheid) > 1.0 or not absf(s.hoogte - a.hoogte) < 1.5 or _van_auto_af(a, s.pos).length() > Poppetje.STRAAL + 0.2:
			continue
		if (a.pos - s.pos).dot(s.vooruit()) > 0.0 and a.glij.length() < 2.0:
			a.glij = s.vooruit() * clampf(7.0 / maxf(a.massa, 1.0), 1.5, 6.0)
			a.glij_draai = clampf((s.pos - a.pos).cross(s.vooruit()) * 0.25, -1.0, 1.0)
			if not _glijders.has(a):
				_glijders.append(a)
			geluid.emit("klap", s.pos, 0.25)


## Hoeveel moet een poppetje op p verschuiven om niet in een muur, boom of de auto te staan?
func _duw_speler(p: Vector2, h: float) -> Vector2:
	var duw := gebouwen.botsing(p, Poppetje.STRAAL, h)
	duw += natuur.botsing(p + duw, Poppetje.STRAAL, h)
	duw += kraak.botsing(p + duw, Poppetje.STRAAL, h)
	for a in wagenpark.rond(p, 14.0):             # een passagiersvliegtuig is 26 m lang
		if absf(h - a.hoogte) > 1.5:
			continue
		var v := _van_auto_af(a, p + duw)
		var d := v.length()
		if d < 0.001:                          # midden in de auto: opzij eruit
			var kant := signf((p + duw - a.pos).dot(a.rechts()))
			duw += a.rechts() * (kant if kant != 0.0 else -1.0) * Poppetje.STRAAL
		elif d < Poppetje.STRAAL:
			duw += v / d * (Poppetje.STRAAL - d)
	return duw


## De kortste lijn van de carrosserie naar p (nul = p is in de auto).
static func _van_auto_af(a: Auto, p: Vector2) -> Vector2:
	var q := (p - a.pos).rotated(-a.hoek)
	var half := Vector2(a.lengte, a.breedte) * 0.5
	return (q - q.clamp(-half, half)).rotated(a.hoek)


# ---------------------------------------------------------------- de andere auto's

## Welke auto's zijn in de buurt? Een paar keer per seconde is genoeg.
func zoek_zichtbare() -> void:
	var p := speler_pos()
	var uit := {auto: true}
	for a in wagenpark.rond(p, auto_afstand):
		if is_nan(a.hoogte):
			# Voor het eerst in de buurt: op de grond zetten. Is het landschap daar nog niet
			# uitgerekend, dan wachten we (dat gebeurt in de achtergrond), behalve vlakbij.
			if not terrein.is_klaar(a.pos) and a.pos.distance_to(p) > 40.0:
				continue
			a.hoogte = terrein.hoogte(a.pos)
			if natuur.in_bosje(a.pos) or _boom_bij(a) != Vector2.ZERO or a.hoogte < 0.5:
				wagenpark.verwijder(a)         # daar staat al een boom
				continue
		uit[a] = true
	if politie and politie.heli:               # die staat niet in het wagenpark: je kunt er niet tegenaan botsen
		uit[politie.heli.auto] = true
	if lucht:                                  # deze ook niet: botsen in de lucht regelt Luchtverkeer zelf
		for v in lucht.vluchten:
			uit[v.auto] = true
	zichtbaar = uit


## Staat de auto (als twee cirkels) tegen een boom of muur? Geeft de duw om eruit te komen.
func _muur_bij(a: Auto) -> Vector2:
	var duw := _boom_bij(a)
	for kant: float in [1.0, -1.0]:
		duw += gebouwen.botsing(a.pos + duw + a.vooruit() * kant * (a.lengte * 0.5 - a.bots_straal()), a.breedte * 0.5, a.hoogte)
	return duw


func _boom_bij(a: Auto) -> Vector2:
	var duw := Vector2.ZERO
	for kant: float in [1.0, 0.0, -1.0]:
		duw += natuur.botsing(a.pos + duw + a.vooruit() * kant * (a.lengte * 0.5 - a.bots_straal()), a.breedte * 0.5, a.hoogte)
	return duw


## Aangereden auto's glijden weg, remmen af en kunnen zelf weer een andere auto raken.
func _tik_glijders(dt: float) -> void:
	for a: Auto in _glijders.duplicate():
		if not wagenpark.is_van_ons(a):        # net opgeruimd terwijl hij nog gleed
			_glijders.erase(a)
			continue
		var oud := a.pos
		a.pos += a.glij * dt
		a.hoek = wrapf(a.hoek + a.glij_draai * dt, -PI, PI)
		a.glij = a.glij.move_toward(Vector2.ZERO, GLIJ_REM * dt)
		a.glij_draai = move_toward(a.glij_draai, 0.0, 4.0 * dt)
		var duw := _muur_bij(a)
		if duw != Vector2.ZERO:
			a.pos += duw
			a.glij = a.glij.bounce(duw.normalized()) * 0.3 if a.glij.dot(duw) < 0.0 else a.glij
		for kant: float in [1.0, -1.0]:
			_bots_autos(a, a.pos + a.vooruit() * kant * (a.lengte * 0.5 - a.bots_straal()), false)
		var g := Terrein.WATER if a.vaart else grond_onder(a.pos, a.hoogte)
		if a.vaart:
			if terrein.hoogte(a.pos) > -0.5:       # tegen het strand geduwd
				a.pos = oud
				a.glij = Vector2.ZERO
		elif Terrein.is_water(g + 0.3):
			a.pos = oud
			a.glij = Vector2.ZERO
			g = grond_onder(oud, a.hoogte)
		if g < a.hoogte - 0.6:                 # van een rand geduwd
			a.vz -= LUCHT_ZWAARTEKRACHT * dt
			a.hoogte = maxf(g, a.hoogte + a.vz * dt)
		else:
			a.hoogte = g
			a.vz = 0.0
			if a.glij == Vector2.ZERO and a.glij_draai == 0.0:
				_glijders.erase(a)
		wagenpark.verplaatst(a)


## Raakt auto a met een cirkel rond punt een andere auto? Dan verdelen ze de klap naar hun massa.
## Geeft de botssnelheid (m/s), 0 = niets geraakt.
func _bots_autos(a: Auto, punt: Vector2, rijdt: bool) -> float:
	var klap := 0.0
	var straal := a.bots_straal()
	for b in wagenpark.rond(punt, 14.0):
		if b == a or (b == auto and not te_voet) or (treintje.is_trein(b) and treintje.is_trein(a)) or is_nan(b.hoogte) or absf(b.hoogte - a.hoogte) > 1.5 or magneet.draagt(b):
			continue
		var weg := _van_auto_af(b, punt)
		var d := weg.length()
		if d >= straal:
			continue
		var n := weg / d if d > 0.001 else (punt - b.pos).normalized()
		a.pos += n * (straal - d)
		punt += n * (straal - d)
		var v := a.vooruit() * a.snelheid + a.rechts() * a.zijslip if rijdt else a.glij
		var vb := b.glij + b.vooruit() * b.snelheid      # rijdend verkeer telt ook mee
		var eigen := -v.dot(n)                           # hoe hard rijd jij er zelf tegenaan?
		var vn := (v - vb).dot(n)
		if vn >= 0.0:
			continue
		var stoot := -(1.0 + STUITER) * vn / (1.0 / a.massa + 1.0 / b.massa)
		v += n * stoot / a.massa
		if rijdt:
			a.snelheid = v.dot(a.vooruit())
			a.zijslip = v.dot(a.rechts())
		else:
			a.glij = v
		b.glij = vb - n * stoot / b.massa
		b.snelheid = 0.0
		# Raak je hem naast het midden, dan draait hij rond.
		b.glij_draai = clampf(b.glij_draai + (punt - b.pos).cross(-n) * stoot / b.massa * 0.12, -4.0, 4.0)
		if not _glijders.has(b):
			_glijders.append(b)
		klap = maxf(klap, -vn)
		if vn < -2.0:
			geluid.emit("klap", punt, -vn / 16.0)
			if a == auto and rijdt:
				gebotst.emit(-vn)
				geraakt.emit(b, -vn)
		if a == auto and rijdt and vn < -6.0 and eigen > 5.0:
			if b.soort == Auto.Soort.POLITIE:
				politie.misdaad(0.5, true)
			elif verkeer.van(b) and not (missies.wagen and missies.wagen.auto == b):     # een boef rammen mag
				politie.misdaad(0.35)
	return klap


# ---------------------------------------------------------------- de auto

func _tik_auto(dt: float) -> void:
	var gas := 0.0
	var rem := 0.0
	var sturen := 0.0
	var stijgen := 0.0
	if te_voet:
		auto.snelheid = move_toward(auto.snelheid, 0.0, (1.5 if auto.onbemand else 10.0) * dt)   # handrem
		if absf(auto.snelheid) < 0.1 and not auto.in_lucht:
			auto.snelheid = 0.0
			auto.zijslip = 0.0
			auto.turbo_actief = false
			auto.onbemand = false
			return                             # geparkeerd: niets te doen
	if te_voet and auto.vliegt and auto.in_lucht:
		stijgen = -0.7                         # je bent eruit gesprongen: hij landt vanzelf
	elif not te_voet and mag_sturen():
		gas = Input.get_action_strength("gas")
		rem = Input.get_action_strength("rem")
		sturen = Input.get_axis("links", "rechts")
		if auto.vliegt:
			# Shift is in de auto ook turbo. Daarom wint dalen, anders heffen ze elkaar op.
			var omlaag := Input.get_action_strength("dalen")
			stijgen = -omlaag if omlaag > 0.0 else maxf(Input.get_action_strength("turbo"), Input.get_action_strength("spring"))
	var oud := auto.pos

	if auto.vliegt and not auto.in_lucht and stijgen > 0.0 and auto.kan_opstijgen():
		auto.in_lucht = true
		auto.vz = 1.0
	if auto.vliegt and auto.in_lucht:
		auto.tik_vlucht(dt, gas, rem, sturen, stijgen, auto.hoogte - grond(auto.pos))
	elif auto.soort == Auto.Soort.HELI:
		auto.snelheid = move_toward(auto.snelheid, 0.0, 20.0 * dt)    # op zijn ski's: schuift even uit
		auto.pos += auto.vooruit() * auto.snelheid * dt
		_blijf_op_land(oud)
	elif auto.vaart:
		auto.op_weg = true
		auto.tik(dt, gas, rem, sturen, wil_boost())
		_blijf_op_water(oud)
	elif auto.in_lucht:
		auto.tik_lucht(dt, sturen)
	else:
		# Bergop remt af, bergaf versnelt: de helling in de rijrichting.
		var v := auto.vooruit() * (auto.lengte * 0.5)
		var helling := (grond(auto.pos + v) - grond(auto.pos - v)) / auto.lengte
		auto.snelheid -= ZWAARTEKRACHT * helling * HELLING_INVLOED * dt
		auto.op_weg = auto.terrein or wegen.afstand_tot_weg(auto.pos) < 0.5 or Vliegveld.VLAK.has_point(auto.pos) or VerreLanden.op_vliegveld(auto.pos) or Circuit.op_asfalt(auto.pos)
		auto.tik(dt, gas, rem, sturen, not auto.vliegt and wil_boost())
		_blijf_op_land(oud)
	if botsen:
		_bots()
	if botsen and not auto.in_lucht and natuur.in_bosje(auto.pos):
		auto.snelheid -= (auto.snelheid - clampf(auto.snelheid, -BOSJE_SNELHEID, BOSJE_SNELHEID)) * minf(1.0, 4.0 * dt)

	_verticaal(dt)
	if not VerreLanden.GEBIED[VerreLanden.van(oud)].grow(-5.0).has_point(auto.pos):
		auto.pos = oud


## De grond onder p: het landschap, of een plat dak waar de auto bovenop staat of vliegt.
func grond(p: Vector2) -> float:
	if auto.vaart:
		return Terrein.WATER
	var g := grond_onder(p, auto.hoogte)
	return maxf(g, Terrein.WATER) if auto.vliegt and auto.in_lucht else g      # vliegen houdt op bij het water


## Hetzelfde voor iets anders dat nu op hoogte h is (bv. het poppetje).
func grond_onder(p: Vector2, h: float) -> float:
	return maxf(terrein.hoogte(p), gebouwen.dak(p, h + 0.8))


## Omhoog en omlaag: op de grond volgt de auto de grond. Valt de grond sneller weg dan de auto
## kan "vallen" (over een heuveltop), dan komt hij los en vliegt hij een stukje.
func _verticaal(dt: float) -> void:
	var grond := grond(auto.pos)
	if auto.in_lucht and auto.vliegt:             # vleugels of rotor: geen vrije val
		auto.hoogte += auto.vz * dt
		if auto.hoogte <= grond:
			_land(grond)
		return
	if auto.in_lucht:
		_lucht_tijd += dt
		auto.vz -= LUCHT_ZWAARTEKRACHT * dt
		auto.hoogte += auto.vz * dt
		if auto.hoogte <= grond:
			_land(grond)
		return

	# Waar zou de auto zijn als hij vrij zou vallen met zijn huidige verticale snelheid?
	var vrij := auto.hoogte + auto.vz * dt - 0.5 * LUCHT_ZWAARTEKRACHT * dt * dt
	# Valt de grond meer dan een meter weg (van een dak af), dan vlieg je ook als je langzaam rijdt.
	if grond < vrij - LOSKOMEN and (absf(auto.snelheid) > 8.0 and not auto.vliegt or grond < auto.hoogte - 1.0):
		auto.in_lucht = true
		auto.hoogte = vrij
		auto.vz -= LUCHT_ZWAARTEKRACHT * dt
	else:
		auto.vz = clampf((grond - auto.hoogte) / dt, -20.0, 20.0)
		auto.hoogte = grond
		if not Terrein.is_water(grond):
			_laatste_land = auto.pos
			_laatste_hoogte = auto.hoogte


## Is de auto (die op hoogte `grond` neerkomt) in het water beland?
func _in_water(grond: float) -> bool:
	return Terrein.is_water(grond + 0.3) or grond <= Terrein.WATER and Terrein.is_water(terrein.hoogte(auto.pos) + 0.3)


## Je stapt er in de lucht uit (tussenpunt, gepakt, reis): zet hem aan de grond, anders blijft hij hangen.
func _auto_aan_de_grond() -> void:
	auto.snelheid = 0.0
	auto.zijslip = 0.0
	if not auto.in_lucht:
		return
	auto.in_lucht = false
	auto.vz = 0.0
	if Terrein.is_water(terrein.hoogte(auto.pos) + 0.3) or Eilanden.is_lava(auto.pos, terrein.hoogte(auto.pos)):
		auto.pos = _laatste_land
		auto.hoogte = _laatste_hoogte
	auto.hoogte = grond_onder(auto.pos, auto.hoogte)
	wagenpark.verplaatst(auto)


func _land(grond: float) -> void:
	auto.in_lucht = false
	# De klap is de snelheid loodrecht op de grond: op een helling die net zo steil afloopt
	# als je vlucht, land je zacht.
	var v3 := Vector3(auto.vooruit().x * auto.snelheid, auto.vz, auto.vooruit().y * auto.snelheid)
	var normaal := terrein.normaal(auto.pos) if grond < terrein.hoogte(auto.pos) + 0.3 else Vector3.UP   # op een dak: vlak
	auto.klap = maxf(0.0, -v3.dot(normaal))
	auto.klap_teller += 1
	if auto.vliegt:
		_lucht_tijd = 0.0                          # vliegen is geen stunt
	if not te_voet and not _in_water(grond):
		gestunt.emit(_lucht_tijd)
	if _lucht_tijd > STUNT_TIJD and botsen and mag_sturen() and not te_voet and not _in_water(grond):
		verdien(roundi(_lucht_tijd * _lucht_tijd * 150.0), "stunt! (%.1f s in de lucht)" % _lucht_tijd)
	_lucht_tijd = 0.0
	if auto.klap > 2.0:
		geluid.emit("landing", auto.pos, auto.klap / 12.0)
	auto.hoogte = grond
	if te_voet and auto.wrak and auto.vliegt and auto.klap > 8.0:      # het brandende wrak slaat in
		ontploft.emit(auto.pos, grond)
		geluid.emit("ontploffing", auto.pos, 1.0)
	if auto.klap > ZWARE_LANDING and botsen:
		auto.deuk(auto.klap - ZWARE_LANDING)
		if not te_voet:
			gezond.pijn((auto.klap - ZWARE_LANDING) * 1.5)
	if auto.klap > HARDE_KLAP:
		auto.snelheid *= clampf(1.0 - (auto.klap - HARDE_KLAP) * 0.04, 0.5, 1.0)
	auto.vz = 0.0
	var lava := Eilanden.is_lava(auto.pos, grond)
	if _in_water(grond) or lava:
		# In het water geland: terug naar de laatste plek op het land.
		var ver := auto.pos.distance_to(_laatste_land) > 60.0
		auto.pos = _laatste_land
		auto.hoogte = grond_onder(auto.pos, _laatste_hoogte)
		if te_voet and auto.wrak and Vliegveld.VLAK.has_point(auto.pos):      # niet midden op de startbaan
			auto.pos = Vector2(Vliegveld.BAAN.position.x - 5.0, clampf(auto.pos.y, 900.0, 1140.0))
			auto.hoek = PI * 0.5
		if te_voet:                                # hij viel zonder jou in zee: niets van te merken
			auto.snelheid = 0.0
			auto.zijslip = 0.0
			wagenpark.verplaatst(auto)
			return
		if ver:
			wagenpark.verplaatst(auto)
			zoek_zichtbare()
			verplaatst.emit()
		auto.snelheid = 0.0
		auto.zijslip = 0.0
		melding.emit("Au, heet! Dat was lava" if lava else "Plons!")
		if lava and not te_voet:
			auto.deuk(12.0)
			gezond.pijn(20.0)
		geluid.emit("plons", auto.pos, 0.8)


## Tegen een muur of een boom: de auto wordt eruit geduwd en kaatst een beetje terug.
func _bots() -> void:
	var straal := auto.bots_straal()
	var hardste := 0.0
	for kant in [0.5, -0.5]:
		var punt: Vector2 = auto.pos + auto.vooruit() * (auto.lengte * 0.5 - straal) * signf(kant)
		var klap := _bots_autos(auto, punt, true)
		hardste = maxf(hardste, klap)
		if klap > 14.0:
			melding.emit("Boem!")
		punt = auto.pos + auto.vooruit() * (auto.lengte * 0.5 - straal) * signf(kant)
		var duw := gebouwen.botsing(punt, straal, auto.hoogte)
		if duw == Vector2.ZERO:
			duw = natuur.botsing(punt, straal * 0.8, auto.hoogte)
		if duw == Vector2.ZERO:
			continue
		auto.pos += duw
		var n := duw.normalized()
		var v := auto.vooruit() * auto.snelheid + auto.rechts() * auto.zijslip
		var vn := v.dot(n)
		hardste = maxf(hardste, -vn)
		if vn < 0.0:
			if vn < -2.5:
				geluid.emit("klap", punt, -vn / 16.0)
				gebotst.emit(-vn)
			v -= n * vn * (1.0 + STUITER)
			v *= 0.85
			auto.snelheid = v.dot(auto.vooruit())
			auto.zijslip = v.dot(auto.rechts())
			if vn < -14.0:
				melding.emit("Boem!")
	if hardste > DEUK_KLAP and not auto.tweewieler:
		var heel := not auto.is_kapot()
		auto.deuk(hardste - DEUK_KLAP)
		if heel and auto.is_kapot() and not te_voet and not Ontploffing.kan(auto):
			melding.emit("Kapot! Bel de Wegenwacht (T = telefoon)")
	if not te_voet:
		gezond.pijn((hardste - PIJN_KLAP) * (0.2 if auto.taai else 1.6))      # in een race heb je een helm en gordels
	if auto.tweewieler and hardste > VAL_KLAP and not te_voet:
		_val_eraf()


## Te hard gebotst met de fiets of scooter: je ligt ernaast.
func _val_eraf() -> void:
	auto.snelheid = 0.0
	auto.zijslip = 0.0
	_stap_uit(false)
	if te_voet:
		gezond.pijn(10.0)
		melding.emit("Au! Van de %s gevallen" % auto.naam())


## Het water in rijden kan niet: de auto stopt aan de waterkant.
func _blijf_op_land(oud: Vector2) -> void:
	var neus := auto.pos + auto.vooruit() * signf(auto.snelheid) * auto.lengte * 0.5
	if Terrein.is_water(terrein.hoogte(neus) + 0.3):
		auto.pos = oud
		auto.snelheid *= -0.2
		auto.zijslip = 0.0


## Andersom voor de boot: hij stopt waar het te ondiep wordt.
func _blijf_op_water(oud: Vector2) -> void:
	var neus := auto.pos + auto.vooruit() * signf(auto.snelheid) * auto.lengte * 0.45
	var ondiep := maxf(terrein.hoogte(neus), terrein.hoogte(auto.pos))
	if ondiep > -0.5 and ondiep >= maxf(terrein.hoogte(neus - auto.pos + oud), terrein.hoogte(oud)):      # naar dieper water mag altijd
		auto.pos = oud
		auto.snelheid *= -0.2
		auto.zijslip = 0.0
