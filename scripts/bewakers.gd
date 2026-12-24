class_name Bewakers
extends RefCounted
## De bewakers op het plein van de gevangenis. Ze lopen vaste rondjes en kijken voor zich uit (de gekleurde kegel).
## Zolang je op de vlucht bent mogen ze je niet zien: verstop je achter de stapels kratten. Rennen horen ze ook.
## Plekken zijn in eigen meters van de gevangenis (zie Gevangenis).

const ZICHT := 10.0                 ## zo ver kijken ze (m)
const HOEK := 0.55                  ## halve breedte van de kegel (rad)
const HOORT := 6.0                  ## rennen horen ze tot hier
const LOOP := 1.5
const WACHT := 1.6                  ## even rondkijken bij elk keerpunt (s)
const BIJ := 130.0                  ## ze lopen alleen als jij in de buurt bent

## Stapels kratten op het plein: [plek, maat, hoogte]. Hier kijken ze niet overheen.
const DEKKING := [
	[Vector2(-12, -4), Vector2(4.0, 1.4), 2.1], [Vector2(0, -4.5), Vector2(5.0, 1.4), 2.1], [Vector2(12, -4), Vector2(4.0, 1.4), 2.1],
	[Vector2(-6, 2), Vector2(1.6, 4.5), 2.4], [Vector2(6, 2), Vector2(1.6, 4.5), 2.4],
	[Vector2(-12, 8), Vector2(4.5, 1.4), 2.1], [Vector2(0, 7.5), Vector2(5.0, 1.6), 2.4], [Vector2(12, 8), Vector2(4.5, 1.4), 2.1]]
const RONDES := [
	[Vector2(-17, -1.5), Vector2(17, -1.5)],
	[Vector2(17, 11.8), Vector2(-17, 11.8)],
	[Vector2(-3, 0.5), Vector2(3, 0.5), Vector2(3, 5.4), Vector2(-3, 5.4)]]

var mensen: Array[Voetganger] = []  ## voor de weergaven; leeg als je ver weg bent
var argwaan: Array[float] = []      ## 0 = niets gezien .. 1 = betrapt
var _naar: Array[int] = []          ## het volgende punt van zijn ronde
var _spel: Spel


func _init(spel: Spel) -> void:
	_spel = spel


## Iedereen weer aan het begin van zijn ronde.
func opnieuw() -> void:
	mensen.clear()
	argwaan.clear()
	_naar.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for ronde: Array in RONDES:
		var v := Voetganger.new(rng)
		v.naam = "Bewaker"
		v.shirt = Color(0.16, 0.24, 0.42)
		v.broek_nr = 1
		v.maat = 1.05
		v.staat = Voetganger.Staat.AGENT
		v.heeft_paraplu = false
		v.pos = Gevangenis.plek(ronde[0])
		v.hoogte = Gevangenis.VLOER
		var eerste: Vector2 = ronde[1] - ronde[0]
		v.hoek = eerste.angle()
		mensen.append(v)
		argwaan.append(0.0)
		_naar.append(1)


## Geeft true als je betrapt bent. `p` = de speler in eigen meters, `let_op` = is hij op de vlucht?
func tik(dt: float, p: Vector2, let_op: bool) -> bool:
	if p.length() > BIJ:
		mensen.clear()
		return false
	if mensen.is_empty():
		opnieuw()
	var betrapt := false
	for i in mensen.size():
		var v := mensen[i]
		v.roep_tijd -= dt
		if v.roep_tijd <= 0.0:
			v.roep = ""
		var q := v.pos - Gevangenis.MIDDEN
		var ver := q.distance_to(p)
		var ziet := let_op and ziet_plek(q, v.hoek, p)
		var hoort := let_op and not ziet and ver < HOORT and buiten_cel(p) and _spel.speler.snelheid > _spel.speler.loop_snelheid + 0.8
		if ziet:
			if argwaan[i] == 0.0:
				v.zeg("Hé! Wie is daar?")
			argwaan[i] = minf(1.0, argwaan[i] + dt * lerpf(3.0, 0.9, clampf(ver / ZICHT, 0.0, 1.0)))
			betrapt = betrapt or argwaan[i] >= 1.0
		else:
			argwaan[i] = maxf(0.0, argwaan[i] - dt * 0.4)
		if ziet or hoort:                                  # stilstaan en jouw kant op kijken
			v.snelheid = 0.0
			v.tijd = 1.2
			v.hoek = rotate_toward(v.hoek, (p - q).angle(), 2.2 * dt)
			if hoort and v.roep == "":
				v.zeg("Hoor ik daar voetstappen?")
		else:
			_loop(i, v, q, dt)
	return betrapt


func _loop(i: int, v: Voetganger, q: Vector2, dt: float) -> void:
	var ronde: Array = RONDES[i]
	var doel: Vector2 = ronde[_naar[i]]
	if v.tijd > 0.0:                                       # wachten, en langzaam naar het volgende punt draaien
		v.tijd -= dt
		v.snelheid = 0.0
		v.hoek = rotate_toward(v.hoek, (doel - q).angle(), 2.6 * dt)
		return
	v.hoek = rotate_toward(v.hoek, (doel - q).angle(), 4.0 * dt)
	v.snelheid = LOOP
	v.stap += LOOP * dt
	v.pos += (doel - q).limit_length(LOOP * dt)
	if q.distance_to(doel) < 0.05:
		_naar[i] = (_naar[i] + 1) % ronde.size()
		v.tijd = WACHT


## In de cellen ben je veilig.
static func buiten_cel(p: Vector2) -> bool:
	return p.y > -Gevangenis.MAAT.y * 0.5 + 0.8 + Gevangenis.CEL and p.y < Gevangenis.MAAT.y * 0.5 - 0.4


## Ziet een bewaker op q, die naar `hoek` kijkt, iemand op p staan?
static func ziet_plek(q: Vector2, hoek: float, p: Vector2) -> bool:
	var weg := p - q
	var ver := weg.length()
	if not buiten_cel(p) or ver > ZICHT:
		return false
	if ver > 1.3 and absf(angle_difference(hoek, weg.angle())) > HOEK:
		return false
	return vrij(q, p) >= 1.0


## Tot welk deel van de lijn a -> b (0..1) kijk je, voor er kratten in de weg staan?
static func vrij(a: Vector2, b: Vector2) -> float:
	var d := b - a
	var beste := 1.0
	for k: Array in DEKKING:
		var m: Vector2 = k[0]
		var h: Vector2 = k[1] * 0.5
		var van := 0.0
		var tot := 1.0
		for as_nr in 2:
			if absf(d[as_nr]) < 0.0001:
				if absf(a[as_nr] - m[as_nr]) > h[as_nr]:
					van = 2.0
				continue
			var t1 := (m[as_nr] - h[as_nr] - a[as_nr]) / d[as_nr]
			var t2 := (m[as_nr] + h[as_nr] - a[as_nr]) / d[as_nr]
			van = maxf(van, minf(t1, t2))
			tot = minf(tot, maxf(t1, t2))
		if van <= tot:
			beste = minf(beste, van)
	return beste


## De kegel op de grond, als waaier in wereldmeters: eerst de bewaker, dan de rand. De kratten happen er een stuk uit.
func kegel(i: int) -> PackedVector2Array:
	var v := mensen[i]
	var q := v.pos - Gevangenis.MIDDEN
	var h := Gevangenis.MAAT * 0.5 - Vector2(0.8, 0.8)
	var uit := PackedVector2Array([v.pos])
	for k in 15:
		var rand := q + Vector2.from_angle(v.hoek + lerpf(-HOEK, HOEK, k / 14.0)) * ZICHT
		rand = q + (rand - q) * vrij(q, rand)
		uit.append(Gevangenis.plek(rand.clamp(Vector2(-h.x, -h.y + Gevangenis.CEL), h)))
	return uit


func kleur(i: int) -> Color:
	return Color(1.0, 0.85, 0.2, 0.28).lerp(Color(1.0, 0.15, 0.1, 0.5), argwaan[i])
