class_name Hekken
extends RefCounted
## Hekken om het vliegveld (en om de weilanden). Auto's houden ze tegen, maar te voet klim je eroverheen:
## loop ertegenaan en blijf lopen (Spel._tik_klim). Een hek bestaat uit stukken van hoogstens 8 m; elk stuk
## is een `Laag` met `klim = true` in het botsrooster van Gebouwen.

const HOOG := 2.3
const DIK := 0.3
## De hoeken van het vliegveldhek, met de klok mee. Rechts loopt het langs de bocht in de weg.
const HOEKEN: Array[Vector2] = [Vector2(2153, 838), Vector2(2264, 838), Vector2(2288, 880), Vector2(2288, 1100), Vector2(2262, 1160), Vector2(2225, 1203), Vector2(2153, 1203)]
const POORT := Vector2(2288, 1044.5)
const POORT_BREED := 9.0
const OPRIT := Rect2(2282, 1040, 26, 9)

var lijnen: Array = []              ## [van, naar] van het vliegveldhek, voor de weergaven
var poort: Gebouwen.Laag
var open := 0.0                     ## 0 = dicht .. 1 = open
var _gebouwen: Gebouwen
var _gezegd := false


func _init(gebouwen: Gebouwen) -> void:
	_gebouwen = gebouwen
	var x := POORT.x
	var t := gebouwen.terminal.lagen[0]
	# De terminal zit zelf in het hek: aan de straatkant naar binnen, aan de andere kant de vliegtuigen.
	for i in HOEKEN.size():
		if i != 2:
			lijnen.append([HOEKEN[i], HOEKEN[(i + 1) % HOEKEN.size()]])
	lijnen.append_array([[HOEKEN[2], Vector2(x, t.pos.y - t.maat.y * 0.5)], [Vector2(x, t.pos.y + t.maat.y * 0.5), POORT - Vector2(0, POORT_BREED * 0.5)],
		[POORT + Vector2(0, POORT_BREED * 0.5), HOEKEN[3]]])
	for l: Array in lijnen:
		maak(l[0], l[1], Vliegveld.HOOGTE, Vliegveld.HOOGTE + HOOG)
	poort = maak(POORT - Vector2(0, POORT_BREED * 0.5), POORT + Vector2(0, POORT_BREED * 0.5), Vliegveld.HOOGTE, Vliegveld.HOOGTE + HOOG, 20.0)[0]


## Zet een hek neer van a naar b; geeft de stukken terug.
func maak(a: Vector2, b: Vector2, grond: float, top: float, stuk := 8.0) -> Array[Gebouwen.Laag]:
	var uit: Array[Gebouwen.Laag] = []
	var n := maxi(1, ceili(a.distance_to(b) / stuk))
	for i in n:
		var p := a.lerp(b, float(i) / n)
		var q := a.lerp(b, float(i + 1) / n)
		var l := Gebouwen.Laag.new()
		l.pos = (p + q) * 0.5
		l.hoek = (q - p).angle()
		l.maat = Vector2(p.distance_to(q), DIK)
		l.bodem = grond - 1.5
		l.top = top
		l.klim = true
		_gebouwen._in_rooster(l)
		uit.append(l)
	return uit


## Ligt p op het vliegveld, binnen het hek?
static func binnen(p: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(p, HOEKEN)


## De poort gaat open voor piloten en voor de politie, en van binnenuit voor iedereen.
func tik(dt: float, spel: Spel) -> void:
	var p := spel.speler_pos()
	var ver := p.distance_to(POORT)
	if ver > 60.0 and open <= 0.0:
		return
	var a := spel.auto
	var bij := ver < 15.0 and not spel.te_voet and not a.in_lucht
	var mag := binnen(p) or a.soort == Auto.Soort.POLITIE or spel.bezit.voertuigen.any(func(v): return v.vliegt)
	if bij and not mag and not _gezegd:
		_gezegd = true
		spel.melding.emit("De poort is alleen voor piloten met een eigen toestel. Te voet kun je over het hek klimmen...")
	if ver > 30.0:
		_gezegd = false
	var dicht_mag := spel.wagenpark.rond(POORT, 7.0).is_empty()
	open = move_toward(open, 1.0 if bij and mag else 0.0 if dicht_mag else open, dt * 0.9)
	poort.top = poort.bodem if open > 0.75 else Vliegveld.HOOGTE + HOOG
