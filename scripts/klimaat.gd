class_name Klimaat
extends RefCounted
## De klok en het weer van de stad. Eén minuut in het spel duurt één seconde, dus een hele dag duurt 24 minuten.

const SECONDEN_PER_UUR := 60.0
const START_UUR := 10.0

enum Weer {ZON, BEWOLKT, REGEN, MIST, SNEEUW}
const WEER_NAMEN := ["zonnig", "bewolkt", "regen", "mist", "sneeuw"]
const KANS := [0.38, 0.2, 0.22, 0.1, 0.1]
const KANS_VER := [[], [0.35, 0.2, 0.0, 0.1, 0.35], [0.7, 0.12, 0.0, 0.18, 0.0]]   ## in de VerreLanden
const OVERGANG := 14.0              ## zo lang duurt het omslaan van het weer (s)

var weer := Weer.ZON
var land := 0                       ## waar de speler is (VerreLanden.Land); in Brrrland ligt altijd sneeuw
var bewolking := 0.0                ## deze vijf lopen vloeiend van 0 naar 1
var regen := 0.0
var mist := 0.0
var sneeuw := 0.0
var nat := 0.0                      ## de straat droogt langzaam op
var sneeuw_dek := 0.0               ## en de sneeuw blijft een tijdje liggen
var _weer_tijd := 150.0             ## zo lang blijft dit weer nog
var _rng := RandomNumberGenerator.new()

var uur := START_UUR                ## 0..24
var dag := 1
var stilstaan := false              ## voor testen en foto's


func _init() -> void:
	_rng.randomize()


func tik(dt: float) -> void:
	_tik_weer(dt)
	if stilstaan:
		return
	uur += dt / SECONDEN_PER_UUR
	if uur >= 24.0:
		uur -= 24.0
		dag += 1


func _tik_weer(dt: float) -> void:
	if not stilstaan:
		_weer_tijd -= dt
		if _weer_tijd <= 0.0:
			var oud := weer
			while weer == oud:
				weer = _rng.rand_weighted(PackedFloat32Array(KANS_VER[land] if land > 0 else KANS)) as Weer
			_weer_tijd = _rng.randf_range(100.0, 260.0) * (2.2 if weer == Weer.ZON else 1.0)
	var stap := dt / OVERGANG
	bewolking = move_toward(bewolking, 0.0 if weer == Weer.ZON else (0.75 if weer == Weer.BEWOLKT else 1.0), stap)
	# Regen en sneeuw nooit door elkaar: eerst houdt het ene op.
	regen = move_toward(regen, 1.0 if weer == Weer.REGEN and sneeuw <= 0.0 else 0.0, stap)
	sneeuw = move_toward(sneeuw, 1.0 if weer == Weer.SNEEUW and regen <= 0.0 else 0.0, stap)
	mist = move_toward(mist, 1.0 if weer == Weer.MIST else (0.25 if weer in [Weer.REGEN, Weer.SNEEUW] else 0.0), stap)
	var altijd_wit := land == VerreLanden.Land.BRRRLAND
	nat = move_toward(nat, 1.0 if regen > 0.2 or (not altijd_wit and sneeuw_dek > 0.05 and sneeuw <= 0.0) else 0.0, dt / (15.0 if regen > 0.2 else 60.0))
	sneeuw_dek = move_toward(sneeuw_dek, 1.0 if sneeuw > 0.2 or altijd_wit else 0.0, dt / 45.0)


## Meteen dit weer, zonder overgang (laden, testen).
func zet_weer(w: Weer) -> void:
	weer = w
	regen = 0.0
	sneeuw = 0.0
	nat = 0.0
	sneeuw_dek = 1.0 if w == Weer.SNEEUW or land == VerreLanden.Land.BRRRLAND else 0.0
	_tik_weer(OVERGANG)
	_weer_tijd = 150.0


## De speler is in een ander land: daar is het ander weer.
func naar_land(l: int) -> void:
	land = l
	var kan: Array = KANS_VER[l] if l > 0 else KANS
	zet_weer(weer if kan[weer] > 0.0 and l == 0 else Weer.ZON)


func weer_naam() -> String:
	return "zandstorm" if land == VerreLanden.Land.ZANDBAK and weer == Weer.MIST else WEER_NAMEN[weer]


## Hoe goed houden de banden de weg? 1 = droog.
func grip() -> float:
	return 1.0 - 0.3 * nat - 0.5 * sneeuw_dek * (1.0 - 0.3 * nat)


## Zo hard durft het verkeer te rijden.
func rij_factor() -> float:
	return 1.0 - 0.12 * regen - 0.3 * sneeuw_dek - 0.15 * mist


## Zo ver kun je kijken (voor de politie).
func zicht_factor() -> float:
	return (1.0 - 0.3 * nacht()) * (1.0 - 0.45 * mist)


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


## 's Nachts en met slecht weer is het rustiger op straat.
func mensen_factor() -> float:
	return (1.0 - 0.65 * nacht()) * (1.0 - 0.55 * regen - 0.35 * sneeuw)


func verkeer_factor() -> float:
	return 1.0 - 0.45 * nacht()
