class_name Kamperen
extends RefCounted
## Alles wat je op de camping doet (Spel.kamperen): je tent opzetten en erin slapen, marshmallows bakken boven het vuur en
## vissen vanaf de steiger. Zolang je vist, bakt of slaapt staat de speler stil (`vast()`); lopen = stoppen.

enum Fase {NIETS, WACHT, BEET, HAAL, TOON, MONSTER, BAK, SLAAP}

const TENT_PRIJS := 20
const SLAGEN := 8                    ## zoveel haringen houden een tent vast
const SLAAP_TIJD := 4.0
const BEET_TIJD := 1.25              ## zo snel moet je ophalen
const ZIET := 60.0
const MARSH_PRIJS := 2
const GOUD_VAN := 0.72               ## vanaf hier is een marshmallow goudbruin...
const GOUD_TOT := 1.05               ## ...en vanaf hier te donker
const VLAM := 1.3
const BAK_TIJD := 7.0
const MONSTER_NA := 6                ## zoveel soorten moet je gevangen hebben voordat het Monster van Vlog Ness komt filmen

## naam, vorm (3D/2D), kleur, kg van-tot, zo vaak draaien, kans, prijs, wat je leest. Een id nooit veranderen (opslag).
const VANGST := {
	"voorn": ["een voorntje", "vis", Color(0.75, 0.78, 0.8), 0.2, 0.6, 4, 16.0, 15, "Klein, maar hij kijkt heel boos."],
	"baars": ["een baars", "vis", Color(0.5, 0.62, 0.3), 0.4, 1.4, 5, 13.0, 30, "Hij heeft strepen. Net een gevangene."],
	"snoek": ["een snoek", "vis", Color(0.35, 0.5, 0.25), 2.0, 9.0, 9, 8.0, 90, "Tanden! Heel veel tanden!"],
	"karper": ["een karper", "vis", Color(0.7, 0.5, 0.2), 3.0, 14.0, 10, 7.0, 110, "Zo dik als oom Henk na kerst."],
	"paling": ["een paling", "vis", Color(0.2, 0.22, 0.2), 0.5, 2.0, 7, 7.0, 70, "Hij glibbert drie keer weg. In je broek."],
	"goud": ["een GOUDVIS", "vis", Color(1.0, 0.6, 0.1), 0.1, 0.3, 5, 2.5, 400, "Hij is van echt goud! Of heel ziek."],
	"schoen": ["een schoen", "schoen", Color(0.4, 0.26, 0.15), 0.8, 1.2, 4, 7.0, 5, "Maat 43. Er woont een krab in. Hij wil huur."],
	"schoen2": ["de ANDERE schoen", "schoen", Color(0.4, 0.26, 0.15), 0.8, 1.2, 4, 4.0, 60, "Nu heb je een paar! Je loopt weg als een eend."],
	"wc": ["een wc-bril", "ring", Color(0.95, 0.95, 0.92), 1.5, 2.0, 6, 4.0, 25, "Hij is nog warm. Dat is het enge."],
	"band": ["een autoband", "ring", Color(0.12, 0.12, 0.13), 7.0, 9.0, 8, 5.0, 35, "Ergens rijdt iemand op drie wielen."],
	"toeter": ["een toeter", "kist", Color(0.9, 0.75, 0.2), 0.5, 0.9, 5, 3.5, 45, "TOET! Alle vissen zijn nu wakker."],
	"telefoon": ["een telefoon", "kist", Color(0.15, 0.17, 0.25), 0.2, 0.3, 4, 3.5, 80, "37 gemiste oproepen. Allemaal van 'Mama'."],
	"onderbroek": ["een onderbroek met hartjes", "doek", Color(0.95, 0.5, 0.65), 0.1, 0.2, 3, 5.0, 10, "Campingbaas Harm kijkt snel de andere kant op."],
	"kabouter": ["een tuinkabouter", "kist", Color(0.85, 0.2, 0.2), 3.0, 4.0, 7, 3.0, 120, "Hij heeft ook een hengel. Hij ving jou."],
	"kist": ["een SCHATKIST", "kist", Color(0.55, 0.35, 0.15), 18.0, 25.0, 12, 1.2, 2500, "Vol gouden munten! En een briefje: 'Van mij. Groetjes, de piraat'."]}
const DROMEN := ["Je droomt dat je een marshmallow bent. Je wordt wakker zonder kussen.", "Je droomt over een vis die jou vangt. Hij gooit je terug. Te klein.", "Je hebt geslapen als een roos. Met prikkels: er lag een dennenappel in je slaapzak.",
	"Vannacht snurkte er een beer. O nee. Dat was de buurman.", "Je wordt wakker met een mier op je neus. Hij heeft zijn hele familie bij zich."]
## Wat het monster in zijn vlog zegt: [na zoveel seconden, tekst]. Bij OMDRAAI kijkt hij achterom.
const OMDRAAI := 8.4
const VLOG_TIJD := 13.0
const VLOG := [[1.6, "Yoooo jongens! Welkom terug bij Vlog Ness!"], [4.4, "Jongens, kijk eens wat ik heb gevonden: een hoopje mensen!"], [8.6, "WOW. Het beweegt! Lach eens naar de camera!"], [11.0, "Vergeet niet te liken. En nu... DUIKEN!"]]
const VLOG_WEER := [[1.6, "Jongens, jullie vroegen erom: deel twee!"], [4.4, "Daar is het weer: dat hoopje mens met die hengel!"], [8.6, "Zwaai eens! Zo schattig. Mag ik het houden, mam?"], [11.0, "Mijn batterij is nat. Doeiii!"]]
const HARM := ["Welkom! De douche is koud, maar de soep ook.", "Harm Haring is de naam. Ja, zoals van een tent.", "Regen? Nee hoor. Dat is dauw. Heel veel dauw.", "Heb je Vlog Ness al gezien? Hij is zo groot als een bus en hij filmt ALLES."]
const GASTEN := ["En toen... was het toiletpapier OP! Boeoeoe!", "Mijn luchtbed praat. Het zegt steeds psssss.", "Wij gaan elk jaar. Elk jaar zeggen we: nooit meer.", "Mijn worstje is in het vuur gevallen. Vaarwel, worstje."]
## [plek, kijkrichting (eigen), shirt]
const MENSEN := [[Camping.BAAS, -0.9, Color(0.15, 0.5, 0.28)], [Vector2(-3.9, -4.6), 0.1, Color(0.85, 0.3, 0.3)], [Vector2(2.9, -3.4), 3.0, Color(0.3, 0.45, 0.85)], [Vector2(11.4, -4.3), 1.6, Color(0.95, 0.6, 0.15)], [Vector2(11.4, 2.4), 2.8, Color(0.6, 0.4, 0.7)]]

var fase := Fase.NIETS
var tijd := 0.0
var tent := -1                       ## op welke plek jouw tent staat (-1 = nog niet), bewaard
var slagen := 0                      ## zoveel haringen zitten erin, bewaard
var gevangen := {}                   ## id -> zwaarste (kg), bewaard
var monster := false                 ## het Monster van Vlog Ness al gezien, bewaard
var gouden := 0                      ## zoveel goudbruine marshmallows, bewaard
var gaar := 0.0                      ## marshmallow: 0 = wit, 1 = goudbruin, meer = zwart
var brandt := false
var vis := ""                        ## wat er aan de haak zit
var kilo := 0.0
var binnen := 0.0                    ## 0 = bij de dobber, 1 = op de steiger
var trekt := false                   ## de vis trekt: niet draaien!
var spanning := 0                    ## drie keer verkeerd = de lijn breekt
var donker := 0.0                    ## 0..1: het beeld wordt zwart (slapen)
var klop := 0.0                      ## > 0: de hamer slaat net
var _wissel := 0.0
var _beet_na := 5.0
var _geslapen := false
var _zin := 0                        ## zoveel heeft het monster al gezegd
var _klik := false
var _laatst := Vector2.INF
var _mensen: Array[Voetganger] = []
var _praat := 3.0
var _spel: Spel
var _rng := RandomNumberGenerator.new()


func _init(spel: Spel) -> void:
	_spel = spel
	_rng.randomize()


func bewaar() -> Dictionary:
	return {"tent": tent, "slagen": slagen, "gevangen": gevangen.duplicate(), "monster": monster, "gouden": gouden}


func begin(d: Dictionary) -> void:
	_stop()
	tent = clampi(int(d.get("tent", -1)), -1, Camping.PLEKKEN.size() - 1)
	slagen = clampi(int(d.get("slagen", 0)), 0, SLAGEN)
	gevangen.clear()
	var oud: Dictionary = d.get("gevangen", {})
	for id: String in oud:
		if VANGST.has(id):
			gevangen[id] = float(oud[id])
	monster = bool(d.get("monster", false))
	gouden = int(d.get("gouden", 0))


## De speler staat stil: hij vist, bakt of slaapt.
func vast() -> bool:
	return fase != Fase.NIETS


func vist() -> bool:
	return fase >= Fase.WACHT and fase <= Fase.TOON


func tent_klaar() -> bool:
	return tent >= 0 and slagen >= SLAGEN


# ---------------------------------------------------------------- de knop E

func _bij(p: Vector2, ver: float) -> bool:
	var s := _spel.speler
	return _spel.te_voet and not _spel.reist() and not s.in_lucht and not s.zwemt and absf(s.hoogte - Camping.VLOER) < 0.7 and Camping.eigen(s.pos).distance_to(p) < ver


## Bij welke lege of eigen kampeerplek staat hij? -1 = geen.
func _bij_plek() -> int:
	for i in Camping.PLEKKEN.size():
		if _bij(Camping.PLEKKEN[i], 2.9):
			return i
	return -1


func hint() -> String:
	match fase:
		Fase.WACHT:
			return "Wachten tot de dobber onder gaat...   (lopen = stoppen)"
		Fase.BEET:
			return "E = OPHALEN!"
		Fase.HAAL:
			return "HIJ TREKT! Even niet drukken!" if trekt else "E = draaien!  (%d%%)" % roundi(binnen * 100.0)
		Fase.TOON, Fase.MONSTER, Fase.SLAAP:
			return ""
		Fase.BAK:
			return "HIJ BRANDT!   E = uitblazen" if brandt else "E = opeten  (%s)" % ("nog wit" if gaar < 0.35 else "bijna" if gaar < GOUD_VAN else "GOUDBRUIN!" if gaar <= GOUD_TOT else "te donker!")
	if _spel.speler_pos().distance_squared_to(Camping.MIDDEN) > 2500.0:
		return ""
	if _bij(Camping.VISPLEK, 1.9):
		return "E = vissen"
	if _bij(Camping.VUUR, 2.3):
		return "E = marshmallow bakken (%s)" % Winkels.euro(MARSH_PRIJS)
	if _bij(Camping.VISBORD, 1.6):
		return "E = het visbord lezen (%d van %d)" % [gevangen.size(), VANGST.size()]
	if _bij(Camping.WC_IN, 1.4):
		return "E = naar de wc"
	var i := _bij_plek()
	if i < 0:
		return ""
	if tent < 0:
		return "E = hier je tent opzetten (%s)" % Winkels.euro(TENT_PRIJS)
	if i != tent:
		return "E = je tent hierheen verhuizen"
	return "E = haring erin slaan (%d van %d)" % [slagen, SLAGEN] if slagen < SLAGEN else "E = slapen tot de ochtend"


func doe() -> bool:
	if fase == Fase.NIETS and hint() == "":
		return false
	match fase:
		Fase.NIETS:
			_begin_iets()
		Fase.WACHT:
			_spel.melding.emit("Te vroeg! De vissen lachen. Je hoort bubbels", true)
			_zet(Fase.WACHT)
		Fase.BEET:
			_aan_de_haak()
		Fase.HAAL:
			_draai()
		Fase.BAK:
			_eet()
	return true


func _begin_iets() -> void:
	var s := _spel.speler
	if _bij(Camping.VISPLEK, 1.9):
		_kijk_naar(Camping.VISPLEK + Vector2(0, -6))
		_zet(Fase.WACHT)
		_spel.geluid.emit("plons", s.pos, 0.25)
	elif _bij(Camping.VUUR, 2.3):
		if not _spel.betaal(MARSH_PRIJS):
			_spel.melding.emit("Geen geld voor een marshmallow. Je ruikt er alleen aan")
			return
		_kijk_naar(Camping.VUUR)
		s.hoek -= 0.55                             # een beetje opzij, zo zie je je stok
		gaar = 0.0
		brandt = false
		_zet(Fase.BAK)
	elif _bij(Camping.VISBORD, 1.6):
		_lees_bord()
	elif _bij(Camping.WC_IN, 1.4):
		_spel.geluid.emit("water", s.pos, 0.5)
		_spel.melding.emit(["Bezet! Een stem zegt: \"Al sinds dinsdag.\"", "Er is geen papier. Er is wel een egel. Nee. Niet doen.", "Pfff. Dat lucht op. De buren klappen."].pick_random())
	else:
		_bij_tent(_bij_plek())


func _bij_tent(i: int) -> void:
	var s := _spel.speler
	if i < 0:
		return
	if tent < 0 and not _spel.betaal(TENT_PRIJS):
		_spel.melding.emit("Harm: \"Zonder geld geen tent. Je mag wel onder de tafel liggen.\"")
	elif i != tent:
		_spel.melding.emit("Harm: \"Een tent! Er zit een handleiding bij. In het Zweeds.\"  (blijf op E drukken)" if tent < 0 else "Je sleept je tent hierheen. Nu de haringen weer!")
		tent = i
		slagen = 0
		_spel.geluid.emit("klap", s.pos, 0.3)
	elif slagen < SLAGEN:
		if klop > 0.0:
			return
		slagen += 1
		klop = 0.28
		_spel.geluid.emit("klik", s.pos, 1.0)
		if slagen == 5:
			_spel.geluid.emit("oef", s.pos, 0.7)
			_spel.melding.emit("AU! Dat was je duim. Die telt niet als haring")
		elif slagen == SLAGEN:
			_spel.geluid.emit("fanfare", s.pos, 0.5)
			_spel.melding.emit("Je tent staat! Er zijn drie stokken over. Vast niet belangrijk")
	elif _spel.politie.sterren() > 0:
		_spel.melding.emit("Met al die sirenes kun je niet slapen")
	elif _spel.missies.actief:
		_spel.melding.emit("Eerst je opdracht afmaken, dan slapen")
	else:
		_geslapen = false
		s.slaapt = true
		_zet(Fase.SLAAP)


func _lees_bord() -> void:
	if gevangen.is_empty():
		_spel.melding.emit("Op het visbord staat: \"Nog niets gevangen. De vissen groeten u.\"")
		return
	var zwaarst: String = gevangen.keys().reduce(func(a, b): return a if gevangen[a] >= gevangen[b] else b)
	_spel.melding.emit("Visbord: %d van de %d soorten. Zwaarste: %s van %s kg" % [gevangen.size(), VANGST.size(), VANGST[zwaarst][0], Optreden.komma(gevangen[zwaarst])])
	var nog := VANGST.keys().filter(func(id): return not gevangen.has(id))
	_spel.melding.emit("Er zwemt ook nog ergens %s rond" % VANGST[nog.pick_random()][0] if not nog.is_empty() else "Je hebt ALLES gevangen! Het meer is nu gewoon een plas")


func _kijk_naar(p: Vector2) -> void:
	_spel.speler.hoek = (Camping.plek(p) - _spel.speler.pos).angle()
	_spel.speler.snelheid = 0.0


func _zet(f: Fase) -> void:
	fase = f
	tijd = 0.0
	_spel.speler.houdt = f != Fase.SLAAP            # de hengel of de stok
	_laatst = _spel.speler.pos
	if f == Fase.WACHT:
		vis = ""
		binnen = 0.0
		_beet_na = _rng.randf_range(3.0, 9.0) * (0.5 if _huisdier() == Dieren.Soort.PINGUIN else 1.0)      # Frits wijst de vissen aan


func _huisdier() -> int:
	var d := _spel.huisdier.dier
	return d.soort if d and d.pos.distance_to(_spel.speler.pos) < 12.0 else -1


func _stop() -> void:
	if fase == Fase.SLAAP:
		_spel.speler.slaapt = false
	fase = Fase.NIETS
	_spel.speler.houdt = false
	donker = 0.0
	vis = ""


# ---------------------------------------------------------------- elke tik

func tik(dt: float) -> void:
	klop = maxf(0.0, klop - dt)
	_tik_mensen(dt)
	if fase == Fase.NIETS:
		return
	tijd += dt
	var s := _spel.speler
	if not _spel.te_voet or _spel.binnen.kamer or _spel.reist() or _spel.zit_vast() or s.pos.distance_to(_laatst) > 0.5:
		_stop()                                    # iemand heeft de speler ergens anders neergezet
		return
	s.snelheid = 0.0
	if fase in [Fase.WACHT, Fase.BEET, Fase.HAAL, Fase.BAK] and tijd > 0.3 and _spel.mag_sturen() \
			and maxf(absf(Input.get_axis("loop_achteruit", "loop_vooruit")), absf(Input.get_axis("links", "rechts"))) > 0.5:
		if fase == Fase.HAAL:
			_spel.melding.emit("Je laat je hengel los. De vis zwemt ermee weg. Harm heeft er nog honderd")
		_stop()
		return
	match fase:
		Fase.WACHT:
			if tijd > _beet_na:
				_zet(Fase.BEET)
				_spel.geluid.emit("plons", s.pos, 0.7)
		Fase.BEET:
			if tijd > BEET_TIJD:
				_spel.melding.emit("Te laat! Hij heeft je deeg op en laat een boertje", true)
				_zet(Fase.WACHT)
		Fase.HAAL:
			_wissel -= dt
			if _wissel <= 0.0:
				trekt = not trekt
				_wissel = _rng.randf_range(0.7, 1.2) if trekt else _rng.randf_range(1.1, 2.0)
				if trekt:
					_spel.geluid.emit("plons", s.pos, 0.4)
			if trekt:
				binnen = maxf(0.0, binnen - dt * 0.04)
		Fase.TOON:
			if tijd > 2.6:
				_na_de_vangst()
		Fase.MONSTER:
			_tik_monster()
		Fase.BAK:
			gaar += dt / BAK_TIJD * (0.6 + 0.8 * gaar)
			if gaar > VLAM and not brandt:
				brandt = true
				_spel.geluid.emit("vlam", s.pos, 0.6)
			if gaar > VLAM + 0.7:
				_spel.melding.emit("Je marshmallow is nu een kooltje. Je stok ook")
				_stop()
		Fase.SLAAP:
			_tik_slaap()


# ---------------------------------------------------------------- vissen

func _kies_vis() -> String:
	var nacht := _spel.klimaat.nacht() > 0.5
	var som := 0.0
	var kansen := {}
	for id: String in VANGST:
		var k: float = VANGST[id][6]
		if id == "schoen2" and not gevangen.has("schoen"):
			continue                               # eerst de ene, dan de andere
		if id == "paling":
			k *= 3.0 if nacht else 0.3             # die wordt pas 's nachts wakker
		if not gevangen.has(id):
			k *= 1.6
		kansen[id] = k
		som += k
	var r := _rng.randf() * som
	for id: String in kansen:
		r -= kansen[id]
		if r <= 0.0:
			return id
	return "voorn"


func _aan_de_haak() -> void:
	if gevangen.size() >= MONSTER_NA and _rng.randf() < (0.06 if monster else 0.3):
		_zin = 0
		_klik = false
		_zet(Fase.MONSTER)
		_spel.geluid.emit("brul", _spel.speler.pos, 0.8)
		_spel.melding.emit("Dit is een GROTE... een HELE grote...", true)
		return
	vis = _kies_vis()
	kilo = snappedf(lerpf(VANGST[vis][3], VANGST[vis][4], pow(_rng.randf(), 1.7)), 0.1)
	binnen = 0.0
	spanning = 0
	trekt = false
	_wissel = 1.4
	_zet(Fase.HAAL)
	_spel.melding.emit("BEET! Draai met E, maar niet als hij trekt", true)


func _draai() -> void:
	if trekt:
		spanning += 1
		_spel.geluid.emit("krak", _spel.speler.pos, 0.6)
		if spanning >= 3:
			_spel.melding.emit("KNAK! De lijn is gebroken. Daar gaat hij. Hij zwaait", true)
			_zet(Fase.WACHT)
		else:
			_spel.melding.emit("De lijn kraakt! (%d van 3)" % spanning, true)
		return
	binnen = minf(1.0, binnen + 1.0 / VANGST[vis][5])
	_spel.geluid.emit("klik", _spel.speler.pos, 0.6)
	if binnen >= 0.999:
		_gevangen()


func _gevangen() -> void:
	var v: Array = VANGST[vis]
	var nieuw := not gevangen.has(vis)
	var record: bool = not nieuw and kilo > gevangen[vis]
	gevangen[vis] = maxf(kilo, gevangen.get(vis, 0.0))
	_zet(Fase.TOON)
	_spel.geluid.emit("plons", _spel.speler.pos, 0.6)
	_spel.geluid.emit("fanfare" if vis in ["goud", "kist"] else "startpiep", _spel.speler.pos, 0.6)
	_spel.melding.emit("%sJe vangt %s van %s kg! %s" % ["NIEUW! " if nieuw else "RECORD! " if record else "", v[0], Optreden.komma(kilo), v[8]], true)


func _na_de_vangst() -> void:
	var v: Array = VANGST[vis]
	var wat := vis
	_stop()
	if _huisdier() == Dieren.Soort.KAT and v[1] == "vis" and wat != "goud" and kilo < 2.5 and _rng.randf() < 0.35:
		_spel.huisdier._zeg(_spel.huisdier.dier, "Hap! Mjam!")
		_spel.huisdier._vriend(1)
		_spel.melding.emit("%s eet je vis op. Dat was natuurlijk altijd al het plan" % _spel.huisdier.naam())
		return
	_spel.verdien(roundi(v[7] * (clampf(kilo / v[4], 0.4, 1.0) if v[1] == "vis" else 1.0)), "Harm koopt %s" % v[0])


## Het Monster van Vlog Ness. Hij komt boven met zijn rug naar je toe, want hij is aan het filmen. Jij staat erop.
func _tik_monster() -> void:
	var zinnen := VLOG if not monster else VLOG_WEER
	while _zin < zinnen.size() and tijd > zinnen[_zin][0]:
		_spel.melding.emit("Vlog Ness: \"%s\"" % zinnen[_zin][1], true)
		_zin += 1
	if tijd > OMDRAAI + 0.8 and not _klik:         # nog even samen op de foto
		_klik = true
		_spel.geluid.emit("klik", _spel.speler.pos, 1.0)
	if tijd < VLOG_TIJD:
		return
	var eerst := not monster
	monster = true
	_stop()
	var s := _spel.speler
	s.pos = Camping.plek(Camping.VISPLEK + Vector2(3.6, -1.0))      # hij duikt weg, en de golf neemt jou mee
	s.in_lucht = true
	s.hoogte = Camping.VLOER + 1.0
	s.vz = 2.0
	_spel.geluid.emit("plons", s.pos, 1.0)
	_spel.melding.emit("PLONS! Wat een golf. Dat staat nu ook op internet")
	if eerst:
		_spel.missies.uitslag.emit("VLOG NESS!", "Je staat in de vlog van het Monster van Vlog Ness!", true)
		_spel.verdien(5000, "want de vlog heeft een miljoen kijkers")
	else:
		_spel.verdien(250, "van de reclame in de vlog")


# ---------------------------------------------------------------- marshmallows

func _eet() -> void:
	var s := _spel.speler
	if brandt:
		brandt = false
		gaar = VLAM - 0.02
		_spel.melding.emit("Pfff! Uit. Hij is wel zwart. Harm noemt dat: goed gekruid", true)
		_stop()
		_spel.gezond.leven = minf(Gezondheid.MAX, _spel.gezond.leven + 3.0)
		return
	var goed := gaar >= GOUD_VAN and gaar <= GOUD_TOT
	_stop()
	_spel.gezond.leven = minf(Gezondheid.MAX, _spel.gezond.leven + (40.0 if goed else 10.0))
	_spel.geluid.emit("startpiep" if goed else "klik", s.pos, 0.6)
	if goed:
		gouden += 1
		_spel.melding.emit(["GOUDBRUIN! Krokant van buiten, wolk van binnen", "PERFECT! Je tanden plakken aan elkaar. Mmmpf!", "Zo mooi! Het hele kampvuur klapt"].pick_random(), true)
		if gouden == 5:
			_spel.verdien(500, "Harm: \"Vijf gouden marshmallows! Jij bent de Bakker van Minder!\"")
	else:
		_spel.melding.emit("Nog koud van binnen. Alsof je op een kussen kauwt" if gaar < 0.5 else "Bijna goed! Net iets te %s" % ("wit" if gaar < GOUD_VAN else "donker"), true)


# ---------------------------------------------------------------- slapen

func _tik_slaap() -> void:
	donker = clampf(minf(tijd * 0.9, (SLAAP_TIJD - tijd) * 1.2), 0.0, 1.0)
	if tijd > SLAAP_TIJD * 0.5 and not _geslapen:
		_geslapen = true
		if _spel.klimaat.uur > 7.5:
			_spel.klimaat.dag += 1
		_spel.klimaat.uur = 7.5
		_spel.gezond.leven = Gezondheid.MAX
	if tijd < SLAAP_TIJD:
		return
	_stop()
	_spel.melding.emit("Goedemorgen! " + DROMEN.pick_random())
	if _spel.huisdier.dier and _rng.randf() < 0.6:
		_spel.melding.emit("%s lag de hele nacht op je hoofd" % _spel.huisdier.naam())


# ---------------------------------------------------------------- mensen

func _tik_mensen(dt: float) -> void:
	var vg := _spel.voetgangers
	var ver := _spel.speler_pos().distance_to(Camping.MIDDEN)
	if _mensen.is_empty():
		if ver < minf(ZIET, vg.afstand) and [Camping.TERREIN.position, Camping.TERREIN.end, Vector2(18, -12), Vector2(-18, 12)].all(func(p): return _spel.terrein.is_klaar(Camping.plek(p))):
			for q: Array in MENSEN:
				var w := Voetganger.new(_rng)
				w.pos = Camping.plek(q[0])
				w.hoogte = Camping.VLOER
				w.grond = w.hoogte
				w.hoek = q[1] + Camping.HOEK
				w.shirt = q[2]
				w.heeft_paraplu = false
				w.staat = Voetganger.Staat.WACHT
				vg.op_weg_bij(w, _spel.verkeer.banen.dichtstbij(w.pos, Vector2.ZERO).weg)
				vg.mensen.push_front(w)
				_mensen.append(w)
		return
	if ver > ZIET + 30.0 or not vg.mensen.has(_mensen[0]):
		for w in _mensen:
			w.weg_ermee = true
		_mensen.clear()
		return
	for w in _mensen:
		if w.staat == Voetganger.Staat.LOOPT:
			w.staat = Voetganger.Staat.WACHT
	_praat -= dt
	if _praat > 0.0 or fase == Fase.SLAAP:
		return
	_praat = 5.0
	var i := _rng.randi() % _mensen.size()
	if _mensen[i].pos.distance_to(_spel.speler_pos()) < 12.0 and _mensen[i].staat == Voetganger.Staat.WACHT:
		_mensen[i].zeg((HARM if i == 0 else GASTEN).pick_random())
