class_name Auto
extends RefCounted
## Een auto in de simulatie. Alles in meters en seconden.
## Assen: x naar rechts, y naar beneden (zoals 2D in Godot). De 3D-wereld gebruikt x en z.
## Hoek 0 = naar rechts kijken; vooruit = Vector2.from_angle(hoek).

enum Soort {GEWOON, SPORT, BESTEL, TAXI, BUS, POLITIE, VLIEGTUIG, HELI, BOOT, FIETS, SCOOTER, SNEEUWSCOOTER, BUGGY, TRACTOR, AMBULANCE, BRANDWEER, VUILNIS, BOEVENBUS, PASSAGIER, RACEAUTO, HOBBELSLAK, WAGON}   # nieuwe achteraan (opslag)
const NAMEN := ["auto", "sportwagen", "bestelbus", "taxi", "stadsbus", "politieauto", "vliegtuig", "heli", "speedboot", "fiets", "scooter", "sneeuwscooter", "woestijnbuggy", "tractor", "ambulance", "brandweerauto", "vuilniswagen", "politiebusje", "passagiersvliegtuig", "raceauto", "Hobbelslak", "wagonnetje"]
## De modellen per soort (assets/autos/<bestand>.res en .png) met hun naam in de winkel. Niet erbij = model in code.
const UITVOERINGEN := {
	Soort.GEWOON: [["sedan", "Sedan"], ["suv", "Terreinwagen"], ["suv-luxury", "Gezinsauto"], ["truck", "Pick-up"], ["van", "Busje"]],
	Soort.SPORT: [["sedan-sports", "Coupé"], ["hatchback-sports", "Hatchback"]],
	Soort.TAXI: [["taxi", "Taxi"]], Soort.POLITIE: [["police", "Politieauto"]], Soort.BESTEL: [["delivery", "Bestelbus"]], Soort.TRACTOR: [["tractor", "Tractor"]],
	Soort.AMBULANCE: [["ambulance", "Ambulance"]], Soort.BRANDWEER: [["firetruck", "Brandweerauto"]], Soort.VUILNIS: [["garbage-truck", "Vuilniswagen"]], Soort.BOEVENBUS: [["delivery", "Politiebusje"]]}
## Waar de blauwe lampen zitten: x, hoogte en z van de rechter (de linker is gespiegeld), en de maat van één lamp.
const ZWAAILAMPEN := {
	Soort.POLITIE: [[Vector3(0.14, 1.63, 0.23), Vector3(0.28, 0.15, 0.42)]],
	Soort.BOEVENBUS: [[Vector3(1.18, 2.03, 0.44), Vector3(0.36, 0.17, 0.28)], [Vector3(-2.08, 2.48, 0.44), Vector3(0.36, 0.17, 0.28)]],
	Soort.AMBULANCE: [[Vector3(1.18, 2.03, 0.44), Vector3(0.36, 0.17, 0.28)], [Vector3(0.28, 2.48, 0.44), Vector3(0.36, 0.17, 0.28)], [Vector3(-2.08, 2.48, 0.44), Vector3(0.36, 0.17, 0.28)]],
	Soort.BRANDWEER: [[Vector3(1.99, 2.72, 0.59), Vector3(0.42, 0.2, 0.55)], [Vector3(-2.73, 2.89, 0.59), Vector3(0.42, 0.2, 0.55)]]}
## Van wie het passagiersvliegtuig is, staat op de zijkant; de kleur hoort erbij.
const MAATSCHAPPIJEN := [["PLATZAK AIR", Color(0.93, 0.36, 0.1)], ["KLAM", Color(0.1, 0.5, 0.82)], ["TE LAAT LINES", Color(0.75, 0.12, 0.35)], ["FRIKANJET", Color(0.2, 0.55, 0.25)]]
const PLAFOND := 160.0   ## hoger kun je niet vliegen (m)

var soort := Soort.GEWOON
var uitvoering := 0      ## welk model uit UITVOERINGEN; alleen uiterlijk
var lengte := 4.4
var breedte := 2.0
var massa := 1.2         ## ton: een zware auto duwt een lichte makkelijk weg
var van_speler := false  ## hierin heb je al gereden (anders is instappen stelen)
var zwaailicht := false
var glij := Vector2.ZERO ## een aangereden auto glijdt weg (m/s), los van zijn rijrichting
var glij_draai := 0.0    ## en draait daarbij (rad/s)
var pos := Vector2.ZERO
var hoogte := 0.0        ## hoogte van de auto (meters); op de grond = grondhoogte. Gezet door Spel
var vz := 0.0            ## verticale snelheid (m/s, omhoog = positief)
var in_lucht := false
var vliegt := false      ## vliegtuig of heli
var vaart := false       ## boot: alleen op het water
var tweewieler := false  ## fiets of scooter: je ziet wie erop zit, en je kunt eraf vallen
var open := false        ## je ziet de bestuurder zitten (tweewielers en de buggy)
var terrein := false     ## net zo snel naast de weg als erop
var grip_hulp := 1.0     ## rupsband of noppen: zoveel beter in regen en sneeuw
var klap := 0.0          ## hoe hard de laatste landing was (m/s), voor het naveren in 3D
var klap_teller := 0     ## telt landingen, zodat de weergave een nieuwe landing herkent
var hoek := 0.0
var snelheid := 0.0      ## m/s langs de rijrichting (negatief = achteruit)
var zijslip := 0.0       ## m/s zijwaarts: zorgt voor een beetje driften in bochten
var stuur := 0.0         ## -1..1, beweegt vloeiend naar wat de speler stuurt
var turbo_actief := false
static var weg_grip := 1.0         ## 1 = droog, minder bij regen en sneeuw (Spel zet dit)
var stuur_talent := 1.0  ## van het poppetje achter het stuur (Team zet deze drie)
var vlieg_talent := 1.0
var vaar_talent := 1.0
var op_weg := true       ## naast de weg (gras, zand) ga je langzamer en glijd je meer
var kleur := Color(0.85, 0.12, 0.1)

# Vliegen (het sportvliegtuig; de heli heeft zijn eigen getallen in tik_vlucht).
var vlieg_top := 58.0        ## m/s
var vlieg_rustig := 36.0     ## zonder gas
var vlieg_draai := 0.85
var los_vanaf := 26.0        ## zo hard moet je op de baan

# Rij-eigenschappen van de gewone auto; _init past ze aan per soort.
var max_snelheid := 32.0     ## ~115 km/u
var turbo_snelheid := 44.0   ## ~160 km/u
var versnelling := 11.0
var remkracht := 24.0
var max_achteruit := 9.0
var stuurkracht := 2.3       ## draaisnelheid in rad/s
var draai_vanaf := 6.0       ## vanaf deze snelheid (m/s) stuurt hij volledig
var grip := 7.0              ## hoe snel het driften weer stopt
var onbemand := false           ## de speler is eruit gesprongen: hij rolt nog een stuk door
var schade := 0.0:           ## 0 = heel, KAPOT = hij doet het niet meer
	set(nieuw):
		schade = nieuw
		if nieuw < KAPOT:
			wrak = false
var wrak := false            ## ontploft: zwartgeblakerd tot hij gemaakt of geblust is (zet dit na `schade`)
const KAPOT := 100.0
var taai := false            ## tijdens een race: deuken wel, maar nooit helemaal kapot (Races zet dit)
const TAAI := 85.0
var upgrades := {"motor": 0, "remmen": 0, "banden": 0}   ## 0..MAX_UPGRADE, uit de werkplaats
const MAX_UPGRADE := 3
var _fabriek := []                   ## de waarden zonder upgrades
const NAAST_WEG_SNELHEID := 0.75
const NAAST_WEG_GRIP := 0.55


func _init(s := Soort.GEWOON, k := Color(0.85, 0.12, 0.1)) -> void:
	soort = s
	kleur = k
	match soort:
		Soort.SPORT:       # snel, plakt aan de weg
			lengte = 4.3
			massa = 1.1
			max_snelheid = 42.0
			turbo_snelheid = 54.0
			versnelling = 16.0
			remkracht = 30.0
			grip = 9.0
		Soort.BESTEL:      # traag en zwaar
			lengte = 5.3
			breedte = 2.1
			massa = 2.4
			max_snelheid = 25.0
			turbo_snelheid = 33.0
			versnelling = 7.0
			remkracht = 18.0
			stuurkracht = 1.8
			grip = 5.0
		Soort.POLITIE:
			massa = 1.5
			max_snelheid = 38.0
			turbo_snelheid = 46.0
			versnelling = 14.0
			remkracht = 28.0
			grip = 8.5
		Soort.BUS:         # log en loodzwaar
			lengte = 9.0
			breedte = 2.5
			massa = 9.0
			max_snelheid = 23.0
			turbo_snelheid = 28.0
			versnelling = 5.0
			remkracht = 15.0
			stuurkracht = 1.5
			grip = 6.0
		Soort.VLIEGTUIG:
			vliegt = true
			lengte = 8.5
			breedte = 2.4
			massa = 1.6
			max_snelheid = 45.0        # op de grond; in de lucht zie tik_vlucht
			turbo_snelheid = 45.0
			versnelling = 7.0
			remkracht = 16.0
			stuurkracht = 1.5
		Soort.PASSAGIER:   # groot, zwaar en log, maar in de lucht het snelst
			vliegt = true
			lengte = 26.0
			breedte = 3.4
			massa = 30.0
			max_snelheid = 52.0
			turbo_snelheid = 52.0
			versnelling = 8.0
			remkracht = 15.0
			stuurkracht = 0.9
			draai_vanaf = 9.0
			vlieg_top = 80.0
			vlieg_rustig = 52.0
			vlieg_draai = 0.5
			los_vanaf = 34.0
		Soort.BOOT:
			vaart = true
			lengte = 6.6
			breedte = 2.3
			massa = 1.3
			max_snelheid = 24.0
			turbo_snelheid = 34.0
			versnelling = 9.0
			remkracht = 11.0
			max_achteruit = 5.0
			stuurkracht = 1.6
			grip = 1.8                 # glijdt lekker door de bocht
		Soort.HELI:
			vliegt = true
			lengte = 7.5
			breedte = 2.2
			massa = 1.8
		Soort.FIETS:       # turbo = hard trappen
			tweewieler = true
			lengte = 1.8
			breedte = 0.6
			massa = 0.25
			max_snelheid = 7.5
			turbo_snelheid = 11.5
			versnelling = 4.0
			remkracht = 11.0
			max_achteruit = 1.5
			stuurkracht = 2.6
			draai_vanaf = 2.5
			grip = 14.0
		Soort.SCOOTER:     # klein en wendbaar
			tweewieler = true
			lengte = 1.8
			breedte = 0.7
			massa = 0.35
			max_snelheid = 15.0
			turbo_snelheid = 20.0
			versnelling = 7.0
			remkracht = 16.0
			max_achteruit = 1.5
			stuurkracht = 2.7
			draai_vanaf = 3.5
			grip = 11.0
		Soort.SNEEUWSCOOTER:   # ski's voor, rupsband achter: thuis in de sneeuw
			tweewieler = true
			terrein = true
			grip_hulp = 1.9
			lengte = 2.6
			breedte = 1.1
			massa = 0.5
			max_snelheid = 25.0
			turbo_snelheid = 34.0
			versnelling = 11.0
			remkracht = 20.0
			max_achteruit = 3.0
			stuurkracht = 2.5
			draai_vanaf = 4.0
			grip = 8.0
		Soort.BUGGY:       # licht, met grote wielen
			open = true
			terrein = true
			grip_hulp = 1.2
			lengte = 3.5
			massa = 0.9
			max_snelheid = 29.0
			turbo_snelheid = 40.0
			versnelling = 13.0
			remkracht = 22.0
			stuurkracht = 2.5
			grip = 5.5                 # lekker driften
		Soort.AMBULANCE, Soort.BOEVENBUS:   # flink vlot
			lengte = 5.3
			massa = 2.6
			max_snelheid = 34.0
			turbo_snelheid = 42.0
			versnelling = 11.0
			remkracht = 22.0
			stuurkracht = 2.0
			grip = 6.5
		Soort.BRANDWEER:   # zwaar: die duw je niet zomaar opzij
			lengte = 6.4
			breedte = 2.35
			massa = 8.0
			max_snelheid = 28.0
			turbo_snelheid = 35.0
			versnelling = 7.0
			remkracht = 17.0
			stuurkracht = 1.6
			grip = 6.0
		Soort.VUILNIS:
			lengte = 6.3
			breedte = 2.35
			massa = 8.5
			max_snelheid = 21.0
			turbo_snelheid = 26.0
			versnelling = 5.0
			remkracht = 15.0
			stuurkracht = 1.6
			grip = 5.5
		Soort.TRACTOR:     # langzaam, maar komt overal en duwt alles weg
			terrein = true
			grip_hulp = 1.5
			lengte = 3.9
			massa = 5.0
			max_snelheid = 11.0        # 40 km/u
			turbo_snelheid = 15.0
			versnelling = 5.0
			remkracht = 14.0
			max_achteruit = 5.0
			stuurkracht = 1.9
			draai_vanaf = 3.0
			grip = 10.0
		Soort.HOBBELSLAK:  # de locomotief van het pretparktreintje (Treintje)
			lengte = 4.4
			breedte = 1.9
			massa = 10.0
			max_snelheid = 13.0
			turbo_snelheid = 17.0
			versnelling = 4.5
			remkracht = 11.0
			max_achteruit = 3.0
			stuurkracht = 1.5
			draai_vanaf = 4.0
			grip = 9.0
		Soort.WAGON:
			lengte = 4.0
			breedte = 1.9
			massa = 10.0
		Soort.RACEAUTO:    # laag, breed en plakt aan het asfalt; in het gras kun je er niks mee
			lengte = 4.6
			massa = 0.9
			max_snelheid = 48.0
			turbo_snelheid = 56.0
			versnelling = 19.0
			remkracht = 36.0
			stuurkracht = 2.6
			grip = 12.0
		Soort.TAXI:        # iets vlotter dan gewoon
			max_snelheid = 34.0
			versnelling = 12.5
	open = open or tweewieler
	_fabriek = [max_snelheid, turbo_snelheid, versnelling, remkracht, grip]


## Alles rekent vanaf de fabriekswaarden, dus twee keer zetten telt niet dubbel.
func zet_upgrades(u: Dictionary) -> void:
	for k: String in upgrades:
		upgrades[k] = clampi(int(u.get(k, 0)), 0, MAX_UPGRADE)
	max_snelheid = _fabriek[0] * (1.0 + 0.06 * upgrades.motor)
	turbo_snelheid = _fabriek[1] * (1.0 + 0.06 * upgrades.motor)
	versnelling = _fabriek[2] * (1.0 + 0.15 * upgrades.motor)
	remkracht = _fabriek[3] * (1.0 + 0.2 * upgrades.remmen)
	grip = _fabriek[4] * (1.0 + 0.2 * upgrades.banden)


## Bestandsnaam van het model, of "" als het in code gemaakt wordt.
func model() -> String:
	if not UITVOERINGEN.has(soort):
		return ""
	var u: Array = UITVOERINGEN[soort]
	return u[posmod(uitvoering, u.size())][0]


func heeft_sirene() -> bool:
	return ZWAAILAMPEN.has(soort)


func naam() -> String:
	return NAMEN[soort]


## Voor en achter botst een auto als een cirkel met deze straal.
func bots_straal() -> float:
	return 0.5 if tweewieler else Spel.BOTS_STRAAL


func vooruit() -> Vector2:
	return Vector2.from_angle(hoek)


func rechts() -> Vector2:
	return Vector2.from_angle(hoek + PI / 2.0)


func km_u() -> float:
	return absf(snelheid) * 3.6


## Mag hij van de grond? Een vliegtuig heeft eerst vaart nodig.
func kan_opstijgen() -> bool:
	return soort == Soort.HELI or snelheid > los_vanaf


## Eén stap vliegen. stijgen -1..1; ruimte = meters tot de grond.
func tik_vlucht(dt: float, gas: float, rem: float, sturen: float, stijgen: float, ruimte: float) -> void:
	if is_kapot():                              # de motor doet het niet meer: rustig naar beneden zweven
		gas = 0.0
		stijgen = -0.6
	if wrak:                                   # na een botsing in de lucht: tollend naar beneden
		snelheid = move_toward(snelheid, 14.0, 9.0 * dt)
		hoek = wrapf(hoek + 1.1 * dt, -PI, PI)
		vz = maxf(vz - 11.0 * dt, -34.0)
		pos += vooruit() * snelheid * dt
		return
	stuur = move_toward(stuur, sturen, dt * 3.0)
	turbo_actief = false
	zijslip = move_toward(zijslip, 0.0, 6.0 * dt)
	var wil: float                              # gewenste snelheid omhoog
	if soort == Soort.HELI:
		snelheid = move_toward(snelheid, (gas * 38.0 - rem * 14.0) * vlieg_talent, 14.0 * vlieg_talent * dt)
		hoek = wrapf(hoek + stuur * 1.5 * vlieg_talent * dt, -PI, PI)
		wil = stijgen * 9.0
	else:
		if gas > 0.0:
			snelheid = move_toward(snelheid, vlieg_top * vlieg_talent, 9.0 * vlieg_talent * gas * dt)
		elif rem > 0.0:
			snelheid = move_toward(snelheid, 0.0, 9.0 * rem * dt)
		else:
			snelheid = move_toward(snelheid, vlieg_rustig, 4.0 * dt)
		hoek = wrapf(hoek + stuur * vlieg_draai * vlieg_talent * dt, -PI, PI)
		var draag := smoothstep(los_vanaf - 12.0, los_vanaf - 3.0, snelheid)       # te langzaam: de vleugels dragen niet meer
		wil = stijgen * 12.0 * draag - 14.0 * (1.0 - draag)
	wil = minf(wil, (PLAFOND - hoogte) * 0.5)
	if ruimte < 8.0:
		wil = maxf(wil, -2.0 - ruimte * 0.7)                # vlak boven de grond vanzelf zachter
	vz = move_toward(vz, wil, 16.0 * dt)
	pos += (vooruit() * snelheid + rechts() * zijslip) * dt


func maatschappij() -> String:
	for m: Array in MAATSCHAPPIJEN:
		if kleur.is_equal_approx(m[1]):
			return m[0]
	return MAATSCHAPPIJEN[0][0]


func is_kapot() -> bool:
	return schade >= KAPOT


## Een klap van v m/s. Een zware bus kan meer hebben dan een sportwagen.
func deuk(v: float) -> void:
	schade = clampf(schade + maxf(v, 0.0) * 1.6 / clampf(massa / 1.2, 0.8, 3.0), 0.0, TAAI if taai else KAPOT)


## Eén stap in de lucht: geen grip, dus gas en sturen doen bijna niets.
func tik_lucht(dt: float, sturen: float) -> void:
	stuur = move_toward(stuur, sturen, dt * 5.0)
	hoek = wrapf(hoek + stuur * 0.4 * dt, -PI, PI)
	pos += (vooruit() * snelheid + rechts() * zijslip) * dt


## Eén simulatiestap op de grond. gas/rem 0..1, sturen -1..1 (rechts = positief).
func tik(dt: float, gas: float, rem: float, sturen: float, turbo: bool) -> void:
	stuur = move_toward(stuur, sturen, dt * 5.0)
	turbo_actief = turbo and gas > 0.1
	var houvast := minf(1.0, weg_grip * grip_hulp)
	var top := turbo_snelheid if turbo_actief else max_snelheid
	if schade > 50.0:
		top *= remap(schade, 50.0, KAPOT, 1.0, 0.45)
	if is_kapot():
		if vaart:
			top *= 0.5                          # pruttelend naar de kant: midden op zee kun je niet uitstappen
		else:
			gas = 0.0
			if snelheid <= 0.5:
				rem = 0.0
	if vaart:
		top *= vaar_talent
	if not op_weg:
		top *= NAAST_WEG_SNELHEID

	if gas > 0.0 and snelheid >= -0.5:
		snelheid = move_toward(snelheid, top, versnelling * gas * (1.6 if turbo_actief else 1.0) * dt)
	elif gas > 0.0:
		snelheid += remkracht * gas * dt            # achteruit rijden en gas geven = remmen
	elif rem > 0.0 and snelheid > 0.5:
		snelheid = move_toward(snelheid, 0.0, remkracht * lerpf(0.35, 1.0, houvast) * rem * dt)
	elif rem > 0.0:
		snelheid = move_toward(snelheid, -max_achteruit, versnelling * 0.6 * rem * dt)
	else:
		snelheid = move_toward(snelheid, 0.0, 4.0 * dt)   # uitrollen

	if snelheid > top:                                  # turbo losgelaten: rustig afremmen
		snelheid = move_toward(snelheid, top, 8.0 * dt)

	# Sturen werkt pas als je rijdt, en iets minder bij hoge snelheid.
	var v := absf(snelheid)
	var stuur_factor := clampf(v / draai_vanaf, 0.0, 1.0) * (1.0 - 0.35 * clampf(v / turbo_snelheid, 0.0, 1.0))
	hoek = wrapf(hoek + stuur * stuurkracht * stuur_talent * stuur_factor * signf(snelheid) * dt, -PI, PI)

	# In een bocht duwt de middelpuntvliedende kracht de auto naar buiten.
	zijslip -= stuur * stuur_factor * snelheid * 0.3 * dt
	zijslip -= zijslip * minf(1.0, grip * stuur_talent * houvast * (1.0 if op_weg else NAAST_WEG_GRIP) * dt)

	pos += (vooruit() * snelheid + rechts() * zijslip) * dt
