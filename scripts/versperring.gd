class_name Versperring
extends RefCounted
## Een wegversperring: twee politieauto's dwars over de weg met hekjes ervoor. Komt vanaf vier sterren,
## een stuk verderop op de weg waar je rijdt. Erdoorheen rammen kan, eromheen over het gras ook.

const VANAF := 4                    ## zoveel sterren
const VERDEROP := 125.0             ## zo ver voor je uit, gemeten over de weg (m)
const ZICHT := 45.0

class Hek:
	var pos: Vector2
	var hoek: float
	var hoogte: float
	var om := false                 ## omver gereden

var pos: Vector2
var autos: Array[Auto] = []
var hekken: Array[Hek] = []
var ziet := false
var voorbij := false                ## je bent erlangs gekomen
var _dichtst := INF
var _spel: Spel


## Zoek een goede plek op de weg voor de speler. Lukt dat niet, dan null.
static func probeer(spel: Spel) -> Versperring:
	var a := spel.auto
	if spel.te_voet or a.vliegt or a.vaart or a.snelheid < 9.0:
		return null
	var banen := spel.verkeer.banen
	var strook := banen.dichtstbij(a.pos, a.vooruit())
	if strook == null:
		return null
	var s := strook.dichtstbij(a.pos)
	if strook.op(s).distance_to(a.pos) > 9.0:
		return null                                # hij rijdt door het gras
	var ver := VERDEROP
	for i in 6:                                    # steeds de straat die het meest rechtdoor gaat
		if s + ver < strook.lengte - 12.0:
			break
		ver -= strook.lengte - s
		s = 0.0
		var kant := strook.punten[-1] - strook.punten[-2]
		var beste: Rijbanen.Pad = null
		var beste_hoek := INF
		for q: Rijbanen.Pad in banen.uit[strook.naar]:
			var hoek := absf(kant.angle_to(q.punten[1] - q.punten[0]))
			if q != strook.tegen and hoek < beste_hoek:
				beste_hoek = hoek
				beste = q
		if beste == null:
			return null
		strook = beste
		ver = maxf(ver, 13.0)
	s += ver
	if s > strook.lengte - 12.0 or strook.tegen == null:
		return null
	var p := strook.op(s)
	var midden := p.lerp(strook.tegen.op(strook.tegen.dichtstbij(p)), 0.5)
	if midden.distance_to(a.pos) < 80.0 or not spel.terrein.is_klaar(midden):
		return null
	return Versperring.new(spel, midden, (strook.op(s + 2.0) - strook.op(s - 2.0)).angle())


func _init(spel: Spel, midden: Vector2, hoek: float) -> void:
	_spel = spel
	pos = midden
	var voor := Vector2.from_angle(hoek)
	var opzij := voor.orthogonal()
	# Wat hier geparkeerd staat of rijdt, maakt plaats.
	for a in spel.wagenpark.rond(midden, 9.0):
		if a == spel.auto or spel.bezit.voertuigen.has(a) or spel.politie.wagens.any(func(w): return w.auto == a):
			continue
		var b := spel.verkeer.van(a)
		if b:
			spel.verkeer.weg_ermee(b)
		else:
			spel.wagenpark.verwijder(a)
			spel.zichtbaar.erase(a)
	for kant: float in [-1.0, 1.0]:
		var a := Auto.new(Auto.Soort.POLITIE, Color(0.95, 0.95, 0.97))
		a.pos = midden + opzij * kant * 2.45 + voor * kant * 0.4
		a.hoek = hoek + PI * 0.5 * kant + 0.15
		a.hoogte = spel.terrein.hoogte(a.pos)
		a.zwaailicht = true
		autos.append(a)
		spel.wagenpark.voeg_toe(a)
	for i in 3:
		var h := Hek.new()
		h.pos = midden - voor * 7.0 + opzij * (i - 1) * 2.6
		h.hoek = hoek
		h.hoogte = spel.terrein.hoogte(h.pos)
		hekken.append(h)
	spel.zoek_zichtbare()


## Geeft false als hij opgeruimd mag worden.
func tik(kijken: bool) -> bool:
	var p := _spel.speler_pos()
	var d := p.distance_to(pos)
	_dichtst = minf(_dichtst, d)
	if kijken:
		ziet = d < ZICHT and _spel.politie.vrij_zicht(pos, p) and not _spel.in_bosje
		if not voorbij and _dichtst < 9.0 and d > 22.0 and not _spel.te_voet:
			voorbij = true
			_spel.melding.emit("Dwars door de wegversperring!")
		if d > 170.0 or (d > 75.0 and _dichtst < 60.0 and not _spel.politie.vrij_zicht(pos, p)):
			return false
	var a := _spel.auto
	if d < 20.0 and not _spel.te_voet and absf(a.snelheid) > 1.5:
		for h in hekken:
			if not h.om and absf(a.hoogte - h.hoogte) < 1.5 and Spel._van_auto_af(a, h.pos).length() < 1.0:
				h.om = true
				h.pos += a.vooruit() * signf(a.snelheid) * 2.5
				h.hoek += 0.4
				a.snelheid *= 0.93
				_spel.geluid.emit("klap", h.pos, 0.4)
	return true


func ruim_op() -> void:
	for a in autos:
		_spel.wagenpark.verwijder(a)
		_spel.zichtbaar.erase(a)
	autos.clear()
	hekken.clear()
