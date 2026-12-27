class_name PopModel
extends RefCounted
## De vorm van alle poppetjes: de speler, het team en de mensen op straat gebruiken dezelfde maten.
## Een arm of been bestaat uit twee stukken met een gewricht ertussen. Alle maten in meters, neus naar +x.

const HEUP := 0.85                   ## hoogte van de gewrichten
const KNIE := 0.455
const SCHOUDER := 1.32
const ELLEBOOG := 1.04
const HAND := 0.76
const BEEN_Z := 0.095                ## zo ver uit het midden
const ARM_Z := 0.256
const SCHOEN := Color(0.12, 0.12, 0.14)

## Ringen van een lichaamsdeel: [hoogte, straal vooruit, straal opzij]
const ROMP := [[0.93, 0.122, 0.172], [1.0, 0.124, 0.174], [1.2, 0.136, 0.205], [1.32, 0.126, 0.236], [1.385, 0.1, 0.228], [1.405, 0.055, 0.06]]
const HEUPEN := [[0.76, 0.08, 0.12], [0.82, 0.118, 0.168], [0.96, 0.12, 0.17]]
const NEK := [[1.34, 0.066, 0.07], [1.5, 0.058, 0.06]]
const HOOFD := [[1.462, 0.09, 0.085], [1.505, 0.142, 0.13], [1.755, 0.15, 0.14]]
const DIJ := [[0.89, 0.06, 0.05], [0.82, 0.088, 0.08], [0.5, 0.08, 0.075], [0.425, 0.05, 0.045]]
const SCHEEN := [[0.51, 0.04, 0.04], [0.465, 0.08, 0.075], [0.32, 0.077, 0.072], [0.07, 0.075, 0.069]]
const MOUW := [[1.393, 0.045, 0.045], [1.365, 0.069, 0.066], [1.24, 0.071, 0.064], [1.09, 0.068, 0.06]]
const BOVENARM := [[1.13, 0.052, 0.046], [1.0, 0.047, 0.042]]
const ONDERARM := [[1.08, 0.03, 0.03], [1.045, 0.052, 0.047], [0.83, 0.04, 0.036]]
const HANDJE := [[0.84, 0.033, 0.028], [0.785, 0.052, 0.034], [0.715, 0.03, 0.02]]


## Een rond of hoekig stuk van ringen boven elkaar. hoekig: 1 = rond, 0,5 = een blok met schuine hoeken.
static func stuk(st: SurfaceTool, ringen: Array, m: Vector3, n := 6, hoekig := 1.0, dicht := false) -> void:
	var p := []
	var nor := []
	for r in ringen.size():
		var rij := PackedVector3Array()
		var rij_n := PackedVector3Array()
		var boven: Array = ringen[mini(r + 1, ringen.size() - 1)]
		var onder: Array = ringen[maxi(r - 1, 0)]
		var helling: float = (onder[1] - boven[1]) / (boven[0] - onder[0])
		for i in n:
			var h := (i + 0.5) * TAU / n
			var c := cos(h)
			var s := sin(h)
			rij.append(m + Vector3(signf(c) * pow(absf(c), hoekig) * ringen[r][1], ringen[r][0], signf(s) * pow(absf(s), hoekig) * ringen[r][2]))
			rij_n.append(Vector3(c, clampf(helling, -1.5, 1.5), s).normalized())
		p.append(rij)
		nor.append(rij_n)
	for r in ringen.size() - 1:
		for i in n:
			var j := (i + 1) % n
			_drie(st, [p[r][i], p[r][j], p[r + 1][j]], [nor[r][i], nor[r][j], nor[r + 1][j]])
			_drie(st, [p[r][i], p[r + 1][j], p[r + 1][i]], [nor[r][i], nor[r + 1][j], nor[r + 1][i]])
	if dicht:                                      # bovenkant
		var top: PackedVector3Array = p[-1] if ringen[-1][0] > ringen[0][0] else p[0]
		for i in range(1, n - 1):
			_drie(st, [top[0], top[i], top[i + 1]], [Vector3.UP, Vector3.UP, Vector3.UP])


static func blok(st: SurfaceTool, maat: Vector3, m: Vector3) -> void:
	var h := maat * 0.5
	for as_nr in 3:
		for kant: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[as_nr] = kant
			var u := Vector3.ZERO
			u[(as_nr + 1) % 3] = h[(as_nr + 1) % 3]
			var v := Vector3.ZERO
			v[(as_nr + 2) % 3] = h[(as_nr + 2) % 3]
			var o := m + n * h[as_nr]
			_drie(st, [o - u - v, o + u - v, o + u + v], [n, n, n])
			_drie(st, [o - u - v, o + u + v, o - u + v], [n, n, n])


## Een driehoek met de goede draairichting (in Godot met de klok mee van buiten gezien).
static func _drie(st: SurfaceTool, p: Array, n: Array) -> void:
	var goed: bool = (p[1] - p[0]).cross(p[2] - p[0]).dot(n[0] + n[1] + n[2]) < 0.0
	for i: int in [0, 1, 2] if goed else [0, 2, 1]:
		st.set_normal(n[i])
		st.add_vertex(p[i])
