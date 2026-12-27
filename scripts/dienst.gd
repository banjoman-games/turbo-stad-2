class_name Dienst
extends RefCounted
## Zelf brandweer spelen: in de kazerne slapen, wakker worden van de bel, langs de paal naar beneden, meerijden en meeblussen.
## De rit en de mannen zelf zijn van Ploeg en Hulpdiensten; hier staat alleen wat de speler doet.
## In de wagen is de speler passagier: `Spel.meerit` (te_voet blijft true, net als in de bus).

enum Staat {NIETS, SLAAP, BEL, RIT, BLUS, KLAAR, TERUG}

const WACHT := 45.0                  ## zo lang wacht de wagen op je (s)
const SNEL := 25.0                   ## binnen deze tijd in de wagen = bonus
const LOON := 7500
const BONUS := 2500
const VUREN := 4                     ## een voor de ploeg, de rest voor jou
const STRAAL_VER := 10.0             ## zo ver komt jouw waterstraal (m)
const MIK := 0.6                     ## zo goed moet je ernaar kijken (rad)
const SLANG := 35.0                  ## verder van de wagen komt de slang niet
const PER_VUUR := 3.0                ## s spuiten
const OPLAAIEN := 0.04               ## spuit je niet, dan groeit het vuur weer (per s)
const OPGEVEN := 150.0

var staat := Staat.NIETS
var record := 0                      ## zoveel branden heb je al meegeblust (bewaard, voor het scorebord)
var vuren: Array[Noodklus.Vuur] = []
var inzet: Hulpdiensten.Inzet
var straal := []                     ## [van, naar] zolang jij spuit, net als Hulpdiensten.water
var _tijd := 0.0
var _wakker := false
var _snel := false
var _verteld := false
var _te_ver := false
var _spel: Spel
var _rng := RandomNumberGenerator.new()


func _init(spel: Spel) -> void:
	_spel = spel
	_rng.seed = 49


func opnieuw() -> void:
	staat = Staat.NIETS
	vuren.clear()
	inzet = null
	straal = []
	_spel.meerit = null
	_spel.speler.slaapt = false


func bezig() -> bool:
	return staat != Staat.NIETS


## De speler draagt een helm.
func helm() -> bool:
	return staat > Staat.SLAAP and not _spel.reist() and _spel.binnen.kamer == null


# ---------------------------------------------------------------- E

func bij_bed() -> bool:
	var s := _spel.speler
	return staat == Staat.NIETS and _spel.te_voet and not _spel.reist() and not s.in_lucht and Kazerne.boven(s.pos, s.hoogte) \
			and Kazerne.eigen(s.pos).distance_to(Vector2(Kazerne.BEDDEN[Kazerne.MIJN_BED], -8.2)) < 1.3


func bij_wagen() -> bool:
	var a := _spel.hulp.ploeg.wagen
	if staat < Staat.BEL or a == null or not _spel.te_voet or _spel.reist() or _spel.speler.in_lucht or absf(a.snelheid) > 1.0:
		return false
	return absf(a.hoogte - _spel.speler.hoogte) < 1.5 and Spel._van_auto_af(a, _spel.speler.pos).length() < 2.5


## True = E was voor ons.
func doe() -> bool:
	if _spel.meerit:
		if absf(_spel.meerit.snelheid) > 1.0:
			_spel.melding.emit("Eerst stoppen!")
		else:
			_spel.zet_naast(_spel.meerit)
		return true
	if bij_bed():
		_ga_slapen()
		return true
	if not bij_wagen():
		return false
	if staat == Staat.BLUS:
		_spel.melding.emit("Eerst alles blussen! Nog %d te gaan" % vuren.size())
		return true
	if staat == Staat.BEL and _tijd < SNEL:
		_snel = true
		_spel.melding.emit("Razendsnel! In %d seconden in de wagen" % ceili(_tijd))
	var s := _spel.speler
	_spel.meerit = _spel.hulp.ploeg.wagen
	s.snelheid = 0.0
	s.vz = 0.0
	_spel.geluid.emit("deur", s.pos, 0.7)
	return true


func _ga_slapen() -> void:
	var h := _spel.hulp
	if _spel.politie.sterren() > 0:
		_spel.melding.emit("Slapen? Met de politie achter je aan?")
	elif _spel.missies.actief:
		_spel.melding.emit("Maak eerst je missie af")
	elif h.ploeg.staat != Ploeg.Staat.BINNEN or not h.ploeg._wagen_staat_er() or h.inzetten.any(func(i): return i.soort == Auto.Soort.BRANDWEER):
		_spel.melding.emit("De brandweerwagen is even weg. Probeer het straks nog eens")
	else:
		staat = Staat.SLAAP
		_rng.seed = hash(_spel.speeltijd)              # elke keer een andere brand
		_wakker = false
		_snel = false
		_tijd = 0.0
		var s := _spel.speler
		s.pos = Kazerne.plek(Vector2(Kazerne.BEDDEN[Kazerne.MIJN_BED], -8.4))
		s.hoogte = Kazerne.VLOER + Kazerne.ETAGE + 0.66
		s.hoek = Kazerne.HOEK + PI * 0.5               # hoofd op het kussen
		s.snelheid = 0.0
		s.slaapt = true
		_spel.gepakt_tekst = "Zzzz..."
		_spel.gepakt_tijd = 5.0                        # twee tellen liggen, dan wordt het beeld zwart


# ---------------------------------------------------------------- elke tik (vanuit Hulpdiensten)

func tik(dt: float) -> void:
	straal = []
	_te_ver = false
	if staat == Staat.NIETS:
		if not _verteld and _spel.te_voet and _spel.bediening and Kazerne.binnen(_spel.speler.pos, _spel.speler.hoogte):
			_verteld = true
			_spel.melding.emit("Boven staat een bed voor je klaar: doe een dienst mee met de brandweer!")
		return
	_tijd += dt
	if staat == Staat.SLAAP:
		if not _wakker and not _spel.speler.slaapt:        # van poppetje gewisseld of ergens anders heen
			staat = Staat.NIETS
			return
		if _spel.gepakt_tijd <= 1.0 and not _wakker:
			_word_wakker()
		if _spel.gepakt_tijd <= 0.0:
			_bel()
		return
	var ploeg := _spel.hulp.ploeg
	if _spel.missies.actief or not _spel.te_voet or _spel.politie.sterren() > 0 or (_spel.meerit == null and ploeg.wagen and ploeg.wagen.pos.distance_to(_spel.speler.pos) > 120.0):
		stop("Je dienst zit erop")
		return
	vuren.assign(vuren.filter(func(v): return _spel.hulp.vuren.has(v)))
	match staat:
		Staat.BEL:
			if ploeg.staat == Ploeg.Staat.WEG:
				_zoek_inzet()
				staat = Staat.RIT
			elif ploeg.staat == Ploeg.Staat.BINNEN:
				stop("De wagen is weg! Dan maar weer naar bed")
			elif _tijd > WACHT and _spel.meerit == null:
				stop("Verslapen! De ploeg is zonder jou vertrokken")
		Staat.RIT:
			if inzet == null or not _spel.hulp.inzetten.has(inzet):
				stop("Pech onderweg! De brand is al geblust door een ander")
			elif inzet.klus and absf(inzet.auto.snelheid) < 0.5:
				staat = Staat.BLUS
				_tijd = 0.0
				_spel.melding.emit("We zijn er! Stap uit en help mee blussen")
		Staat.BLUS:
			_blus(dt)
			if vuren.is_empty():
				record += 1
				_spel.verdien(LOON + (BONUS if _snel else 0), "Brand geblust!" + (" Met bonus voor je snelle start" if _snel else ""))
				_klaar()
			elif _tijd > OPGEVEN:
				_doof()
				_spel.melding.emit("Het vuur is vanzelf uitgegaan. Volgende keer meehelpen!")
				_klaar()
		Staat.KLAAR:
			if _spel.meerit:
				staat = Staat.TERUG
			elif _tijd > 25.0 or not _spel.hulp.inzetten.has(inzet):
				stop("De ploeg rijdt naar huis. Tot de volgende brand!")
		Staat.TERUG:
			if _spel.meerit == null:
				stop("Je dienst zit erop")
			elif ploeg.staat == Ploeg.Staat.BINNEN:
				stop("Weer thuis! Er is warme chocomel. Of nog een dienst?")
			elif ploeg.staat == Ploeg.Staat.WEG and not _spel.hulp.inzetten.has(inzet):
				stop("De ploeg moet nog ergens anders heen. Jij mag naar huis")


func _klaar() -> void:
	staat = Staat.KLAAR
	_tijd = 0.0


## Einde van de dienst. Zit je nog in de wagen, dan stap je uit.
func stop(tekst: String) -> void:
	if _spel.meerit:
		_spel.zet_naast(_spel.meerit)
	_spel.speler.slaapt = false
	staat = Staat.NIETS
	_doof()
	inzet = null
	_spel.melding.emit(tekst)


## Onze vuurtjes uit, behalve dat waar de ploeg nog naar op weg is.
func _doof() -> void:
	for v in vuren:
		if not _spel.hulp.ploeg.rukt_uit() and not _spel.hulp.inzetten.any(func(i): return i.vuur == v) or v != vuren[0]:
			_spel.hulp.vuren.erase(v)
	vuren.clear()


func _word_wakker() -> void:
	_wakker = true
	var s := _spel.speler
	s.slaapt = false
	s.pos = Kazerne.plek(Vector2(Kazerne.BEDDEN[Kazerne.MIJN_BED] + 1.5, -9.4))
	s.hoogte = Kazerne.VLOER + Kazerne.ETAGE
	s.hoek = Kazerne.HOEK                        # met je neus naar de paal
	var ploeg := _spel.hulp.ploeg
	if not ploeg._slaaptijd():
		_spel.klimaat.uur = 23.5
	ploeg.mannen.clear()
	ploeg._kom_binnen()                                # iedereen in bed
	vuren.clear()
	for p in _zoek_brand():
		var v := Noodklus.Vuur.new()
		v.pos = p
		v.hoogte = _spel.terrein.bereken(p.x, p.y)
		vuren.append(v)
	_spel.verplaatst.emit()


func _bel() -> void:
	if vuren.is_empty() or not _spel.hulp.ploeg.alarm(vuren[0].pos, vuren[0]):
		vuren.clear()
		stop("Goed geslapen! Het was een rustige nacht")
		return
	_spel.hulp.vuren.append_array(vuren)
	staat = Staat.BEL
	_tijd = 0.0
	_spel.melding.emit("BRAND! Glij langs de paal en spring in de wagen!")


func _zoek_inzet() -> void:
	inzet = null
	for i in _spel.hulp.inzetten:
		if not vuren.is_empty() and i.vuur == vuren[0]:
			inzet = i


## De wagen blijft in de hal staan tot jij erin zit.
func wacht_op_jou() -> bool:
	return staat == Staat.BEL and _spel.meerit == null


## Is dit onze inzet, dan rijdt hij pas terug als alles uit is en jij weer meerijdt (of niet meer komt).
func houdt_vast(i: Hulpdiensten.Inzet) -> bool:
	return i == inzet and (staat == Staat.RIT or staat == Staat.BLUS or staat == Staat.KLAAR)


# ---------------------------------------------------------------- blussen

func _blus(dt: float) -> void:
	var s := _spel.speler
	var beste: Noodklus.Vuur
	if not _spel.reist() and not s.zwemt:
		_te_ver = s.pos.distance_to(inzet.auto.pos) > SLANG
		var hoek := MIK
		for v in vuren:
			var naar := v.pos - s.pos
			var mis := absf(angle_difference(s.hoek, naar.angle()))
			if not _te_ver and naar.length() < STRAAL_VER and mis < hoek:
				hoek = mis
				beste = v
	for v in vuren.duplicate():
		if v != beste:
			if v != inzet.vuur:                        # daar spuit de ploeg al op
				v.kracht = minf(1.0, v.kracht + OPLAAIEN * dt)
			continue
		var hand := s.pos + s.vooruit() * 0.5
		straal = [Vector3(hand.x, s.hoogte + 1.15, hand.y), Vector3(v.pos.x, v.hoogte + 0.4, v.pos.y)]
		v.kracht -= dt / PER_VUUR
		if v.kracht <= 0.0:
			_spel.hulp.vuren.erase(v)
			vuren.erase(v)
			if not vuren.is_empty():
				_spel.melding.emit("Psssj! Nog %d te gaan" % vuren.size())


## Een stapel rommel op de stoep, niet te dicht bij de kazerne en met een goede weg ernaartoe. Leeg = niets gevonden.
func _zoek_brand() -> Array[Vector2]:
	var plekken := _spel.verkeer.plekken
	for poging in 400:
		var p: Vector2 = plekken[_rng.randi() % plekken.size()][2]
		var d := p.distance_to(Kazerne.MIDDEN)
		if d < 80.0 or d > 260.0 or not Terrein.in_stad(p):
			continue
		var q := MissiesNood._stoepen(_spel.missies, [p])[0]
		if not _vrij(q):
			continue
		var uit := _rondom(q)
		if uit.size() < VUREN:
			continue
		var rit := _spel.hulp.ploeg._rit(q)
		if not rit.is_empty() and rit[0] > 90.0 and rit[0] < 480.0:
			return uit
	return []


func _rondom(q: Vector2) -> Array[Vector2]:
	var uit: Array[Vector2] = [q]
	for i in 6 * 14:
		var p := q + Vector2.from_angle(i * TAU / 14.0 + 0.3) * (2.8 + i / 14 * 0.9)
		if uit.all(func(u): return u.distance_to(p) > 2.7) and _vrij(p) and absf(_spel.terrein.bereken(p.x, p.y) - _spel.terrein.bereken(q.x, q.y)) < 1.5:
			uit.append(p)
			if uit.size() == VUREN:
				break
	return uit


func _vrij(p: Vector2) -> bool:
	var h := _spel.terrein.bereken(p.x, p.y)
	return h > 0.5 and _spel.wegen.afstand_tot_weg(p) > 0.6 and _spel.gebouwen.botsing(p, 1.1, h) == Vector2.ZERO \
			and _spel.natuur.botsing(p, 1.0, h) == Vector2.ZERO and _spel.wagenpark.rond(p, 3.2).is_empty()


# ---------------------------------------------------------------- teksten (Hud)

## Bovenin: wat moet je doen?
func tekst() -> String:
	match staat:
		Staat.BEL:
			return "Brandweerdienst: de ploeg is er bijna klaar voor" if _spel.meerit else "Brandweerdienst: spring in de wagen!\nHij vertrekt over %d s" % ceili(maxf(0.0, WACHT - _tijd))
		Staat.RIT:
			return "Brandweerdienst: op weg naar de brand"
		Staat.BLUS:
			return "Brandweerdienst: blus de vuurtjes (nog %d)" % vuren.size()
		Staat.KLAAR:
			return "Brandweerdienst: stap weer in de wagen, of ga lekker lopen"
		Staat.TERUG:
			return "Brandweerdienst: terug naar de kazerne"
	return ""


## Onderin, bij de knop E. "" = niets van ons.
func hint() -> String:
	if _spel.meerit:
		match staat:
			Staat.BLUS:
				return "E = uitstappen en blussen"
			Staat.RIT:
				return "Tatu, tata!   %d km/u" % roundi(_spel.meerit.km_u())
			Staat.TERUG:
				return "Naar de kazerne   %d km/u" % roundi(_spel.meerit.km_u())
		return "Gordel om!"
	if bij_bed():
		return "E = slapen tot de bel gaat"
	if staat == Staat.BLUS:
		return "De slang is te kort! Dichter bij de wagen" if _te_ver else "Water marsj!" if not straal.is_empty() else "Loop naar het vuur en kijk ernaar om te spuiten"
	if bij_wagen():
		return "E = in de wagen springen"
	return ""
