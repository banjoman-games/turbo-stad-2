class_name Politiebureaus
extends RefCounted
## Alle politiebureaus (Spel.bureaus). Het eerste is het hoofdbureau van Inspecteur Snor (Politie.bureau): daar beginnen
## de missies en de politiedienst. Word je gepakt, dan ga je naar het dichtstbijzijnde bureau in hetzelfde land.
## Hoe een bureau er vanbuiten uitziet staat in Politiebureaus3D, vanbinnen in Binnen._maak_bureau().

enum Stijl {STAD, PET, VILLA, HAVEN, WESTERN, STRAND, SNEEUW, WOESTIJN}

class Bureau:
	var stijl: int
	var plaats: String              ## "Bureau <plaats>"
	var baas: String                ## wie er achter de balie zit
	var gebouw: Gebouwen.Gebouw
	var pos: Vector2                ## de stoep voor de deur
	var parkeer: Array = [Vector2.INF, 0.0]     ## hier staat de politieauto

const KLEUREN := {                  ## [muur, dak] van het gebouw
	Stijl.STAD: [Color(0.32, 0.45, 0.72), Color(0.45, 0.47, 0.5)], Stijl.PET: [Color(0.9, 0.88, 0.8), Color(0.2, 0.3, 0.55)],
	Stijl.VILLA: [Color(0.95, 0.72, 0.78), Color(0.5, 0.3, 0.42)], Stijl.HAVEN: [Color(0.2, 0.42, 0.5), Color(0.35, 0.37, 0.4)],
	Stijl.WESTERN: [Color(0.62, 0.42, 0.25), Color(0.4, 0.26, 0.17)], Stijl.STRAND: [Color(0.35, 0.75, 0.85), Color(0.95, 0.8, 0.35)],
	Stijl.SNEEUW: [Color(0.82, 0.9, 0.97), Color(0.35, 0.5, 0.68)], Stijl.WOESTIJN: [Color(0.88, 0.7, 0.45), Color(0.78, 0.58, 0.36)]}

var lijst: Array[Bureau] = []
var _spel: Spel


func _init(spel: Spel) -> void:
	_spel = spel
	var hoofd := Bureau.new()
	hoofd.stijl = Stijl.STAD
	hoofd.plaats = "Hoogbouwhausen"
	hoofd.baas = "Inspecteur Snor"
	hoofd.gebouw = spel.politie.bureau
	hoofd.pos = spel.politie.bureau_pos
	hoofd.parkeer = [spel.bureauplek, spel.bureauhoek]
	lijst.append(hoofd)
	var s := Gebouwen.Soort
	_zoek(Stijl.PET, "Rijtjesdorp", "Hoofdagent Pet", Vector2(330, 760), [s.HUIS])
	_zoek(Stijl.VILLA, "Villa Vervelingen", "Commissaris Chic", Vector2(890, 740), [s.HUIS])
	_zoek(Stijl.HAVEN, "Containerdam", "Agent Anker", Terrein.HAVENSTAD, [s.FABRIEK])
	_zoek(Stijl.WESTERN, "Niksveld", "Sheriff Sloom", Vector2(1330, 900), [s.BOERDERIJ, s.HUIS])
	_zoek(Stijl.STRAND, "Palmpje", "Strandagent Zand", Eilanden.PALMPJE + Vector2(0, -110), [s.VLIEGVELD])
	_zoek(Stijl.SNEEUW, "Iglodorp", "Agent Rilling", VerreLanden.plek(VerreLanden.Land.BRRRLAND, VerreLanden.DORP), [s.VER])
	_zoek(Stijl.WOESTIJN, "Schepdorp", "Kapitein Kameel", VerreLanden.plek(VerreLanden.Land.ZANDBAK, VerreLanden.DORP), [s.VER])


## Het dichtstbijzijnde gebouw met een deur dat nog nergens anders voor gebruikt wordt.
func _zoek(stijl: int, plaats: String, baas: String, bij: Vector2, soorten: Array) -> void:
	var beste: Gebouwen.Gebouw = null
	for g in _spel.gebouwen.gebouwen:
		if g.deur == null or not g.soort in soorten or g.lagen[0].rond or g.pos.distance_to(bij) > 330.0 or (beste and g.pos.distance_to(bij) >= beste.pos.distance_to(bij)):
			continue
		if _vrij(g):
			beste = g
	if beste == null:
		push_warning("Geen politiebureau in " + plaats)
		return
	var b := Bureau.new()
	b.stijl = stijl
	b.plaats = plaats
	b.baas = baas
	b.gebouw = beste
	b.pos = _spel.voordeur(beste)
	b.parkeer = _spel.stoepplek(b.pos) if stijl != Stijl.STRAND else [Vector2.INF, 0.0]     # op Palmpje zijn geen wegen
	beste.kleur = KLEUREN[stijl][0]
	beste.dak_kleur = KLEUREN[stijl][1]
	for a in _spel.wagenpark.rond(b.pos, 4.0):
		_spel.wagenpark.verwijder(a)
	lijst.append(b)


## Geen winkel, huis te koop, inbraakhuis, ziekenhuis, boerenerf of plek uit een missie.
func _vrij(g: Gebouwen.Gebouw) -> bool:
	var p := _spel.voordeur(g)
	if g == _spel.gezond.ziekenhuis or g == _spel.politie.bureau or _spel.winkels.winkels.any(func(w): return w.pos.distance_to(p) < 9.0):
		return false
	if _spel.gebouwen.erven.lijst.any(func(e): return e.huis == g):
		return false
	for m in _spel.missies.lijst:
		for s: Dictionary in m.stappen:
			for sleutel: String in ["doel", "patient", "boef"]:
				if s.get(sleutel) is Vector2 and s[sleutel] != Vector2.INF and s[sleutel].distance_to(p) < 12.0:
					return false
			for q in s.get("doelen", []):
				if q is Vector2 and q.distance_to(p) < 9.0:
					return false
	return true


## Hier word je heen gebracht als je op p gepakt wordt.
func dichtste(p: Vector2) -> Bureau:
	var land := VerreLanden.van(p)
	var beste: Bureau = null
	for b in lijst:
		if VerreLanden.van(b.pos) == land and (beste == null or b.pos.distance_to(p) < beste.pos.distance_to(p)):
			beste = b
	return beste if beste else lijst[0]


## Het bureau waar je nu voor de deur staat, of null.
func bij_deur(p: Vector2) -> Bureau:
	for b in lijst:
		if b.pos.distance_to(p) < Winkels.BIJ_DE_DEUR:
			return b
	return null


## Bij elk bureau staat een politieauto (in Zandbak en Brrrland ook).
func vul_autos() -> void:
	for b in lijst:
		_spel.wagenpark.vul_bureau(b.parkeer[0], b.parkeer[1])
