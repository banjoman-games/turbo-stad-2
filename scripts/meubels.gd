class_name Meubels
extends RefCounted
## Shitea, de meubelwinkel, en de meubels die je zelf in je huis zet (Spel.meubels).
## Kopen = een doos (`dozen`, van het hele team). Die staat thuis bij de deur: E = uitpakken, dan heb je het meubel
## in je handen (`draagt`), E = neerzetten, G = draaien. Een nieuw meubel = een regel in LIJST en een in _delen().

const LIJST := {
	"krakk": {"naam": "KRAKK", "wat": "stoel", "prijs": 19, "maat": Vector2(0.7, 0.7), "zeg": ["KRAK. O, dáárom heet hij zo.", "Je zit. Nog wel."]},
	"wiebel": {"naam": "WIEBEL", "wat": "tafel", "prijs": 49, "maat": Vector2(1.5, 0.9), "zeg": ["Hij wiebelt. Dat staat ook op de doos.", "Je legt er een bierviltje onder. Nu wiebelt hij andersom."]},
	"plof": {"naam": "PLÖF", "wat": "bank", "prijs": 299, "maat": Vector2(0.95, 2.1), "zeg": ["PLÖF. Tussen de kussens vind je een afstandsbediening. Niet van jou.", "Lekker. Je komt hier nooit meer uit."]},
	"flop": {"naam": "FLÅP", "wat": "boekenkast", "prijs": 79, "maat": Vector2(0.45, 1.5), "zeg": ["Je pakt een boek: 'Ontsnappen uit een meubelwinkel, deel 4'.", "Alle boeken zijn van karton. Net als de kast."]},
	"glup": {"naam": "GLÜP", "wat": "lavalamp", "prijs": 29, "maat": Vector2(0.45, 0.45), "zeg": ["Glup... glup... Er zwemt iets in.", "Echte lava. De brandweer weet ervan."]},
	"snor": {"naam": "SNÖR", "wat": "kleed", "prijs": 39, "maat": Vector2(2.4, 1.6), "zeg": ["Gemaakt van honderd procent snor. Inspecteur Snor mist er een.", "Zacht. En hij kriebelt terug."]},
	"kwak": {"naam": "KWÅK", "wat": "badeend XXL", "prijs": 149, "maat": Vector2(1.3, 1.1), "zeg": ["KWAAAAK! De buren zijn ook weer wakker.", "Hij kijkt je aan. Hij knippert nooit."]},
	"disko": {"naam": "DISKÖ", "wat": "dansvloer met bol", "prijs": 499, "maat": Vector2(2.4, 2.4), "zeg": ["Je danst. De plant kijkt weg.", "UNTS UNTS UNTS. De buurman klopt mee op de muur."]},
	"stonk": {"naam": "STÖNK", "wat": "gouden wc", "prijs": 7500, "maat": Vector2(0.8, 0.7), "zeg": ["Doorspoelen kost ook € 7.500.", "Hij is nergens op aangesloten. Dat zeggen ze er in de winkel niet bij."]},
	"brul": {"naam": "BRÜL", "wat": "tv zo groot als een muur", "prijs": 899, "maat": Vector2(0.4, 2.4), "zeg": ["Op tv: 'Wie van de drie heeft het gedaan?' Jij. Jij hebt het gedaan.", "Op tv: opsporing verzocht. Leuke foto van je!"]},
	"plons": {"naam": "PLÖNS", "wat": "opblaasbad", "prijs": 199, "maat": Vector2(2.2, 2.2), "zeg": ["Het water is warm. Het was koud toen je erin ging.", "Pfffff... er zit een gaatje in. Nu ook in de vloer."]},
	"frikandel": {"naam": "FRIKÅNDEL", "wat": "kunst", "prijs": 25000, "maat": Vector2(0.9, 0.9), "zeg": ["Niemand snapt het. Dan is het kunst.", "Een bordje: 'Niet likken'. Het is nat."]},
	"prik": {"naam": "PRÏK", "wat": "cactus", "prijs": 15, "maat": Vector2(0.55, 0.55), "zeg": ["Au.", "Je geeft hem een knuffel. Waarom doe je dat?"]},
	"botje": {"naam": "BÖTJE", "wat": "vorige klant", "prijs": 66, "maat": Vector2(0.7, 0.7), "zeg": ["Hij zocht de uitgang. Hij was er bijna.", "Hij heeft het bonnetje nog in zijn hand. Ruilen kan dus."]},
	"blub": {"naam": "BLÜB", "wat": "aquarium", "prijs": 249, "maat": Vector2(0.6, 1.5), "zeg": ["Er zit één vis in. Gisteren waren het er vier.", "De vis kijkt tevreden. Iets te tevreden."]},
	"snurk": {"naam": "SNÜRK", "wat": "doodskist met kussens", "prijs": 444, "maat": Vector2(2.2, 1.0), "zeg": ["Slaapt als een roos. Een heel stille roos.", "Van een vampier geweest. Hij wilde iets met meer licht."]},
	# Niet te koop: te winnen bij Races.
	"beker1": {"naam": "BRONZEN BEKER", "wat": "beker van Circuit Bochtvoort", "prijs": 0, "maat": Vector2(0.6, 0.6), "zeg": ["Er zit nog limonade in. Van de vorige winnaar.", "Brons. De kleur van een geroosterde boterham."]},
	"beker2": {"naam": "ZILVEREN BEKER", "wat": "beker van Circuit Bochtvoort", "prijs": 0, "maat": Vector2(0.6, 0.6), "zeg": ["Je ziet jezelf erin. Met een heel dikke neus.", "Zilver! Vera heeft hem nog gepoetst. Met spuug."]},
	"beker3": {"naam": "GOUDEN BEKER", "wat": "beker van Circuit Bochtvoort", "prijs": 0, "maat": Vector2(0.6, 0.6), "zeg": ["GOUD! Van binnen is het chocola.", "Hij glimt zo hard dat de buren een zonnebril dragen."]},
	# En bij de zeepkistenrace (Zeepkist).
	"zeep1": {"naam": "HOUTEN HAMER", "wat": "prijs van de zeepkistenrace", "prijs": 0, "maat": Vector2(0.6, 0.6), "zeg": ["Er zit een splinter in. En nu in je vinger.", "Van hout. Net als de remmen van je kist."]},
	"zeep2": {"naam": "BLIKKEN BEL", "wat": "prijs van de zeepkistenrace", "prijs": 0, "maat": Vector2(0.6, 0.6), "zeg": ["TING! De buren worden wakker.", "Hij was vroeger een blik knakworst."]},
	"zeep3": {"naam": "GOUDEN BADEEND", "wat": "prijs van de zeepkistenrace", "prijs": 0, "maat": Vector2(0.6, 0.6), "zeg": ["KWAAK! Puur goud. Hij zinkt dus wel.", "Hij kijkt alsof hij zelf gewonnen heeft."]},
	# Van Tante Bep (Kraam).
	"frik": {"naam": "GOUDEN FRIKANDEL", "wat": "voor vijf dagen bakken bij De Vette Hap", "prijs": 0, "maat": Vector2(0.6, 0.6), "zeg": ["Je likt eraan. Koud. En toch lekker.", "Achttien karaat. Speciaal."]},
	# En bij de hondenshow (Optreden).
	"bot1": {"naam": "BRONZEN BOT", "wat": "prijs van de hondenshow", "prijs": 0, "maat": Vector2(0.6, 0.6), "zeg": ["Er staan tandafdrukken in. Niet van jou, hopelijk.", "Brons. Smaakt naar deurklink, zegt je huisdier."]},
	"bot2": {"naam": "ZILVEREN BOT", "wat": "prijs van de hondenshow", "prijs": 0, "maat": Vector2(0.6, 0.6), "zeg": ["Je huisdier wil hem begraven. In het tapijt.", "Zilver! De Barones heeft ook zo'n bot. In haar soep."]},
	"bot3": {"naam": "GOUDEN BOT", "wat": "prijs van de hondenshow", "prijs": 0, "maat": Vector2(0.6, 0.6), "zeg": ["De GOUDEN BOT! Prinses Fifi heeft een week gehuild.", "Hij glimt. Je huisdier ziet zichzelf en blaft terug."]},
	# Van burgemeester Bitterbal (Optocht).
	"taart100": {"naam": "GOUDEN TAART", "wat": "prijs van de grote optocht", "prijs": 0, "maat": Vector2(0.9, 0.9), "zeg": ["Honderd kaarsjes. Je blaast. Je wordt duizelig.", "Niet opeten! Goud is slecht voor je tanden.", "Er mist een hapje. De burgemeester kijkt onschuldig."]},
	# Van de machinist van de Hobbelslak (Treintje).
	"hobbelslak": {"naam": "GOUDEN SLAK", "wat": "prijs van het pretparktreintje", "prijs": 0, "maat": Vector2(0.9, 0.5), "zeg": ["Je zou zweren dat hij net iets verder naar links stond.", "TUUUT! O nee, dat was je buik.", "Hij is onderweg naar de keuken. Verwacht: dinsdag."]},
	# Uit de schatkist van Zwartneus (Schatjacht).
	"papegaai": {"naam": "PAPEGAAI LORRE", "wat": "uit de schatkist van Zwartneus", "prijs": 0, "maat": Vector2(0.8, 0.8), "zeg": ["Lorre: \"Lorre wil geen koekje. Lorre wil een taart!\"", "Lorre: \"Jij laat scheetjes! Jij laat scheetjes! KRAAA!\"", "Lorre: \"Driehonderd jaar in een kist. En niemand die belde.\""]},
	# Uit de geheime tempel (Tempel).
	"kokosnoot": {"naam": "GOUDEN KOKOSNOOT", "wat": "een groot geheim", "prijs": 0, "maat": Vector2(0.8, 0.8), "zeg": ["Je schudt hem. Er klotst iets. Goud?", "Er zitten tandafdrukken in. Van een aap. Een koninklijke.", "Ssst. Niemand vertellen waar hij vandaan komt."]},
	# Van Frituur-Frans (Frikandelzaak).
	"speciaal": {"naam": "GOUDEN SPECIAAL", "wat": "frikandel met mayo, curry en uitjes", "prijs": 0, "maat": Vector2(0.9, 0.5), "zeg": ["Massief goud. De uitjes ook.", "Je huisdier staart ernaar. Al drie uur.", "Hij ruikt nog steeds. Dat kan niet, maar toch."]},
	# Van Juf Kluif (Hondenles).
	"diploma": {"naam": "HONDENDIPLOMA", "wat": "geslaagd voor de hondenschool", "prijs": 0, "maat": Vector2(0.7, 0.4), "zeg": ["Getekend door Juf Kluif. En door een natte poot.", "Cijfer voor zitten: 10. Cijfer voor blijven: 4.", "Er is een hoekje af. Je huisdier kijkt de andere kant op."]},
	# Van Cipier Sloot (Ontsnapping).
	"snuf": {"naam": "PLUCHEN SNUF", "wat": "de dapperste politiehond", "prijs": 0, "maat": Vector2(0.7, 0.5), "zeg": ["Je knijpt erin. WOEF! Je schrikt je een ongeluk.", "Er zit een stukje oranje broek in zijn bek.", "Hij kijkt naar je lamp. Hij wil erheen."]},
	# Van Machinist Stoom (Treinroof).
	"goudkist": {"naam": "GOUDKIST", "wat": "gered van de Klunsbende", "prijs": 0, "maat": Vector2(0.9, 0.6), "zeg": ["Leeg. Nou ja, er zit een briefje in: 'BONK'.", "Je bewaart er nu sokken in. Gouden sokken, zeg je.", "Hij ruikt nog een beetje naar slagroomtaart."]},
	# En uit de piramide (Piramide).
	"masker": {"naam": "MASKER VAN TOETANJAAP", "wat": "schat uit de piramide", "prijs": 0, "maat": Vector2(0.7, 0.7), "zeg": ["Hij kijkt je aan. Ook als je wegloopt.", "Binnenin staat: Made in Zandbak.", "Soms fluistert hij 's nachts: mijn wc-papier..."]},
}
const KLEUR := Shitea.BLAUW

var dozen: Array = []               ## id's die nog in de doos zitten
var geplaatst := {}                 ## huis-id -> [[id, x, y, hoek], ...]
var draagt := ""                    ## dit meubel heb je nu in je handen
var shitea: ShiteaBinnen            ## de zalen van de winkel, met het restaurant
var _draai := 0.0
var _spel: Spel


func _init(spel: Spel) -> void:
	_spel = spel
	shitea = ShiteaBinnen.new(spel)


func _thuis() -> bool:
	var b := _spel.binnen
	return b.kamer != null and b.winkel != null and b.winkel.soort == Winkels.Soort.HUIS and _spel.bezit.van_mij(b.winkel)


func _hier() -> Array:
	if not geplaatst.has(_spel.binnen.winkel.id):
		geplaatst[_spel.binnen.winkel.id] = []
	return geplaatst[_spel.binnen.winkel.id]


# ---------------------------------------------------------------- dragen en neerzetten

## Hier komt het meubel te staan als je het nu neerzet: (x, y, hoek).
func plek() -> Vector3:
	var s := _spel.binnen.loper
	var maat: Vector2 = LIJST[draagt].maat
	var hoek := snappedf(s.hoek + _draai, PI * 0.25)
	var p := s.pos + s.vooruit() * (0.55 + maat.length() * 0.5)
	return Vector3(p.x, p.y, hoek)


func past(id: String, q: Vector3) -> bool:
	var k := _spel.binnen.kamer
	var maat: Vector2 = LIJST[id].maat
	var muur := k.maat * 0.5
	var nx := ceili(maat.x / 0.25)
	var ny := ceili(maat.y / 0.25)
	for i in nx + 1:
		for j in ny + 1:
			var p := Vector2(q.x, q.y) + (Vector2(float(i) / nx - 0.5, float(j) / ny - 0.5) * maat).rotated(q.z)
			if absf(p.x) > muur.x - 0.04 or absf(p.y) > muur.y - 0.04 or p.distance_to(Vector2(0, muur.y)) < 1.4:
				return false                       # door de muur of voor de deur
			if id == "snor":
				continue
			for d in k.dingen:
				if d.botst and Binnen._uit_ding(p, 0.03, d.pos, d.maat * 0.5, d.hoek, d.rond) != Vector2.ZERO:
					return false
			for m in k.punten:                     # bij het bed en de koelkast moet je kunnen blijven staan
				if not m.actie.begins_with("meubel") and p.distance_to(m.pos) < 0.4:
					return false
	return true


func zet_neer() -> void:
	var q := plek()
	if not past(draagt, q):
		_spel.melding.emit("Hier past %s niet. Duwen helpt niet, dat heb je al geprobeerd." % LIJST[draagt].naam)
		return
	_hier().append([draagt, q.x, q.y, q.z])
	draagt = ""
	_spel.geluid.emit("landing", _spel.speler.pos, 0.4)
	_spel.binnen.vernieuw()


## Loop je met een meubel de deur uit, dan gaat het terug in de doos.
func laat_los() -> void:
	if draagt != "":
		dozen.append(draagt)
		draagt = ""


## Het huis is verkocht: alles gaat weer in dozen mee.
func verhuis(huis: String) -> void:
	for m: Array in geplaatst.get(huis, []):
		dozen.append(m[0])
	geplaatst.erase(huis)


# ---------------------------------------------------------------- E en G

func hint(p: Binnen.Punt) -> String:
	if shitea.hint() != "":
		return shitea.hint()
	if draagt != "":
		return "E = neerzetten   G = draaien"
	if p and p.actie.begins_with("meubel"):
		return "E = %s   G = gebruiken" % p.tekst
	if p and p.actie == "doos" and dozen.size() > 1:
		return "E = %s   G = andere doos" % p.tekst
	return ""


## E bij een punt van Shitea of bij je eigen meubels. Geeft terug of het iets voor hier was.
func doe(actie: String) -> bool:
	if shitea.eet > 0.0:
		return true
	if draagt != "":
		zet_neer()
	elif actie.begins_with("meubel"):
		draagt = _hier()[int(actie.trim_prefix("meubel"))][0]
		_draai = 0.0
		_hier().remove_at(int(actie.trim_prefix("meubel")))
		_spel.binnen.vernieuw()
	elif actie == "doos":
		draagt = dozen.pop_back()
		_draai = 0.0
		_spel.melding.emit(["Na 84 stappen staat hij. Er is één schroef over. Niet aan denken.", "De handleiding was in het Zweeds. En van een andere kast.", "Klaar! Je hebt maar twee keer gehuild."].pick_random())
		_spel.binnen.vernieuw()
	elif actie.begins_with("koop_"):
		_koop(actie.trim_prefix("koop_"))
	elif actie.begins_with("shitea_"):
		shitea.doe(actie)
	else:
		return false
	return true


func _koop(id: String) -> void:
	if not _spel.betaal(LIJST[id].prijs):
		return
	dozen.append(id)
	_spel.melding.emit("%s gekocht! De doos staat thuis bij de deur" % LIJST[id].naam if _spel.bezit.huis_van(_spel.team.wie) \
			else "%s gekocht! Nu nog een huis om hem in te zetten (W op de kaart)" % LIJST[id].naam)


## Wat heb je in je handen? [blokken, (x, y, hoek), hoogte], of [] als dat niets is.
func hand() -> Array:
	if draagt != "":
		return [delen(draagt, Vector2.ZERO, 0.0), plek(), 0.35]
	if shitea.blad != "":
		return [ShiteaBinnen.bord(shitea.blad)] + shitea.blad_plek()
	return []


func tik(dt: float) -> void:
	shitea.tik(dt)
	if not _spel.mag_sturen() or not Input.is_action_just_pressed("gadget"):
		return
	knop()


func knop() -> void:
	var p := _spel.binnen.punt()
	if draagt != "":
		_draai = wrapf(_draai + PI * 0.25, -PI, PI)
	elif p and p.actie == "doos":
		dozen.push_front(dozen.pop_back())
		_spel.binnen.vernieuw()
	elif p and p.actie.begins_with("meubel"):
		var id: String = _hier()[int(p.actie.trim_prefix("meubel"))][0]
		_spel.melding.emit(LIJST[id].zeg.pick_random())
		_spel.geluid.emit("kwak" if id == "kwak" else "boing" if id in ["plof", "disko"] else "klik", _spel.speler.pos, 0.6)


# ---------------------------------------------------------------- de kamers

## Je eigen meubels en de dozen, in je eigen huis (vanuit Binnen._maak_huis).
func richt_huis_in(b: Binnen, w: Winkels.Winkel) -> void:
	var lijst: Array = geplaatst.get(w.id, [])
	for i in lijst.size():
		var m: Array = lijst[i]
		b.kamer.dingen.append_array(delen(m[0], Vector2(m[1], m[2]), m[3]))
		if _spel.bezit.van_mij(w):
			b._punt(Vector2(m[1], m[2]), "%s optillen" % LIJST[m[0]].naam, "meubel%d" % i)
	if dozen.is_empty() or not _spel.bezit.van_mij(w):
		return
	var p := Vector2(-1.6, b.kamer.maat.y * 0.5 - 0.5)
	for i in mini(dozen.size(), 4):
		b._blok(p, Vector2(0.9 - 0.08 * i, 0.55), 0.24 * (i + 1), Color(0.76, 0.58, 0.36).darkened(0.12 * (i % 2)), 0.24 * i, 0.06 * i)
	b._punt(p - Vector2(0, 0.75), "%s (%s) uitpakken" % [LIJST[dozen[-1]].naam, LIJST[dozen[-1]].wat], "doos")


## De winkel zelf: zie ShiteaBinnen.
func maak_winkel(b: Binnen) -> void:
	shitea.maak(b)


# ---------------------------------------------------------------- hoe ze eruitzien

static func _deel(uit: Array[Binnen.Ding], p: Vector2, maat: Vector2, bodem: float, top: float, kleur: Color, rond := false, hoek := 0.0) -> Binnen.Ding:
	var d := Binnen.Ding.new()
	d.pos = p
	d.maat = maat
	d.bodem = bodem
	d.top = top
	d.kleur = kleur
	d.rond = rond
	d.hoek = hoek
	uit.append(d)
	return d


## De blokken en tonnen van een meubel op plek p. De voorkant kijkt naar +x (hoek 0).
static func delen(id: String, p: Vector2, hoek: float) -> Array[Binnen.Ding]:
	var u: Array[Binnen.Ding] = []
	var hout := Color(0.82, 0.66, 0.44)
	var goud := Color(1.0, 0.78, 0.2)
	match id:
		"krakk":
			for x: float in [-0.24, 0.24]:
				for y: float in [-0.24, 0.24]:
					_deel(u, Vector2(x, y), Vector2(0.07, 0.07), 0.0, 0.45, hout.darkened(0.2))
			_deel(u, Vector2(0, 0), Vector2(0.6, 0.6), 0.45, 0.52, hout)
			_deel(u, Vector2(-0.27, 0), Vector2(0.07, 0.6), 0.52, 1.1, hout, false, 0.08)
		"wiebel":
			for x: float in [-0.62, 0.62]:
				for y: float in [-0.34, 0.34]:
					_deel(u, Vector2(x, y), Vector2(0.08, 0.08), 0.0, 0.72 if x + y < 0.9 else 0.6, hout.darkened(0.25))
			_deel(u, Vector2(0, 0), Vector2(1.5, 0.9), 0.72, 0.79, hout)
			_deel(u, Vector2(0.3, 0.1), Vector2(0.16, 0.16), 0.79, 1.0, Color(0.9, 0.3, 0.3), true)
		"plof":
			_deel(u, Vector2(0, 0), Vector2(0.9, 2.1), 0.0, 0.42, Color(0.85, 0.35, 0.45))
			for y: float in [-0.45, 0.45]:
				_deel(u, Vector2(0.08, y), Vector2(0.7, 0.8), 0.42, 0.54, Color(0.95, 0.5, 0.58))
			_deel(u, Vector2(-0.38, 0), Vector2(0.2, 2.1), 0.42, 0.98, Color(0.72, 0.26, 0.36))
			for y: float in [-0.97, 0.97]:
				_deel(u, Vector2(0.05, y), Vector2(0.8, 0.18), 0.42, 0.68, Color(0.72, 0.26, 0.36))
		"flop":
			_deel(u, Vector2(-0.18, 0), Vector2(0.06, 1.5), 0.0, 2.0, hout.darkened(0.15))
			for y: float in [-0.72, 0.72]:
				_deel(u, Vector2(0, y), Vector2(0.4, 0.06), 0.0, 2.0, hout)
			for i in 5:
				_deel(u, Vector2(0, 0), Vector2(0.4, 1.5), i * 0.48, i * 0.48 + 0.06, hout)
			for i in 28:
				_deel(u, Vector2(0.02, -0.62 + (i % 7) * 0.2), Vector2(0.26, 0.13), (i / 7) * 0.48 + 0.06, (i / 7) * 0.48 + 0.3 + 0.03 * ((i * 5) % 4), Color.from_hsv(fmod(i * 0.23, 1.0), 0.55, 0.8))
		"glup":
			_deel(u, Vector2(0, 0), Vector2(0.4, 0.4), 0.0, 0.25, Color(0.5, 0.5, 0.56), true)
			_deel(u, Vector2(0, 0), Vector2(0.3, 0.3), 0.25, 0.85, Color(0.95, 0.3, 0.7), true)
			_deel(u, Vector2(0, 0), Vector2(0.34, 0.34), 0.42, 0.58, Color(1.0, 0.75, 0.15), true)
			_deel(u, Vector2(0, 0), Vector2(0.22, 0.22), 0.85, 1.05, Color(0.5, 0.5, 0.56), true)
		"snor":                                     # een kleed in de vorm van een snor
			for s: float in [-1.0, 1.0]:
				_deel(u, Vector2(0.05, 0.4) * Vector2(1, s), Vector2(0.9, 0.9), 0.0, 0.035, Color(0.3, 0.17, 0.09), true)
				_deel(u, Vector2(-0.1, 0.85) * Vector2(1, s), Vector2(0.6, 0.6), 0.0, 0.036, Color(0.3, 0.17, 0.09), true)
				_deel(u, Vector2(-0.3, 1.08) * Vector2(1, s), Vector2(0.3, 0.3), 0.0, 0.037, Color(0.3, 0.17, 0.09), true)
			for d in u:                             # gemaakt met de snor langs y: een kwartslag draaien
				d.pos = d.pos.rotated(PI * 0.5)
				d.botst = false
		"kwak":
			_deel(u, Vector2(-0.05, 0), Vector2(1.1, 1.1), 0.0, 0.55, Color(1.0, 0.85, 0.1), true)
			_deel(u, Vector2(-0.55, 0), Vector2(0.3, 0.4), 0.35, 0.75, Color(1.0, 0.85, 0.1))
			_deel(u, Vector2(0.2, 0), Vector2(0.65, 0.65), 0.55, 1.15, Color(1.0, 0.88, 0.2), true)
			_deel(u, Vector2(0.56, 0), Vector2(0.28, 0.36), 0.72, 0.84, Color(1.0, 0.45, 0.05))
			for y: float in [-0.17, 0.17]:
				_deel(u, Vector2(0.47, y), Vector2(0.1, 0.1), 0.92, 1.03, Color(0.05, 0.05, 0.08), true)
		"disko":
			for i in 16:
				_deel(u, Vector2(-0.9 + (i % 4) * 0.6, -0.9 + (i / 4) * 0.6), Vector2(0.56, 0.56), 0.0, 0.05, Color.from_hsv(fmod(i * 0.37, 1.0), 0.75, 1.0)).botst = false
			_deel(u, Vector2(-1.05, -1.05), Vector2(0.12, 0.12), 0.0, 2.6, Color(0.3, 0.3, 0.34))
			_deel(u, Vector2(-0.55, -0.55), Vector2(1.5, 0.08), 2.52, 2.6, Color(0.3, 0.3, 0.34), false, PI * 0.25)
			for i in 3:
				_deel(u, Vector2(0, 0), Vector2([0.35, 0.55, 0.35][i], [0.35, 0.55, 0.35][i]), 1.95 + 0.17 * i, 2.12 + 0.17 * i, Color(0.82, 0.86, 0.95) if i == 1 else Color(0.65, 0.7, 0.85), true)
		"stonk":
			_deel(u, Vector2(0.1, 0), Vector2(0.36, 0.36), 0.0, 0.3, goud.darkened(0.15), true)
			_deel(u, Vector2(0.12, 0), Vector2(0.56, 0.56), 0.3, 0.46, goud, true)
			_deel(u, Vector2(0.12, 0), Vector2(0.36, 0.36), 0.46, 0.47, Color(0.5, 0.8, 0.95), true)
			_deel(u, Vector2(-0.27, 0), Vector2(0.24, 0.6), 0.3, 0.95, goud)
		"brul":
			_deel(u, Vector2(0, 0), Vector2(0.4, 1.0), 0.0, 0.3, Color(0.15, 0.15, 0.18))
			_deel(u, Vector2(0, 0), Vector2(0.1, 2.4), 0.3, 1.8, Color(0.08, 0.08, 0.1))
			for i in 5:                             # testbeeld
				_deel(u, Vector2(0.055, -0.92 + i * 0.46), Vector2(0.02, 0.46), 0.38, 1.72, Color.from_hsv(i * 0.19, 0.6, 0.95))
		"plons":
			_deel(u, Vector2(0, 0), Vector2(2.2, 2.2), 0.0, 0.16, Color(0.95, 0.35, 0.4), true)
			_deel(u, Vector2(0, 0), Vector2(2.1, 2.1), 0.16, 0.32, Color(1.0, 0.95, 0.9), true)
			_deel(u, Vector2(0, 0), Vector2(2.2, 2.2), 0.32, 0.46, Color(0.95, 0.35, 0.4), true)
			_deel(u, Vector2(0, 0), Vector2(1.8, 1.8), 0.46, 0.47, Color(0.35, 0.75, 0.95), true)
			_deel(u, Vector2(0.35, 0.3), Vector2(0.26, 0.26), 0.47, 0.62, Color(1.0, 0.85, 0.1), true)
		"frikandel":
			_deel(u, Vector2(0, 0), Vector2(0.8, 0.8), 0.0, 0.9, Color(0.93, 0.93, 0.9))
			_deel(u, Vector2(0, 0), Vector2(0.34, 0.34), 0.9, 2.0, goud, true)
			_deel(u, Vector2(0, 0), Vector2(0.24, 0.24), 2.0, 2.08, goud.lightened(0.2), true)
			_deel(u, Vector2(0.41, 0), Vector2(0.02, 0.4), 0.5, 0.65, goud)
		"prik":
			_deel(u, Vector2(0, 0), Vector2(0.45, 0.45), 0.0, 0.35, Color(0.8, 0.42, 0.25), true)
			_deel(u, Vector2(0, 0), Vector2(0.28, 0.28), 0.35, 1.35, Color(0.25, 0.6, 0.3), true)
			_deel(u, Vector2(0, 0.2), Vector2(0.16, 0.26), 0.75, 0.9, Color(0.25, 0.6, 0.3))
			_deel(u, Vector2(0, 0.27), Vector2(0.14, 0.14), 0.9, 1.15, Color(0.25, 0.6, 0.3), true)
			_deel(u, Vector2(0, 0), Vector2(0.16, 0.16), 1.35, 1.43, Color(1.0, 0.4, 0.65), true)
		"botje":                                    # een skelet op een krukje, met een blauwe tas
			var bot := Color(0.94, 0.92, 0.84)
			_deel(u, Vector2(-0.1, 0), Vector2(0.4, 0.4), 0.0, 0.45, hout, true)
			for y: float in [-0.12, 0.12]:
				_deel(u, Vector2(0.12, y), Vector2(0.4, 0.08), 0.45, 0.53, bot)
				_deel(u, Vector2(0.29, y), Vector2(0.07, 0.07), 0.0, 0.45, bot)
			_deel(u, Vector2(-0.1, 0), Vector2(0.08, 0.08), 0.5, 1.2, bot)
			for i in 4:
				_deel(u, Vector2(-0.06, 0), Vector2(0.2, 0.36), 0.72 + i * 0.12, 0.78 + i * 0.12, bot)
			_deel(u, Vector2(-0.06, 0), Vector2(0.28, 0.28), 1.2, 1.5, bot, true)
			for y: float in [-0.06, 0.06]:
				_deel(u, Vector2(0.075, y), Vector2(0.03, 0.07), 1.34, 1.42, Color(0.08, 0.08, 0.1))
			_deel(u, Vector2(0.05, 0.27), Vector2(0.34, 0.12), 0.35, 0.7, KLEUR)
		"blub":
			_deel(u, Vector2(0, 0), Vector2(0.6, 1.5), 0.0, 0.6, Color(0.2, 0.2, 0.24))
			_deel(u, Vector2(0, 0), Vector2(0.52, 1.42), 0.6, 1.2, Color(0.35, 0.72, 0.92))
			_deel(u, Vector2(0, 0), Vector2(0.6, 1.5), 1.2, 1.28, Color(0.2, 0.2, 0.24))
			_deel(u, Vector2(0.27, 0.25), Vector2(0.02, 0.36), 0.8, 1.02, Color(1.0, 0.5, 0.1))
			_deel(u, Vector2(0.27, 0.02), Vector2(0.02, 0.12), 0.84, 0.98, Color(1.0, 0.5, 0.1))
			_deel(u, Vector2(0.285, 0.34), Vector2(0.02, 0.05), 0.93, 0.98, Color(0.05, 0.05, 0.08))
		"snurk":
			_deel(u, Vector2(0, 0), Vector2(2.2, 0.95), 0.0, 0.4, Color(0.28, 0.16, 0.12))
			_deel(u, Vector2(0, 0), Vector2(2.05, 0.8), 0.4, 0.46, Color(0.75, 0.12, 0.2))
			_deel(u, Vector2(-0.75, 0), Vector2(0.4, 0.6), 0.46, 0.58, Color(0.95, 0.9, 0.95))
			_deel(u, Vector2(0, -0.44), Vector2(2.2, 0.08), 0.4, 1.2, Color(0.24, 0.13, 0.1))
		"beker1", "beker2", "beker3":
			var metaal: Color = {"beker1": Color(0.8, 0.5, 0.26), "beker2": Color(0.82, 0.85, 0.9), "beker3": goud}[id]
			var h: float = {"beker1": 0.0, "beker2": 0.12, "beker3": 0.26}[id]
			_deel(u, Vector2(0, 0), Vector2(0.55, 0.55), 0.0, 0.6 + h, Color(0.2, 0.14, 0.12))
			_deel(u, Vector2(0.28, 0), Vector2(0.02, 0.36), 0.25, 0.42, metaal)
			_deel(u, Vector2(0, 0), Vector2(0.3, 0.3), 0.6 + h, 0.67 + h, metaal.darkened(0.15), true)
			_deel(u, Vector2(0, 0), Vector2(0.09, 0.09), 0.67 + h, 0.85 + h, metaal, true)
			_deel(u, Vector2(0, 0), Vector2(0.3, 0.3), 0.85 + h, 1.0 + h, metaal, true)
			_deel(u, Vector2(0, 0), Vector2(0.4, 0.4), 1.0 + h, 1.22 + h, metaal.lightened(0.1), true)
			for y: float in [-0.25, 0.25]:
				_deel(u, Vector2(0, y), Vector2(0.06, 0.1), 0.98 + h, 1.18 + h, metaal.darkened(0.1))
		"masker":
			_deel(u, Vector2(0, 0), Vector2(0.6, 0.6), 0.0, 0.7, Color(0.62, 0.5, 0.33))
			_deel(u, Vector2(0, 0), Vector2(0.4, 0.5), 0.7, 1.4, goud)
			_deel(u, Vector2(0.2, 0), Vector2(0.06, 0.32), 0.84, 1.3, Color(0.9, 0.68, 0.4))
			for y: float in [-0.26, 0.26]:                 # de gestreepte doek
				for i in 3:
					_deel(u, Vector2(0, y), Vector2(0.36, 0.12), 0.7 + i * 0.2, 0.8 + i * 0.2, Color(0.15, 0.3, 0.75))
					_deel(u, Vector2(0, y), Vector2(0.36, 0.12), 0.8 + i * 0.2, 0.9 + i * 0.2, goud.lightened(0.1))
			for y: float in [-0.08, 0.08]:
				_deel(u, Vector2(0.235, y), Vector2(0.02, 0.09), 1.1, 1.16, Color(0.08, 0.06, 0.1))
			_deel(u, Vector2(0.22, 0), Vector2(0.07, 0.07), 0.72, 0.9, Color(0.15, 0.3, 0.75))
		"taart100":
			for i in 3:
				_deel(u, Vector2(0, 0), Vector2.ONE * (0.8 - i * 0.22), 0.1 + i * 0.3, 0.38 + i * 0.3, goud.darkened(0.08 * (i % 2)))
				_deel(u, Vector2(0, 0), Vector2.ONE * (0.84 - i * 0.22), 0.34 + i * 0.3, 0.4 + i * 0.3, Color(0.99, 0.95, 0.86))
			_deel(u, Vector2(0, 0), Vector2(0.9, 0.9), 0.0, 0.1, Color(0.5, 0.25, 0.7))
			for q: Vector2 in [Vector2(-0.1, -0.1), Vector2(0.1, -0.1), Vector2(-0.1, 0.1), Vector2(0.1, 0.1)]:
				_deel(u, q, Vector2(0.04, 0.04), 1.0, 1.2, Color(0.95, 0.35, 0.5))
				_deel(u, q, Vector2(0.05, 0.05), 1.2, 1.28, Color(1.0, 0.7, 0.2))
		"papegaai":
			_deel(u, Vector2(0, 0), Vector2(0.55, 0.55), 0.0, 0.08, Color(0.45, 0.27, 0.12))
			_deel(u, Vector2(0, 0), Vector2(0.07, 0.07), 0.08, 1.0, Color(0.55, 0.35, 0.17))
			_deel(u, Vector2(0, 0), Vector2(0.07, 0.6), 1.0, 1.07, Color(0.55, 0.35, 0.17))
			_deel(u, Vector2(0, 0), Vector2(0.24, 0.22), 1.07, 1.42, Color(0.9, 0.15, 0.12))
			_deel(u, Vector2(-0.16, 0), Vector2(0.1, 0.12), 0.85, 1.25, Color(0.15, 0.4, 0.9))
			for z: float in [-0.13, 0.13]:
				_deel(u, Vector2(-0.02, z), Vector2(0.2, 0.05), 1.1, 1.36, Color(0.2, 0.7, 0.3))
				_deel(u, Vector2(0.11, z * 0.6), Vector2(0.03, 0.05), 1.5, 1.56, Color(0.08, 0.08, 0.08))
			_deel(u, Vector2(0.02, 0), Vector2(0.2, 0.2), 1.42, 1.64, Color(0.95, 0.2, 0.15))
			_deel(u, Vector2(0.16, 0), Vector2(0.1, 0.08), 1.44, 1.53, goud)
		"kokosnoot":
			_deel(u, Vector2(0, 0), Vector2(0.6, 0.6), 0.0, 0.5, Color(0.45, 0.47, 0.38))
			_deel(u, Vector2(0, 0), Vector2(0.4, 0.4), 0.5, 0.62, goud)
			_deel(u, Vector2(0, 0), Vector2(0.58, 0.58), 0.62, 0.98, goud.lightened(0.15))
			_deel(u, Vector2(0, 0), Vector2(0.38, 0.38), 0.98, 1.1, goud)
			for z: float in [-0.11, 0.11]:
				_deel(u, Vector2(0.29, z), Vector2(0.03, 0.1), 0.84, 0.94, Color(0.3, 0.18, 0.08))
			_deel(u, Vector2(0.29, 0), Vector2(0.03, 0.1), 0.7, 0.78, Color(0.3, 0.18, 0.08))
		"speciaal":
			_deel(u, Vector2(0, 0), Vector2(0.5, 0.34), 0.0, 0.3, Color(0.25, 0.25, 0.3))
			_deel(u, Vector2(0, 0), Vector2(0.84, 0.4), 0.3, 0.36, Color(0.96, 0.95, 0.9))
			for y: float in [-0.08, 0.08]:
				_deel(u, Vector2(0, y), Vector2(0.72, 0.12), 0.36, 0.5, goud)
			_deel(u, Vector2(0, 0), Vector2(0.62, 0.07), 0.46, 0.54, Color(0.98, 0.95, 0.78))
			_deel(u, Vector2(0.02, 0.03), Vector2(0.55, 0.05), 0.5, 0.56, Color(0.85, 0.3, 0.1))
			for i in 6:
				_deel(u, Vector2(i * 0.1 - 0.25, (i % 2) * 0.06 - 0.03), Vector2(0.04, 0.04), 0.55, 0.59, Color(0.95, 0.93, 0.98))
		"diploma":
			_deel(u, Vector2(0, 0), Vector2(0.5, 0.3), 0.0, 0.08, Color(0.42, 0.26, 0.15))
			_deel(u, Vector2(-0.02, 0), Vector2(0.05, 0.66), 0.08, 0.72, Color(0.9, 0.7, 0.2))
			_deel(u, Vector2(0.01, 0), Vector2(0.03, 0.56), 0.13, 0.67, Color(0.97, 0.95, 0.88))
			for h: float in [0.28, 0.38, 0.48]:
				_deel(u, Vector2(0.03, 0), Vector2(0.01, 0.38), h, h + 0.03, Color(0.3, 0.3, 0.35))
			_deel(u, Vector2(0.03, 0.17), Vector2(0.02, 0.12), 0.16, 0.26, Color(0.85, 0.15, 0.15))
		"snuf":
			var bruin := Color(0.5, 0.31, 0.15)
			for q: Vector2 in [Vector2(-0.18, -0.1), Vector2(-0.18, 0.1), Vector2(0.16, -0.1), Vector2(0.16, 0.1)]:
				_deel(u, q, Vector2(0.1, 0.1), 0.0, 0.2, bruin.darkened(0.2))
			_deel(u, Vector2(0, 0), Vector2(0.5, 0.3), 0.18, 0.44, bruin)
			_deel(u, Vector2(0.0, 0), Vector2(0.2, 0.32), 0.24, 0.46, Color(0.15, 0.3, 0.75))
			_deel(u, Vector2(0.26, 0), Vector2(0.24, 0.26), 0.4, 0.66, bruin.lightened(0.1))
			_deel(u, Vector2(0.4, 0), Vector2(0.12, 0.14), 0.42, 0.52, Color(0.95, 0.5, 0.12))
			for y: float in [-0.13, 0.13]:
				_deel(u, Vector2(0.22, y), Vector2(0.1, 0.05), 0.5, 0.74, bruin.darkened(0.35))
			_deel(u, Vector2(-0.28, 0), Vector2(0.06, 0.06), 0.4, 0.66, bruin.darkened(0.2))
		"goudkist":
			_deel(u, Vector2(0, 0), Vector2(0.9, 0.56), 0.0, 0.4, Color(0.45, 0.28, 0.14))
			_deel(u, Vector2(0, 0), Vector2(0.82, 0.46), 0.4, 0.5, goud)
			_deel(u, Vector2(0, -0.27), Vector2(0.92, 0.1), 0.4, 0.82, Color(0.45, 0.28, 0.14))
			for x: float in [-0.3, 0.3]:
				_deel(u, Vector2(x, 0), Vector2(0.08, 0.6), 0.0, 0.42, goud)
			_deel(u, Vector2(0, 0.29), Vector2(0.14, 0.04), 0.2, 0.36, goud.lightened(0.2))
		"hobbelslak":
			_deel(u, Vector2(0, 0), Vector2(0.9, 0.5), 0.0, 0.25, Color(0.12, 0.45, 0.25))
			_deel(u, Vector2(0.02, 0), Vector2(0.78, 0.22), 0.25, 0.4, goud.darkened(0.1))
			_deel(u, Vector2(-0.06, 0), Vector2(0.44, 0.2), 0.4, 0.84, goud)
			_deel(u, Vector2(-0.06, 0), Vector2(0.28, 0.26), 0.48, 0.76, Color(0.75, 0.42, 0.15))
			_deel(u, Vector2(-0.06, 0), Vector2(0.12, 0.3), 0.56, 0.68, goud)
			_deel(u, Vector2(0.34, 0), Vector2(0.14, 0.2), 0.4, 0.66, goud.darkened(0.1))
			for y: float in [-0.06, 0.06]:
				_deel(u, Vector2(0.37, y), Vector2(0.03, 0.03), 0.66, 0.82, goud)
				_deel(u, Vector2(0.37, y), Vector2(0.07, 0.07), 0.82, 0.89, Color(0.97, 0.97, 0.97))
		"frik":
			_deel(u, Vector2(0, 0), Vector2(0.55, 0.55), 0.0, 0.6, Color(0.85, 0.15, 0.12))
			_deel(u, Vector2(0, 0), Vector2(0.58, 0.58), 0.5, 0.56, Color(0.96, 0.95, 0.92))
			_deel(u, Vector2(0, 0), Vector2(0.17, 0.17), 0.6, 1.35, goud, true)
			for i in 4:
				_deel(u, Vector2(0.09, 0.03 if i % 2 == 0 else -0.03), Vector2(0.03, 0.09), 0.75 + i * 0.13, 0.84 + i * 0.13, Color(1.0, 0.97, 0.78))
		"zeep1", "zeep2", "zeep3":                     # op een blok met een geblokte rand
			_deel(u, Vector2(0, 0), Vector2(0.55, 0.55), 0.0, 0.6, Color(0.75, 0.15, 0.2))
			for i in 4:
				_deel(u, Vector2(0.28, -0.2 + i * 0.13), Vector2(0.02, 0.13), 0.44, 0.56, Color.WHITE if i % 2 == 0 else Color(0.1, 0.1, 0.12))
			if id == "zeep1":
				_deel(u, Vector2(0, 0), Vector2(0.07, 0.07), 0.6, 1.1, Color(0.72, 0.52, 0.3))
				_deel(u, Vector2(0, 0), Vector2(0.18, 0.42), 1.1, 1.3, Color(0.55, 0.36, 0.2))
			elif id == "zeep2":
				_deel(u, Vector2(0, 0), Vector2(0.38, 0.38), 0.68, 0.78, Color(0.75, 0.78, 0.84), true)
				_deel(u, Vector2(0, 0), Vector2(0.28, 0.28), 0.78, 1.02, Color(0.82, 0.85, 0.9), true)
				_deel(u, Vector2(0, 0), Vector2(0.08, 0.08), 1.02, 1.14, Color(0.9, 0.2, 0.2), true)
			else:
				_deel(u, Vector2(-0.04, 0), Vector2(0.4, 0.28), 0.6, 0.84, goud)
				_deel(u, Vector2(-0.24, 0), Vector2(0.1, 0.16), 0.78, 0.94, goud)
				_deel(u, Vector2(0.1, 0), Vector2(0.22, 0.22), 0.84, 1.08, goud.lightened(0.1))
				_deel(u, Vector2(0.25, 0), Vector2(0.1, 0.14), 0.9, 0.96, Color(1.0, 0.5, 0.1))
		"bot1", "bot2", "bot3":
			var metaal: Color = {"bot1": Color(0.8, 0.5, 0.26), "bot2": Color(0.82, 0.85, 0.9), "bot3": goud}[id]
			var h: float = {"bot1": 0.0, "bot2": 0.12, "bot3": 0.26}[id]
			_deel(u, Vector2(0, 0), Vector2(0.55, 0.55), 0.0, 0.6 + h, Color(0.42, 0.16, 0.5))
			_deel(u, Vector2(0.28, 0), Vector2(0.02, 0.36), 0.25, 0.42, metaal)
			_deel(u, Vector2(0, 0), Vector2(0.12, 0.14), 0.7 + h, 1.12 + h, metaal)
			for y: float in [-0.09, 0.09]:                 # de knobbels van het bot
				_deel(u, Vector2(0, y), Vector2(0.16, 0.17), 0.6 + h, 0.76 + h, metaal.lightened(0.1))
				_deel(u, Vector2(0, y), Vector2(0.16, 0.17), 1.06 + h, 1.22 + h, metaal.lightened(0.1))
	for d in u:
		d.pos = p + d.pos.rotated(hoek)
		d.hoek += hoek
	return u


# ---------------------------------------------------------------- opslaan

func bewaar() -> Dictionary:
	return {"dozen": dozen + ([draagt] if draagt != "" else []), "geplaatst": geplaatst.duplicate(true)}


func begin(d: Dictionary) -> void:
	draagt = ""
	dozen = (d.get("dozen", []) as Array).filter(func(id): return LIJST.has(id))
	geplaatst = {}
	var oud: Dictionary = d.get("geplaatst", {})
	for huis: String in oud:
		geplaatst[huis] = (oud[huis] as Array).filter(func(m): return m is Array and m.size() == 4 and LIJST.has(m[0]))
