class_name Rijbanen
extends RefCounted
## Het wegennet voor het verkeer: elke straat heeft twee rijstroken (rechts rijden), die van
## kruispunt naar kruispunt lopen. Over een kruispunt gaat een vloeiende bocht (kruising()).

const BOCHT_G := 3.2                ## zoveel zijwaartse versnelling vindt een bestuurder prettig (m/s²)
const REM := 3.0                    ## zo rustig remmen ze voor een bocht (m/s²)

class Pad:
	## Een lijn om te volgen: een rijstrook, of een bocht over een kruispunt.
	var punten := PackedVector2Array()
	var meters := PackedFloat32Array()    ## afstand vanaf het begin, per punt
	var vmax := PackedFloat32Array()      ## maximale snelheid per punt (bochten, en remmen ervoor)
	var lengte := 0.0
	var is_kruising := false
	var van := -1                         ## kruispunt-nummers
	var naar := -1
	var weg := -1                         ## nummer in Wegen.wegen (alleen rijstroken)
	var tegen: Pad                        ## de rijstrook de andere kant op

	func op(s: float) -> Vector2:
		var i := _stuk(s)
		var d := meters[i + 1] - meters[i]
		return punten[i].lerp(punten[i + 1], clampf((s - meters[i]) / maxf(d, 0.001), 0.0, 1.0))

	func snelheid_op(s: float) -> float:
		return vmax[_stuk(s)]

	func _stuk(s: float) -> int:
		return clampi(meters.bsearch(s) - 1, 0, punten.size() - 2)

	## Plek op het pad die het dichtst bij p ligt.
	func dichtstbij(p: Vector2) -> float:
		var beste := 0
		for i in punten.size():
			if punten[i].distance_squared_to(p) < punten[beste].distance_squared_to(p):
				beste = i
		return meters[beste]

	func reken(top: float, eind: float) -> void:
		var n := punten.size()
		meters.resize(n)
		vmax.resize(n)
		for i in range(1, n):
			meters[i] = meters[i - 1] + punten[i].distance_to(punten[i - 1])
		lengte = meters[n - 1]
		for i in n:
			var v := top
			if i > 0 and i < n - 1:
				var draai := absf((punten[i] - punten[i - 1]).angle_to(punten[i + 1] - punten[i]))
				var kromming := draai / maxf((meters[i + 1] - meters[i - 1]) * 0.5, 0.1)
				if kromming > 0.001:
					v = minf(top, sqrt(BOCHT_G / kromming))
			vmax[i] = maxf(v, 3.0)
		vmax[n - 1] = minf(vmax[n - 1], eind)
		# Van achter naar voren: op tijd afremmen voor wat komt.
		for i in range(n - 2, -1, -1):
			vmax[i] = minf(vmax[i], sqrt(vmax[i + 1] * vmax[i + 1] + 2.0 * REM * (meters[i + 1] - meters[i])))

var stroken: Array[Pad] = []
var uit := {}                       ## kruispunt-nummer -> Array[Pad] die daar beginnen
var _wegen: Wegen


func _init(wegen: Wegen) -> void:
	_wegen = wegen
	for w in wegen.wegen.size():
		var weg := wegen.wegen[w]
		var n := weg.punten.size()
		# Welke kruispunten liggen op deze weg, en bij welk punt?
		var op_weg := []                       # [punt-nummer, kruispunt]
		for k in wegen.kruispunten.size():
			var p := wegen.kruispunten[k].pos
			var beste := 0
			for i in n:
				if weg.punten[i].distance_squared_to(p) < weg.punten[beste].distance_squared_to(p):
					beste = i
			if weg.punten[beste].distance_to(p) < 5.0:
				op_weg.append([beste, k])
		op_weg.sort_custom(func(a, b): return a[0] < b[0])
		for i in op_weg.size() - 1:
			_straat(w, weg.punten.slice(op_weg[i][0], op_weg[i + 1][0] + 1), op_weg[i][1], op_weg[i + 1][1])
		# De kustweg is een rondje: het laatste stuk loopt door over het begin.
		if op_weg.size() > 1 and weg.punten[0].distance_to(weg.punten[n - 1]) < 5.0:
			_straat(w, weg.punten.slice(op_weg[-1][0], n - 1) + weg.punten.slice(0, op_weg[0][0] + 1), op_weg[-1][1], op_weg[0][1])


func _straat(w: int, midden: PackedVector2Array, a: int, b: int) -> void:
	var weg := _wegen.wegen[w]
	var top: float = {Wegen.Soort.STRAAT: 9.0, Wegen.Soort.HOOFDWEG: 12.0, Wegen.Soort.BERGWEG: 9.0}[weg.soort]
	if midden[midden.size() / 2].distance_to(Terrein.STAD_MIDDEN) > Terrein.STAD_STRAAL + 40.0 and weg.soort == Wegen.Soort.HOOFDWEG:
		top = 17.0                              # buiten de bebouwde kom
	var heen := _strook(midden, a, b, weg.breedte * 0.25, top)
	var omgekeerd := midden.duplicate()
	omgekeerd.reverse()
	var terug := _strook(omgekeerd, b, a, weg.breedte * 0.25, top)
	if heen == null or terug == null:
		return
	heen.tegen = terug
	terug.tegen = heen
	for s: Pad in [heen, terug]:
		s.weg = w
		stroken.append(s)
		if not uit.has(s.van):
			uit[s.van] = []
		uit[s.van].append(s)


func _strook(midden: PackedVector2Array, a: int, b: int, opzij: float, top: float) -> Pad:
	var s := Pad.new()
	s.van = a
	s.naar = b
	var ka := _wegen.kruispunten[a]
	var kb := _wegen.kruispunten[b]
	var n := midden.size()
	for i in n:
		if midden[i].distance_to(ka.pos) < ka.straal + 1.0 or midden[i].distance_to(kb.pos) < kb.straal + 1.5:
			continue
		var voor := (midden[mini(i + 1, n - 1)] - midden[maxi(i - 1, 0)]).normalized()
		s.punten.append(midden[i] - voor.orthogonal() * opzij)     # rechts van het midden
	if s.punten.size() < 3:
		return null
	s.reken(top, 7.0)
	return s


## De bocht over het kruispunt, van het eind van de ene naar het begin van de andere rijstrook.
func kruising(van: Pad, naar: Pad) -> Pad:
	var p := Pad.new()
	p.is_kruising = true
	p.van = van.naar
	p.naar = van.naar
	var a := van.punten[-1]
	var d := naar.punten[0]
	var f := a.distance_to(d) * 0.4
	var b := a + (a - van.punten[-2]).normalized() * f
	var c := d - (naar.punten[1] - d).normalized() * f
	for i in 11:
		p.punten.append(a.bezier_interpolate(b, c, d, i / 10.0))
	p.reken(9.0, 9.0)
	return p
