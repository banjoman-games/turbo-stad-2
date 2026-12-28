class_name Treinkraan
extends RefCounted
## Een trein aan de magneet (Magneet.kraan). De gepakte wagon hangt zoals een container (een gewone `Magneet.Bak`, dus hij
## botst en rust hetzelfde); de andere wagons bungelen eraan. Daarvoor heeft de trein vier `knopen`: de uiteinden en de
## koppelingen, als punten aan een touwtje. Losgelaten vallen ze, en waar hij ligt blijft hij liggen tot je hem weer op
## het spoor zet, of tot je ver weg bent.

const LANG := Spoor.WAGEN.x + 0.6
const VAL := 14.0
const TE_VER := 380.0               ## dan zetten de Spoorwegen hem stiekem weer op de rails (m)
const TERUG_TIJD := 1.3
const ZWAAR := 17.0                 ## harder vlieg je niet met een trein eraan (m/s)
const PRAAT := ["Conducteur: \"Dames en heren, we hebben een kleine hoogtevertraging.\"", "Reiziger: \"Ik wilde een plek aan het raam, maar niet zo!\"",
	"Conducteur: \"Denk aan het gat tussen trein en perron. Het is nu veertig meter.\"", "Reiziger: \"Mijn koffie loopt OMHOOG!\"",
	"Conducteur: \"Kaartjes, alstublieft. Ja, ook als u aan de gordijnen hangt.\"", "Reiziger: \"Stopt deze trein ook in het ziekenhuis?\"", "Machinist: \"Ik stuur naar links, maar er gebeurt niks!\""]
const UITSTAP := ["Ik neem voortaan de fiets.", "Nog steeds beter dan de bus.", "Is dit Niksveld Centraal?", "Ik wil mijn € 6 terug!"]

enum Staat {HANGT, VALT, LIGT, TERUG}

class Los:                           ## een trein die niet meer rijdt
	var trein: Spoor.Trein
	var staat := Staat.HANGT
	var wagon := 1                   ## deze zit aan de magneet
	var oud := PackedVector3Array()  ## waar de knopen de vorige tik waren
	var tijd := 0.0
	var stil := 0.0
	var kant := Vector3.ZERO
	var van := PackedVector3Array()  ## bij TERUG: hiervandaan...
	var naar := PackedVector3Array() ## ...naar deze plek op het spoor
	var f := 0.0                     ## ...en daar gaat de dienstregeling verder

var losse: Array[Los] = []
var hangt: Los
var bak: Magneet.Bak
var _praat := 0.0
var _net: Spoor.Trein                ## net losgelaten: niet meteen weer pakken
var _spel: Spel


func _init(spel: Spel) -> void:
	_spel = spel


func _wagon_onder(p: Vector2) -> Array:
	for t in _spel.spoor.treinen:
		for k in Spoor.WAGENS:
			var l := t.lagen[k]
			if l.pos.distance_squared_to(p) < 90.0 and Gebouwen._binnen(l, p, 0.2) and l.top < _spel.auto.hoogte + 0.1:
				return [t, k]
	return []


## Zo hoog ligt de trein onder de magneet: daar rust hij op.
func dak(p: Vector2) -> float:
	var w := _wagon_onder(p)
	return (w[0] as Spoor.Trein).lagen[w[1]].top if not w.is_empty() else -INF


## Ligt de magneet op een trein? Dan zit die vast.
func probeer(p: Vector2, onderkant: float) -> bool:
	var w := _wagon_onder(p)
	if w.is_empty():
		_net = null
		return false
	var t: Spoor.Trein = w[0]
	if t == _net or absf(t.lagen[w[1]].top - onderkant) > 0.5 or losse.any(func(x): return x.trein == t and x.staat != Staat.LIGT):
		return false
	_pak(t, w[1])
	return true


func _pak(t: Spoor.Trein, k: int) -> void:
	var x: Los
	for y in losse:
		if y.trein == t:
			x = y
	if x == null:
		x = Los.new()
		x.trein = t
		losse.append(x)
		_spel.politie.misdaad(2.0)
	_spel.spoor.haal_weg(t)
	for l in t.lagen:
		_spel.gebouwen.los.erase(l)
	x.staat = Staat.HANGT
	x.wagon = k
	x.oud = t.knopen.duplicate()
	hangt = x
	var l := t.lagen[k]
	bak = Magneet.Bak.new()
	bak.trein = true
	bak.hoog = Spoor.WAGEN.z - 0.3
	bak.laag = Gebouwen.Laag.new()
	bak.laag.maat = Vector2(Spoor.WAGEN.x, Spoor.WAGEN.y)
	bak.laag.pos = l.pos
	bak.laag.hoek = l.hoek
	bak.laag.top = l.top
	bak.laag.bodem = l.top - bak.hoog
	_praat = 5.0
	_spel.geluid.emit("klap", l.pos, 1.0)
	_spel.melding.emit("KLAK! Je hebt... een TREIN! G = loslaten (boven het spoor: weer op de rails)")


## G: loslaten. Boven het spoor springt hij vanzelf weer op de rails.
func laat_los() -> void:
	var x := hangt
	hangt = null
	bak = null
	_net = x.trein
	_spel.geluid.emit("klik", x.trein.lagen[1].pos, 0.8)
	if not _op_rails(x, 6.0):
		x.staat = Staat.VALT
		x.tijd = 0.0
		x.stil = 0.0


func tik(dt: float) -> void:
	for x in losse.duplicate():
		x.tijd += dt
		match x.staat:
			Staat.HANGT:
				if x != hangt:
					x.staat = Staat.VALT
					continue
				_touw(x, dt)
				_praat -= dt
				if _praat <= 0.0:
					_praat = 9.0
					_spel.melding.emit(PRAAT.pick_random())
			Staat.VALT:
				_touw(x, dt)
				_val(x, dt)
			Staat.LIGT:
				if x.trein.lagen[1].pos.distance_to(_spel.speler_pos()) > TE_VER:
					_herstel(x)
			Staat.TERUG:
				var d := smoothstep(0.0, 1.0, x.tijd / TERUG_TIJD)
				for i in x.trein.knopen.size():
					x.trein.knopen[i] = x.van[i].lerp(x.naar[i], d) + Vector3(0, sin(d * PI) * 1.2, 0)
				_zet_lagen(x.trein)
				if x.tijd >= TERUG_TIJD:
					losse.erase(x)
					_spel.spoor.zet_terug(x.trein, x.f)
					_spel.geluid.emit("klap", x.trein.lagen[1].pos, 0.8)


# ---------------------------------------------------------------- het touwtje

func _touw(x: Los, dt: float) -> void:
	var k := x.trein.knopen
	var vast := [false, false, false, false]
	if x == hangt:                                   # deze wagon hangt recht onder de magneet
		var l := bak.laag
		var langs := Vector2.from_angle(l.hoek) * LANG * 0.5
		for i in 2:
			var p := l.pos + langs * (i * 2 - 1)
			x.oud[x.wagon + i] = k[x.wagon + i]
			k[x.wagon + i] = Vector3(p.x, l.bodem - 0.3, p.y)
			vast[x.wagon + i] = true
	for i in k.size():
		if vast[i]:
			continue
		var v := (k[i] - x.oud[i]) * 0.985
		if k[i].y < 0.0 and _spel.terrein.hoogte(Vector2(k[i].x, k[i].z)) < 0.0:
			v *= 0.9                                 # onder water
		x.oud[i] = k[i]
		k[i] += v.limit_length(0.9) + Vector3(0, -VAL * dt * dt, 0)
	for i in k.size():
		if not vast[i]:
			var h := _duw(k[i])
			k[i] += h
	for i in k.size() - 1:                           # ook halverwege een wagon zit er een muur in de weg
		var m := (k[i] + k[i + 1]) * 0.5
		if vast[i] and vast[i + 1]:
			continue
		var h := _duw(m)
		if h != Vector3.ZERO:
			for j in 2:
				if not vast[i + j]:
					k[i + j] += h
	for keer in 8:
		for i in k.size() - 1:
			if vast[i] and vast[i + 1]:
				continue
			var d := k[i + 1] - k[i]
			var mis := d * (1.0 - LANG / maxf(d.length(), 0.01))
			if vast[i]:
				k[i + 1] -= mis
			elif vast[i + 1]:
				k[i] += mis
			else:
				k[i] += mis * 0.5
				k[i + 1] -= mis * 0.5
		for i in k.size():
			if not vast[i]:
				var vloer := _vloer(k[i], x.oud[i].y)
				if k[i].y < vloer:
					k[i].y = vloer
					x.oud[i].x = lerpf(x.oud[i].x, k[i].x, 0.12)          # wrijving
					x.oud[i].z = lerpf(x.oud[i].z, k[i].z, 0.12)
					x.oud[i].y = vloer
	x.trein.knopen = k
	_zet_lagen(x.trein)


## Weg uit een muur, alleen opzij.
func _duw(p: Vector3) -> Vector3:
	var d := _spel.gebouwen.botsing(Vector2(p.x, p.z), 1.4, p.y + 0.4)
	return Vector3(d.x, 0, d.y)


func _vloer(p: Vector3, was: float) -> float:
	var q := Vector2(p.x, p.z)
	return maxf(_spel.terrein.hoogte(q), _spel.gebouwen.dak(q, maxf(p.y, was) + 0.8))


func _zet_lagen(t: Spoor.Trein) -> void:
	for i in Spoor.WAGENS:
		var a := t.knopen[i]
		var b := t.knopen[i + 1]
		var plat := Vector2(b.x - a.x, b.z - a.z)
		var l := t.lagen[i]
		l.pos = Vector2(a.x + b.x, a.z + b.z) * 0.5
		if plat.length() > 1.0:
			l.hoek = plat.angle()
		l.maat = Vector2(clampf(plat.length() - 0.6, Spoor.WAGEN.z, Spoor.WAGEN.x), Spoor.WAGEN.y)
		l.bodem = minf(a.y, b.y) + 0.3
		l.top = maxf(a.y, b.y) + Spoor.WAGEN.z


func _val(x: Los, dt: float) -> void:
	var k := x.trein.knopen
	var snelst := 0.0
	var laagst := INF
	for i in k.size():
		snelst = maxf(snelst, k[i].distance_to(x.oud[i]))
	for l in x.trein.lagen:
		laagst = minf(laagst, l.bodem)
		_spel.magneet._plet(l)
	if x.stil == 0.0 and snelst < 0.12 and x.tijd > 0.3:
		_spel.geluid.emit("klap", x.trein.lagen[1].pos, 1.0)
	x.stil = x.stil + dt if snelst < 0.012 else maxf(x.stil, 0.001) if snelst < 0.12 else 0.0
	if x.stil < 0.4 and x.tijd < 9.0:
		return
	var midden := x.trein.lagen[1].pos
	if x.trein.lagen.any(func(l): return l.bodem < -1.5 and _spel.terrein.hoogte(l.pos) < -1.5):
		_spel.geluid.emit("plons", midden, 1.0)
		_spel.melding.emit("Blub. De Spoorwegen vissen hem op. \"Vandaag rijden er duikboten in plaats van treinen.\"")
		_herstel(x)
	elif not _op_rails(x, 1.5):
		x.staat = Staat.LIGT
		_spel.gebouwen.los.append_array(x.trein.lagen)
		_spel.melding.emit("Conducteur: \"Eindpunt! Echt waar. Iedereen eruit!\"")
		_iedereen_eruit(x.trein)


func _iedereen_eruit(t: Spoor.Trein) -> void:
	for i in Spoor.WAGENS:
		var l := t.lagen[i]
		if l.pos.distance_to(_spel.speler_pos()) > 90.0:
			continue
		var p := l.pos + Vector2.from_angle(l.hoek).orthogonal() * 3.0
		var h := _spel.grond_onder(p, l.bodem + 1.0)
		if absf(h - l.bodem) < 1.5 and not Terrein.is_water(h):
			_spel.voetgangers.boze_bestuurder(p, h, _spel.verkeer.banen.dichtstbij(p, Vector2.ZERO).weg, UITSTAP.pick_random())


# ---------------------------------------------------------------- terug op het spoor

## Hangt of ligt de gepakte wagon vlak boven het spoor, dan gaat de hele trein terug. False = nee.
func _op_rails(x: Los, hoog: float) -> bool:
	var sp := _spel.spoor
	var l := x.trein.lagen[x.wagon]
	var s := sp.dichtste_s(l.pos)
	var boven := l.bodem - sp.hoogte(s)
	if l.pos.distance_to(sp.pos(s)) > 5.0 or boven < -0.5 or boven > hoog:
		return false
	x.f = sp.vind_f(x.trein, s - (x.wagon - 1) * LANG)
	x.van = x.trein.knopen.duplicate()
	x.naar = sp.knopen_bij(x.f)
	x.staat = Staat.TERUG
	x.tijd = 0.0
	_spel.verdien(500, "Klik-klak, weer op de rails! De Spoorwegen zijn zo blij dat ze niet vragen wie het was")
	return true


func _herstel(x: Los) -> void:
	losse.erase(x)
	if _net == x.trein:
		_net = null
	for l in x.trein.lagen:
		_spel.gebouwen.los.erase(l)
	_spel.spoor.zet_terug(x.trein, -1.0)


## Alle treinen weer gewoon volgens het boekje (ander spel, nieuwe missie). Wat aan de magneet hangt, blijft hangen.
func herstel(alles := false) -> void:
	if alles:
		hangt = null
		bak = null
		_net = null
	for x in losse.duplicate():
		if x != hangt:
			_herstel(x)
