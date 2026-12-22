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
const INSTAP_AFSTAND := 2.0        ## zo dicht moet je bij de auto staan (m vanaf de carrosserie)
const UITSTAP_SNELHEID := 3.0      ## alleen uitstappen als de auto (bijna) stilstaat (m/s)
const STUITER := 0.35              ## hoeveel van de botssnelheid terugkaatst (0 = plof, 1 = superbal)

var terrein := Terrein.new()
var wegen := Wegen.new(terrein)
var auto := Auto.new()
var gebouwen: Gebouwen
var natuur: Natuur
var speler := Poppetje.new()
var te_voet := false               ## false = de speler zit in de auto
var van_boven := false             ## Main zet dit in 2D aan: dan loop je de kant op die je indrukt
var in_bosje := false              ## de speler (of zijn auto) staat in een bosje: daar kun je je verstoppen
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
	if Input.is_action_just_pressed("in_uitstappen"):
		wissel_in_uit()
	_tik_auto(dt)
	if te_voet:
		_tik_speler(dt)
	var p := speler.pos if te_voet else auto.pos
	in_bosje = not (speler.in_lucht if te_voet else auto.in_lucht) and natuur.in_bosje(p)


# ---------------------------------------------------------------- te voet

## Waar de speler nu is: het poppetje, of de auto waar hij in zit. Voor camera's en later de politie.
func speler_pos() -> Vector2:
	return speler.pos if te_voet else auto.pos


## Kun je hier in de auto stappen?
func kan_instappen() -> bool:
	if not te_voet or auto.in_lucht or absf(speler.hoogte - auto.hoogte) > 1.5:
		return false
	return _van_auto_af(speler.pos).length() < INSTAP_AFSTAND


func wissel_in_uit() -> void:
	if te_voet:
		if kan_instappen():
			te_voet = false
			speler.snelheid = 0.0
	elif auto.in_lucht or absf(auto.snelheid) > UITSTAP_SNELHEID:
		melding.emit("Eerst stoppen!")
	else:
		_stap_uit()


## Eerst links (de kant van de bestuurder), anders rechts, achter of voor de auto.
func _stap_uit() -> void:
	var opzij := auto.rechts() * (Auto.BREEDTE * 0.5 + 0.7)
	var langs := auto.vooruit() * (Auto.LENGTE * 0.5 + 0.7)
	for o: Vector2 in [-opzij, opzij, -langs, langs]:
		var p := auto.pos + o
		var h := grond_onder(p, auto.hoogte)
		if absf(h - auto.hoogte) > 1.0 or Terrein.is_water(h) or _duw_speler(p, h) != Vector2.ZERO:
			continue
		speler.pos = p
		speler.hoogte = h
		speler.hoek = auto.hoek
		speler.snelheid = 0.0
		speler.vz = 0.0
		speler.in_lucht = false
		te_voet = true
		return
	melding.emit("Geen plek om uit te stappen")


func _tik_speler(dt: float) -> void:
	var s := speler
	var oud := s.pos
	if s.in_lucht:
		s.pos += s.vooruit() * s.snelheid * dt
	else:
		var rennen := Input.is_action_pressed("turbo")
		var voor := Input.get_axis("loop_achteruit", "loop_vooruit")
		var opzij := Input.get_axis("links", "rechts")
		if van_boven:
			s.tik_richting(dt, Vector2(opzij, -voor), rennen)
		else:
			s.tik_draaien(dt, voor, opzij, rennen)
	s.pos += _duw_speler(s.pos, s.hoogte)
	s.pos = s.pos.clamp(Vector2.ONE * 5.0, Vector2.ONE * (Terrein.GROOTTE - 5.0))

	var g := grond_onder(s.pos, s.hoogte)
	# Zwemmen kan (nog) niet, en in een hoek geklemd kom je nooit door een muur.
	if Terrein.is_water(g) or _duw_speler(s.pos, s.hoogte).length() > 0.05:
		s.pos = oud
		s.snelheid = 0.0
		g = grond_onder(oud, s.hoogte)
	if s.in_lucht or g < s.hoogte - 0.6:       # van een dak gestapt
		s.vz -= LUCHT_ZWAARTEKRACHT * dt
		s.hoogte += s.vz * dt
		s.in_lucht = s.hoogte > g
	if not s.in_lucht:
		s.hoogte = g
		s.vz = 0.0


## Hoeveel moet een poppetje op p verschuiven om niet in een muur, boom of de auto te staan?
func _duw_speler(p: Vector2, h: float) -> Vector2:
	var duw := gebouwen.botsing(p, Poppetje.STRAAL, h)
	duw += natuur.botsing(p + duw, Poppetje.STRAAL, h)
	if absf(h - auto.hoogte) < 1.5:
		var v := _van_auto_af(p + duw)
		var d := v.length()
		if d < 0.001:                          # midden in de auto: opzij eruit
			var kant := signf((p + duw - auto.pos).dot(auto.rechts()))
			duw += auto.rechts() * (kant if kant != 0.0 else -1.0) * Poppetje.STRAAL
		elif d < Poppetje.STRAAL:
			duw += v / d * (Poppetje.STRAAL - d)
	return duw


## De kortste lijn van de carrosserie naar p (nul = p is in de auto).
func _van_auto_af(p: Vector2) -> Vector2:
	var q := (p - auto.pos).rotated(-auto.hoek)
	var half := Vector2(Auto.LENGTE, Auto.BREEDTE) * 0.5
	return (q - q.clamp(-half, half)).rotated(auto.hoek)


# ---------------------------------------------------------------- de auto

func _tik_auto(dt: float) -> void:
	var gas := 0.0
	var rem := 0.0
	var sturen := 0.0
	if te_voet:
		auto.snelheid = move_toward(auto.snelheid, 0.0, 10.0 * dt)   # handrem
		if absf(auto.snelheid) < 0.1 and not auto.in_lucht:
			auto.snelheid = 0.0
			auto.zijslip = 0.0
			auto.turbo_actief = false
			return                             # geparkeerd: niets te doen
	else:
		gas = Input.get_action_strength("gas")
		rem = Input.get_action_strength("rem")
		sturen = Input.get_axis("links", "rechts")
	var oud := auto.pos

	if auto.in_lucht:
		auto.tik_lucht(dt, sturen)
	else:
		# Bergop remt af, bergaf versnelt: de helling in de rijrichting.
		var v := auto.vooruit() * (Auto.LENGTE * 0.5)
		var helling := (grond(auto.pos + v) - grond(auto.pos - v)) / Auto.LENGTE
		auto.snelheid -= ZWAARTEKRACHT * helling * HELLING_INVLOED * dt
		auto.op_weg = wegen.afstand_tot_weg(auto.pos) < 0.5
		auto.tik(dt, gas, rem, sturen, not te_voet and Input.is_action_pressed("turbo"))
		_blijf_op_land(oud)
	if botsen:
		_bots()
	if botsen and not auto.in_lucht and natuur.in_bosje(auto.pos):
		auto.snelheid -= (auto.snelheid - clampf(auto.snelheid, -BOSJE_SNELHEID, BOSJE_SNELHEID)) * minf(1.0, 4.0 * dt)

	_verticaal(dt)
	if not auto.pos.x > 5.0 or not auto.pos.y > 5.0 or auto.pos.x > Terrein.GROOTTE - 5.0 or auto.pos.y > Terrein.GROOTTE - 5.0:
		auto.pos = oud


## De grond onder p: het landschap, of een plat dak waar de auto bovenop staat of vliegt.
func grond(p: Vector2) -> float:
	return grond_onder(p, auto.hoogte)


## Hetzelfde voor iets anders dat nu op hoogte h is (bv. het poppetje).
func grond_onder(p: Vector2, h: float) -> float:
	return maxf(terrein.hoogte(p), gebouwen.dak(p, h + 0.8))


## Omhoog en omlaag: op de grond volgt de auto de grond. Valt de grond sneller weg dan de auto
## kan "vallen" (over een heuveltop), dan komt hij los en vliegt hij een stukje.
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
