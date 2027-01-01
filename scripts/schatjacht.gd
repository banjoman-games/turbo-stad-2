class_name Schatjacht
extends RefCounted
## De schatkaart van kapitein Zwartneus (Spel.schatjacht): vier stukken op vier eilanden, elk met een raadsel voor het volgende.
## Kapitein Houtje op de steiger van Verstopwoud geeft het eerste raadsel. Met alle stukken weet je waar het kruis staat:
## daar graaf je de kist op. Daarna heeft Houtje steeds weer een nieuwe kaart (een ander kruis).

signal kaart_in                             ## de schatkaart moet in beeld (Schatkaart)

enum Fase {NIETS, ZOEK, GRAAF, KLAAR}

const LETTER := Color(0.45, 0.28, 0.1)
const PRIJS := 20000
const PRIJS_WEER := 4000
const TIP := 250
const STRAAL := 190.0                       ## zoveel meter rond het kruis staat er op de kaart
const RAAK := 3.0                           ## zo dicht bij het kruis moet je graven (m)
const GRAAFTIJD := 0.9
const PRAAT := ["Kapitein Houtje: \"Vroeger had ik een houten been. Het was van mijn tafel.\"", "Kapitein Houtje: \"Ik word zeeziek. Daarom blijf ik aan de kant.\"",
	"Kapitein Houtje: \"Zwartneus heette zo omdat hij altijd aan zijn pen rook.\"",
	"Kapitein Houtje: \"'s Nachts vaart hier een groen schip. In mijn ligstoel kun je erop wachten.\""]
const RAADSELS := [
	{"eiland": "het grote eiland", "tekst": "Ik draai de hele dag rondjes,\nmaar word nooit misselijk.\nMijn gasten wel!\nZoek bij mijn voeten.",
		"tips": ["Het is heel hoog, en het ruikt er naar suikerspin.", "Onder het reuzenrad op de kermis (R op de kaart)."]},
	{"eiland": "het haveneiland", "tekst": "Ik heb een lange arm,\nmaar geen hand.\nIk til wat jij niet kunt tillen.\nSta onder mij, als je durft.",
		"tips": ["Ik ben geel en sta vlak bij een groot schip.", "Tussen de poten van een kraan op de kade (bij M op de kaart)."]},
	{"eiland": "Palmpje", "tekst": "Ik sta dag en nacht in zee,\nmaar krijg nooit rimpels.\nIk woon waar de palmen groeien.\nLoop tot mijn laatste plank.",
		"tips": ["Hier leggen bootjes aan.", "Op het eind van de steiger van Palmpje (H op de kaart)."]},
	{"eiland": "de Hete Hoed", "tekst": "Ik ben een hoed zonder hoofd.\nIk rook zonder pijp.\nKijk over mijn rand,\nmaar val er niet in!",
		"tips": ["Je moet helemaal naar boven. Het is er warm!", "Op de rand van de krater, aan de kant van de steiger."]}]

var baas: Baas
var fase := Fase.NIETS
var stuk := 0                               ## zoveel stukken heb je al (0..4)
var tips := 0                               ## zoveel tips kocht je bij dit raadsel
var keer := 0                               ## zoveel schatten opgegraven
var kruis := Vector2(900, 1100)
var diep := 0                               ## zo vaak is er bij het kruis gegraven (3 = de kist)
var graaft := 0.0                           ## > 0: bezig met scheppen (s)
var kuilen: Array = []                      ## [plek, hoogte, diep], voor de weergaven
var plekken: Array[Vector3] = []            ## van de vier stukken: x, y en hoogte
var _raak := false
var _spel: Spel
var _rng := RandomNumberGenerator.new()


func _init(spel: Spel) -> void:
	_spel = spel
	_rng.randomize()
	var steiger := _steiger("Verstopwoud")
	var langs := (steiger.eind - steiger.begin).normalized()
	var sta := steiger.begin - langs * 4.0 + langs.orthogonal() * 3.0
	baas = Baas.new(spel, sta, Color(0.15, 0.2, 0.4), PRAAT, [sta - langs.orthogonal() * 5.0, langs.angle()])
	var palm := _steiger("Palmpje")
	_zet_plek(Kermis.plek(Kermis.RAD + Vector2(0, 4.5)))
	_zet_plek(Vector2(Haven.KRANEN[0] + 4.0, 1388), Haven.KADE_HOOGTE)      # naast de balk: laden zet je anders bovenop de kraan
	_zet_plek(palm.eind - (palm.eind - palm.begin).normalized() * 1.5, Haven.STEIGER_HOOGTE)
	_zet_plek(Eilanden.HOED + Vector2.from_angle(-PI * 0.5 + 0.35) * (Eilanden.KRATER + 5.0))
	_nieuw_kruis()


func _steiger(naam: String) -> Haven.Steiger:
	for s in _spel.gebouwen.steigers:
		if s.naam == naam:
			return s
	return _spel.gebouwen.steigers[0]


func _zet_plek(p: Vector2, h := NAN) -> void:
	plekken.append(Vector3(p.x, p.y, _spel.terrein.bereken(p.x, p.y) if is_nan(h) else h))


## Een rustige plek in het groen op het grote eiland: niet te steil, met een weg in de buurt.
func _nieuw_kruis() -> void:
	for i in 4000:
		var p := Vector2(_rng.randf_range(150, 1386), _rng.randf_range(150, 1386))
		if p.distance_to(kruis) < 250.0 or Terrein.in_stad(p, 20.0) or _spel.natuur.gebied(p) != Natuur.Gebied.VELD:
			continue
		var h := _spel.terrein.bereken(p.x, p.y)
		var weg := _spel.wegen.afstand_tot_weg(p)
		if h < 2.5 or h > 45.0 or weg < 18.0 or p.distance_to(Kermis.MIDDEN) < 70.0 or not _spel.gebouwen.vrij(p, 5.0):
			continue
		if _te_steil(p, h) or not _weg_dichtbij(p) or _spel.natuur.botsing(p, 3.0, h) != Vector2.ZERO:      # bomen als laatste: dat rekent het langst
			continue
		kruis = p
		return


func _te_steil(p: Vector2, h: float) -> bool:
	for i in 8:
		var q := p + Vector2.from_angle(i * PI * 0.25) * 8.0
		if absf(_spel.terrein.bereken(q.x, q.y) - h) > 2.4:
			return true
	return false


func _weg_dichtbij(p: Vector2) -> bool:
	for i in 16:
		for ver: float in [35.0, 55.0, 75.0]:
			if _spel.wegen.afstand_tot_weg(p + Vector2.from_angle(i * PI / 8.0) * ver) < 6.0:
				return true
	return false


func bewaar() -> Dictionary:
	return {"fase": fase, "stuk": stuk, "tips": tips, "keer": keer, "diep": diep, "kruis": [kruis.x, kruis.y]}


func begin(d: Dictionary) -> void:
	fase = clampi(int(d.get("fase", 0)), 0, 3) as Fase
	stuk = clampi(int(d.get("stuk", 0)), 0, 4)
	tips = clampi(int(d.get("tips", 0)), 0, 2)
	keer = maxi(0, int(d.get("keer", 0)))
	diep = clampi(int(d.get("diep", 0)), 0, 2)
	graaft = 0.0
	kuilen.clear()
	var k: Array = d.get("kruis", [])
	if k.size() == 2:
		kruis = Vector2(k[0], k[1])
	else:
		_nieuw_kruis()
	if fase == Fase.GRAAF and diep > 0:
		_kuil(kruis, diep)


# ---------------------------------------------------------------- spelen

func vast() -> bool:
	return graaft > 0.0


func _vrij() -> bool:
	return _spel.te_voet and not _spel.reist() and _spel.binnen.kamer == null and _spel.missies.actief == null \
			and not _spel.speler.in_lucht and not _spel.speler.zwemt and not _spel.speler.rolt


## Ligt het volgende stuk voor je voeten?
func bij_stuk() -> bool:
	if fase != Fase.ZOEK or not _vrij():
		return false
	var q := plekken[stuk]
	return _spel.speler.pos.distance_to(Vector2(q.x, q.y)) < 2.4 and absf(_spel.speler.hoogte - q.z) < 2.0


## Mag je hier scheppen? Niet naast een auto: daar stap je met E in.
func _mag_graven() -> bool:
	return fase == Fase.GRAAF and _vrij() and _spel.speler.pos.distance_to(kruis) < 25.0 and _spel.wagenpark.rond(_spel.speler.pos, 5.0).is_empty()


func warmte() -> String:
	var d := _spel.speler_pos().distance_to(kruis)
	return "HEET!" if d < RAAK else "warm" if d < 10.0 else "lauw" if d < 25.0 else "koud" if d < 70.0 else ""


func hint() -> String:
	if graaft > 0.0:
		return "Scheppen..."
	if bij_stuk():
		return "E = de fles oprapen"
	if baas.naast():
		return "E = praten met Kapitein Houtje"
	if _mag_graven():
		return "E = graven   (%s)" % warmte()
	return "Je schep voelt koud" if fase == Fase.GRAAF and _vrij() and warmte() == "koud" else ""


func doe() -> bool:
	if graaft > 0.0:
		return true
	if bij_stuk():
		_pak_stuk()
	elif baas.naast():
		_praat()
	elif _mag_graven():
		_raak = _spel.speler.pos.distance_to(kruis) < RAAK
		graaft = GRAAFTIJD
		_spel.speler.snelheid = 0.0
		_spel.geluid.emit("rommel", _spel.speler.pos, 0.6)
	else:
		return false
	return true


func _praat() -> void:
	match fase:
		Fase.NIETS:
			fase = Fase.ZOEK
			_spel.melding.emit("Kapitein Houtje: \"Zwartneus scheurde zijn schatkaart in vieren. Hij was boos op zijn soep.\"")
			_spel.melding.emit("Kapitein Houtje: \"Op elk eiland ligt een stuk in een fles. Hier is het eerste raadsel!\"")
			kaart_in.emit()
		Fase.KLAAR:
			fase = Fase.GRAAF
			diep = 0
			kuilen.clear()
			_nieuw_kruis()
			_spel.melding.emit("Kapitein Houtje: \"Ik heb nog een kaart gevonden! Hij zat om mijn boterham.\"")
			kaart_in.emit()
		_:
			_spel.melding.emit("Kapitein Houtje: \"%s\"" % ("Zoek op %s, maatje!" % RAADSELS[stuk].eiland if fase == Fase.ZOEK else "Het kruis, maatje! Graven bij het kruis!"))
			kaart_in.emit()


func _pak_stuk() -> void:
	stuk += 1
	tips = 0
	_spel.geluid.emit("fanfare", _spel.speler.pos, 0.5)
	if stuk == 4:
		fase = Fase.GRAAF
		_spel.melding.emit("De kaart is heel! Zoek het kruis op het grote eiland. Een schep zat erbij")
	else:
		_spel.melding.emit("Stuk %d van de 4! Achterop staat een nieuw raadsel" % stuk)
	kaart_in.emit()


## Vanuit Schatkaart. Hoeveel tips zijn er nog?
func tips_over() -> int:
	return 2 - tips if fase == Fase.ZOEK else 0


func koop_tip() -> bool:
	if tips_over() == 0 or not _spel.betaal(TIP):
		return false
	tips += 1
	return true


func tik(dt: float) -> void:
	baas.tik(dt, false)
	if baas.v and baas.v.naam != "Kapitein Houtje":
		baas.v.naam = "Kapitein Houtje"
	if graaft <= 0.0:
		return
	if not _vrij():                             # opgepakt of omver gereden
		graaft = 0.0
		return
	graaft -= dt
	if graaft <= 0.0:
		_geschept()


func _kuil(p: Vector2, hoe_diep: int) -> void:
	for k: Array in kuilen:
		if (k[0] as Vector2).distance_to(p) < 1.5:
			k[2] = maxi(k[2], hoe_diep)
			return
	kuilen.append([p, _spel.terrein.hoogte(p), hoe_diep])
	if kuilen.size() > 12:
		kuilen.pop_front()


func _geschept() -> void:
	var s := _spel.speler
	_spel.geluid.emit("plof", s.pos, 0.7)
	if not _raak:
		_kuil(s.pos + Vector2.from_angle(s.hoek) * 1.1, 1)
		_spel.melding.emit(["Niks. Alleen een boze worm", "Een steen. Hij leek even op goud", "Een mol steekt zijn tong uit", "Iemands oude sok. Snel weer dichtgooien"][_rng.randi() % 4], true)
		return
	diep += 1
	_kuil(kruis, diep)
	match diep:
		1: _spel.melding.emit("Een oude schoen! Maat 46. Hij ruikt nog. Dieper!", true)
		2: _spel.melding.emit("Een briefje: \"Ha ha, bijna! Groetjes, Zwartneus.\" Nog dieper!", true)
		_: _schat()


func _schat() -> void:
	fase = Fase.KLAAR
	keer += 1
	_spel.geluid.emit("kluis", _spel.speler.pos, 0.9)
	_spel.geluid.emit("juich", _spel.speler.pos, 0.6)
	if keer == 1:
		_spel.missies.uitslag.emit("DE SCHAT VAN ZWARTNEUS!", "Een kist vol goud, en een papegaai die nooit zijn mond houdt", true)
		_spel.verdien(PRIJS, "uit de schatkist")
		_spel.meubels.dozen.append("papegaai")
		_spel.melding.emit("Papegaai Lorre zit in een doos voor in je huis. Hij moppert")
	else:
		_spel.missies.uitslag.emit("WEER EEN SCHAT!", "Dat is nummer %d. Zwartneus was erg slordig" % keer, true)
		_spel.verdien(PRIJS_WEER, "uit de schatkist")
