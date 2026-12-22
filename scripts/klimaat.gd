class_name Klimaat
extends RefCounted
## De klok van de stad. Eén minuut in het spel duurt één seconde, dus een hele dag duurt 24 minuten.

const SECONDEN_PER_UUR := 60.0
const START_UUR := 10.0

var uur := START_UUR                ## 0..24
var dag := 1
var stilstaan := false              ## voor testen en foto's


func tik(dt: float) -> void:
	if stilstaan:
		return
	uur += dt / SECONDEN_PER_UUR
	if uur >= 24.0:
		uur -= 24.0
		dag += 1


## Hoe hoog staat de zon? 1 = midden op de dag, 0 = op de horizon (6 en 18 uur), -1 = middernacht.
func zon() -> float:
	return sin((uur - 6.0) / 12.0 * PI)


## 0 = dag, 1 = nacht, met schemer ertussen.
func nacht() -> float:
	return 1.0 - smoothstep(-0.32, 0.12, zon())


## 1 als de zon precies op- of ondergaat (oranje lucht).
func schemer() -> float:
	return 1.0 - smoothstep(0.0, 0.32, absf(zon()))


func klok() -> String:
	return "%02d:%02d" % [int(uur), int(fmod(uur, 1.0) * 60.0)]


## 's Nachts is het rustiger op straat.
func mensen_factor() -> float:
	return 1.0 - 0.65 * nacht()


func verkeer_factor() -> float:
	return 1.0 - 0.45 * nacht()
