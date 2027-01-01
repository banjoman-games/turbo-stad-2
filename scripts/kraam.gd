class_name Kraam
extends RefCounted
## De frikandellenkraam De Vette Hap (Spel.kraam). Tante Bep heeft last van haar rug, dus jij bakt: snacks in het vet, op tijd eruit,
## saus erop en geven voor de klant boos wordt. Een dienst = een `dag` met steeds meer en steeds gekkere klanten.
## Plekken in eigen meters vanaf MIDDEN: +y = naar de straat. Tekenen: kraam_3d.gd / kraam_2d.gd.

enum Snack {FRIKANDEL, KROKET, PATAT}
enum Plek {VET0, VET1, VET2, MAYO, CURRY, UI, GEEF, BAK}
enum Gedrag {GEWOON, HAAST, HOND, RAADSEL, TWIJFEL, DIEF, ALLES, STRENG}
enum Fase {KOMT, WACHT, DIEF, WEG}

const LETTER := Color(0.85, 0.35, 0.1)
const MIDDEN := Vector2(609.8, 798.8)
const HOEK := -0.17
const VLOER := 3.97
const TERREIN := Rect2(-4.6, -2.4, 9.2, 6.0)
const HOK := Rect2(-2.7, -1.6, 5.4, 3.0)
const BEP := Vector2(-3.8, 2.0)
const RIJ: Array[Vector2] = [Vector2(-1.2, 2.5), Vector2(0.7, 2.7), Vector2(2.5, 2.8)]      ## hier wachten ze, de eerste vooraan

const GAAR := 6.0                           ## zo lang bakken (s)
const GOED := 6.0                           ## zo lang blijft hij daarna goudbruin
const KOOL := 8.0                           ## en daarna is er niets meer van over
const VERS := 3.0                           ## binnen zoveel seconden eruit = perfect
const MAX_BOOS := 3
const KRAT := 0.7                           ## hier staat de hond op
const SNACKS := ["frikandel", "kroket", "patat"]
const SAUZEN := ["mayo", "curry", "uitjes"]
const RAADSEL_SNACK := ["een bruine stok zonder boom", "een krokante rol met geheimen", "gouden stokjes uit de grond"]
const RAADSEL_SAUS := ["witte smurrie", "rode smurrie", "iets waar je van moet huilen"]
## [naam, gedrag, haar, shirt, broek, kapsel, extra, wat hij zegt als hij het krijgt]
const KLANTEN := [
	["Buurman Bob", Gedrag.GEWOON, "593319", "4a8fd0", "334d99", 0, "", "Smakelijk eten, ik!"],
	["Oma Gerda", Gedrag.GEWOON, "d9d9d9", "b070c0", "6b5a7a", 2, "", "Dank je, schat. Voor mijn kat."],
	["Dikke Dirk", Gedrag.GEWOON, "26180f", "3a9a4a", "5a4632", 3, "baard", "Nummer zeven vandaag!"],
	["Haastige Harm", Gedrag.HAAST, "26180f", "d03a3a", "1f1f24", 0, "", "Ik eet hem rennend op! Doei!"],
	["Spurtende Sien", Gedrag.HAAST, "c98a2b", "f07a1a", "333338", 1, "", "Mijn bus! MIJN BUS!"],
	["Een hond", Gedrag.HOND, "", "", "", 0, "", "WOEF!"],
	["Professor Puzzel", Gedrag.RAADSEL, "e6e6e0", "e8e8e8", "4a4a52", 4, "baard", "Knap geraden! Ik was het zelf al vergeten."],
	["Twijfel-Toos", Gedrag.TWIJFEL, "8033b3", "f0c0d0", "7a5a9a", 1, "", "Of had ik toch... nee. Of ja?"],
	["Een lid van de Klunsbende", Gedrag.DIEF, "26180f", "333338", "1f1f24", 0, "masker", "Hihi! Gratis!"],
	["Hongerige Hans", Gedrag.ALLES, "a8501f", "c0a020", "3a5a3a", 3, "", "ALLES! IK WIL ALLES!"],
	["Smaakinspecteur Smul", Gedrag.STRENG, "1f1f24", "22304a", "22304a", 0, "", "Hmm. Goudbruin. Ik ben... ontroerd."]]
const VANAF := [1, 1, 1, 1, 1, 1, 2, 2, 3, 3, 4]      ## op welke dag deze klant voor het eerst komt
const BOOS := ["Ik ga wel naar de sla-bar!", "Mijn maag heeft jou ontslagen!", "Ik bel mijn moeder!", "Dan eet ik mijn schoen wel op."]
const FOUT := ["Dat heb ik niet besteld!", "Wat is dit? Een tak?", "Mijn oma bakt beter. En die is een goudvis.", "Nee, nee en nog eens nee."]
const PRAAT := ["Tante Bep: \"Mijn rug! Kun jij even bakken? Heel even? Een jaartje?\"", "Tante Bep: \"Zwart is niet gaar. Zwart is te laat.\"", "Tante Bep: \"De klant is koning. Maar dan wel een rare.\"",
	"Tante Bep: \"Alvast iets in het vet doen, dat is het geheim. Ssst.\""]


class Bak:
	var tijd := -1.0                  ## onder nul = leeg


class Klant:
	var naam := ""
	var gedrag := Gedrag.GEWOON
	var nr := 0
	var pop: Poppetje                 ## null bij de hond
	var dier: Dieren.Dier
	var snack := 0
	var saus: Array[bool] = [false, false, false]
	var geduld := 1.0
	var fase := Fase.KOMT
	var pos := Vector2.ZERO           ## eigen meters
	var hoek := 0.0
	var tijd := 0.0
	var roep := ""
	var roep_tijd := 0.0
	var getwijfeld := false
	var blij := false

var bakt := false
var plek := 0
var bakken: Array[Bak] = [Bak.new(), Bak.new(), Bak.new()]
var op_blad := -1                     ## welke snack er op het dienblad ligt (-1 = niets)
var verbrand := false
var vers := false
var saus: Array[bool] = [false, false, false]
var klanten: Array[Klant] = []
var nog := 0                          ## zoveel klanten komen er nog
var totaal := 0
var blij := 0
var boos := 0
var kas := 0
var dag := 1                          ## bewaard
var geholpen := 0                     ## bewaard
var beste := 0                        ## hoogste kas van een dag, bewaard
var baas: Baas
var _wacht := 0.0
var _was_knop := 0.0
var _herhaal := 0.0
var _stop_tijd := 0.0
var _pauze := 0.0                     ## net dicht: nog een keer E is dan niet meteen een nieuwe dag
var _klaar_tijd := 0.0
var _laatst := Vector2.INF
var _vorige := -1
var _spel: Spel
var _rng := RandomNumberGenerator.new()


func _init(spel: Spel) -> void:
	_spel = spel
	_rng.randomize()
	baas = Baas.new(spel, op(BEP), Color(0.95, 0.6, 0.75), PRAAT, [op(BEP) - Vector2.from_angle(HOEK).orthogonal() * 5.0, HOEK])
	var g := spel.gebouwen
	g._in_rooster(g._laag(op(HOK.get_center()), HOEK, HOK.size, false, VLOER - 1.0, VLOER + 2.9))


static func op(p: Vector2) -> Vector2:
	return MIDDEN + p.rotated(HOEK)


static func op_terrein(p: Vector2, marge := 0.0) -> bool:
	return p.distance_squared_to(MIDDEN) < 200.0 and TERREIN.grow(marge).has_point((p - MIDDEN).rotated(-HOEK))


static func vlak(p: Vector2, h: float) -> float:
	if p.distance_squared_to(MIDDEN) > 120.0:
		return h
	return lerpf(VLOER, h, smoothstep(0.0, 2.0, Vliegveld.buiten(TERREIN, (p - MIDDEN).rotated(-HOEK))))


## x van een plek achter de toonbank. Van binnenuit gezien loopt +x naar links.
static func plek_x(i: int) -> float:
	return 2.1 - i * 0.6


func bewaar() -> Dictionary:
	return {"dag": dag, "geholpen": geholpen, "beste": beste}


func begin(d: Dictionary) -> void:
	kas = 0
	_los()
	dag = maxi(1, int(d.get("dag", 1)))
	geholpen = maxi(0, int(d.get("geholpen", 0)))
	beste = maxi(0, int(d.get("beste", 0)))


static func veilig() -> Vector3:
	var p := op(Vector2(-3.4, 3.4))
	return Vector3(p.x, p.y, VLOER)


func bezig() -> bool:
	return bakt


## Hoe lang bakken duurt: vanaf dag 3 heeft Bep een nieuwe pan.
func gaar_na() -> float:
	return GAAR if dag < 3 else 4.5


func gaar(i: int) -> bool:
	return bakken[i].tijd >= gaar_na()


func zwart(i: int) -> bool:
	return bakken[i].tijd >= gaar_na() + GOED


func eerste() -> Klant:
	for k in klanten:
		if k.fase == Fase.WACHT:
			return k
	return null


func _dief() -> Klant:
	for k in klanten:
		if k.fase == Fase.DIEF:
			return k
	return null


# ---------------------------------------------------------------- wat er in beeld staat

static func met_saus(wat: String, s: Array[bool], namen: Array) -> String:
	var bij := []
	for i in 3:
		if s[i]:
			bij.append(namen[i])
	if bij.is_empty():
		return wat + " zonder iets"
	return "%s met %s" % [wat, " en ".join([", ".join(bij.slice(0, -1)), bij[-1]]) if bij.size() > 1 else bij[0]]


func wens(k: Klant) -> String:
	if k.gedrag == Gedrag.HOND:
		return "Woef! (%s)" % met_saus(SNACKS[k.snack], k.saus, SAUZEN)
	if k.gedrag == Gedrag.ALLES:
		return "%s met ALLES" % SNACKS[k.snack]
	if k.gedrag == Gedrag.RAADSEL:
		return met_saus(RAADSEL_SNACK[k.snack], k.saus, RAADSEL_SAUS)
	return met_saus(SNACKS[k.snack], k.saus, SAUZEN)


func hint() -> String:
	if not bakt:
		return "E = bakken in de kraam (dag %d)" % dag if baas.naast() else ""
	if _dief():
		return "E = HE! EERST BETALEN!"
	match plek:
		Plek.VET0, Plek.VET1, Plek.VET2:
			if bakken[plek].tijd < 0.0:
				return "E = %s in het vet" % SNACKS[plek]
			if not gaar(plek):
				return "Pssssss... nog even wachten"
			if zwart(plek):
				return "E = eruit! Hij is zwart!"
			return "E = %s op het dienblad" % SNACKS[plek] if op_blad < 0 else "Je dienblad is nog vol"
		Plek.MAYO, Plek.CURRY, Plek.UI:
			var i := plek - Plek.MAYO
			return "Eerst een snack op het dienblad" if op_blad < 0 else "Hier zit al %s op" % SAUZEN[i] if saus[i] else "E = %s erop" % SAUZEN[i]
		Plek.GEEF:
			var k := eerste()
			return "Je dienblad is leeg" if op_blad < 0 else "E = geven aan %s" % k.naam if k else "Er staat nog niemand"
	return "E = weggooien" if op_blad >= 0 else "De afvalbak. Ruikt naar gisteren"


func tekst() -> String:
	if not bakt:
		return ""
	var k := eerste()
	return "Dag %d   blij: %d   boos: %d van %d   kas: %s\n%s\nDienblad: %s" % [dag, blij, boos, MAX_BOOS, Winkels.euro(kas),
		"%s wil: %s" % [k.naam, wens(k)] if k else "Er komt zo een klant..." if nog > 0 else "Bijna klaar!",
		"leeg" if op_blad < 0 else ("ZWARTE " if verbrand else "") + met_saus(SNACKS[op_blad], saus, SAUZEN)]


func balk() -> Array:
	var k := eerste()
	return [] if not bakt or k == null else [k.geduld, Color(0.3, 0.85, 0.35) if k.geduld > 0.5 else Color(0.95, 0.7, 0.2) if k.geduld > 0.25 else Color(0.95, 0.25, 0.2), "Geduld"]


# ---------------------------------------------------------------- de knop E

func doe() -> bool:
	if not bakt:
		if not baas.naast():
			return false
		if _pauze > 0.0:
			return true
		if _spel.politie.sterren() > 0:
			_spel.melding.emit("Tante Bep: \"De politie zoekt je! Straks eten ze al mijn kroketten op als bewijs.\"", true)
		else:
			_open()
		return true
	var d := _dief()
	if d:
		d.fase = Fase.WEG
		d.blij = true
		_zeg(d, "Oeps! Hier. Hou het wisselgeld maar.")
		_spel.geluid.emit("fluit", _spel.speler.pos, 0.7)
		_betaal(d, 2.0)
		return true
	match plek:
		Plek.VET0, Plek.VET1, Plek.VET2:
			_doe_vet(bakken[plek])
		Plek.MAYO, Plek.CURRY, Plek.UI:
			if op_blad >= 0 and not saus[plek - Plek.MAYO]:
				saus[plek - Plek.MAYO] = true
				_spel.geluid.emit("kwak", _spel.speler.pos, 0.5)
		Plek.GEEF:
			var k := eerste()
			if k and op_blad >= 0:
				_geef(k)
		Plek.BAK:
			if op_blad >= 0:
				_leeg_blad()
				_spel.geluid.emit("plof", _spel.speler.pos, 0.5)
	return true


func _doe_vet(b: Bak) -> void:
	if b.tijd < 0.0:
		b.tijd = 0.0
		_spel.geluid.emit("plons", _spel.speler.pos, 0.3)
	elif gaar(plek) and op_blad < 0:
		op_blad = plek
		verbrand = zwart(plek)
		vers = b.tijd < gaar_na() + VERS
		b.tijd = -1.0
		_spel.geluid.emit("klik", _spel.speler.pos, 0.6)
		if verbrand:
			_spel.melding.emit("Zo zwart als een schoen. Gooi maar weg", true)
	elif zwart(plek):                                  # blad vol: dan meteen de afvalbak in
		b.tijd = -1.0
		_spel.geluid.emit("plof", _spel.speler.pos, 0.5)


func _leeg_blad() -> void:
	op_blad = -1
	verbrand = false
	saus.fill(false)


func _geef(k: Klant) -> void:
	var goed := op_blad == k.snack and saus == k.saus
	if k.gedrag == Gedrag.ALLES and op_blad == k.snack and not saus.has(false):
		goed = true
	elif verbrand:
		goed = false
	if goed and k.gedrag == Gedrag.STRENG and not vers:
		_zeg(k, "Te lang in het vet! Dit proef ik. Opnieuw!")
		k.geduld -= 0.2
		_leeg_blad()
		_spel.geluid.emit("boeh", _spel.speler.pos, 0.4)
		return
	if not goed:
		k.geduld -= 0.25
		_zeg(k, "Is dit een stuk kool? Bah!" if verbrand else FOUT[_rng.randi() % FOUT.size()])
		_spel.geluid.emit("boeh", _spel.speler.pos, 0.4)
		return
	if verbrand:
		_zeg(k, "Zwart? Lekker knapperig!")
	else:
		_zeg(k, KLANTEN[k.nr][7])
	_leeg_blad()
	_spel.geluid.emit("hap", _spel.speler.pos, 0.6)
	k.tijd = 0.0
	if k.gedrag == Gedrag.DIEF:
		k.fase = Fase.DIEF
		return
	k.fase = Fase.WEG
	k.blij = true
	_betaal(k, [1.0, 1.8, 1.2, 1.3, 1.3, 2.0, 1.8, 2.5][k.gedrag])


func _betaal(k: Klant, keer: float) -> void:
	var prijs := 150.0 + 40.0 * k.saus.count(true) + 120.0 * clampf(k.geduld, 0.0, 1.0)      # op tijd = fooi
	kas += roundi(prijs * keer / 10.0) * 10
	blij += 1
	geholpen += 1
	_spel.geluid.emit("geld", _spel.speler.pos, 0.5)


func _zeg(k: Klant, t: String) -> void:
	k.roep = t
	k.roep_tijd = 2.6


# ---------------------------------------------------------------- open en dicht

func _open() -> void:
	bakt = true
	plek = 0
	blij = 0
	boos = 0
	kas = 0
	totaal = mini(6 + dag, 14)
	nog = totaal
	_wacht = 1.5
	_klaar_tijd = 0.0
	_stop_tijd = 0.0
	_was_knop = 1.0
	_vorige = -1
	_leeg_blad()
	for b in bakken:
		b.tijd = -1.0
	_zet_speler()
	_spel.melding.emit("Tante Bep: \"%s\"" % ("Snack in het vet, goudbruin eruit, saus erop, geven. Simpel!" if dag == 1 else "Ik heb een nieuwe pan! Hij bakt veel sneller." if dag == 3
		else "De Smaakinspecteur komt langs! Die wil hem PRECIES goudbruin." if dag == 4 else "Dag %d. Het wordt druk, ik voel het aan mijn knie." % dag), true)


func _zet_speler() -> void:
	var sp := _spel.speler
	sp.pos = op(Vector2(plek_x(plek), -0.5))
	sp.hoogte = VLOER
	sp.hoek = HOEK + PI * 0.5
	sp.snelheid = 0.0
	sp.in_lucht = false
	_laatst = sp.pos


## Dicht. De kas gaat mee, ook als je halverwege stopt.
func _los() -> void:
	if not bakt:
		return
	bakt = false
	_pauze = 1.5
	for k in klanten:
		if k.dier:
			_spel.dieren.lijst.erase(k.dier)
	klanten.clear()
	_spel.speler.gooit = 0.0
	if kas > 0:
		_spel.verdien(kas, "uit de kas")
		beste = maxi(beste, kas)
	kas = 0


func _naar_buiten() -> void:
	var q := veilig()
	_spel.speler.pos = Vector2(q.x, q.y)
	_spel.speler.hoogte = q.z


func _sluit() -> void:
	var gelukt := boos < MAX_BOOS and blij >= ceili(totaal * 0.6)
	var t := "%d blije klanten, %d boze. In de kas: %s" % [blij, boos, Winkels.euro(kas)]
	var was := dag
	if gelukt:
		kas += mini(200 * dag, 2000)
		dag += 1
	_los()
	_naar_buiten()
	_spel.missies.uitslag.emit("DAG %d GELUKT!" % was if gelukt else "KRAAM DICHT", t, gelukt)
	_spel.geluid.emit("fanfare" if gelukt else "boeh", _spel.speler.pos, 0.6)
	if gelukt and was == 5:
		_spel.meubels.dozen.append("frik")
		_spel.melding.emit("Tante Bep: \"Vijf dagen! Je krijgt de GOUDEN FRIKANDEL! Niet opeten.\"")
		_spel.melding.emit("Hij staat in een doos bij de deur van je huis" if _spel.bezit.huis_van(_spel.team.wie) else "Koop een huis (W op de kaart) om hem neer te zetten")
	else:
		_spel.melding.emit("Tante Bep: \"%s\"" % ("Goed gebakken! Morgen komen er nog gekkere." if gelukt else "Geeft niks, schat. Ik heb vroeger de hele kraam in brand gezet."))


# ---------------------------------------------------------------- elke tik

func tik(dt: float) -> void:
	baas.tik(dt, false)
	_pauze -= dt
	if baas.v and baas.v.naam != "Tante Bep":
		baas.v.naam = "Tante Bep"
	if not bakt:
		return
	var sp := _spel.speler
	if not _spel.te_voet or _spel.binnen.kamer or _spel.zit_vast() or _spel.missies.actief or sp.pos.distance_to(_laatst) > 0.6:
		_los()                                         # iets anders heeft de speler neergezet
		return
	_stop_tijd -= dt
	_tik_knoppen(dt)
	if not bakt:
		return
	for b in bakken:
		if b.tijd >= 0.0:
			b.tijd += dt
			if b.tijd > gaar_na() + GOED + KOOL:
				b.tijd = -1.0
				_spel.geluid.emit("vlam", sp.pos, 0.5)
				_spel.melding.emit("Die is helemaal verkoold. Er is alleen nog een vlekje", true)
	_tik_klanten(dt)
	if boos >= MAX_BOOS or nog == 0 and klanten.all(func(k): return k.fase == Fase.WEG):
		_klaar_tijd += dt
		if _klaar_tijd > 1.8:
			_sluit()
			return
	_zet_speler()


func _tik_knoppen(dt: float) -> void:
	if not _spel.mag_sturen():
		return
	var knop := Input.get_axis("links", "rechts")
	_herhaal -= dt
	if absf(knop) > 0.5 and (absf(_was_knop) <= 0.5 or _herhaal <= 0.0):
		_herhaal = 0.32 if absf(_was_knop) <= 0.5 else 0.16
		var stap := 1 if knop > 0.0 else -1
		if _spel.van_boven:                            # van boven kijk je de andere kant op
			stap = -stap
		plek = posmod(plek + stap, Plek.size())
		_spel.geluid.emit("stap", _spel.speler.pos, 0.3)
	_was_knop = knop
	if Input.is_action_just_pressed("loop_achteruit"):
		if _stop_tijd > 0.0:
			_los()
			_naar_buiten()
			_spel.melding.emit("Tante Bep: \"Nu al klaar? Je hebt nog vet op je neus.\"", true)
		else:
			_stop_tijd = 2.0
			_spel.melding.emit("Nog een keer achteruit = stoppen met bakken", true)


func _nieuwe_klant() -> void:
	var k := Klant.new()
	var keus := []
	for i in KLANTEN.size():
		if VANAF[i] <= dag and i != _vorige and not klanten.any(func(q): return q.nr == i):
			keus.append(i)
	k.nr = keus[_rng.randi() % keus.size()]
	var nieuw := VANAF.rfind(dag)
	if nog == totaal - 1 and nieuw >= 0 and keus.has(nieuw):      # de nieuwste klant komt op zijn eerste dag altijd even langs
		k.nr = nieuw
	_vorige = k.nr
	var q: Array = KLANTEN[k.nr]
	k.naam = q[0]
	k.gedrag = q[1]
	_bedenk(k)
	k.pos = Vector2(11.0, 3.4)
	k.hoek = PI
	if k.gedrag == Gedrag.HOND:
		k.dier = _spel.dieren.maak(Dieren.Soort.HOND, op(k.pos))
		k.dier.blok = true
		k.dier.vast = true
		_spel.dieren.lijst.append(k.dier)
	else:
		k.pop = Poppetje.new()
		k.pop.zet_uiterlijk({"haar": q[2], "shirt": q[3], "broek": q[4], "kapsel": q[5]})
		k.pop.extra = q[6]
		k.pop.boevenpak = k.gedrag == Gedrag.DIEF
		if k.naam == "Dikke Dirk" or k.gedrag == Gedrag.ALLES:
			k.pop.vorm = Vector3(1.3, 1.0, 1.35)
	klanten.append(k)
	nog -= 1


func _bedenk(k: Klant) -> void:
	k.snack = _rng.randi() % 3
	for i in 3:
		k.saus[i] = _rng.randf() < (0.35 if dag < 3 else 0.5)
	if k.gedrag == Gedrag.HOND:
		k.saus.fill(false)
	elif k.gedrag == Gedrag.ALLES:
		k.saus.fill(true)


func _tik_klanten(dt: float) -> void:
	_wacht -= dt
	var staan := klanten.filter(func(k): return k.fase in [Fase.KOMT, Fase.WACHT]).size()
	if nog > 0 and _wacht <= 0.0 and staan < RIJ.size() and boos < MAX_BOOS:
		_wacht = maxf(4.5, 13.0 - dag) * _rng.randf_range(0.8, 1.2)
		_nieuwe_klant()
	elif staan == 0 and _wacht > 1.5:
		_wacht = 1.5                                   # niemand: dan komt de volgende snel
	var i := 0
	for k: Klant in klanten.duplicate():
		k.tijd += dt
		k.roep_tijd -= dt
		if k.roep_tijd <= 0.0:
			k.roep = ""
		match k.fase:
			Fase.KOMT, Fase.WACHT:
				var er := _loop(k, RIJ[i], 2.4 if k.gedrag != Gedrag.HAAST else 4.0, dt)
				if er:
					k.fase = Fase.WACHT
					k.hoek = lerp_angle(k.hoek, -PI * 0.5, minf(1.0, dt * 8.0))
				if k.fase == Fase.WACHT:
					_wacht_af(k, i, dt)
				i += 1
			Fase.DIEF:
				if k.tijd > 0.5:
					_loop(k, Vector2(-14.0, 3.9), 2.6, dt)
				if k.tijd > 2.8:                       # te laat
					k.fase = Fase.WEG
					boos += 1
					_spel.geluid.emit("ontsnapt", _spel.speler.pos, 0.5)
					_spel.melding.emit("Weg is hij! Zonder te betalen", true)
			Fase.WEG:
				if _loop(k, Vector2(-14.0, 3.9), 4.5 if k.gedrag in [Gedrag.HAAST, Gedrag.DIEF] else 2.4, dt) or k.tijd > 15.0:
					if k.dier:
						_spel.dieren.lijst.erase(k.dier)
					klanten.erase(k)
		_zet_neer(k, dt)


func _wacht_af(k: Klant, i: int, dt: float) -> void:
	var lang := maxf(20.0, 50.0 - dag * 3.0) * (0.62 if k.gedrag == Gedrag.HAAST else 1.0)
	k.geduld -= dt / lang * (1.0 if i == 0 else 0.45)      # achter in de rij wacht je wat rustiger
	if k.gedrag == Gedrag.TWIJFEL and not k.getwijfeld and i == 0 and k.geduld < 0.78:
		k.getwijfeld = true
		var was := wens(k)
		for poging in 20:
			_bedenk(k)
			if wens(k) != was:
				break
		k.geduld = minf(1.0, k.geduld + 0.2)
		_zeg(k, "Wacht! Toch liever iets anders!")
		_spel.geluid.emit("piep", _spel.speler.pos, 0.4)
	if k.geduld <= 0.0:
		k.fase = Fase.WEG
		k.tijd = 0.0
		boos += 1
		_zeg(k, "Grrr. WOEF!" if k.dier else BOOS[_rng.randi() % BOOS.size()])
		_spel.geluid.emit("boeh", _spel.speler.pos, 0.6)


## Naar een plek lopen; waar = hij is er.
func _loop(k: Klant, naar: Vector2, v: float, dt: float) -> bool:
	var d := naar - k.pos
	if d.length() < v * dt + 0.02:
		k.pos = naar
		if k.pop:
			k.pop.snelheid = 0.0
		return true
	k.pos += d.normalized() * v * dt
	k.hoek = lerp_angle(k.hoek, d.angle(), minf(1.0, dt * 9.0))
	if k.pop:
		k.pop.snelheid = v
		k.pop.stap += v * dt
	elif k.dier:
		k.dier.stap += v * dt * 0.7
	return false


func _zet_neer(k: Klant, _dt: float) -> void:
	var p := op(k.pos)
	var h := _spel.terrein.hoogte(p)
	if k.pop:
		k.pop.pos = p
		k.pop.hoogte = h
		k.pop.hoek = k.hoek + HOEK
		k.pop.juicht = k.fase == Fase.WEG and k.blij and k.tijd < 1.2
	elif k.dier:
		k.dier.pos = p
		if k.fase == Fase.WACHT:                       # op een krat, anders kijkt hij tegen de toonbank aan
			h += KRAT
		k.dier.grond = h
		k.dier.hoogte = h
		k.dier.hoek = k.hoek + HOEK
		k.dier.staat = Dieren.Staat.LOOP
		k.dier.snelheid = 0.0 if k.fase == Fase.WACHT else 2.4
		k.dier.rol = 0.0
		if not _spel.dieren.lijst.has(k.dier) and klanten.has(k):
			_spel.dieren.lijst.append(k.dier)
