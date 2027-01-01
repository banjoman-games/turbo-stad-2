class_name Ontploffing
extends RefCounted
## Een kapotte auto staat in brand en ontploft na een tijdje (Spel.knal). Op tijd geblust of gemaakt = geen knal.
## Zit je erin, dan word je omhoog gelanceerd; sta je ernaast, dan vlieg je weg. Van een knal alleen ga je nooit knock-out.

const LONT := 15.0                  ## zo lang brandt hij voor de knal (s)
const TIK := 3.0                    ## de laatste seconden hoor je hem tikken
const LANCEER := 19.0               ## zo hard ga je omhoog als je erin zit (m/s, ongeveer 14 meter)
const STRAAL := 10.0                ## zo ver kom je nog in de luchtstoot terecht (m)
const SCHRIK_STRAAL := 35.0         ## en tot hier rennen mensen en dieren weg
const VAL_PIJN := 15.0              ## meer pijn doet het neerkomen niet

var lonten := {}                    ## Auto -> zoveel seconden nog
var gelanceerd := false             ## de speler vliegt nu door de lucht door een knal
var _spel: Spel


func _init(spel: Spel) -> void:
	_spel = spel


## Een fiets en een boot ontploffen niet.
static func kan(a: Auto) -> bool:
	return not a.vaart and a.soort != Auto.Soort.FIETS


## De auto waar je vlammen uit ziet komen (null = geen).
func brandt() -> Auto:
	if _spel.auto.is_kapot() and not _spel.auto.vaart:
		return _spel.auto
	return null if lonten.is_empty() else lonten.keys()[0]


## Alles wat nu in brand staat, voor de weergaven.
func branden() -> Array:
	var uit := lonten.keys()
	if brandt() and not uit.has(brandt()):
		uit.append(brandt())
	uit.append_array(_spel.lucht.vallend())
	return uit


## Mag de speler deze auto aansteken? Niet als er iemand in rijdt, en niet als een missie of dienst hem nodig heeft.
func mag_branden(a: Auto) -> bool:
	if not kan(a) or a.is_kapot() or a.in_lucht or a.heeft_sirene() or a.soort in [Auto.Soort.VUILNIS, Auto.Soort.TRACTOR, Auto.Soort.HOBBELSLAK, Auto.Soort.WAGON] or _spel.verkeer.van(a):
		return false
	if _spel.missies.wagen and _spel.missies.wagen.auto == a:
		return false
	return a.pos.distance_to(_spel.taxidienst.baas.plek[0]) > 3.0 and a.pos.distance_to(_spel.bezorgdienst.baas.plek[0]) > 3.0 and a.pos.distance_to(_spel.busdienst.baas.plek[0]) > 3.0


func steek_aan(a: Auto) -> void:
	a.schade = Auto.KAPOT
	lonten[a] = LONT


## 0 = brandt net, 1 = bijna boem.
func heet(a: Auto) -> float:
	return 1.0 - lonten[a] / LONT if lonten.has(a) else 0.0


func tik(dt: float) -> void:
	if not _spel.botsen or not _spel.mag_sturen():
		return
	var mijn := _spel.auto
	if mijn.is_kapot() and not mijn.wrak and kan(mijn) and not lonten.has(mijn):
		lonten[mijn] = LONT
		_spel.melding.emit("Brand! Eruit en wegrennen, of snel de Wegenwacht bellen (T = telefoon)")
	for a: Auto in lonten.keys():
		if not a.is_kapot() or not _spel.wagenpark.is_van_ons(a):
			lonten.erase(a)
			continue
		if a.in_lucht:                             # een kapotte heli mag eerst landen
			continue
		var oud: float = lonten[a]
		lonten[a] = oud - dt
		if oud <= TIK and int(oud * 3.0) != int((oud - dt) * 3.0):
			_spel.geluid.emit("klik", a.pos, 1.0)
		if lonten[a] <= 0.0:
			lonten.erase(a)
			_boem(a)


func _boem(a: Auto) -> void:
	var zat_erin := a == _spel.auto and not _spel.te_voet
	a.wrak = true
	a.zwaailicht = false
	a.turbo_actief = false
	if a == _spel.auto:
		a.snelheid *= 0.3
		if not a.vliegt:
			a.vz = 7.0
			a.in_lucht = true
	_spel.geluid.emit("ontploffing", a.pos, 1.0)
	_spel.ontploft.emit(a.pos, a.hoogte)
	if zat_erin:
		_lanceer(a)
	elif _spel.te_voet and not _spel.reist() and not _spel.speler.slaapt:
		_blaas_weg(a)
	_mensen(a)
	_dieren(a)
	_autos(a)


## Dwars door het dak omhoog. In de lucht kun je sturen, en met E gaat je parachute open.
func _lanceer(a: Auto) -> void:
	var s := _spel.speler
	s.pos = a.pos
	s.hoogte = a.hoogte + 1.6
	s.hoek = a.hoek
	s.snelheid = 4.0
	_spel.te_voet = true
	_vlieg(s, LANCEER)
	_spel.gezond.pijn(minf(12.0, _spel.gezond.leven - 5.0))
	_spel.melding.emit("BOEM! Daar ga je!")


## Achteruit weg, met je gezicht naar de knal.
func _blaas_weg(a: Auto) -> void:
	var s := _spel.speler
	var d := s.pos.distance_to(a.pos)
	if d > STRAAL or absf(s.hoogte - a.hoogte) > 4.0:
		_spel.melding.emit("BOEM!")
		return
	var kracht := 1.0 - d / STRAAL
	s.hoek = (a.pos - s.pos).angle()
	s.snelheid = -(5.0 + 4.0 * kracht)
	_vlieg(s, 5.0 + 8.0 * kracht)
	_spel.gezond.pijn(minf(6.0 + 14.0 * kracht, _spel.gezond.leven - 5.0))
	_spel.melding.emit("BOEM! Iets te dichtbij...")


func _vlieg(s: Poppetje, omhoog: float) -> void:
	s.vz = omhoog
	s.in_lucht = true
	s.springt = false
	s.rolt = false
	s.glijdt = false
	s.zwemt = false
	s.parachute = false
	s.klimt = null
	gelanceerd = true
	_spel.gezond._veilig = 2.0                     # het vliegende wrak rijdt je niet ook nog omver


## Hoe hard je neerkomt na een knal: van heel hoog (een berg af) telt gewoon.
func landing(v: float) -> void:
	gelanceerd = false
	if v > LANCEER + 6.0:
		_spel.gezond.val(v)
	else:
		_spel.gezond.pijn(clampf((v - Gezondheid.VEILIGE_VAL) * 1.5, 0.0, minf(VAL_PIJN, _spel.gezond.leven - 1.0)))


func _mensen(a: Auto) -> void:
	for v in _spel.voetgangers.mensen:
		var weg := v.pos - a.pos
		var d := weg.length()
		if d > SCHRIK_STRAAL or absf(v.hoogte - a.hoogte) > 4.0 or v.staat == Voetganger.Staat.LIGT:
			continue
		var kant := weg / d if d > 0.1 else Vector2.RIGHT
		if d < STRAAL:                             # omver, en zo weer op
			v.staat = Voetganger.Staat.LIGT
			v.tijd = 2.5
			v.worp = kant * (9.0 - 0.5 * d)
			v.vz = 6.0 - 0.3 * d
			v.in_lucht = true
			v.zeg("Mijn wenkbrauwen!" if d < 5.0 else "Oef!")
		elif v.staat == Voetganger.Staat.LOOPT:
			v.staat = Voetganger.Staat.VLUCHT
			v.tijd = 2.5
			v.vlucht = kant
			v.hoek = kant.angle()


func _dieren(a: Auto) -> void:
	for d in _spel.dieren.lijst:
		if d.staat in [Dieren.Staat.VLIEG, Dieren.Staat.ROL]:
			continue
		var weg: Vector2 = d.pos - a.pos
		if weg.length() < STRAAL:
			_spel.dieren._rijd_om(d, a, weg.normalized(), Vector2.ZERO, 12.0)
		elif weg.length() < SCHRIK_STRAAL:
			_spel.dieren._schrik(d, weg.angle())


## Auto's vlakbij krijgen een duw.
func _autos(a: Auto) -> void:
	for b in _spel.wagenpark.rond(a.pos, 8.0):
		if b == a or b.vaart or b.in_lucht or is_nan(b.hoogte) or absf(b.hoogte - a.hoogte) > 2.0 or (b == _spel.auto and not _spel.te_voet):
			continue
		b.glij = (b.pos - a.pos).normalized() * clampf(9.0 / maxf(b.massa, 0.5), 1.5, 9.0)
		if not _spel._glijders.has(b):
			_spel._glijders.append(b)
