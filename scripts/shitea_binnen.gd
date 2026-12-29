class_name ShiteaBinnen
extends RefCounted
## Shitea vanbinnen (Spel.meubels.shitea), drie zalen: de hal met de roltrap, de showroom met de looproute langs alle
## meubels, en het restaurant. Eten: E bij de balie = op je dienblad, E bij een tafel = zitten en opeten.
## Een nieuw gerecht = een regel in GERECHTEN en een in bord().

enum Zaal {HAL, SHOWROOM, RESTAURANT}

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


## De winkel uit (of net binnen): alles weer bij het begin.
func opnieuw() -> void:
	zaal = Zaal.HAL
	blad = ""
	eet = 0.0


func _naar(z: Zaal, p: Vector2, hoek: float) -> void:
	if blad != "":
		blad = ""
		_spel.melding.emit("Het dienblad moet hier blijven. De meeuw bij de roltrap zegt dankjewel.")
	zaal = z
	var l := _spel.binnen.loper
	l.pos = p
	l.hoek = hoek
	l.snelheid = 0.0
	_spel.geluid.emit("deur", _spel.speler.pos, 0.4)
	_spel.binnen.vernieuw()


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
				_naar(Zaal.SHOWROOM, Vector2(-11.6, 10.3), 0.0)
			"eten":
				_naar(Zaal.RESTAURANT, Vector2(8.6, 5.6), -PI * 0.6)
			"terug":
				_naar(Zaal.SHOWROOM, Vector2(-11.6, -5.9), 0.0)
			"omlaag":
				_naar(Zaal.HAL, Vector2(-7.0, -1.0), PI * 0.5)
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


# ---------------------------------------------------------------- de zalen

func maak(b: Binnen) -> void:
	_tafels.clear()
	match zaal:
		Zaal.HAL: _maak_hal(b)
		Zaal.SHOWROOM: _maak_showroom(b)
		Zaal.RESTAURANT: _maak_restaurant(b)


func _maak_hal(b: Binnen) -> void:
	b._ruimte(Vector2(24, 16), Color(0.72, 0.73, 0.75), Shitea.BLAUW.lightened(0.2))
	for i in 9:                                              # de roltrap
		b._blok(Vector2(-7.0, -3.3 - i * 0.5), Vector2(1.7, 0.52), 0.25 * (i + 1), Color(0.35, 0.37, 0.4) if i % 2 else Color(0.45, 0.47, 0.5))
		for x: float in [-0.95, 0.95]:
			b._blok(Vector2(-7.0 + x, -3.3 - i * 0.5), Vector2(0.16, 0.52), 0.25 * (i + 1) + 0.85, Shitea.GEEL)
	b._punt(Vector2(-7.0, -2.1), "roltrap naar de showroom", "shitea_omhoog")
	b._bord("SHOWROOM\n(3 km lopen)", Vector2(-7.0, -8.0), 2.55, 0.3, Shitea.GEEL)
	b._blok(Vector2(-1.8, -7.8), Vector2(2.2, 0.4), 2.35, Color(0.62, 0.65, 0.7))                      # de lift
	b._blok(Vector2(-1.8, -7.58), Vector2(0.04, 0.05), 2.3, Color(0.2, 0.2, 0.22))
	b._punt(Vector2(-1.8, -6.7), "lift naar het restaurant", "shitea_eten")
	b._bord("RESTAURANT", Vector2(-1.8, -7.55), 2.55, 0.3, Shitea.GEEL)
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
	b._ruimte(Vector2(29, 23), Color(0.78, 0.76, 0.72), Shitea.BLAUW.lightened(0.25))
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
			b._blok(Vector2(-1.15 * kant, y - 1.9), Vector2(26.7, 0.16), 1.2, Color(0.96, 0.96, 0.94))
			b._blok(Vector2(-1.15 * kant, y - 1.9), Vector2(26.7, 0.2), 1.28, Shitea.BLAUW, 1.2)
	b._punt(Vector2(-13.6, 10.6), "roltrap naar beneden", "shitea_omlaag")
	b._bord("BEGIN\n(nog 4 rijen)", Vector2(-14.45, 9.4), 2.3, 0.3, Color.WHITE, 0.0)
	b._punt(Vector2(0.0, 5.0), "kortere weg nemen", "shitea_sluip")
	b._punt(Vector2(-13.4, -5.9), "naar het restaurant", "shitea_eten")
	b._bord("RESTAURANT", Vector2(-14.45, -6.0), 2.3, 0.4, Shitea.GEEL, 0.0)
	b._bord("UITGANG →\n(grapje)", Vector2(14.45, 5.0), 2.2, 0.4, Color.WHITE, PI)
	b._mens(Vector2(6.8, 5.6), PI, ["De uitgang? Ja, die zoek ik ook. Sinds dinsdag.", "Ik kwam voor één kaars. Dat was in de zomer."])
	b._mens(Vector2(-6.8, 0.0), 0.0, ["Wij waren verliefd. Toen kochten we een kast.", "Mijn man zit in de handleiding. Stap 31, zie je hem?"])
	b._mens(Vector2(0.0, -5.9), 0.0, ["Hej hej! Verdwalen is gratis.", "Achter de kasten woont een opa. We voeren hem balletjes.", "Alle kinderen in de ballenbak zijn geteld. Het zijn er twee te veel."], Shitea.GEEL)


func _maak_restaurant(b: Binnen) -> void:
	b._ruimte(Vector2(24, 16), Color(0.7, 0.55, 0.4), Color(0.93, 0.9, 0.84))
	b.kamer.uitgang = false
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
	b._blok(Vector2(10.8, -3.0), Vector2(1.0, 2.6), 1.1, Color(0.85, 0.87, 0.9))
	b._ton(Vector2(10.8, -3.6), 0.4, 1.8, Color(0.8, 0.2, 0.2), 1.1)
	b._ton(Vector2(10.8, -2.5), 0.4, 1.8, Color(0.95, 0.6, 0.1), 1.1)
	b._punt(Vector2(9.6, -3.0), "limonade bijvullen (gratis)", "Je vult je beker 14 keer bij. Je klotst als je loopt.")
	b._punt(Vector2(10.6, 6.6), "terug naar de showroom", "shitea_terug")
	b._bord("SHOWROOM", Vector2(11.95, 5.4), 2.3, 0.35, Shitea.GEEL, PI)
	b._punt(Vector2(-10.6, 6.6), "roltrap naar de uitgang", "shitea_omlaag")
	b._bord("UITGANG\n(echt)", Vector2(-11.95, 5.4), 2.3, 0.35, Shitea.GEEL, 0.0)
	b._plant(Vector2(-11.2, -7.0))
	b._plant(Vector2(11.2, -7.0))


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
