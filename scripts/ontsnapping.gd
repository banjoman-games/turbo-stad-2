class_name Ontsnapping
extends RefCounted
## De ontsnapping (Spel.ontsnapping): de Klunsbende is uit De Kromme Tralie gebroken en verstopt zich vermomd in de havenstad.
## Jij vliegt de politieheli en zoekt ze met het zoeklicht. Daarna springt de hond eruit: die rent altijd naar je lichtvlek.
## Begint bij Cipier Sloot, op het veldje bij de gevangenispoort. Tekenen: ontsnapping_3d.gd / ontsnapping_2d.gd.

enum Fase {NIETS, IN, ZOEK, FEEST, UIT}
enum Staat {VERMOMD, RENT, GEBETEN, GEPAKT, WEG}
enum Hond {HELI, VALT, LOS, BIJT}

const PAD := Gevangenis.MIDDEN + Vector2(20, 32)      ## hier staat de politieheli
const STRAAL := 5.5                         ## van de lichtvlek (m)
const TE_HOOG := 45.0                       ## hoger dan dit is het licht te zwak
const TIJD := 240.0                         ## dan vaart de boot van de bende weg (s)
const ONTMASKER := 2.2                      ## zo lang moet het licht op een vermomming schijnen (s)
const KWIJT := 12.0                         ## zo lang uit het licht: hij vermomt zich opnieuw (s)
const HOND_REN := 9.5
const BIJT := 2.6
const DOEK := 1.4                           ## zo lang duurt het zwarte beeld (s)
const PRIJS := 7500
const PRIJS_WEER := 3000
const NEP := 6                              ## zoveel echte dozen, struiken en kliko's
const DINGEN := ["doos", "struik", "kliko"]
const SMOES := {"doos": ["Ik ben een doos.", "Breekbaar! Niet schijnen!", "Deze kant boven."], "struik": ["Ritsel ritsel.", "Ik ben een struik. Echt.", "Even water geven?"],
	"kliko": ["Maandag word ik geleegd.", "Hier zit alleen afval. En ik.", "Piep piep. Ik rij achteruit."]}
const ECHT := {"doos": "Gewoon een doos. Sorry, doos.", "struik": "Dat is een echte struik. Hij knippert niet eens.", "kliko": "Gewoon een kliko. Wel een stinkerd."}
const REN := ["Niet schijnen!", "Ik zie niks meer!", "Wie deed het licht aan?", "Mijn goede kant graag!", "BONK! Wegwezen!"]
const AU := ["AU! MIJN BROEK!", "Haal hem eraf!", "Brave hond! BRAVE HOND!", "Niet mijn goede broek!"]
const PRAAT := ["Ik was mijn sleutels kwijt. Nu ook mijn boeven.", "Ze groeven een tunnel. Met een lepel!", "Snuf kan parachutespringen. Echt waar.", "Zoek naar dozen met voeten."]

class Bandiet:
	var nr := 0
	var v: Voetganger
	var staat := Staat.VERMOMD
	var ding := "doos"
	var meter := 0.0                        ## 0..1: bijna ontmaskerd
	var licht := false                      ## hij staat nu in het licht
	var donker := 0.0                       ## zo lang al niet (s)
	var tijd := 0.0
	var roep := 0.0
	var gok := Vector2.ZERO                 ## zo ver zit de cirkel op de kaart ernaast

class Nep:
	var pos := Vector2.ZERO
	var hoogte := 0.0
	var hoek := 0.0
	var ding := "doos"
	var meter := 0.0
	var gezien := false

var fase := Fase.NIETS
var baas: Baas
var heli := Auto.new(Auto.Soort.HELI, Color(0.12, 0.2, 0.5))
var licht := PAD                            ## midden van de lichtvlek
var bende: Array[Bandiet] = []
var nep: Array[Nep] = []
var hond: Dieren.Dier                       ## of null: hij zit in de heli
var hond_staat := Hond.HELI
var hond_tijd := 0.0
var klok := 0.0
var donker := 0.0
var keer := 0
var record := 0.0                           ## snelste tijd (s), 0 = nog nooit
var _eigen := false                         ## je eigen hond springt
var _prooi: Bandiet
var _omweg := 0.0
var _kant := 1.0
var _ijk := Vector2.INF
var _vorige: Auto
var _tijd := 0.0
var _teller := 0
var _gewaarschuwd := false
var _spel: Spel
var _rng := RandomNumberGenerator.new()


func _init(spel: Spel) -> void:
	_spel = spel
	_rng.seed = 103
	baas = Baas.new(spel, PAD, Color(0.25, 0.35, 0.45), PRAAT, [PAD, PI])
	heli.van_speler = true                    # lenen, niet stelen
	_zet_heli()


func bewaar() -> Dictionary:
	return {"keer": keer, "record": record}


func begin(d: Dictionary) -> void:
	_geef_terug()
	_wis()
	keer = int(d.get("keer", 0))
	record = float(d.get("record", 0.0))


# ---------------------------------------------------------------- wat andere bestanden vragen

func bezig() -> bool:
	return fase != Fase.NIETS


func in_heli() -> bool:
	return bezig() and not _spel.te_voet and _spel.auto == heli


func schijnt() -> bool:
	return fase == Fase.ZOEK and in_heli() or fase == Fase.FEEST and in_heli()


func is_van(v: Voetganger) -> bool:
	return bende.any(func(b): return b.v == v)


## Beweegt dit bestand het huisdier? Dan slaat Huisdier even over.
func stuurt() -> bool:
	return _eigen and hond != null


## De auto van de speler voor de opslag: niet de geleende heli.
func eigen_auto() -> Auto:
	return _vorige if _vorige and _spel.auto == heli else null


func veilig() -> Vector3:
	return Vector3(baas.sta.x, baas.sta.y, _spel.terrein.hoogte(baas.sta))


func hond_naam() -> String:
	return _spel.huisdier.naam() if _heeft_hond() else "Snuf"


## Wat hij op de hondenschool leerde (0..3 botjes per les).
func _geleerd(les: int) -> int:
	return _spel.hondenles.botjes(_spel.huisdier.mee if _heeft_hond() else "snuf", les)


func _heeft_hond() -> bool:
	var h := _spel.huisdier
	return h.mee != "" and Huisdier.DIEREN[h.mee][0] == Dieren.Soort.HOND


func over() -> int:
	return bende.filter(func(b): return b.staat < Staat.GEPAKT).size()


func nog() -> float:
	return TIJD - 20.0 * mini(keer, 4) - klok


## De bandiet die nu in het licht staat, of null.
func _in_licht() -> Bandiet:
	for b in bende:
		if b.licht and b.staat < Staat.GEPAKT:
			return b
	return null


func _hoog() -> float:
	return heli.hoogte - maxf(0.0, _spel.terrein.hoogte(heli.pos))


# ---------------------------------------------------------------- knoppen

## De E-knop.
func doe() -> bool:
	if fase == Fase.ZOEK and in_heli() and heli.in_lucht:
		_spel.melding.emit("Niet springen! Dat doet %s wel (G)" % hond_naam(), true)
		return true
	if fase == Fase.ZOEK:
		return false                               # geland: gewoon in- en uitstappen
	if fase != Fase.NIETS:
		return true
	if not baas.naast():
		return false
	if _spel.politie.sterren() > 0:
		_spel.melding.emit("Cipier Sloot: \"Jij wordt zelf gezocht! Wil je een cel met uitzicht?\"")
	elif _spel.optocht.bezig() or _spel.optreden.bezig() or _spel.treinroof.bezig():
		_spel.melding.emit("Cipier Sloot: \"Maak eerst af waar je mee bezig bent!\"")
	else:
		fase = Fase.IN
		_tijd = 0.0
	return true


## De G-knop: de hond springt uit de heli.
func knop() -> void:
	if fase != Fase.ZOEK or not in_heli():
		return
	if hond_staat == Hond.VALT or hond_staat == Hond.BIJT:
		return
	if hond_staat == Hond.LOS and hond.pos.distance_to(licht) < 25.0:
		_spel.melding.emit("%s is al beneden. Hij volgt je licht!" % hond_naam(), true)
		return
	if _hoog() < 7.0:
		_spel.melding.emit("Te laag voor een parachute!", true)
		return
	_hond_terug()
	_eigen = _heeft_hond() and _spel.huisdier.dier != null
	if _eigen:
		hond = _spel.huisdier.dier
		_spel.huisdier.kracht.stop()
	else:
		hond = Dieren.Dier.new()
		hond.soort = Dieren.Soort.HOND
		hond.maat = 1.1
		hond.kleur = Color(0.45, 0.28, 0.13)
		hond.vast = true
		hond.blok = true
		_spel.dieren.lijst.append(hond)
	hond.mee = false
	hond.kantel = 0.0
	hond.rol = 0.0
	hond.staat = Dieren.Staat.LOOP
	hond.pos = heli.pos
	hond.hoogte = heli.hoogte - 0.8
	hond.hoek = heli.hoek
	hond.vz = 0.0
	hond_staat = Hond.VALT
	hond_tijd = 0.0
	_spel.geluid.emit("woef", heli.pos, 0.9)
	_spel.geluid.emit("zoef", heli.pos, 0.6)
	_spel.melding.emit("%s springt! Hij rent naar je licht" % hond_naam(), true)


func hint() -> String:
	if fase == Fase.FEEST:
		return "Hoera!"
	if fase != Fase.ZOEK:
		return ""
	if not in_heli():
		return "" if _spel.te_voet else "%d km/u" % roundi(_spel.auto.km_u())
	var h := _hoog()
	if h > TE_HOOG:
		return "%d m: te hoog voor het licht!   Shift = omlaag" % roundi(h)
	var b := _in_licht()
	if b and b.staat == Staat.VERMOMD:
		return "Is dat een %s met voeten? Hou het licht erop!" % b.ding
	if b and b.staat == Staat.RENT:
		return "G = hond eruit!" if hond_staat == Hond.HELI or hond_staat == Hond.LOS and hond.pos.distance_to(licht) > 25.0 else "Hou het licht erop: %s komt eraan!" % hond_naam()
	if hond_staat == Hond.BIJT:
		return "HAP!"
	return "%d m hoog   spatie = omhoog   Shift = omlaag   G = hond" % roundi(h)


# ---------------------------------------------------------------- begin en eind

func _zet_heli() -> void:
	heli.pos = PAD
	heli.hoek = -PI * 0.5
	heli.hoogte = _spel.terrein.hoogte(PAD) + 0.1
	heli.in_lucht = false
	heli.snelheid = 0.0
	heli.zijslip = 0.0
	heli.vz = 0.0
	heli.schade = 0.0
	heli.wrak = false
	heli.onbemand = false
	heli.glij = Vector2.ZERO
	heli.glij_draai = 0.0
	if _spel.wagenpark.is_van_ons(heli):
		_spel.wagenpark.verplaatst(heli)
	else:
		_spel.wagenpark.voeg_toe(heli)


func _wis() -> void:
	_hond_terug()
	bende.clear()
	nep.clear()
	fase = Fase.NIETS
	donker = 0.0


func _geef_terug() -> void:
	if _vorige and _spel.auto == heli:
		if not _spel.wagenpark.is_van_ons(_vorige):
			_spel.wagenpark.voeg_toe(_vorige)
		_spel.auto = _vorige
		_spel._laatste_land = _vorige.pos
		_spel._laatste_hoogte = _vorige.hoogte
	_vorige = null
	_spel._glijders.erase(heli)
	_spel.knal.lonten.erase(heli)
	_zet_heli()


## Stoppen mag altijd. Zit de speler nog in de heli, dan staat hij weer bij Cipier Sloot.
func stop() -> void:
	var erin := in_heli()
	_wis()
	_geef_terug()
	if erin:
		_spel.zet_neer(baas.sta + Vector2(1.6, 0), PI)


## Achter het zwarte beeld: het is nacht, jij hangt boven de gevangenis en de bende is verstopt.
func _zet_op() -> void:
	_vorige = _spel.auto
	_zet_heli()
	_spel._stap_in(heli)
	heli.in_lucht = true
	heli.hoogte += 22.0
	heli.hoek = (Terrein.HAVENSTAD - PAD).angle()
	licht = PAD
	var uur := _spel.klimaat.uur
	if uur > 5.0 and uur < 22.0:
		_spel.klimaat.uur = 22.0
	_spel.klimaat.zet_weer(0)
	klok = 0.0
	_gewaarschuwd = false
	_maak_bende()


func _plek(vanaf: float, tot: float, los: float, bezet: Array[Vector2]) -> int:
	var vg := _spel.voetgangers
	for i in 400:
		var k := _rng.randi() % vg._punten.size()
		var p: Vector2 = vg._punten[k]
		var d := p.distance_to(PAD)
		if d < vanaf or d > tot or p.distance_to(Terrein.HAVENSTAD) > 215.0 or _spel.terrein.hoogte(p) < 0.5:
			continue
		if bezet.all(func(q): return q.distance_to(p) > los):
			bezet.append(p)
			return k
	return -1


func _maak_bende() -> void:
	var vg := _spel.voetgangers
	var bezet: Array[Vector2] = []
	var dingen := DINGEN.duplicate()
	for i in range(2, 0, -1):                      # schudden
		var j := _rng.randi() % (i + 1)
		var x: String = dingen[i]
		dingen[i] = dingen[j]
		dingen[j] = x
	for i in Treinroof.BENDE.size():
		var k := _plek(90.0 + 30.0 * i, 400.0, 75.0, bezet)
		if k < 0:
			k = _plek(40.0, 500.0, 15.0, bezet)
		var g: Dictionary = Treinroof.BENDE[i]
		var b := Bandiet.new()
		b.nr = i
		b.ding = dingen[i]
		b.gok = Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(5.0, 28.0) * (1.0 - 0.25 * _geleerd(Hondenles.Les.SPEUREN))
		var v := Voetganger.new(_rng)
		v.naam = g.naam
		v.haar = g.haar
		v.kapsel = g.kapsel
		v.vorm = g.vorm
		v.extra = "masker"
		v.boevenpak = true
		v.shirt = Color(0.95, 0.5, 0.12)
		v.broek = v.shirt
		v.heeft_paraplu = false
		v.weg = vg._punt_weg[k]
		v.punt = vg._punt_nr[k]
		v.kant = 1.0 if _rng.randf() < 0.5 else -1.0
		v.pos = vg._stoep(v)
		v.hoogte = _spel.terrein.hoogte(v.pos)
		v.pos += _spel._duw_speler(v.pos, v.hoogte)
		v.grond = v.hoogte
		v.staat = Voetganger.Staat.BOEF
		b.v = v
		bende.append(b)
	for i in NEP:
		var k := _plek(40.0, 420.0, 26.0, bezet)
		if k < 0:
			continue
		var n := Nep.new()
		var w := _spel.wegen.wegen[vg._punt_weg[k]]
		var q: int = vg._punt_nr[k]
		var voor := (w.punten[mini(q + 1, w.punten.size() - 1)] - w.punten[maxi(q - 1, 0)]).normalized()
		n.pos = w.punten[q] + voor.orthogonal() * (w.breedte * 0.5 + 2.6) * (1.0 if _rng.randf() < 0.5 else -1.0)
		n.hoogte = _spel.terrein.hoogte(n.pos)
		n.hoek = voor.angle()
		n.ding = DINGEN[i % 3]
		if _spel._duw_speler(n.pos, n.hoogte) == Vector2.ZERO:
			nep.append(n)


func _gewonnen() -> void:
	fase = Fase.FEEST
	_tijd = 0.0
	keer += 1
	var beter := record == 0.0 or klok < record
	if beter:
		record = klok
	_spel.geluid.emit("fanfare", _spel.speler_pos(), 0.8)
	_spel.missies.uitslag.emit("ALLE BOEVEN TERUG!", "%s is de held van de nacht. Tijd: %s%s" % [hond_naam(), Treinroof._mmss(klok), "   Nieuw record!" if beter and keer > 1 else ""], true)
	_spel.verdien(PRIJS if keer == 1 else PRIJS_WEER, "van Cipier Sloot")
	if keer == 1:
		_spel.meubels.dozen.append("snuf")
		_spel.melding.emit("Je krijgt een PLUCHEN SNUF! Hij zit in een doos voor in je huis")


func _verloren(titel: String, tekst_: String) -> void:
	fase = Fase.UIT
	_tijd = -1.6                                   # eerst even kijken, dan zwart
	_spel.geluid.emit("toet", _spel.speler_pos(), 0.8)
	_spel.missies.uitslag.emit(titel, tekst_, false)


# ---------------------------------------------------------------- elke tik

func tik(dt: float) -> void:
	baas.tik(dt, false)
	_teller += 1
	if fase == Fase.NIETS:
		if _teller % 120 == 0 and heli.pos.distance_to(PAD) > 0.5 and _spel.speler_pos().distance_to(heli.pos) > 60.0:
			_zet_heli()                            # iemand reed ertegenaan
		return
	_tijd += dt
	if _spel.missies.actief or _spel.gevangenis.zit:
		stop()
		return
	match fase:
		Fase.IN:
			donker = clampf(minf(_tijd * 2.8, (DOEK - _tijd) * 2.8), 0.0, 1.0)
			if _tijd < DOEK * 0.5 and (not _spel.te_voet or _spel.reist()):
				_wis()
				return
			if _tijd > DOEK * 0.5 and bende.is_empty():
				_zet_op()
			if _tijd >= DOEK:
				donker = 0.0
				fase = Fase.ZOEK
				_spel.geluid.emit("brandbel", Gevangenis.MIDDEN, 1.0)
				_spel.melding.emit("De Klunsbende is ontsnapt! Zoek ze met je licht, vlieg laag", true)
				_spel.melding.emit("Ze zijn VERMOMD: let op dozen, struiken en kliko's met voeten!")
				_spel.melding.emit("Je licht schijnt waar je kijkt. G = hond")
			return
		Fase.ZOEK:
			klok += dt
			if heli.is_kapot():
				_verloren("HELI KAPOT!", "Cipier Sloot: \"Die moest morgen nog naar de wasstraat.\"")
			elif nog() <= 0.0:
				_verloren("ONTSNAPT!", "De bende vaart weg in een bootje. Ze roeien wel de verkeerde kant op")
			elif _spel.te_voet and _spel.speler.pos.distance_to(heli.pos) > 90.0 or not _spel.te_voet and _spel.auto != heli:
				_spel.melding.emit("Je bent te ver van de heli. De zoektocht is gestopt", true)
				stop()
				return
			elif nog() < 60.0 and not _gewaarschuwd:
				_gewaarschuwd = true
				_spel.melding.emit("Nog een minuut! De bende heeft al een bootje gevonden", true)
		Fase.FEEST:
			if _tijd > 6.0:
				fase = Fase.UIT
				_tijd = 0.0
		Fase.UIT:
			donker = clampf(minf(_tijd * 2.8, (DOEK - _tijd) * 2.8), 0.0, 1.0)
			if _tijd > DOEK * 0.5 and not bende.is_empty():
				var d := _tijd
				if _spel.auto != heli:             # hij stond ernaast
					_vorige = null
				_wis()
				_geef_terug()
				_spel.zet_neer(baas.sta + Vector2(1.6, 0), PI)
				fase = Fase.UIT
				_tijd = d
				donker = 1.0
			if _tijd >= DOEK:
				donker = 0.0
				fase = Fase.NIETS
			if bende.is_empty():
				return
	_tik_licht(dt)
	for b in bende:
		_tik_bandiet(b, dt)
	_tik_nep(dt)
	_tik_hond(dt)
	if fase == Fase.ZOEK and bende.all(func(b): return b.staat >= Staat.GEPAKT):
		_gewonnen()


## De lichtvlek ligt voor de heli, in de richting waarin jij kijkt. Vlak bij een boef blijft hij een beetje plakken.
func _tik_licht(dt: float) -> void:
	if not in_heli():
		return
	var h := clampf(_hoog(), 0.0, 60.0)
	var doel := heli.pos + Vector2.from_angle(heli.hoek + _spel.kijk) * (4.0 + h * 1.1)
	var dicht: Bandiet = null
	var d := 8.0
	for b in bende:
		if b.staat < Staat.GEPAKT and b.v.pos.distance_to(doel) < d:
			d = b.v.pos.distance_to(doel)
			dicht = b
	if dicht:
		doel = doel.lerp(dicht.v.pos, 0.65)
	licht = doel if licht.distance_to(doel) > 60.0 else licht.lerp(doel, minf(1.0, dt * 8.0))


func _verlicht(p: Vector2, h: float) -> bool:
	return in_heli() and _hoog() <= TE_HOOG and p.distance_squared_to(licht) < STRAAL * STRAAL and absf(h - _spel.terrein.hoogte(p)) < 4.0


func _tik_bandiet(b: Bandiet, dt: float) -> void:
	if b.staat == Staat.WEG:
		return
	var v := b.v
	b.tijd += dt
	b.roep -= dt
	b.licht = _verlicht(v.pos, v.hoogte)
	b.donker = 0.0 if b.licht else b.donker + dt
	var kennis := _spel.te_voet and v.pos.distance_to(_spel.speler.pos) < 1.6        # jij staat er zelf voor
	match b.staat:
		Staat.VERMOMD:
			var snuffelt := hond_staat == Hond.LOS and hond.pos.distance_to(v.pos) < 2.2
			if b.licht or snuffelt or kennis:
				b.meter += dt / ONTMASKER * (2.5 if snuffelt or kennis else 1.0)
				if b.roep <= 0.0:
					b.roep = 2.6
					v.zeg(SMOES[b.ding][_rng.randi() % SMOES[b.ding].size()])
			else:
				b.meter = maxf(0.0, b.meter - dt * 0.12)
			if b.meter >= 1.0:
				b.staat = Staat.RENT
				b.tijd = 0.0
				b.donker = 0.0
				b.roep = 1.5
				v.zeg("Betrapt!")
				_spel.geluid.emit("plof", v.pos, 0.9)
				_spel.melding.emit("Dat is geen %s, dat is %s! Hou het licht erop" % [b.ding, v.naam], true)
		Staat.RENT:
			if b.roep <= 0.0:
				b.roep = 3.5
				v.zeg(REN[_rng.randi() % REN.size()])
			if b.donker > KWIJT:                   # uit het zicht: een nieuwe vermomming
				b.staat = Staat.VERMOMD
				b.meter = 0.0
				b.ding = DINGEN[(DINGEN.find(b.ding) + 1) % 3]
				b.gok = Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(5.0, 25.0) * (1.0 - 0.25 * _geleerd(Hondenles.Les.SPEUREN))
				_spel.melding.emit("%s is weer ergens in gekropen!" % v.naam, true)
			elif kennis:
				_pak(b)
		Staat.GEBETEN:
			if b.roep <= 0.0:
				b.roep = 1.6
				v.zeg(AU[_rng.randi() % AU.size()])
		Staat.GEPAKT:
			if b.tijd > 5.0:
				b.staat = Staat.WEG
				_spel.geluid.emit("deur", v.pos, 0.7)
	v.bukt = b.staat == Staat.VERMOMD and (b.licht or b.meter > 0.25)
	v.geboeid = b.staat == Staat.GEPAKT
	_spel.voetgangers._tik_een(v, dt, (_teller + b.nr) % 2 == 0)


func _pak(b: Bandiet) -> void:
	b.staat = Staat.GEPAKT
	b.tijd = 0.0
	b.v.broek = Color(0.95, 0.95, 0.95)            # dit was zijn broek
	b.v.zeg("Goed dan. Wat eten we vanavond?")
	_spel.geluid.emit("krak", b.v.pos, 1.0)
	_spel.geluid.emit("gepakt", _spel.speler_pos(), 0.6)
	if over() > 0:
		_spel.melding.emit("%s is gepakt! Nog %d te gaan" % [b.v.naam, over()], true)


## Vanuit Voetgangers: lopen of rennen over de stoep.
func ren(v: Voetganger, dt: float) -> void:
	var b: Bandiet = null
	for x in bende:
		if x.v == v:
			b = x
	if b == null or b.staat >= Staat.GEPAKT or v.bukt:
		v.tik_richting(dt, Vector2.ZERO, false)
		return
	if b.staat == Staat.GEBETEN:                   # rondjes met een hond aan je broek
		v.vlucht = v.vlucht.rotated((2.6 + sin(b.tijd * 5.0) * 2.0) * dt)
		v.ren_snelheid = 3.5
		v.tik_richting(dt, v.vlucht, true)
		return
	v.ren_snelheid = 1.5 if b.staat == Staat.VERMOMD else 5.4 + 0.2 * mini(keer, 4)
	var vg := _spel.voetgangers
	var doel := vg._stoep(v)
	if v.pos.distance_squared_to(doel) < 3.0:
		vg._volgend_punt(v)
		v.licht = -1
		doel = vg._stoep(v)
	if doel.distance_to(Terrein.HAVENSTAD) > 235.0 and v.pos.distance_to(Terrein.HAVENSTAD) < doel.distance_to(Terrein.HAVENSTAD):
		v.richting = -v.richting                   # niet de stad uit
		vg._volgend_punt(v)
		doel = vg._stoep(v)
	vg._ren_achter(v, doel - v.pos, dt)


func _tik_nep(dt: float) -> void:
	for n in nep:
		if n.gezien or not _verlicht(n.pos, n.hoogte):
			continue
		n.meter += dt / 1.6
		if n.meter >= 1.0:
			n.gezien = true
			_spel.geluid.emit("boing", n.pos, 0.5)
			_spel.melding.emit(ECHT[n.ding], true)


# ---------------------------------------------------------------- de hond

func _hond_terug() -> void:
	if hond:
		hond.kantel = 0.0
		if not _eigen:
			_spel.dieren.lijst.erase(hond)
	if _prooi and _prooi.staat == Staat.GEBETEN:
		_prooi.staat = Staat.RENT
	_prooi = null
	hond = null
	_eigen = false
	hond_staat = Hond.HELI


func _tik_hond(dt: float) -> void:
	if hond == null:
		return
	if _eigen and _spel.huisdier.dier != hond:     # Huisdier is opnieuw begonnen
		hond = null
		_hond_terug()
		return
	if not _spel.dieren.lijst.has(hond):
		_spel.dieren.lijst.append(hond)
	hond_tijd += dt
	hond.staat = Dieren.Staat.LOOP
	match hond_staat:
		Hond.VALT:
			var naar := licht - hond.pos
			hond.pos += naar.limit_length((11.0 + 3.0 * _geleerd(Hondenles.Les.CHUTE)) * dt)
			hond.hoek = rotate_toward(hond.hoek, naar.angle(), dt * 2.0) if naar.length() > 1.0 else hond.hoek
			hond.grond = maxf(0.0, _spel.grond_onder(hond.pos, hond.hoogte))
			hond.hoogte = maxf(hond.grond, hond.hoogte - (7.5 + 2.0 * _geleerd(Hondenles.Les.CHUTE)) * dt)
			hond.stap += dt * 3.0                  # hij rent alvast
			hond.snelheid = 3.0
			if hond.hoogte <= hond.grond:
				hond_staat = Hond.LOS
				hond_tijd = 0.0
				hond.vz = 0.0
				_spel.geluid.emit("woef", hond.pos, 1.0)
		Hond.LOS:
			_hond_rent(dt)
		Hond.BIJT:
			var v := _prooi.v
			hond.pos = v.pos - v.vooruit() * (0.25 + 0.42 * hond.maat)
			hond.hoek = v.hoek + sin(hond_tijd * 22.0) * 0.25
			hond.hoogte = v.hoogte + 0.22 / hond.maat
			hond.grond = v.grond
			hond.kantel = 0.35
			hond.stap += dt * 9.0
			hond.snelheid = 4.0
			if hond_tijd > BIJT:
				_pak(_prooi)
				_prooi = null
				hond.kantel = 0.0
				hond_staat = Hond.LOS
				_spel.geluid.emit("woef", hond.pos, 0.9)


func _hond_rent(dt: float) -> void:
	var naar := licht
	var jaagt := false
	for b in bende:                                # ziet hij een boef in het licht, dan gaat hij erop af
		if b.staat == Staat.RENT and (b.licht or hond.pos.distance_to(b.v.pos) < 7.0):
			naar = b.v.pos
			jaagt = true
			if hond.pos.distance_to(b.v.pos) < 1.2 and absf(hond.hoogte - b.v.hoogte) < 1.3:
				b.staat = Staat.GEBETEN
				b.tijd = 0.0
				b.roep = 0.0
				b.v.vlucht = b.v.vooruit()
				_prooi = b
				hond_staat = Hond.BIJT
				hond_tijd = 0.0
				_spel.geluid.emit("krak", b.v.pos, 0.8)
				_spel.melding.emit("HAP! %s heeft %s bij de broek!" % [hond_naam(), b.v.naam], true)
				return
			break
	if not jaagt:                                  # goed leren speuren? Dan ruikt hij ze zelf
		var ruikt := 14.0 * _geleerd(Hondenles.Les.SPEUREN)
		for b in bende:
			if b.staat < Staat.GEBETEN and hond.pos.distance_to(b.v.pos) < ruikt:
				ruikt = hond.pos.distance_to(b.v.pos)
				naar = b.v.pos
	var snel := HOND_REN + 0.8 * _geleerd(Hondenles.Les.BAAN)
	var weg := naar - hond.pos
	if weg.length() < 1.5 and not jaagt:                         # bij het licht: staan en snuffelen
		hond.snelheid = 0.0
		hond.hoek += sin(hond_tijd * 3.0) * dt
	else:
		if _teller % 30 == 0:
			if _ijk.distance_to(hond.pos) < 1.2:   # hij zit ergens achter
				if _omweg > 0.0:
					_kant = -_kant
				_omweg = 0.9
			_ijk = hond.pos
		_omweg -= dt
		var kant := weg.normalized()
		if _omweg > 0.0:
			kant = (kant.orthogonal() * _kant + kant * 0.2).normalized()
		hond.hoek = rotate_toward(hond.hoek, kant.angle(), dt * 14.0)
		hond.snelheid = snel
		hond.pos += Vector2.from_angle(hond.hoek) * snel * dt
		hond.stap += snel * dt
	if _teller % 2 == 0:
		hond.pos += _spel._duw_speler(hond.pos, hond.hoogte)
		hond.grond = maxf(_spel.grond_onder(hond.pos, hond.hoogte), -0.28)
	_spel.huisdier._zak(hond, dt)


# ---------------------------------------------------------------- in beeld

func tekst() -> String:
	if fase == Fase.FEEST:
		return "De Klunsbende zit weer vast"
	if fase != Fase.ZOEK:
		return ""
	var dicht := INF
	for b in bende:
		if b.staat < Staat.GEPAKT:
			dicht = minf(dicht, (b.v.pos + (b.gok if b.staat == Staat.VERMOMD else Vector2.ZERO)).distance_to(heli.pos))
	return "Nog %d ontsnapt   dichtste spoor: %s   nog %s" % [over(), "%d m" % (roundi(dicht / 10.0) * 10) if dicht < INF else "-", Treinroof._mmss(maxf(0.0, nog()))]


## Cirkels voor de kaart: [plek, straal]. Straal 0 = precies hier.
func sporen() -> Array:
	var uit := []
	if fase == Fase.ZOEK:
		for b in bende:
			if b.staat == Staat.VERMOMD:
				uit.append([b.v.pos + b.gok, 36.0 - 7.0 * _geleerd(Hondenles.Les.SPEUREN)])
			elif b.staat < Staat.GEPAKT:
				uit.append([b.v.pos, 0.0])
	return uit


func balk() -> Array:
	if fase != Fase.ZOEK:
		return []
	var b := _in_licht()
	if b and b.staat == Staat.VERMOMD:
		return [minf(b.meter, 1.0), Color(1.0, 0.9, 0.4), "Betrapt"]
	return [clampf(nog() / TIJD, 0.0, 1.0), Color(0.4, 0.7, 1.0), "Tijd"]
