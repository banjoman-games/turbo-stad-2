extends SceneTree
## Maakt van de modellen uit de Kenney Car Kit (CC0, assets/autos/bron) lichte auto's voor het spel:
##   <naam>.res = één mesh met vertexkleuren en eenvoudiger versies voor ver weg (LOD); alpha 1 = lak, 0 = vaste kleur
##   <naam>.png = van bovenaf voor 2D: bovenste helft de vaste kleuren, onderste helft de lak in grijs
## Draaien:  godot --headless --path . -s gereedschap/maak_autos.gd   en daarna  godot --headless --path . --import

const BRON := "res://assets/autos/bron/"
const DOEL := "res://assets/autos/"
const PXM := 30                      ## pixels per meter in het plaatje
const FIJN := 3                      ## zoveel keer fijner rekenen, voor gladde randen
## naam: [lengte, breedte (zonder spiegels), hoogte-factor, vakje van de lak in colormap.png]
const MODELLEN := {
	"sedan": [4.4, 1.9, 1.32, Vector2i(13, 1)], "suv": [4.4, 1.95, 1.4, Vector2i(7, 1)], "suv-luxury": [4.4, 1.95, 1.36, Vector2i(9, 1)],
	"truck": [4.6, 1.95, 1.38, Vector2i(7, 1)], "van": [4.4, 1.95, 1.45, Vector2i(15, 1)],
	"sedan-sports": [4.3, 1.95, 1.18, Vector2i(13, 1)], "hatchback-sports": [4.3, 1.95, 1.22, Vector2i(7, 1)],
	"taxi": [4.4, 1.9, 1.32, Vector2i(9, 1)], "police": [4.4, 1.95, 1.3, Vector2i(13, 2)], "delivery": [5.3, 2.1, 1.5, Vector2i(7, 1)],
	"tractor": [3.9, 2.1, 1.6, Vector2i(9, 1)],
	"ambulance": [5.3, 2.1, 1.5, Vector2i(13, 2)], "firetruck": [6.4, 2.35, 1.75, Vector2i(13, 1)], "garbage-truck": [6.3, 2.35, 1.75, Vector2i(7, 1)]}
## Blauwe (en bij de politie rode) lampen boven deze hoogte in het model gaan eruit: die tekent Autos3D zelf, want ze knipperen.
const ZWAAILAMPEN := {"police": 1.2, "ambulance": 1.25, "firetruck": 1.45}
const GLAS := Vector2i(1, 3)

var _plaat: Image


func _init() -> void:
	_plaat = Image.load_from_file(BRON + "Textures/colormap.png")
	_plaat.convert(Image.FORMAT_RGBA8)
	for naam: String in MODELLEN:
		_maak(naam, MODELLEN[naam])
	quit()


func _maak(naam: String, m: Array) -> void:
	var doc := GLTFDocument.new()
	var staat := GLTFState.new()
	if doc.append_from_file(BRON + naam + ".glb", staat) != OK:
		push_error("Kan niet lezen: " + naam)
		return
	var boom := doc.generate_scene(staat)
	var delen: Array[MeshInstance3D] = []
	for n: MeshInstance3D in boom.find_children("*", "MeshInstance3D", true, false):
		delen.append(n)
	var doos := AABB()
	for n in delen:
		var b := _plek(n, boom) * n.mesh.get_aabb()
		doos = b if doos.size == Vector3.ZERO else doos.merge(b)
	var midden := doos.get_center()
	var schaal := Vector3(m[1] / 1.5 if naam not in ["sedan-sports", "hatchback-sports", "delivery", "tractor"] else m[1] / 1.4, m[2], m[0] / doos.size.z)
	var p := PackedVector3Array()
	var nor := PackedVector3Array()
	var kl := PackedColorArray()
	var ix := PackedInt32Array()
	var uv1 := PackedVector2Array()      # wielen: het midden, zie lak.gdshader
	var uv2 := PackedVector2Array()
	for n in delen:
		var t := _plek(n, boom)
		var wiel := n.name.begins_with("wheel")
		var draait := wiel and n.name != "wheel-back"      # dat is het reservewiel achterop de suv: hangt stil
		for s in n.mesh.get_surface_count():
			var a := n.mesh.surface_get_arrays(s)
			var begin := p.size()
			var weg := {}
			for i in a[Mesh.ARRAY_VERTEX].size():
				var q: Vector3
				var r: Vector3 = (t.basis * a[Mesh.ARRAY_NORMAL][i]).normalized()
				if wiel:                                    # wielen blijven rond
					var o := t.origin - Vector3(midden.x, 0, midden.z)
					q = o * schaal + t.basis * a[Mesh.ARRAY_VERTEX][i] * schaal.y
				else:
					q = (t * a[Mesh.ARRAY_VERTEX][i] - Vector3(midden.x, 0, midden.z)) * schaal
					r = (r / schaal).normalized()
				p.append(Vector3(q.z, q.y, -q.x))           # de neus van +z naar +x
				nor.append(Vector3(r.z, r.y, -r.x))
				kl.append(Color.BLACK)
				var as_plek := (t.origin - Vector3(midden.x, 0, midden.z)) * schaal
				uv1.append(Vector2(as_plek.z, as_plek.y) if draait else Vector2.ZERO)
				uv2.append(Vector2(-as_plek.x, 2.0 if as_plek.z > 0.0 else 1.0) if draait else Vector2.ZERO)
			var lijst: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for i in range(0, lijst.size(), 3):
				var uv: Vector2 = (a[Mesh.ARRAY_TEX_UV][lijst[i]] + a[Mesh.ARRAY_TEX_UV][lijst[i + 1]] + a[Mesh.ARRAY_TEX_UV][lijst[i + 2]]) / 3.0
				var vak := Vector2i(int(uv.x * 16.0), int(uv.y * 4.0))
				var hoog := p[begin + lijst[i]].y
				if vak in [Vector2i(5, 3), Vector2i(7, 3)] and hoog > ZWAAILAMPEN.get(naam, 99.0) * schaal.y:
					for k in 3:
						weg[lijst[i + k]] = true            # de zwaailampen tekent het spel zelf (die knipperen)
					continue
				for k in 3:
					var v: int = lijst[i + k]
					ix.append(begin + v)
					kl[begin + v] = _kleur(a[Mesh.ARRAY_TEX_UV][v], vak, m[3], wiel)
			if not weg.is_empty():
				var lampen: Array[AABB] = []              # punten die bij elkaar horen = één lamp
				for v: int in weg:
					var doosje := AABB(p[begin + v], Vector3.ZERO)
					for k in range(lampen.size() - 1, -1, -1):
						if lampen[k].grow(0.3).intersects(doosje.grow(0.01)):
							doosje = doosje.merge(lampen[k])
							lampen.remove_at(k)
					lampen.append(doosje)
				for lamp in lampen:
					print("   zwaailamp: midden ", lamp.get_center(), " maat ", lamp.size)
	boom.free()
	var im := ImporterMesh.new()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = p
	arr[Mesh.ARRAY_NORMAL] = nor
	arr[Mesh.ARRAY_COLOR] = kl
	arr[Mesh.ARRAY_TEX_UV] = uv1
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = ix
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr)
	im.generate_lods(25.0, 60.0, [])
	var lods := []
	for i in im.get_surface_lod_count(0):
		lods.append(im.get_surface_lod_indices(0, i).size() / 3)
	var mesh := im.get_mesh()
	ResourceSaver.save(mesh, DOEL + naam + ".res", ResourceSaver.FLAG_COMPRESS)
	print(naam, "  ", ix.size() / 3, " driehoeken, ver weg ", lods, "  ", mesh.get_aabb())
	_van_boven(naam, p, kl, nor, ix)


func _plek(n: Node3D, boom: Node) -> Transform3D:
	var t := n.transform
	var o := n.get_parent()
	while o != boom and o is Node3D:
		t = (o as Node3D).transform * t
		o = o.get_parent()
	return t


func _kleur(uv: Vector2, vak: Vector2i, lak: Vector2i, wiel: bool) -> Color:
	# Binnen het vakje blijven: op de rand zit al de kleur van de buren.
	var x := clampi(int(uv.x * _plaat.get_width()), vak.x * 32 + 2, vak.x * 32 + 29)
	var y := clampi(int(uv.y * _plaat.get_height()), vak.y * 128 + 2, vak.y * 128 + 125)
	var k := _plaat.get_pixel(x, y)
	if vak == lak and not wiel:
		var top := _plaat.get_pixel(vak.x * 32 + 16, vak.y * 128 + 2)
		var g := lerpf(1.0, clampf(k.get_luminance() / top.get_luminance(), 0.0, 1.0), 0.6)    # verloop iets zachter
		return Color(g, g, g, 1.0)
	if vak == GLAS:
		k = k * Color(0.62, 0.78, 0.9)
	return Color(k.r, k.g, k.b, 0.0)


## Het model van bovenaf, met een beetje licht van linksboven.
func _van_boven(naam: String, p: PackedVector3Array, kl: PackedColorArray, nor: PackedVector3Array, ix: PackedInt32Array) -> void:
	var half := Vector2.ZERO
	for q in p:
		half = half.max(Vector2(absf(q.x), absf(q.z)))
	var maat := Vector2i((half * 2.0 * PXM).ceil()) + Vector2i(4, 4)
	var w := maat.x * FIJN
	var h := maat.y * FIJN
	var diepte := PackedFloat32Array()
	diepte.resize(w * h)
	diepte.fill(-1.0)
	var beeld := PackedColorArray()
	beeld.resize(w * h)
	var f := float(PXM * FIJN)
	for i in range(0, ix.size(), 3):
		var a := p[ix[i]]
		var b := p[ix[i + 1]]
		var c := p[ix[i + 2]]
		var pa := Vector2(a.x, a.z) * f + Vector2(w, h) * 0.5
		var pb := Vector2(b.x, b.z) * f + Vector2(w, h) * 0.5
		var pc := Vector2(c.x, c.z) * f + Vector2(w, h) * 0.5
		var opp := (pb - pa).cross(pc - pa)
		if absf(opp) < 0.001:
			continue
		var lo := pa.min(pb).min(pc).floor()
		var hi := pa.max(pb).max(pc).ceil()
		for y in range(maxi(0, int(lo.y)), mini(h, int(hi.y) + 1)):
			for x in range(maxi(0, int(lo.x)), mini(w, int(hi.x) + 1)):
				var q := Vector2(x + 0.5, y + 0.5)
				var u := (pb - q).cross(pc - q) / opp
				var v := (pc - q).cross(pa - q) / opp
				if u < 0.0 or v < 0.0 or u + v > 1.0:
					continue
				var z := a.y * u + b.y * v + c.y * (1.0 - u - v)
				if z <= diepte[y * w + x]:
					continue
				diepte[y * w + x] = z
				var n := (nor[ix[i]] * u + nor[ix[i + 1]] * v + nor[ix[i + 2]] * (1.0 - u - v)).normalized()
				var k := kl[ix[i]] * u + kl[ix[i + 1]] * v + kl[ix[i + 2]] * (1.0 - u - v)
				var licht := clampf(0.5 + 0.5 * n.dot(Vector3(0.3, 0.9, -0.3)), 0.3, 1.0)
				beeld[y * w + x] = Color(k.r * licht, k.g * licht, k.b * licht, k.a)
	var uit := Image.create(maat.x, maat.y * 2, false, Image.FORMAT_RGBA8)
	for y in maat.y:
		for x in maat.x:
			var som := [Vector3.ZERO, Vector3.ZERO]
			var tel := [0, 0]
			for j in FIJN:
				for i in FIJN:
					var o := (y * FIJN + j) * w + x * FIJN + i
					if diepte[o] < 0.0:
						continue
					var laag := 1 if beeld[o].a > 0.5 else 0
					som[laag] += Vector3(beeld[o].r, beeld[o].g, beeld[o].b)
					tel[laag] += 1
			for laag in 2:
				if tel[laag] > 0:
					var g: Vector3 = som[laag] / tel[laag]
					# De vaste laag komt onderop: die loopt onder de lak door, anders schijnt de weg door de naden.
					var dekking: float = (tel[laag] if laag == 1 else tel[0] + tel[1]) / float(FIJN * FIJN)
					uit.set_pixel(x, y + laag * maat.y, Color(g.x, g.y, g.z, dekking))
	uit.save_png(DOEL + naam + ".png")
