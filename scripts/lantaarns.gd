class_name Lantaarns
extends RefCounted
## Waar staan de lantaarnpalen? Om de 26 meter langs de straten van de stad, om en om links en rechts.

const TUSSEN := 13                  ## in weg-punten van 2 m

class Paal:
	var pos: Vector2
	var hoek: float                 ## de arm wijst naar de weg

var palen: Array[Paal] = []


func _init(wegen: Wegen, gebouwen: Gebouwen) -> void:
	for w in wegen.wegen:
		var kant := 1.0
		for i in range(4, w.punten.size() - 1, TUSSEN):
			var p := w.punten[i]
			if p.distance_to(Terrein.STAD_MIDDEN) > Terrein.STAD_STRAAL + 20.0:
				continue
			var opzij := (w.punten[i + 1] - w.punten[i - 1]).normalized().orthogonal() * kant
			var q := p + opzij * (w.breedte * 0.5 + 0.8)
			if wegen.afstand_tot_weg(q) < 0.5 or not gebouwen.vrij(q, 0.3):
				continue
			var paal := Paal.new()
			paal.pos = q
			paal.hoek = (-opzij).angle()
			palen.append(paal)
			kant = -kant
