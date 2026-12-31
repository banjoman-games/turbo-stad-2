class_name Spookrit
extends RefCounted
## Het spookhuis op de kermis (Spel.spook), van binnen groter dan van buiten. Tijdens de rit staat de straat stil, net als
## binnen in een gebouw. Er springen spoken tevoorschijn: druk op tijd op E en je roept BOE terug, dan schrikken zij van jou.
## Onderweg ligt ergens het hoofd van het skelet. De gang heeft eigen meters: `stand(s)` = plek en stand op s meter
## (x = vooruit, y = omhoog, z = rechts). Tekenen: spook_3d.gd en spook_2d.gd.

enum Soort {SPOOK, PORTRET, SPIN, VAMPIER, MUMMIE, ZOMBIE, VLEERMUIS, REUS}

const PRIJS := 6
const PER_SPOOK := 25                ## euro per spook dat van jou schrikt
const EXTRA := 15                    ## en dit erbij als je heel snel was
const SNEL := 0.8
const VOOR_HOOFD := 100
const BREED := 3.0                   ## van het spoor tot de muur (m)
const HOOG := 3.7
const BEGIN := 1.0                   ## hier staat het karretje klaar
const EIND := 121.0
const KAMERS := [38.0, 80.0]         ## hier begint de kelder, en hier het kerkhof
const DEUREN := [4.5, 38.0, 80.0, 118.5]
const SKELET := 9.5
const SKELET_TERUG := 114.5
const HOOFD_OP := [20.5, 60.5, 94.5] ## een van deze plekken
const KIJKT := 5.2                   ## zoveel meter voor je springt een spook tevoorschijn
const VOORBIJ := 1.0                 ## en zoveel meter erna is het te laat
## [soort, meters, kant (1 = rechts, 0 = midden), kleur van het licht, wat het roept, wat het roept als het zelf schrikt]
const SPOKEN := [
	[Soort.SPOOK, 16.0, 1, Color(0.6, 0.85, 1.0), "BOEOEOE!", "IIEK! Een mens!"],
	[Soort.PORTRET, 27.0, -1, Color(1.0, 0.8, 0.4), "Sta ik er goed op?", "Ik ga weer in mijn lijst!"],
	[Soort.SPIN, 46.0, 0, Color(0.5, 1.0, 0.4), "Kriebel kriebel!", "Help! Hij heeft maar twee poten!"],
	[Soort.VAMPIER, 67.0, 1, Color(1.0, 0.25, 0.3), "Heeft u een pleister? Of bloed?", "Ik lust alleen tomatensap!"],
	[Soort.MUMMIE, 76.0, -1, Color(1.0, 0.9, 0.6), "Heb jij nog wc-papier?", "Ik rol al weg! Ik rol al weg!"],
	[Soort.ZOMBIE, 90.5, 1, Color(0.4, 1.0, 0.5), "Hersens! Of een frikandel!", "Ik was net zo lekker dood!"],
	[Soort.VLEERMUIS, 101.0, 0, Color(0.7, 0.5, 1.0), "Piep! Pas op je haar!", "PIEP! Wegwezen!"],
	[Soort.REUS, 109.5, 0, Color(0.85, 0.95, 1.0), "IK BEN DE GROOTSTE!", "Mama, die doet eng!"]]

var bezig := false
var s := BEGIN
var v := 0.0
var tijd := 0.0
var op := PackedFloat32Array()       ## wanneer elk spook tevoorschijn kwam (-1 = nog niet)
var weg := PackedFloat32Array()      ## wanneer het van jou schrok (-1 = niet)
var goed := 0
var winst := 0
var hoofd_op := 20.5                 ## daar ligt het hoofd deze keer
var hoofd := false                   ## je hebt het
var terug := false                   ## het zit weer op het skelet
var boe := -10.0                     ## toen riep je voor het laatst BOE
var loper: Poppetje                  ## jij in het karretje
var record := 0                      ## bewaard
var hoofden := 0                     ## zo vaak teruggebracht (bewaard)
var _bang := 0.0                     ## zo lang zitten je handen nog in de lucht
var _spel: Spel
var _rng := RandomNumberGenerator.new()

signal schrik(kracht: float)         ## voor Trilling


func _init(spel: Spel) -> void:
	_spel = spel
	_rng.randomize()


func bewaar() -> Dictionary:
	return {"record": record, "hoofden": hoofden}


func begin(d: Dictionary) -> void:
	record = int(d.get("record", 0))
	hoofden = int(d.get("hoofden", 0))


# ---------------------------------------------------------------- de gang

## Drie rechte stukken met twee bochten ertussen, en een duik de kelder in.
static func stand(m: float) -> Transform3D:
	const R := 5.0
	const BOCHT := PI * R
	var p: Vector2
	var hoek := 0.0
	if m < 34.0:
		p = Vector2(m, 0)
	elif m < 34.0 + BOCHT:
		hoek = (m - 34.0) / R
		p = Vector2(34.0 + sin(hoek) * R, R - cos(hoek) * R)
	elif m < 60.0 + BOCHT:
		hoek = PI
		p = Vector2(34.0 - (m - 34.0 - BOCHT), R * 2.0)
	elif m < 60.0 + BOCHT * 2.0:
		hoek = PI - (m - 60.0 - BOCHT) / R
		p = Vector2(8.0 - sin(hoek) * R, R * 3.0 + cos(hoek) * R)
	else:
		p = Vector2(8.0 + m - 60.0 - BOCHT * 2.0, R * 4.0)
	var h := hoogte(m)
	var voor := Vector3(cos(hoek), hoogte(m + 0.5) - hoogte(m - 0.5), sin(hoek)).normalized()
	var rechts := voor.cross(Vector3.UP).normalized()
	return Transform3D(Basis(voor, rechts.cross(voor), rechts), Vector3(p.x, h, p.y))


static func hoogte(m: float) -> float:
	return -3.0 * smoothstep(50.0, 58.0, m) + 3.0 * smoothstep(83.0, 99.0, m)


static func tempo(m: float) -> float:
	return (2.7 + 3.4 * smoothstep(50.0, 53.0, m) * (1.0 - smoothstep(55.0, 60.0, m))) * clampf((EIND + 0.4 - m) * 0.4, 0.2, 1.0)


# ---------------------------------------------------------------- de rit

func start() -> void:
	bezig = true
	s = BEGIN
	v = 0.0
	tijd = 0.0
	op.resize(SPOKEN.size())
	op.fill(-1.0)
	weg.resize(SPOKEN.size())
	weg.fill(-1.0)
	goed = 0
	winst = 0
	hoofd = false
	terug = false
	hoofd_op = HOOFD_OP[_rng.randi() % HOOFD_OP.size()]
	boe = -10.0
	_bang = 0.0
	loper = _spel.team.maak(_spel.team.wie)
	loper.zet_uiterlijk(_spel.speler.uiterlijk())
	loper.zit = true
	loper.in_stoel = true
	_spel.speler.snelheid = 0.0
	_zet_loper()
	_spel.geluid.emit("deur", _spel.speler.pos, 0.8)
	_spel.melding.emit("Griezel Gerda: \"Springt er een spook op? Druk dan snel op E en roep BOE terug!\"")
	_spel.verplaatst.emit()


## Meteen naar buiten, zonder prijs. Mag altijd aangeroepen worden.
func stop() -> void:
	if not bezig:
		return
	bezig = false
	loper = null
	_spel.verplaatst.emit()


func _klaar() -> void:
	var nieuw := goed > record
	record = maxi(record, goed)
	var n := SPOKEN.size()
	var k := Kermis.plek(Kermis.SPOOK_UIT)
	_spel.speler.pos = k
	_spel.speler.hoogte = Kermis.VLOER
	_spel.speler.hoek = Kermis.HOEK + PI
	stop()
	_spel.geluid.emit("deur", k, 0.8)
	_spel.missies.uitslag.emit("%d van de %d" % [goed, n], "ALLE spoken zijn nu bang voor JOU!" if goed == n else "spoken schrokken van jou" + ("   Nieuw record!" if nieuw and goed > 0 else ""), goed >= n / 2)
	if winst > 0:
		_spel.verdien(winst, "spoken laten schrikken")
	else:
		_spel.melding.emit("Griezel Gerda: \"Je haar staat nog overeind. Gratis kapsel!\"")
	if not terug:
		_spel.melding.emit("Het skelet zoekt nog steeds zijn hoofd. Kijk op de planken!")


## Welk spook staat er nu voor je neus? -1 = geen.
func actief() -> int:
	for i in SPOKEN.size():
		if op[i] >= 0.0 and weg[i] < 0.0 and s < SPOKEN[i][1] + VOORBIJ:
			return i
	return -1


func bij_hoofd() -> bool:
	return not hoofd and s > hoofd_op - 3.2 and s < hoofd_op + 0.6


func hint() -> String:
	if bij_hoofd():
		return "E = pak dat hoofd!"
	if actief() >= 0:
		return "E = BOE!"
	return "Bang gemaakt: %d van %d%s" % [goed, SPOKEN.size(), "   Hoofd: ja" if hoofd else ""]


func doe() -> void:
	if tijd - boe < 0.7:
		return                                     # eerst weer adem halen
	boe = tijd
	if bij_hoofd():
		hoofd = true
		_spel.geluid.emit("klik", _spel.speler.pos, 1.0)
		_spel.melding.emit("Het hoofd zegt: \"Eindelijk! Rij je wel voorzichtig?\"")
		return
	_spel.geluid.emit("boeh", _spel.speler.pos, 0.8)
	var i := actief()
	if i < 0:
		return
	weg[i] = tijd
	goed += 1
	var snel := tijd - op[i] < SNEL
	winst += PER_SPOOK + (EXTRA if snel else 0)
	_spel.geluid.emit("piep" if SPOKEN[i][0] == Soort.VLEERMUIS else "oef", _spel.speler.pos, 0.8)


func tik(dt: float) -> void:
	tijd += dt
	_bang -= dt
	var was := s
	v = move_toward(v, tempo(s), dt * 3.0)
	s += v * dt
	for d: float in DEUREN:
		if was + 1.3 < d and s + 1.3 >= d:         # het karretje beukt de klapdeuren open
			_spel.geluid.emit("klap", _spel.speler.pos, 0.35)
			schrik.emit(5.0)
	for i in SPOKEN.size():
		var m: float = SPOKEN[i][1]
		if was < m - KIJKT and s >= m - KIJKT:
			op[i] = tijd
			_spel.geluid.emit("spook" if SPOKEN[i][0] in [Soort.SPOOK, Soort.ZOMBIE, Soort.REUS] else "krak" if SPOKEN[i][0] in [Soort.PORTRET, Soort.VAMPIER] else "piep" if SPOKEN[i][0] == Soort.VLEERMUIS else "oehoe", _spel.speler.pos, 0.8)
			schrik.emit(6.0)
		if was < m + VOORBIJ and s >= m + VOORBIJ and weg[i] < 0.0:
			_bang = 1.6                            # te laat: nu schrik jij
			_spel.geluid.emit("gil", _spel.speler.pos, 0.35)
	if was < SKELET_TERUG - 3.5 and s >= SKELET_TERUG - 3.5 and hoofd:
		terug = true
		hoofden += 1
		winst += VOOR_HOOFD
		_spel.geluid.emit("juich", _spel.speler.pos, 0.5)
	if s >= EIND:
		_klaar()
		return
	_zet_loper()


const STOEL := Vector3(-0.35, 0.78, 0.0)

func _zet_loper() -> void:
	var t := stand(s) * Transform3D(Basis.IDENTITY, STOEL)
	loper.stoel = t
	loper.pos = Vector2(t.origin.x, t.origin.z)
	loper.hoogte = t.origin.y
	loper.hoek = atan2(t.basis.x.z, t.basis.x.x)
	loper.juicht = _bang > 0.0 or tijd - boe < 0.5 or s > 51.0 and s < 58.0


## Wat het skelet zegt. eerste = bij het begin van de gang.
func skelet_zegt(eerste: bool) -> String:
	if eerste:
		return "Heb jij mijn hoofd gezien?\nHet ligt hier ergens op een plank!"
	return "Mijn hoofd! Bedankt!\nNu heb ik weer hoofdpijn." if terug else "Nog steeds geen hoofd.\nIk zie het somber in."
