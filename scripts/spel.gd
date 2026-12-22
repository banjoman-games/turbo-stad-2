class_name Spel
extends Node
## De spellogica. Hier gebeurt alles; de weergaven (2D en 3D) lezen alleen uit Spel.
## Draait 60 keer per seconde in _physics_process.

signal melding(tekst: String)

const ZWAARTEKRACHT := 9.8
const LUCHT_ZWAARTEKRACHT := 13.0  ## iets sterker dan echt: sprongen voelen dan strakker
const HELLING_INVLOED := 0.75      ## hoe sterk een helling de auto afremt of versnelt (1 = echt)
const LOSKOMEN := 0.08             ## zoveel meter moet de grond onder de auto wegvallen om te gaan vliegen
const HARDE_KLAP := 9.0            ## landen sneller dan dit (m/s omlaag) kost snelheid
const BOTS_STRAAL := 1.1           ## de auto botst als twee cirkels (voor en achter) met deze straal
const BOSJE_SNELHEID := 7.0        ## door een bosje ploeg je langzaam (m/s)
const STUITER := 0.35              ## hoeveel van de botssnelheid terugkaatst (0 = plof, 1 = superbal)

var terrein := Terrein.new()
var wegen := Wegen.new(terrein)
var auto := Auto.new()
var gebouwen: Gebouwen
var natuur: Natuur
var in_bosje := false              ## de auto staat in een bosje: daar kun je je verstoppen
var botsen := true                 ## de meetstand zet dit uit, zodat de testauto overal door kan
var _laatste_land := Vector2.ZERO  ## om na een plons terug te zetten


func _init() -> void:
	terrein.wegen = wegen    # vanaf nu houdt het landschap rekening met de wegen
	gebouwen = Gebouwen.new(terrein, wegen)
	natuur = Natuur.new(terrein, wegen, gebouwen)


func _ready() -> void:
	auto.pos = wegen.start_pos
	auto.hoek = wegen.start_hoek
	auto.hoogte = terrein.hoogte(auto.pos)
	_laatste_land = auto.pos


func _physics_process(dt: float) -> void:
	var gas := Input.get_action_strength("gas")
	var rem := Input.get_action_strength("rem")
	var sturen := Input.get_axis("links", "rechts")
	var oud := auto.pos

	if auto.in_lucht:
		auto.tik_lucht(dt, sturen)
	else:
		# Bergop remt af, bergaf versnelt: de helling in de rijrichting.
		var v := auto.vooruit() * (Auto.LENGTE * 0.5)
		var helling := (grond(auto.pos + v) - grond(auto.pos - v)) / Auto.LENGTE
		auto.snelheid -= ZWAARTEKRACHT * helling * HELLING_INVLOED * dt
		auto.op_weg = wegen.afstand_tot_weg(auto.pos) < 0.5
		auto.tik(dt, gas, rem, sturen, Input.is_action_pressed("turbo"))
		_blijf_op_land(oud)
	if botsen:
		_bots()
	in_bosje = not auto.in_lucht and natuur.in_bosje(auto.pos)
	if in_bosje and botsen:
		auto.snelheid -= (auto.snelheid - clampf(auto.snelheid, -BOSJE_SNELHEID, BOSJE_SNELHEID)) * minf(1.0, 4.0 * dt)

	_verticaal(dt)
	if not auto.pos.x > 5.0 or not auto.pos.y > 5.0 or auto.pos.x > Terrein.GROOTTE - 5.0 or auto.pos.y > Terrein.GROOTTE - 5.0:
		auto.pos = oud


## Omhoog en omlaag: op de grond volgt de auto de grond. Valt de grond sneller weg dan de auto
## kan "vallen" (over een heuveltop), dan komt hij los en vliegt hij een stukje.
## De grond onder p: het landschap, of een plat dak waar de auto bovenop staat of vliegt.
func grond(p: Vector2) -> float:
	return maxf(terrein.hoogte(p), gebouwen.dak(p, auto.hoogte + 0.8))


func _verticaal(dt: float) -> void:
	var grond := grond(auto.pos)
	if auto.in_lucht:
		auto.vz -= LUCHT_ZWAARTEKRACHT * dt
		auto.hoogte += auto.vz * dt
		if auto.hoogte <= grond:
			_land(grond)
		return

	# Waar zou de auto zijn als hij vrij zou vallen met zijn huidige verticale snelheid?
	var vrij := auto.hoogte + auto.vz * dt - 0.5 * LUCHT_ZWAARTEKRACHT * dt * dt
	# Valt de grond meer dan een meter weg (van een dak af), dan vlieg je ook als je langzaam rijdt.
	if grond < vrij - LOSKOMEN and (absf(auto.snelheid) > 8.0 or grond < auto.hoogte - 1.0):
		auto.in_lucht = true
		auto.hoogte = vrij
		auto.vz -= LUCHT_ZWAARTEKRACHT * dt
	else:
		auto.vz = clampf((grond - auto.hoogte) / dt, -20.0, 20.0)
		auto.hoogte = grond
		if not Terrein.is_water(grond):
			_laatste_land = auto.pos


func _land(grond: float) -> void:
	auto.in_lucht = false
	# De klap is de snelheid loodrecht op de grond: op een helling die net zo steil afloopt
	# als je vlucht, land je zacht.
	var v3 := Vector3(auto.vooruit().x * auto.snelheid, auto.vz, auto.vooruit().y * auto.snelheid)
	var normaal := terrein.normaal(auto.pos) if grond < terrein.hoogte(auto.pos) + 0.3 else Vector3.UP   # op een dak: vlak
	auto.klap = maxf(0.0, -v3.dot(normaal))
	auto.klap_teller += 1
	auto.hoogte = grond
	if auto.klap > HARDE_KLAP:
		auto.snelheid *= clampf(1.0 - (auto.klap - HARDE_KLAP) * 0.04, 0.5, 1.0)
	auto.vz = 0.0
	if Terrein.is_water(grond + 0.3):
		# In het water geland: terug naar de laatste plek op het land.
		auto.pos = _laatste_land
		auto.hoogte = terrein.hoogte(auto.pos)
		auto.snelheid = 0.0
		auto.zijslip = 0.0
		melding.emit("Plons!")


## Tegen een muur of een boom: de auto wordt eruit geduwd en kaatst een beetje terug.
func _bots() -> void:
	for kant in [0.5, -0.5]:
		var punt: Vector2 = auto.pos + auto.vooruit() * (Auto.LENGTE * 0.5 - BOTS_STRAAL) * signf(kant)
		var duw := gebouwen.botsing(punt, BOTS_STRAAL, auto.hoogte)
		if duw == Vector2.ZERO:
			duw = natuur.botsing(punt, BOTS_STRAAL * 0.8, auto.hoogte)
		if duw == Vector2.ZERO:
			continue
		auto.pos += duw
		var n := duw.normalized()
		var v := auto.vooruit() * auto.snelheid + auto.rechts() * auto.zijslip
		var vn := v.dot(n)
		if vn < 0.0:
			v -= n * vn * (1.0 + STUITER)
			v *= 0.85
			auto.snelheid = v.dot(auto.vooruit())
			auto.zijslip = v.dot(auto.rechts())
			if vn < -14.0:
				melding.emit("Boem!")


## Het water in rijden kan niet (boten komen later): de auto stopt aan de waterkant.
func _blijf_op_land(oud: Vector2) -> void:
	var neus := auto.pos + auto.vooruit() * signf(auto.snelheid) * Auto.LENGTE * 0.5
	if Terrein.is_water(terrein.hoogte(neus) + 0.3):
		auto.pos = oud
		auto.snelheid *= -0.2
		auto.zijslip = 0.0
