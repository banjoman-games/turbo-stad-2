class_name ShiteaBinnen
extends RefCounted
## Shitea vanbinnen (Spel.meubels.shitea), vier verdiepingen: 0 = de hal, 1 = de showroom met de looproute langs alle
## meubels, 2 = het restaurant (met de deur naar de loopbrug van de garage) en 3 = het magazijn. Ertussen zitten trappen
## achter een rolpoort (_trap): loop erdoor, of druk op E.
## Eten: E bij de balie = op je dienblad, E bij een tafel = zitten en opeten.
## Een nieuw gerecht = een regel in GERECHTEN en een in bord().

enum Zaal {HAL, SHOWROOM, RESTAURANT, MAGAZIJN}

const GERECHTEN := {
	"ballen": {"naam": "GEHÅKT", "wat": "balletjes met puree", "prijs": 7, "leven": 35.0, "zeg": ["Heerlijk! Waar zijn ze van? \"Van gisteren.\"", "Twaalf balletjes. Eentje rolde weg. Hij leek te vluchten.", "Lekker! Vraag niet waar de kat van de baas is."]},
	"zalm": {"naam": "BLÜBBER", "wat": "zalm met een citroentje", "prijs": 11, "leven": 45.0, "zeg": ["De zalm keek je de hele tijd aan. Jij won.", "Vers uit zee! Zee is hier de naam van de vriezer."]},
	"friet": {"naam": "FRÏT", "wat": "friet", "prijs": 3, "leven": 15.0, "zeg": ["Eén frietje is een potlood. Je merkt het te laat.", "Je krijgt er een sleuteltje bij. De friet moet je zelf in elkaar zetten."]},
	"taart": {"naam": "KLØDDER", "wat": "taart", "prijs": 4, "leven": 20.0, "zeg": ["Er zat een schroef in. Nu zit hij in jou.", "Op de taart stond 'Beterschap Henk'. Henk hoeft hem niet meer."]},
	"soep": {"naam": "SLÜRP", "wat": "soep van de dag", "prijs": 2, "leven": 10.0, "zeg": ["Soep van de dag. Er staat niet bij welke dag.", "Er dreef een pleister in. Gratis! In het ziekenhuis kost die € 65."]},
}
const UIT_DE_HAND := {
	"hotdog": {"prijs": 1, "leven": 10.0, "zeg": ["Een hotdog voor € 1! De hond op het bordje kijkt boos.", "Je knijpt in de mosterd. De man achter je is nu geel."]},
	"ijs": {"prijs": 1, "leven": 8.0, "zeg": ["Je draait een softijsje van een meter hoog. Hij valt. Je eet hem toch op.", "Hersenbevriezing! Je weet je naam niet meer. Fijn, de politie ook niet."]},
}
const EET_TIJD := 4.0
const LEEG := Color(0.93, 0.93, 0.9)

var zaal := Zaal.HAL
var blad := ""                       ## dit staat op je dienblad
var eet := 0.0                       ## zoveel seconden nog kauwen
var _tafels: Array[Vector3] = []     ## vrije stoelen: (x, y, hoek)
var _stoel := Vector3.ZERO
var _spel: Spel


func _init(spel: Spel) -> void:
	_spel = spel


## De winkel uit (of net binnen): alles weer bij het begin. Kom je over de loopbrug, dan begin je op verdieping 2.
func opnieuw() -> void:
	zaal = Zaal.RESTAURANT if Shitea.bij_brugdeur(_spel.speler.pos, _spel.speler.hoogte) else Zaal.HAL
	blad = ""
	eet = 0.0


func _naar(z: Zaal, p: Vector2, hoek: float) -> void:
	if blad != "":
		blad = ""
		_spel.melding.emit("Het dienblad moet hier blijven. De meeuw bij de roltrap zegt dankjewel.")
	zaal = z
	_zet_buiten()
	var l := _spel.binnen.loper
	l.pos = p
	l.hoek = hoek
	l.snelheid = 0.0
	_spel.geluid.emit("deur", _spel.speler.pos, 0.4)
	_spel.binnen.vernieuw()


## De speler wacht buiten bij de deur van deze verdieping: daar kom je straks naar buiten.
func _zet_buiten() -> void:
	var s := _spel.speler
	if zaal == Zaal.HAL:
		s.pos = _spel.voordeur(_spel.gebouwen.shitea.gebouw)
		s.hoogte = Shitea.VLOER
	elif zaal == Zaal.RESTAURANT:
		s.pos = Shitea.plek(Shitea.BRUGDEUR)
		s.hoogte = Shitea.VLOER + Shitea.BRUG_HOOG
		s.hoek = Shitea.HOEK + PI                   # Binnen.uit() draait hem om


func hint() -> String:
	return "Smak, smak, smak..." if eet > 0.0 else ""


## E bij een punt waarvan de actie met "shitea_" begint.
func doe(actie: String) -> void:
	var wat := actie.trim_prefix("shitea_")
	if GERECHTEN.has(wat):
		if blad != "":
			_spel.melding.emit("Je dienblad is vol. Eerst opeten, zegt de mevrouw met de lepel.")
		elif _spel.betaal(GERECHTEN[wat].prijs):
			blad = wat
			_spel.melding.emit("%s op je dienblad! Zoek een tafel om te eten" % GERECHTEN[wat].naam)
			_spel.binnen.vernieuw()
	elif wat.begins_with("half_"):
		var id := wat.trim_prefix("half_")
		if _spel.betaal(half(id)):
			_spel.meubels.dozen.append(id)
			_spel.melding.emit("%s gekocht voor de halve prijs! Er zit een deuk in. En een pleister." % Meubels.LIJST[id].naam)
	elif UIT_DE_HAND.has(wat):
		if _spel.betaal(UIT_DE_HAND[wat].prijs):
			_eet_op(UIT_DE_HAND[wat])
	elif wat.begins_with("zit"):
		if blad == "":
			_spel.melding.emit("Eerst eten halen bij de balie. Aan je stoel knagen mag niet, dat is al geprobeerd.")
			return
		_stoel = _tafels[int(wat.trim_prefix("zit"))]
		eet = EET_TIJD
		var l := _spel.binnen.loper
		l.pos = Vector2(_stoel.x, _stoel.y)
		l.hoek = _stoel.z
		l.snelheid = 0.0
		l.zit = true
	else:
		match wat:
			"omhoog", "sluip":
				if wat == "sluip":
					_spel.melding.emit("De kortere weg! ...Je staat weer bij het begin.")
				_naar(Zaal.SHOWROOM, Vector2(-13.6, 9.0), 0.0)
			"terug":
				_naar(Zaal.SHOWROOM, Vector2(-13.6, -7.6), 0.0)
			"eten":
				_naar(Zaal.RESTAURANT, Vector2(-11.0, 5.2), 0.0)
			"lift":
				_naar(Zaal.RESTAURANT, Vector2(-12.4, -1.5), 0.0)
			"magazijn_uit":
				_naar(Zaal.RESTAURANT, Vector2(11.0, 5.2), PI)
			"magazijn":
				_naar(Zaal.MAGAZIJN, Vector2(-11.0, 8.0), 0.0)
			"omlaag":
				_naar(Zaal.HAL, Vector2(-7.0, -2.6), PI * 0.5)
			"lift_omlaag":
				_naar(Zaal.HAL, Vector2(-1.8, -4.6), PI * 0.5)
			"glij":
				_naar(Zaal.HAL, Vector2(5.8, -1.6), PI * 0.5)
				_spel.geluid.emit("boing", _spel.speler.pos, 0.7)
				_spel.melding.emit(["Wieieieie! Drie verdiepingen in vier seconden. Je broek kwam iets later aan.", "Je landt naast de ballenbak. Kevin geeft je een 7."].pick_random())
			"bak":
				var l := _spel.binnen.loper
				l.vz = 4.5
				l.in_lucht = true
				_spel.geluid.emit("boing", _spel.speler.pos, 0.7)
				_spel.melding.emit(["Joehoe! Onderin ligt een schoen. Er zit nog een voet... nee, gewoon een sok.", "Iemand pakt je enkel. \"Is mijn moeder al klaar met winkelen? Het is 1998.\"",
					"\"De ouders van Kevin mogen hem ophalen. Alsjeblieft. We smeken het.\""].pick_random())


func tik(dt: float) -> void:
	if eet <= 0.0:
		return
	eet -= dt
	if eet > 0.0:
		return
	var l := _spel.binnen.loper
	l.zit = false
	l.pos = Vector2(_stoel.x, _stoel.y) - Vector2.from_angle(_stoel.z) * 0.75
	var g: Dictionary = GERECHTEN[blad]
	blad = ""
	_eet_op(g)
	_spel.binnen.vernieuw()


func _eet_op(g: Dictionary) -> void:
	_spel.gezond.leven = minf(Gezondheid.MAX, _spel.gezond.leven + g.leven)
	_spel.melding.emit("%s (+%d leven)" % [(g.zeg as Array).pick_random(), int(g.leven)])
	_spel.geluid.emit("boing", _spel.speler.pos, 0.35)


## Het dienblad: (x, y, hoek) en hoe hoog. In je handen, of voor je op tafel.
func blad_plek() -> Array:
	var l := _spel.binnen.loper
	var p := l.pos + l.vooruit() * (0.72 if l.zit else 0.5)
	return [Vector3(p.x, p.y, l.hoek), 0.78 if l.zit else 1.0 + l.hoogte]


static func half(id: String) -> int:
	return ceili(Meubels.LIJST[id].prijs * 0.5)


# ---------------------------------------------------------------- de zalen

## Een trap of lift tussen twee tussenmuren, achter een rolpoort. p = midden van de poort, r = de kant van de trap op.
func _trap(b: Binnen, p: Vector2, r: Vector2, diep: float, soort: String, naam: String, tekst: String, actie: String) -> void:
	var dwars := r.orthogonal()
	var maat := func(langs: float, breed: float) -> Vector2: return Vector2(langs, breed) if r.x != 0.0 else Vector2(breed, langs)
	for k: float in [-1.0, 1.0]:
		b._wand(p + r * diep * 0.5 + dwars * k * 1.27, maat.call(diep, 0.16))
		b._blok(p + dwars * k * 1.2, maat.call(0.26, 0.2), Binnen.HOOG, Shitea.GEEL)
	b._blok(p, maat.call(0.24, 2.3), Binnen.HOOG, Shitea.BLAUW, Binnen.POORT_HOOG)
	b._bord(naam, p - r * 0.13, 2.78, 0.3, Shitea.GEEL, (-r).angle())
	match soort:
		"op":
			for i in 7:
				b._blok(p + r * (1.4 + i * 0.3), maat.call(0.31, 2.3), 0.25 * (i + 1), Color(0.35, 0.37, 0.4) if i % 2 else Color(0.48, 0.5, 0.53))
		"neer", "glij":                                      # hier ga je omlaag: steeds donkerder, of een bonte glijbaan
			for i in 8:
				b._blok(p + r * (0.6 + i * 0.32), maat.call(0.33, 2.3), 0.03, Color.from_hsv(i / 8.0, 0.7, 0.95) if soort == "glij" else Color(0.42, 0.44, 0.48).darkened(i * 0.12)).botst = false
		"lift":
			b._blok(p + r * (diep - 0.1), maat.call(0.1, 2.3), 2.6, Color(0.68, 0.71, 0.76))
			b._blok(p + r * (diep - 0.17), maat.call(0.06, 2.3), 1.0, Color(0.35, 0.37, 0.4), 0.92)
	b._punt(p - r * 1.1, tekst, "shitea_" + actie)
	var q := Binnen.Poort.new()
	q.pos = p
	q.naar = r
	q.actie = "shitea_" + actie
	b.kamer.poorten.append(q)

func maak(b: Binnen) -> void:
	_tafels.clear()
	b.kamer.plafond = true
	match zaal:
		Zaal.HAL: _maak_hal(b)
		Zaal.SHOWROOM: _maak_showroom(b)
		Zaal.RESTAURANT: _maak_restaurant(b)
		Zaal.MAGAZIJN: _maak_magazijn(b)


func _maak_hal(b: Binnen) -> void:
	b._ruimte(Vector2(24, 16), Color(0.72, 0.73, 0.75), Shitea.BLAUW.lightened(0.2))
	_trap(b, Vector2(-7.0, -4.2), Vector2.UP, 3.8, "op", "1  SHOWROOM", "roltrap naar de showroom", "omhoog")
	_trap(b, Vector2(-1.8, -6.1), Vector2.UP, 1.9, "lift", "2  RESTAURANT", "lift naar het restaurant", "lift")
	b._bord("0  HAL\n1  SHOWROOM (3 km lopen)\n2  RESTAURANT EN GARAGE\n3  MAGAZIJN", Vector2(1.7, -7.95), 1.8, 0.24)
	# De ballenbak
	var bak := Vector2(7.0, -5.2)
	for r: Array in [[Vector2(0, 2.4), Vector2(7.4, 0.3)], [Vector2(-3.7, 0), Vector2(0.3, 5.0)], [Vector2(3.7, 0), Vector2(0.3, 5.0)]]:
		b._blok(bak + r[0], r[1], 0.7, Color(0.9, 0.25, 0.25))
	b._kleed(bak, Vector2(7.2, 4.8), Color(0.35, 0.6, 0.9))
	for i in 84:
		var p := bak + Vector2(-3.2 + (i % 12) * 0.58, -2.1 + (i / 12) * 0.64)
		b._ton(p + Vector2(0.2 * sin(i * 7.0), 0.2 * cos(i * 5.0)), 0.46, 0.34 + 0.16 * absf(sin(i * 3.0)), Color.from_hsv(fmod(i * 0.37, 1.0), 0.75, 0.95)).botst = false
	var kevin := b._mens(bak + Vector2(1.2, 0.3), PI * 0.5, ["Ik woon hier nu.", "Papa ging 'even een lampje' kopen. Ik was vier.", "Kom er ook in! Niemand komt er ooit uit."])
	kevin.pop.hoogte = -0.55
	b._punt(bak + Vector2(-1.2, 3.4), "in de ballenbak duiken", "shitea_bak")
	b._bord("BÅLLENBAK", bak + Vector2(0, -2.8), 2.2, 0.4, Shitea.GEEL)
	# De kraam bij de uitgang, waar iedereen eigenlijk voor komt
	b._balie(-7.6, 3.4, 4.4, Shitea.GEEL, "hotdog eten (%s)" % Winkels.euro(1), ["Hotdogs! Van echte dog. Grapje. Denk ik.", "Eén euro. De broek die je straks nodig hebt is duurder."], Shitea.BLAUW, "shitea_hotdog")
	b.kamer.punten[-1].pos.x = -8.8
	b._punt(Vector2(-6.0, 4.5), "softijs draaien (%s)" % Winkels.euro(1), "shitea_ijs")
	b._ton(Vector2(-6.0, 3.4), 0.5, 1.8, Color(0.85, 0.87, 0.9), 1.12)
	for i in 4:
		b._blok(Vector2(-9.2 + i * 0.3, 3.4), Vector2(0.16, 0.5), 1.2, Color(0.75, 0.3, 0.15), 1.12).botst = false
	b._bord("HÖTDOG € 1", Vector2(-7.6, 2.9), 2.5, 0.35, Color.WHITE)
	# De kassa's
	for x: float in [5.0, 9.0]:
		b._blok(Vector2(x, 3.2), Vector2(0.9, 3.2), 0.9, Shitea.BLAUW)
		b._blok(Vector2(x, 3.2), Vector2(0.6, 3.0), 0.94, Color(0.15, 0.15, 0.17), 0.9)
		b._blok(Vector2(x + 0.2, 4.4), Vector2(0.4, 0.4), 1.4, Color(0.2, 0.2, 0.24), 0.94)
	b._mens(Vector2(6.0, 4.2), PI, ["Heeft u een klantenkaart? Nee? Dan duurt het langer.", "Dat is dan € 612. U kwam voor een kaars, hè?"], Shitea.GEEL)
	b._mens(Vector2(4.0, 2.2), PI * 0.5, ["Het past in de auto. Als we de kinderen hier laten.", "Ik sta in de verkeerde rij. Dat voel ik."])
	b._mens(Vector2(8.0, 2.6), PI * 0.5, ["Ik had een kar vol. Nu ook een lening.", "Zeven kaarsen, nul kasten. Zoals altijd."])
	for i in 5:                                              # gele tassen
		b._blok(Vector2(1.6 + (i % 2) * 0.1, -7.5), Vector2(0.8, 0.5), 0.2 * (i + 1), Shitea.GEEL if i % 2 else Shitea.BLAUW, 0.2 * i)
	b._plant(Vector2(-11.3, 7.2))
	b._plant(Vector2(11.3, 7.2))


## Vier rijen meubels met lage muurtjes ertussen: je loopt vanzelf langs alles.
func _maak_showroom(b: Binnen) -> void:
	b._ruimte(Vector2(37, 23), Color(0.78, 0.76, 0.72), Shitea.BLAUW.lightened(0.25))
	b.kamer.uitgang = false
	var ids := Meubels.LIJST.keys()
	for r in 4:
		var y := 8.0 - r * 5.4
		var naar_rechts := r % 2 == 0
		for i in 4:
			var nr := r * 4 + i
			var id: String = ids[nr]
			var g: Dictionary = Meubels.LIJST[id]
			var p := Vector2((-10.2 + i * 6.8) * (1.0 if naar_rechts else -1.0), y)
			b._kleed(p, Vector2(4.2, 2.9), [Color(0.85, 0.8, 0.7), Color(0.6, 0.72, 0.68), Color(0.8, 0.62, 0.6), Color(0.62, 0.66, 0.8)][(nr + r) % 4])
			b.kamer.dingen.append_array(Meubels.delen(id, p, PI * 0.5 if g.maat.y > g.maat.x else 0.0))
			b._punt(p + Vector2(0, 1.75), "%s kopen, %s (%s)" % [g.naam, g.wat, Winkels.euro(g.prijs)], "koop_" + id)
			b._bord("%s\n%s" % [g.naam, Winkels.euro(g.prijs)], p + Vector2(0, -1.4), 2.35, 0.3, Shitea.GEEL)
		var kant := 1.0 if naar_rechts else -1.0
		for x: float in [-6.8, 0.0, 6.8]:                    # pijlen op de vloer
			var m := Vector2(x, y + 2.7)
			b._kleed(m, Vector2(1.0, 0.16), Color.WHITE)
			for s: float in [-1.0, 1.0]:
				b._blok(m + Vector2(0.38 * kant, 0.17 * s), Vector2(0.55, 0.15), 0.031, Color.WHITE, 0.0, -s * kant * 0.75).botst = false
		if r < 3:
			b._wand(Vector2(-1.3 * kant, y - 1.9), Vector2(34.4, 0.16))
		for x: float in [-6.8, 0.0, 6.8]:                    # schotten tussen de meubels
			b._wand(Vector2(x, y - 1.9 + 0.85) if r < 3 else Vector2(x, y - 2.0), Vector2(0.14, 1.6 if r < 3 else 2.6))
	_trap(b, Vector2(-15.2, 9.0), Vector2.LEFT, 3.3, "neer", "0  HAL", "roltrap naar beneden", "omlaag")
	_trap(b, Vector2(-15.2, -7.6), Vector2.LEFT, 3.3, "op", "2  RESTAURANT", "roltrap naar het restaurant", "eten")
	b._bord("BEGIN\n(nog 4 rijen)", Vector2(-10.2, 11.45), 2.3, 0.3, Color.WHITE, -PI * 0.5)
	b._blok(Vector2(0.0, 5.98), Vector2(1.1, 0.06), 2.1, Color(0.45, 0.28, 0.16)).botst = false      # een deurtje in de tussenmuur
	b._punt(Vector2(0.0, 5.0), "kortere weg nemen", "shitea_sluip")
	b._bord("UITGANG →\n(grapje)", Vector2(18.45, 5.0), 2.2, 0.4, Color.WHITE, PI)
	b._plant(Vector2(17.6, 10.6))
	b._plant(Vector2(-17.6, 0.0))
	b._plant(Vector2(17.6, -10.6))
	b._mens(Vector2(6.8, 5.6), PI, ["De uitgang? Ja, die zoek ik ook. Sinds dinsdag.", "Ik kwam voor één kaars. Dat was in de zomer."])
	b._mens(Vector2(-6.8, 0.0), 0.0, ["Wij waren verliefd. Toen kochten we een kast.", "Mijn man zit in de handleiding. Stap 31, zie je hem?"])
	b._mens(Vector2(0.0, -5.9), 0.0, ["Hej hej! Verdwalen is gratis.", "Achter de kasten woont een opa. We voeren hem balletjes.", "Alle kinderen in de ballenbak zijn geteld. Het zijn er twee te veel."], Shitea.GEEL)


func _maak_restaurant(b: Binnen) -> void:
	b._ruimte(Vector2(32, 16), Color(0.7, 0.55, 0.4), Color(0.93, 0.9, 0.84))
	b.kamer.uit_bord = "Garage"
	b.kamer.uit_tekst = "over de brug naar de parkeergarage"
	_trap(b, Vector2(-12.6, 5.2), Vector2.LEFT, 3.4, "neer", "1  SHOWROOM", "roltrap naar de showroom", "terug")
	_trap(b, Vector2(12.6, 5.2), Vector2.RIGHT, 3.4, "op", "3  MAGAZIJN", "roltrap naar het magazijn", "magazijn")
	_trap(b, Vector2(-14.1, -1.5), Vector2.LEFT, 1.9, "lift", "0  HAL", "lift naar de uitgang", "lift_omlaag")
	for x: float in [-10.2, 9.2]:
		b._wand(Vector2(x, -0.2), Vector2(0.16, 5.4))
	b._blok(Vector2(-2.0, -5.4), Vector2(15.4, 1.0), 1.0, Color(0.9, 0.9, 0.88))
	b._blok(Vector2(-2.0, -4.75), Vector2(15.4, 0.3), 0.92, Color(0.55, 0.57, 0.6), 0.84)       # hier schuift je dienblad
	b._blok(Vector2(-2.0, -7.7), Vector2(15.4, 0.6), 2.7, Shitea.BLAUW)                             # het menubord
	var i := 0
	for id: String in GERECHTEN:
		var g: Dictionary = GERECHTEN[id]
		var x := -8.0 + i * 3.0
		for d in bord(id):
			d.pos += Vector2(x, -5.4)
			d.bodem += 1.0
			d.top += 1.0
			d.botst = false
			b.kamer.dingen.append(d)
		b._punt(Vector2(x, -4.0), "%s, %s (%s)" % [g.naam, g.wat, Winkels.euro(g.prijs)], "shitea_" + id)
		b._bord("%s\n%s" % [g.naam, Winkels.euro(g.prijs)], Vector2(x, -7.38), 2.1, 0.36, Shitea.GEEL)
		i += 1
	b._mens(Vector2(-6.5, -6.5), PI * 0.5, ["Balletjes? Ze rollen vanzelf naar binnen.", "Ze zijn van dier. Welk dier, dat is een verrassing.", "Vandaag met saus. De saus is van maandag."], Shitea.GEEL)
	b._mens(Vector2(1.0, -6.5), PI * 0.5, ["De kok is ook uit een pakket. Er mist een vinger.", "Nog wat puree? Hij beweegt vandaag bijna niet."], Shitea.GEEL)
	# Zes tafels; bij drie zit al iemand.
	var gasten := [["Ik wacht op mijn man. Hij zoekt de wc. Al sinds de verbouwing.", "Eet dat ene balletje niet. Het knipperde."], ["Ik kom hier elke dag. Ik heb thuis geen stoel. Wel een doos.", "Lekker? Ik proef er lijm in. Ik hou van lijm."],
		["We vieren ons jubileum. Tien jaar verdwaald.", "Psst. Het personeel woont in de showroom."]]
	for t in 6:
		var p := Vector2(-6.6 + (t % 3) * 6.2, -0.4 + (t / 3) * 4.3)
		b._blok(p, Vector2(1.9, 0.95), 0.76, Color(0.95, 0.94, 0.9), 0.7)
		b._blok(p, Vector2(0.2, 0.2), 0.7, Color(0.5, 0.5, 0.54))
		b._ton(p + Vector2(0.7, 0), 0.12, 0.95, Color(0.85, 0.2, 0.15), 0.76)
		for kant: float in [-1.0, 1.0]:
			var s := p + Vector2(0, 0.85 * kant)
			for d: Array in [[s, Vector2(0.55, 0.5), 0.0, 0.48], [s + Vector2(0, 0.25 * kant), Vector2(0.55, 0.08), 0.48, 1.0]]:
				b._blok(d[0], d[1], d[3], Shitea.BLAUW if t % 2 else Color(0.85, 0.25, 0.2), d[2]).botst = false
		if t % 2 == 0:
			var m := b._mens(p + Vector2(0, -0.85), PI * 0.5, gasten[t / 2])
			m.pop.zit = true
			for d in bord(["ballen", "taart", "soep"][t / 2]):
				d.pos = p + d.pos * 0.8 + Vector2(0, -0.2)
				d.bodem += 0.76
				d.top += 0.76
				d.botst = false
				b.kamer.dingen.append(d)
		b._punt(p + Vector2(0, 1.5), "gaan zitten", "shitea_zit%d" % _tafels.size())
		_tafels.append(Vector3(p.x, p.y + 0.85, -PI * 0.5))
	b._blok(Vector2(15.3, -3.0), Vector2(1.0, 2.6), 1.1, Color(0.85, 0.87, 0.9))
	b._ton(Vector2(15.3, -3.6), 0.4, 1.8, Color(0.8, 0.2, 0.2), 1.1)
	b._ton(Vector2(15.3, -2.5), 0.4, 1.8, Color(0.95, 0.6, 0.1), 1.1)
	b._punt(Vector2(14.1, -3.0), "limonade bijvullen (gratis)", "Je vult je beker 14 keer bij. Je klotst als je loopt.")
	b._plant(Vector2(-15.2, -7.0))
	b._plant(Vector2(15.2, -7.0))


## Hoge stellingen met dozen, een koopjeshoek en een glijbaan terug naar de hal.
func _maak_magazijn(b: Binnen) -> void:
	b._ruimte(Vector2(32, 22), Color(0.6, 0.61, 0.62), Shitea.BLAUW.lightened(0.15))
	b.kamer.uitgang = false
	_trap(b, Vector2(-12.6, 8.0), Vector2.LEFT, 3.4, "neer", "2  RESTAURANT", "roltrap naar het restaurant", "magazijn_uit")
	_trap(b, Vector2(12.6, 8.0), Vector2.RIGHT, 3.4, "glij", "0  GLIJBAAN", "van de glijbaan naar de hal", "glij")
	var grappen := ["Doos 4 van 1. Er is dus iets misgegaan.", "Er zit een kleinere doos in. En daarin nog een. En daarin Henk.", "Alleen schroeven. 900 stuks. Je hebt er 901 nodig.", "De doos zegt 'au'. Je doet hem netjes weer dicht."]
	for g in 4:
		var y := 4.0 - g * 4.0
		b._wand(Vector2(0, y), Vector2(18.0, 0.12), Color(0.35, 0.42, 0.6))                  # het achterschot van de stelling
		for kant: float in [-1.0, 1.0]:
			b._blok(Vector2(0, y + kant * 0.35), Vector2(18.0, 0.6), 0.12, Color(0.95, 0.5, 0.1)).muur = true      # camera ervoor
			for plank: float in [1.1, 2.1]:
				b._blok(Vector2(0, y + kant * 0.35), Vector2(18.0, 0.6), plank + 0.08, Color(0.95, 0.5, 0.1), plank)
			for i in 12:
				for laag in 3:
					if (i * 7 + laag * 5 + g * 3 + int(kant)) % 6 == 0:
						continue                                         # hier heeft iemand al iets gepakt
					var hoog := 0.5 + 0.3 * absf(sin(i * 3.0 + laag * 5.0 + g))
					var onder: float = [0.12, 1.18, 2.18][laag]
					b._blok(Vector2(-8.25 + i * 1.5, y + kant * 0.36), Vector2(1.15, 0.5), onder + hoog, Color(0.74, 0.56, 0.36).darkened(0.12 * ((i + laag) % 3)), onder).botst = false
		b._bord("GANG %d" % (g + 1), Vector2(-9.05, y), 2.6, 0.4, Shitea.GEEL, PI)
		b._punt(Vector2(-4.5 + g * 3.0, y + 1.6), "doos openmaken", grappen[g])
	b._bord("KOOPJESHOEK\nhalve prijs, hele deuk", Vector2(15.95, -5.6), 2.5, 0.36, Shitea.GEEL, PI)
	var y := -8.6
	for id: String in ["krakk", "botje", "kwak"]:
		var g: Dictionary = Meubels.LIJST[id]
		b._kleed(Vector2(13.6, y), Vector2(3.4, 2.4), Color(0.85, 0.35, 0.3))
		b.kamer.dingen.append_array(Meubels.delen(id, Vector2(13.6, y), PI * 0.5))
		b._punt(Vector2(13.6, y + 1.7), "%s met een deuk kopen (%s)" % [g.naam, Winkels.euro(half(id))], "shitea_half_" + id)
		b._bord("%s\nNU %s" % [g.naam, Winkels.euro(half(id))], Vector2(15.95, y), 1.9, 0.26, Color.WHITE, PI)
		y += 4.4
	# De heftruck
	b._blok(Vector2(-13.0, -4.0), Vector2(1.0, 1.7), 0.9, Shitea.GEEL)
	b._blok(Vector2(-13.0, -4.5), Vector2(0.9, 0.5), 1.6, Color(0.2, 0.2, 0.24), 0.9)
	for x: float in [-0.3, 0.3]:
		b._blok(Vector2(-13.0 + x, -2.6), Vector2(0.14, 1.2), 0.12, Color(0.4, 0.4, 0.44))
		b._blok(Vector2(-13.0 + x, -3.15), Vector2(0.1, 0.1), 2.6, Color(0.3, 0.3, 0.33))
	b._punt(Vector2(-11.6, -4.0), "heftruck starten", "Hij start niet. De sleutel zit in doos 84. Van de 6.000.")
	b._mens(Vector2(-11.4, 1.5), 0.0, ["Welkom op zolder! Wie zet er nou een magazijn op zolder? Wij.", "Ik zoek gang 5. Al sinds 2009."], Shitea.GEEL)
	b._mens(Vector2(10.6, -2.6), 0.0, ["Halve prijs? Welke helft krijg ik dan?", "Ik zit even in deze gang. Hier is het stil. Niemand vindt me."])
	b._plant(Vector2(-15.2, -10.2))


## Een dienblad met een gerecht, vanaf hoogte 0. De voorkant kijkt naar +x als je het draagt.
static func bord(id: String) -> Array[Binnen.Ding]:
	var u: Array[Binnen.Ding] = []
	Meubels._deel(u, Vector2.ZERO, Vector2(0.46, 0.62), 0.0, 0.025, Color(0.5, 0.33, 0.2))
	Meubels._deel(u, Vector2.ZERO, Vector2(0.38, 0.38), 0.025, 0.05, LEEG, true)
	match id:
		"ballen":
			Meubels._deel(u, Vector2(-0.07, 0.06), Vector2(0.18, 0.18), 0.05, 0.12, Color(0.97, 0.88, 0.55), true)
			for i in 7:
				Meubels._deel(u, Vector2(0.06, -0.04) + Vector2.from_angle(i * TAU / 6.0) * (0.075 if i < 6 else 0.0), Vector2(0.065, 0.065), 0.05, 0.11 if i < 6 else 0.16, Color(0.45, 0.26, 0.14), true)
			Meubels._deel(u, Vector2(0.0, 0.13), Vector2(0.07, 0.07), 0.05, 0.08, Color(0.75, 0.1, 0.15), true)
		"zalm":
			Meubels._deel(u, Vector2.ZERO, Vector2(0.14, 0.28), 0.05, 0.1, Color(1.0, 0.55, 0.4))
			Meubels._deel(u, Vector2(0.1, 0.06), Vector2(0.08, 0.08), 0.05, 0.1, Color(1.0, 0.92, 0.2), true)
			Meubels._deel(u, Vector2(-0.11, 0.0), Vector2(0.06, 0.18), 0.05, 0.1, Color(0.3, 0.65, 0.25))
		"friet":
			Meubels._deel(u, Vector2.ZERO, Vector2(0.2, 0.2), 0.05, 0.16, Color(0.85, 0.15, 0.15))
			for i in 9:
				Meubels._deel(u, Vector2(-0.07 + (i % 3) * 0.07, -0.07 + (i / 3) * 0.07), Vector2(0.035, 0.035), 0.16, 0.22 + 0.03 * ((i * 5) % 4), Color(1.0, 0.82, 0.3))
		"taart":
			Meubels._deel(u, Vector2.ZERO, Vector2(0.24, 0.24), 0.05, 0.12, Color(0.55, 0.32, 0.18), true)
			Meubels._deel(u, Vector2.ZERO, Vector2(0.25, 0.25), 0.12, 0.18, Color(1.0, 0.7, 0.8), true)
			Meubels._deel(u, Vector2.ZERO, Vector2(0.06, 0.06), 0.18, 0.24, Color(0.9, 0.1, 0.15), true)
		"soep":
			Meubels._deel(u, Vector2.ZERO, Vector2(0.28, 0.28), 0.05, 0.15, Color(0.3, 0.5, 0.75), true)
			Meubels._deel(u, Vector2.ZERO, Vector2(0.24, 0.24), 0.15, 0.155, Color(0.9, 0.45, 0.15), true)
	return u
