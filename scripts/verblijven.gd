class_name Verblijven
extends RefCounted
## Het leven in de dierentuin (Spel.verblijven): de dieren in hun hokken, de bezoekers en het voeren (E bij een geel vak).
## De dieren zitten gewoon in Dieren.lijst, met `hok` = het nummer van hun verblijf. Ze zijn er alleen als je in de buurt bent.

const PRIJS := 2
const ZIET := 95.0
const BIJ := 2.4
const BEZOEKERS := [[Vector2(-32.5, -2.6), -1.5], [Vector2(-3.4, -6.4), -1.4], [Vector2(-6, -6.2), -1.2], [Vector2(25.6, -2.6), -1.6], [Vector2(-37.4, 6.4), 1.6], [Vector2(30.4, 6.6), 1.5],
	[Vector2(-8, 2), 0.4], [Vector2(-7, 2.8), -0.9], [Vector2(3, 18), 1.6], [Vector2(12, 1), 2.8]]
const KREETJES := ["Mam, waarom kijkt die aap naar míj?", "Mag ik er een mee naar huis?", "Dat ruikt hier naar opa.", "Die giraf heeft vast nooit een kaartje gekocht.", "Kijk, een zebra! O nee, een bankje.", "Niet voeren. Behalve als het mag."]

var _dieren: Array[Dieren.Dier] = []
var _mensen: Array[Voetganger] = []
var _eten := 0.0                     ## zo lang staan ze nog bij het hek
var _praat := 3.0
var _spel: Spel
var _rng := RandomNumberGenerator.new()


func _init(spel: Spel) -> void:
	_spel = spel
	_rng.seed = 86


func tik(dt: float) -> void:
	var ver := _spel.speler_pos().distance_to(Dierentuin.MIDDEN)
	if ver > ZIET + 30.0:
		if not _dieren.is_empty():
			_ruim_op()
		return
	if _dieren.is_empty() or not _spel.dieren.lijst.has(_dieren[0]):       # voor het eerst, of Dieren is opnieuw begonnen
		if ver < ZIET:
			_vul()
	if _mensen.is_empty() and ver < minf(75.0, _spel.voetgangers.afstand) and _klaar():
		for i in mini(BEZOEKERS.size(), roundi(_spel.voetgangers.maximaal * 0.35 * _spel.klimaat.mensen_factor()) + 1):
			_mensen.append(_maak(BEZOEKERS[i][0], BEZOEKERS[i][1]))
	if _eten > 0.0:
		_eten -= dt
		if _eten <= 0.0:
			for d in _dieren:
				d.thuis = _plekje(d.hok)
	for v in _mensen:
		if v.staat == Voetganger.Staat.LOOPT:
			v.staat = Voetganger.Staat.WACHT
	_praat -= dt
	if _praat <= 0.0:
		_praat = 5.0
		if not _mensen.is_empty():
			var v := _mensen[_rng.randi() % _mensen.size()]
			if v.staat == Voetganger.Staat.WACHT and v.pos.distance_to(_spel.speler_pos()) < 14.0:
				v.zeg(KREETJES[_rng.randi() % KREETJES.size()])


func _klaar() -> bool:
	var t := Dierentuin.TERREIN
	return [t.position, t.end, Vector2(t.end.x, t.position.y), Vector2(t.position.x, t.end.y), t.get_center()].all(func(p): return _spel.terrein.is_klaar(Dierentuin.plek(p)))


func _plekje(hok: int) -> Vector2:
	var r: Rect2 = (Dierentuin.HOKKEN[hok].plek as Rect2).grow(-3.5)
	return Dierentuin.plek(r.position + Vector2(_rng.randf(), _rng.randf()) * r.size)


func _vul() -> void:
	_dieren.clear()
	for i in Dierentuin.HOKKEN.size():
		var h: Dictionary = Dierentuin.HOKKEN[i]
		for k in h.aantal:
			var p := _plekje(i)
			for poging in 12:                      # niet op een rots, en niet in een ander
				if _spel.gebouwen.vrij(p, 1.3) and _dieren.all(func(x): return x.pos.distance_to(p) > 3.0):
					break
				p = _plekje(i)
			var d := _spel.dieren.maak(h.soort, p)
			d.hok = i
			d.vast = true
			d.grond = Dierentuin.VLOER
			d.hoogte = d.grond
			if h.soort == Dieren.Soort.OLIFANT and k == 2:
				d.maat = 0.55                      # een kleintje
			elif h.soort == Dieren.Soort.LEEUW and k > 0:
				d.maat *= 0.9
			_spel.dieren.lijst.append(d)
			_dieren.append(d)


func _ruim_op() -> void:
	for d in _dieren:
		_spel.dieren.lijst.erase(d)
	_dieren.clear()
	for v in _mensen:
		v.weg_ermee = true
	_mensen.clear()


func _maak(p: Vector2, hoek: float) -> Voetganger:
	var v := Voetganger.new(_rng)
	v.pos = Dierentuin.plek(p)
	v.hoogte = Dierentuin.VLOER
	v.grond = Dierentuin.VLOER
	v.hoek = Dierentuin.HOEK + hoek
	v.heeft_paraplu = false
	v.staat = Voetganger.Staat.WACHT
	_spel.voetgangers.op_weg_bij(v, _spel.verkeer.banen.dichtstbij(v.pos, Vector2.ZERO).weg)
	_spel.voetgangers.mensen.push_front(v)
	return v


# ---------------------------------------------------------------- voeren

## Bij welk verblijf sta je op het gele vak? -1 = nergens.
func bij() -> int:
	var s := _spel.speler
	if not _spel.te_voet or _spel.reist() or s.in_lucht or s.pos.distance_squared_to(Dierentuin.MIDDEN) > 3600.0:
		return -1
	var q := Dierentuin.eigen(s.pos)
	for i in Dierentuin.HOKKEN.size():
		if q.distance_to(Dierentuin.HOKKEN[i].voer) < BIJ:
			return i
	return -1


func hint() -> String:
	var i := bij()
	return "" if i < 0 else "E = %s voeren (%s)" % [Dierentuin.HOKKEN[i].naam, Winkels.euro(PRIJS)]


func doe() -> bool:
	var i := bij()
	if i < 0:
		return false
	if not _spel.betaal(PRIJS):
		_spel.melding.emit("Geen geld voor voer. De %s kijken je heel zielig aan" % Dierentuin.HOKKEN[i].naam)
		return true
	var h: Dictionary = Dierentuin.HOKKEN[i]
	var r: Rect2 = h.plek
	var nr := 0
	for d in _dieren:
		if d.hok != i or d.staat == Dieren.Staat.ROL:
			continue
		var langs: float = h.voer.x + (nr - (h.aantal - 1) * 0.5) * 2.6
		nr += 1
		d.thuis = Dierentuin.plek(Vector2(langs, h.voer.y).clamp(r.grow(-1.6).position, r.grow(-1.6).end))
		d.staat = Dieren.Staat.LOOP
		d.doel = (d.thuis - d.pos).angle()
		d.tijd = maxf(0.3, d.pos.distance_to(d.thuis) / (Dieren.GEGEVENS[d.soort].loop * 1.6))
		d.haast = d.tijd
		d.roep = "♥"
		d.roep_tijd = 3.0
	_eten = 22.0
	if Dieren.GEGEVENS[h.soort].geluid != "":         # giraffen zeggen niks
		_spel.geluid.emit(Dieren.GEGEVENS[h.soort].geluid, _spel.speler.pos, 0.8)
	_spel.melding.emit(h.grap[_rng.randi() % h.grap.size()])
	return true
