class_name Doelwit
extends RefCounted
## De auto waar het in een missie om draait: een boef om te rammen, iemand om te volgen of een
## tegenstander in een race. Hij rijdt als gewoon verkeer (Verkeer.Bestuurder), maar met `haast`.

var auto: Auto
var bestuurder: Verkeer.Bestuurder
var raak := 0                       ## zo vaak ben je er hard tegenaan gereden
var _rust := 0.0
var _spel: Spel


## g: soort, kleur, bij (Vector2, start op de dichtstbijzijnde weg), tempo (1 = als gewoon verkeer), naar (Vector2 of weglaten)
func _init(spel: Spel, g: Dictionary) -> void:
	_spel = spel
	var v := spel.verkeer
	auto = Auto.new(g.get("soort", Auto.Soort.GEWOON), g.get("kleur", Color(0.15, 0.15, 0.17)))
	var pad := v.banen.dichtstbij(g.bij, Vector2.ZERO)
	var s := clampf(pad.dichtstbij(g.bij), 4.0, maxf(4.0, pad.lengte - 6.0))
	var route := []
	var eind := 0.0
	if g.has("naar"):
		var doelpad := v.banen.dichtstbij(g.naar, Vector2.ZERO)
		var kort := INF
		for van: Rijbanen.Pad in [pad, pad.tegen]:         # kies de kant op die het kortst is
			for tot: Rijbanen.Pad in [doelpad, doelpad.tegen]:
				if van == tot:
					continue
				var r := v.banen.zoek(van, -1, tot)
				var m := van.lengte - van.dichtstbij(g.bij)
				for q: Rijbanen.Pad in r:
					m += q.lengte + 12.0
				if not r.is_empty() and m < kort:
					kort = m
					route = r
					pad = van
		s = clampf(pad.dichtstbij(g.bij), 4.0, maxf(4.0, pad.lengte - 6.0))
		if not route.is_empty():
			eind = clampf(route[-1].dichtstbij(g.naar), 6.0, route[-1].lengte - 3.0)
	elif pad.tegen and (spel.speler_pos() - pad.op(s)).dot(pad.op(s + 2.0) - pad.op(s - 2.0)) > 0.0:
		pad = pad.tegen                                    # niet recht op de speler af: van hem vandaan
		s = clampf(pad.dichtstbij(g.bij), 4.0, maxf(4.0, pad.lengte - 6.0))
	for a in spel.wagenpark.rond(pad.op(s), 6.0):          # de startplek vrijmaken
		var b := v.van(a)
		if b:
			v.weg_ermee(b)
	bestuurder = v.maak(pad, s, auto, null, 0, route)
	bestuurder.haast = g.get("tempo", 1.0)
	bestuurder.eind_s = eind
	auto.snelheid = 0.0
	spel.geraakt.connect(_bij_klap)


func tik(dt: float) -> void:
	_rust -= dt


func aangekomen() -> bool:
	return bestuurder.aangekomen


## Rijdt hij nog? Nee als de bestuurder is uitgestapt, of als jij de auto hebt gepakt.
func rijdt() -> bool:
	return _spel.verkeer.bestuurders.has(bestuurder)


func _bij_klap(a: Auto, kracht: float) -> void:
	if a == auto and kracht > 4.0 and _rust <= 0.0:
		_rust = 1.0
		raak += 1


## Klaar: de auto wordt weer gewoon verkeer.
func laat_los() -> void:
	_spel.geraakt.disconnect(_bij_klap)
	bestuurder.haast = 0.0
	bestuurder.laatste = null                      # niet meer stoppen bij de finish
	if bestuurder.aangekomen:
		bestuurder.aangekomen = false
		bestuurder.eind_s = 0.0
		bestuurder.schrik = 1.0
