class_name Gadgets
extends RefCounted
## De rugzak: gadgets uit de winkel van Gekke Gerrit. Het hele team deelt hem.
## Eén gadget heb je in je hand (`gekozen`, kiezen in de telefoon); die gebruik je met G.
## De parachute werkt anders: die open je met E als je valt.

const LIJST := {
	"parachute": {"naam": "Parachute", "prijs": 450, "max": 9, "op": true, "uitleg": "Val je? Druk op E en je zweeft veilig naar beneden. Eén keer te gebruiken."},
	"pleisters": {"naam": "Pleisterdoos", "prijs": 15, "max": 9, "op": true, "uitleg": "Plakt alles: 60 leven erbij. Eén keer te gebruiken."},
	"peper": {"naam": "Superhete peper", "prijs": 3, "max": 9, "op": true, "uitleg": "HEET! Eet hem op en er komt vuur uit je mond. Niet op auto's of broeken blazen... die vliegen in brand!"},
	"vuurpijl": {"naam": "Vuurpijl", "prijs": 10, "max": 20, "op": true, "uitleg": "FIEEEUW... BOEM! Elke pijl is een verrassing. Op het Knalplein kun je oud en nieuw vieren."},
	"rookbom": {"naam": "Rookbom", "prijs": 35, "max": 9, "op": true, "uitleg": "PFFF! In de rook ziet de politie je niet. Eén keer te gebruiken."},
	"veren": {"naam": "Springschoenen", "prijs": 329, "max": 1, "op": false, "uitleg": "BOING! Spring meters hoog, en je valt ook zachter."},
	"schaatsen": {"naam": "Rolschaatsen", "prijs": 139, "max": 1, "op": false, "uitleg": "Op straat ren je veel harder. In het gras heb je er niks aan."},
}
const DAAL := 4.5                   ## zo snel zak je aan een parachute (m/s)
const ZWEEF := 7.0                  ## en zo hard ga je vooruit
const MAX_VAL := 45.0               ## sneller val je nooit
const TE_LAAG := 4.0                ## lager gaat hij niet meer open (m)
const SPRONG := 11.0                ## omhoog met de springschoenen (m/s)
const VEREN_HULP := 5.0             ## zoveel m/s harder mag je ermee neerkomen
const ROOK_TIJD := 25.0
const ROOK_STRAAL := 7.0
const PLEISTER := 60.0
const VUUR_TIJD := 5.0              ## zo lang spuw je vuur na een peper (s)
const VUUR_VER := 6.0               ## zo ver komen de vlammen (m)
const VUUR_BREED := 0.4             ## en zo breed (rad naar elke kant)
const BROEK_AAN := 0.3              ## en zo lang op iemands broek
const AANSTEKEN := 1.0              ## zo lang moet je op een auto blazen (s)

var heb := {}                       ## id -> aantal
var gekozen := ""                   ## deze zit onder G
var rook := 0.0                     ## zo lang hangt de rook er nog (s)
var rook_pos := Vector2.ZERO
var rook_hoogte := 0.0
var vuur := 0.0                     ## zo lang spuw je nog vuur (s)
var _heet := {}                     ## Auto of Voetganger -> zo lang blaas je er al op
var _spel: Spel


func _init(spel: Spel) -> void:
	_spel = spel


func aantal(id: String) -> int:
	return heb.get(id, 0)


func koop(id: String) -> bool:
	if aantal(id) >= LIJST[id].max or not _spel.betaal(LIJST[id].prijs):
		return false
	heb[id] = aantal(id) + 1
	if id != "parachute" and (gekozen == "" or not LIJST[id].op):
		gekozen = id
	return true


func _maak_op(id: String) -> void:
	heb[id] = aantal(id) - 1
	if heb[id] <= 0:
		heb.erase(id)
		if gekozen == id:
			gekozen = ""


## Schoenen draag je als je ze gekozen hebt.
func draagt(id: String) -> bool:
	return gekozen == id and aantal(id) > 0


func in_rook(p: Vector2) -> bool:
	return rook > 0.0 and p.distance_to(rook_pos) < ROOK_STRAAL


## Zoveel meter zit er onder je voeten (boven zee: tot het water).
func ruimte() -> float:
	var s := _spel.speler
	return s.hoogte - maxf(Zwembad.peil(s.pos), _spel.grond_onder(s.pos, s.hoogte))


func kan_openen() -> bool:
	var s := _spel.speler
	return _spel.te_voet and s.in_lucht and not s.parachute and not s.duikt and s.vz < 0.0 and ruimte() > TE_LAAG


func open_parachute() -> void:
	if not kan_openen():
		return
	if aantal("parachute") <= 0:
		_spel.melding.emit("Geen parachute! Dat wordt een harde landing...")
		return
	_maak_op("parachute")
	_spel.speler.parachute = true
	_spel.geluid.emit("landing", _spel.speler.pos, 0.6)
	_spel.melding.emit("Floep! Sturen kan, vooruit = harder zweven")


## De toets G.
func gebruik() -> void:
	if not _spel.te_voet or _spel.reist():
		return
	var s := _spel.speler
	if _spel.zit_vast():
		_spel.melding.emit("Je rugzak ligt bij de bewaker")
		return
	if aantal(gekozen) <= 0:
		_spel.melding.emit("Je hebt geen gadget gekozen. Kijk in je rugzak (T = telefoon)" if not heb.is_empty() else "Gadgets koop je bij Gekke Gerrit (X op de kaart)")
		return
	match gekozen:
		"pleisters":
			if _spel.gezond.leven > Gezondheid.MAX - 1.0:
				_spel.melding.emit("Je bent nog helemaal heel!")
				return
			_maak_op("pleisters")
			_spel.gezond.leven = minf(Gezondheid.MAX, _spel.gezond.leven + PLEISTER)
			_spel.geluid.emit("klik", s.pos, 0.9)
			_spel.melding.emit("Plak, plak, plak. Dat voelt al beter!")
		"peper":
			if vuur > 0.0:
				return
			if s.zwemt:
				_spel.melding.emit("Niet in het water, dan sist hij uit!")
				return
			_maak_op("peper")
			vuur = VUUR_TIJD
			_heet.clear()
			_spel.melding.emit("HEET! HEET! HEET!")
		"vuurpijl":
			if _spel.oudjaar.steek_af():
				_maak_op("vuurpijl")
		"rookbom":
			_maak_op("rookbom")
			rook = ROOK_TIJD
			rook_pos = s.pos
			rook_hoogte = s.hoogte
			_spel.geluid.emit("landing", s.pos, 1.0)
			_spel.melding.emit("PFFFF! Blijf in de rook, dan zien ze je niet")
		"veren":
			if s.in_lucht or s.zwemt or _spel.kraak.actief:
				return
			s.vz = SPRONG
			s.in_lucht = true
			_spel.geluid.emit("boing", s.pos, 0.8)
		"schaatsen":
			_spel.melding.emit("Je rolschaatsen zitten vast. Rennen maar!")


func tik(dt: float) -> void:
	rook = maxf(0.0, rook - dt)
	var s := _spel.speler
	s.schaatsen = _spel.te_voet and draagt("schaatsen") and not _spel.gevangenis.zit
	s.wiel_factor = 1.45 if s.schaatsen and _spel.wegen.afstand_tot_weg(s.pos) < 4.0 else 1.0
	if vuur > 0.0:
		_spuw(dt)


## Vuur uit je mond: mensen en dieren rennen weg, en een auto waar je op blaast vliegt in brand.
func _spuw(dt: float) -> void:
	var s := _spel.speler
	if not _spel.te_voet or _spel.reist() or s.zwemt or _spel.zit_vast():
		vuur = 0.0
		if s.zwemt:
			_spel.melding.emit("Pssssst! Uit")
		return
	var oud := vuur
	vuur = maxf(0.0, vuur - dt)
	s.wiel_factor *= 1.25                          # van zo'n peper ga je vanzelf rennen
	if oud == VUUR_TIJD or ceili(oud) != ceili(vuur) and vuur > 0.0:
		_spel.geluid.emit("vlam", s.pos, 0.8)
	if vuur <= 0.0:
		_spel.geluid.emit("landing", s.pos, 0.3)
		_spel.melding.emit("Boer! Sorry. Water, iemand?")
	for v in _spel.voetgangers.mensen:
		if not _raakt(v.pos, v.hoogte):
			continue
		_heet[v] = _heet.get(v, 0.0) + dt
		if _heet[v] > BROEK_AAN and _spel.voetgangers.steek_aan(v):
			_spel.politie.misdaad(1.0 if v.shirt == Voetgangers.AGENT_BLAUW else 0.7, v.shirt == Voetgangers.AGENT_BLAUW)
		elif v.staat == Voetganger.Staat.LOOPT:
			v.staat = Voetganger.Staat.VLUCHT
			v.tijd = 2.0
			v.vlucht = (v.pos - s.pos).normalized()
			v.hoek = v.vlucht.angle()
			v.zeg(["Mijn snor!", "Heet! Heet!", "Help, een draak!"][randi() % 3])
	for d in _spel.dieren.lijst:
		if _raakt(d.pos, d.hoogte):
			_spel.dieren._schrik(d, (d.pos - s.pos).angle())
	for a in _spel.wagenpark.rond(s.pos, VUUR_VER + 5.0):
		if is_nan(a.hoogte) or not _raakt(s.pos + Spel._van_auto_af(a, s.pos) * -1.0, a.hoogte) or not _spel.knal.mag_branden(a):
			continue
		_heet[a] = _heet.get(a, 0.0) + dt
		if _heet[a] > AANSTEKEN:
			_spel.knal.steek_aan(a)
			_spel.melding.emit("Oeps! De %s staat in brand. Wegwezen!" % a.naam())
			if not a.van_speler:
				_spel.politie.misdaad(0.6)


## Zit dit in de vlammen?
func _raakt(p: Vector2, h: float) -> bool:
	var s := _spel.speler
	var weg := p - s.pos
	return weg.length() < VUUR_VER and absf(h - s.hoogte) < 1.8 and (weg.length() < 0.6 or absf(angle_difference(s.hoek, weg.angle())) < VUUR_BREED)


## Vallen of zweven: hoe snel ga je omlaag, en hoe snel vooruit? (Spel verplaatst de speler.)
func tik_lucht(s: Poppetje, dt: float) -> void:
	var voor := 0.0
	var opzij := 0.0
	if _spel.mag_sturen():
		voor = Input.get_axis("loop_achteruit", "loop_vooruit")
		opzij = Input.get_axis("links", "rechts")
	if s.parachute:
		s.vz = move_toward(s.vz, -DAAL, 60.0 * dt)
		var hard := ZWEEF + 4.0 * voor
		if _spel.van_boven:                         # van bovenaf: zweven in de richting die je indrukt
			var wil := Vector2(opzij, -voor)
			hard = ZWEEF + 3.0 * minf(wil.length(), 1.0)
			if wil.length() > 0.1:
				s.hoek = rotate_toward(s.hoek, wil.angle(), 2.2 * dt)
		else:
			s.hoek = wrapf(s.hoek + opzij * 1.6 * dt, -PI, PI)
		s.snelheid = move_toward(s.snelheid, hard, 12.0 * dt)
		return
	s.vz = maxf(s.vz - Spel.LUCHT_ZWAARTEKRACHT * dt, -MAX_VAL)
	s.snelheid = move_toward(s.snelheid, clampf(s.snelheid, -9.0, 9.0), 14.0 * dt)     # de wind remt je af
	if not _spel.van_boven:
		s.hoek = wrapf(s.hoek + opzij * 1.6 * dt, -PI, PI)


func bewaar() -> Dictionary:
	return {"heb": heb.duplicate(), "gekozen": gekozen}


func begin(d: Dictionary) -> void:
	heb = {}
	var oud: Dictionary = d.get("heb", {})
	for id: String in oud:
		if LIJST.has(id) and int(oud[id]) > 0:
			heb[id] = clampi(int(oud[id]), 1, LIJST[id].max)
	gekozen = str(d.get("gekozen", ""))
	if not heb.has(gekozen) or gekozen == "parachute":
		gekozen = ""
	rook = 0.0
	vuur = 0.0
