class_name Verkeer
extends RefCounted
## Het rijdende verkeer. Een Bestuurder rijdt een Auto uit het Wagenpark over de rijstroken: hij volgt
## de bochten, houdt afstand, remt voor mensen en voor jou, en wacht bij een kruispunt op zijn beurt.
## Net als de voetgangers bestaat het verkeer alleen in de buurt van de speler.

const OPTREKKEN := 3.0
const REMMEN := 9.0
const KIJK := 4                     ## elke 4e tik (om de beurt) kijken wat er voor de auto is
const BOOS := ["Hé! Mijn auto!", "Houd de dief!", "Die was nog niet afbetaald!", "Mijn boterhammen liggen er nog in!", "Nou moe!"]

class Bestuurder:
	var auto: Auto
	var paden: Array[Rijbanen.Pad] = []     ## waar hij nu rijdt en wat er daarna komt
	var s := 0.0                            ## meters op paden[0]
	var ruimte := 99.0                      ## vrije meters voor de bumper
	var afwijking := Vector2.ZERO           ## na een botsing of bij uitwijken: naast het pad
	var uitwijken := 0.0                    ## nog zoveel meter over de andere rijstrook
	var schrik := 0.0                       ## na een botsing even stilstaan
	var wacht := 0.0                        ## hoe lang hij al stilstaat
	var wacht_op: Object                    ## Auto of Poppetje dat in de weg staat
	var kruispunt := -1                     ## dit kruispunt heeft hij "geclaimd"
	var bocht: Rijbanen.Pad                 ## ...voor deze bocht

	var top := INF                          ## harder rijdt hij nooit (het pretparktreintje)
	var haast := 0.0                        ## > 0: missie-auto (Doelwit): zoveel keer zo snel, en rood licht bestaat niet
	var route: Array = []                   ## deze rijstroken komen eerst
	var laatste: Rijbanen.Pad               ## hier eindigt de route...
	var eind_s := 0.0                       ## ...na zoveel meter
	var aangekomen := false
	var lijn: Buslijn                       ## alleen een buschauffeur
	var route_nr := 0                       ## hoe ver zijn planning is langs de route
	var blijft := false                     ## op weg naar de kazerne: niet opruimen als hij ver weg is
	var rem_pad: Rijbanen.Pad               ## op dit pad rustig afremmen...
	var rem_s := 0.0                        ## ...tot hier
	var opzij := 0.0                        ## > 0: er komt een sirene aan, dus aan de kant (s)
	var opzij_al := 0.0                     ## zo lang doet hij dat al
	var gestopt: Buslijn.Halte              ## bij deze halte is hij al geweest

	func plek(vooruit: float) -> Vector2:
		var d := s + vooruit
		for i in paden.size():
			if d <= paden[i].lengte or i == paden.size() - 1:
				return paden[i].op(d)
			d -= paden[i].lengte
		return auto.pos

var bestuurders: Array[Bestuurder] = []
var maximaal := 17                  ## Main zet dit naar de kwaliteit
var banen: Rijbanen
var _spel: Spel
var _rng := RandomNumberGenerator.new()
var plekken := []                   ## [Pad, s, positie]: hier kan een auto beginnen
var _op_kruispunt := {}             ## kruispunt-nummer -> Array[Bestuurder]
var _teller := 0
var _toeter := 0.0


func _init(spel: Spel) -> void:
	_spel = spel
	_rng.seed = 99
	banen = Rijbanen.new(spel.wegen)
	for p in banen.stroken:
		var s := 6.0
		while s < p.lengte - 14.0:
			plekken.append([p, s, p.op(s)])
			s += 12.0


func vul() -> void:
	for i in 600:
		if bestuurders.size() >= _doel():
			return
		_probeer_nieuw(25.0)


## In de stad is het druk, daarbuiten rustig.
func _doel() -> int:
	if _spel.optocht.bezig() or _spel.zeepkist.bezig():                      # de straten zijn afgezet
		return 0
	return roundi(maximaal * _spel.klimaat.verkeer_factor() * (1.0 if Terrein.in_stad(_spel.speler_pos()) and _spel.klimaat.land == VerreLanden.Land.THUIS else 0.4))


func tik(dt: float) -> void:
	_teller += 1
	_toeter -= dt
	var p := _spel.speler_pos()
	var ver := _spel.auto_afstand + 10.0
	if _teller % 10 == 0:
		for i in range(bestuurders.size() - 1, -1, -1):
			var b := bestuurders[i]
			var d := b.auto.pos.distance_to(p)
			# Te ver weg, of hopeloos vast en jij kijkt er niet naar: weg ermee.
			if b.haast == 0.0 and ((d > ver and not b.blijft) or (b.wacht > (90.0 if b.blijft else 30.0) and d > 60.0)):
				weg_ermee(b)
	if bestuurders.size() < _doel():
		for i in 4:
			_probeer_nieuw(_spel.auto_afstand * 0.6)
	var allemaal := bestuurders.duplicate()        # een kopie: wie uitstapt, verdwijnt uit de lijst
	for i in allemaal.size():
		_rijd(allemaal[i], dt, (_teller + i) % KIJK == 0)


## Auto en bestuurder verdwijnen allebei.
func weg_ermee(b: Bestuurder) -> void:
	_laat_los(b)
	_spel.wagenpark.verwijder(b.auto)
	_spel.zichtbaar.erase(b.auto)
	bestuurders.erase(b)


func _probeer_nieuw(vanaf: float) -> void:
	var plek: Array = plekken[_rng.randi() % plekken.size()]
	var p: Vector2 = plek[2]
	var d := p.distance_to(_spel.speler_pos())
	if d < vanaf or d > _spel.auto_afstand or not _spel.terrein.is_klaar(p):
		return
	for a in _spel.wagenpark.rond(p, 14.0):
		if van(a) or a.pos.distance_to(p) < 5.5 and Spel._van_auto_af(a, p).length() < 1.2:
			return
	maak(plek[0], plek[1], _spel.hulp.misschien(_spel.wagenpark.nieuwe_auto(_rng, true)))


## Zet een auto met bestuurder op een rijstrook.
func maak(pad: Rijbanen.Pad, s: float, a: Auto, lijn: Buslijn = null, route_nr := 0, route := []) -> Bestuurder:
	var p := pad.op(s)
	var b := Bestuurder.new()
	b.paden = [pad]
	b.s = s
	b.lijn = lijn
	b.route_nr = route_nr
	b.route = route.duplicate()
	b.laatste = null if route.is_empty() else route[-1]
	b.auto = a
	b.auto.pos = p
	b.auto.hoek = (b.plek(1.0) - p).angle()
	b.auto.hoogte = _spel.terrein.hoogte(p)
	b.auto.snelheid = b.paden[0].snelheid_op(b.s) * 0.7
	_plan(b)
	_spel.wagenpark.voeg_toe(b.auto)
	bestuurders.append(b)
	return b


## Een auto die ergens rondrijdt (politie na een achtervolging) wordt gewoon verkeer.
func neem_over(a: Auto) -> void:
	var b := Bestuurder.new()
	b.auto = a
	b.paden = [banen.dichtstbij(a.pos, a.vooruit())]
	b.schrik = 0.5                      # daarna zoekt hij vanzelf zijn rijstrook op
	a.snelheid = 0.0
	_plan(b)
	bestuurders.append(b)


## De bestuurder van deze auto, of null.
func van(a: Auto) -> Bestuurder:
	for b in bestuurders:
		if b.auto == a:
			return b
	return null


## Kies steeds alvast de volgende straat.
func _plan(b: Bestuurder) -> void:
	while b.paden.size() < 3:
		var strook := b.paden[-1]
		var keuzes: Array = banen.uit[strook.naar].filter(func(q): return q != strook.tegen)
		var volgende: Rijbanen.Pad = strook.tegen if keuzes.is_empty() else keuzes[_rng.randi() % keuzes.size()]
		if not b.route.is_empty():
			volgende = b.route.pop_front()
		elif b.lijn:
			b.route_nr = (b.route_nr + 1) % b.lijn.route.size()
			volgende = b.lijn.route[b.route_nr]
		b.paden.append(banen.kruising(strook, volgende))
		b.paden.append(volgende)


# ---------------------------------------------------------------- rijden

func _rijd(b: Bestuurder, dt: float, kijken: bool) -> void:
	var a := b.auto
	if b.aangekomen:
		a.snelheid = move_toward(a.snelheid, 0.0, REMMEN * dt)
		return
	# Aangereden? Dan glijdt de auto (Spel regelt dat). Daarna even bijkomen en terug naar de rijstrook.
	if a.glij != Vector2.ZERO or _spel._glijders.has(a):
		b.schrik = 2.0 if b.haast == 0.0 else 0.8
		a.snelheid = 0.0
		return
	if b.schrik > 0.0:
		b.schrik -= dt
		if b.schrik <= 0.0 and a.pos.distance_to(b.plek(0.0)) > 0.3:
			b.s = b.paden[0].dichtstbij(a.pos)
			b.afwijking = a.pos - b.plek(0.0)
			if b.afwijking.length() > (9.0 if b.haast == 0.0 else 30.0):
				stap_uit(b)                    # te ver van de weg: hij laat de auto staan
		return

	if kijken:
		_kijk(b)
		if b.lijn:
			var h := b.lijn.halte_op(b)
			if h:
				b.ruimte = minf(b.ruimte, maxf(h.s - b.s + 1.6, 0.0))
				if a.snelheid < 0.3 and absf(h.s - b.s) < 0.9:
					b.lijn.stopt(b, h)
					return
	var doel := b.paden[0].snelheid_op(b.s) * _spel.klimaat.rij_factor()
	if b.haast > 0.0:
		doel *= b.haast
	elif b.uitwijken > 0.0 or b.afwijking.length() > 0.5:
		doel = minf(doel, 5.0)
	doel = minf(minf(doel, b.top), sqrt(2.0 * 4.0 * maxf(b.ruimte - 1.5, 0.0)))
	if b.ruimte < 1.7:
		doel = 0.0
	if b.rem_pad == b.paden[0]:
		doel = minf(doel, sqrt(5.0 * maxf(b.rem_s - b.s, 0.0)))
	b.opzij -= dt
	if b.opzij > 0.0:
		b.opzij_al += dt
		doel = 0.0
	a.snelheid = move_toward(a.snelheid, doel, ((OPTREKKEN if b.haast == 0.0 else 9.0) if doel > a.snelheid else REMMEN * (1.0 if b.haast == 0.0 else 2.0)) * dt)
	var stap := a.snelheid * dt
	b.s += stap
	b.ruimte -= stap
	b.uitwijken = maxf(0.0, b.uitwijken - stap)
	b.wacht = b.wacht + dt if a.snelheid < 0.3 else 0.0

	if b.laatste and b.paden[0] == b.laatste and b.s >= b.eind_s and b.route.is_empty():
		b.aangekomen = true
		b.laatste = null
		return
	if b.s >= b.paden[0].lengte:
		b.s -= b.paden[0].lengte
		b.paden.remove_at(0)
		if not b.paden[0].is_kruising:
			_plan(b)
	if b.kruispunt >= 0 and not b.paden[0].is_kruising and b.paden[0].van == b.kruispunt and b.s > a.lengte * 0.5 + 1.0:
		_laat_los(b)

	# Staat er al een tijd een lege auto in de weg? Dan er voorzichtig omheen, over de andere strook.
	var midden := b.plek(0.0)
	var voor := (b.plek(1.3) - b.paden[0].op(b.s - 1.3)).normalized()
	var links := voor.orthogonal()
	if b.haast > 0.0 and b.wacht > 0.8 and b.uitwijken <= 0.0 and (b.wacht_op is Auto and (b.wacht_op != _spel.auto or _spel.te_voet) or b.wacht_op is Gebouwen.Laag):
		b.uitwijken = 14.0 if b.wacht_op is Auto else 26.0                     # een missie-auto wringt zich overal langs, ook bij rood licht
		b.ruimte = 14.0
	if b.wacht > 3.0 and b.uitwijken <= 0.0 and b.wacht_op is Auto and not b.paden[0].is_kruising \
			and b.paden[0].lengte - b.s > 22.0 and van(b.wacht_op) == null and _vrij_ernaast(b, 3.4):
		b.uitwijken = 15.0
		b.ruimte = 15.0
	if b.wacht > 3.0 and b.uitwijken <= 0.0 and b.wacht_op is Gebouwen.Laag and not b.paden[0].is_kruising \
			and b.paden[0].lengte - b.s > 30.0 and _vrij_ernaast(b, 3.4):
		b.uitwijken = 26.0                     # een container is lang
		b.ruimte = 26.0
	var wens := links * 3.4 if b.uitwijken > 0.0 else links * -1.1 if b.opzij > 0.0 else Vector2.ZERO
	b.afwijking = b.afwijking.move_toward(wens, a.snelheid * 0.6 * dt)
	var oud := a.pos
	a.pos = midden + b.afwijking
	if stap > 0.0005:
		var koers := voor if b.afwijking.is_equal_approx(wens) else (a.pos - oud).normalized().slerp(voor, 0.5)
		a.hoek = rotate_toward(a.hoek, koers.angle(), (0.4 + a.snelheid * 0.5) * dt)
		if (b.haast == 0.0 and not b.blijft) or _spel.terrein.is_klaar(a.pos):      # een missie-auto kan ver weg zijn
			a.hoogte = _spel.grond_onder(a.pos, a.hoogte) if b.paden[0].op_vloer else _spel.terrein.hoogte(a.pos)
		_spel.wagenpark.verplaatst(a)

	# Sta jij in de weg? Tuut!
	if b.wacht > 2.5 and _toeter <= 0.0 and (b.wacht_op == _spel.speler or b.wacht_op == _spel.auto) and a.pos.distance_to(_spel.speler_pos()) < 40.0:
		_toeter = 6.0
		_spel.geluid.emit("toeter", a.pos, 0.6)
		_spel.melding.emit(["Tuut tuut!", "TOEOEOET!", "Tuut! Rijden!"][_rng.randi() % 3])


## Hoeveel ruimte is er voor de bumper? Kijk langs het pad naar auto's, mensen en het kruispunt.
func _kijk(b: Bestuurder) -> void:
	var a := b.auto
	var neus := a.lengte * 0.5
	var ver := a.snelheid * a.snelheid / 8.0 + 7.0
	b.ruimte = 99.0
	b.wacht_op = null
	if b.haast > 0.0 and b.uitwijken > 0.0:
		return
	var links := (b.plek(1.0) - b.plek(0.0)).normalized().orthogonal()
	var opzij := links * 3.4 if b.uitwijken > 0.0 else Vector2.ZERO
	var midden := b.plek(neus + ver * 0.5)
	var straal := neus + ver * 0.5 + 4.0
	var autos := _spel.wagenpark.rond(midden, straal)
	autos.erase(a)
	var mensen: Array[Poppetje] = []
	for v in _spel.voetgangers.mensen:
		if v.pos.distance_squared_to(midden) < straal * straal:
			mensen.append(v)
	if _spel.te_voet and not _spel.reist() and _spel.speler.pos.distance_squared_to(midden) < straal * straal:
		mensen.append(_spel.speler)
	var bakken := _spel.gebouwen.los.filter(func(l): return l.pos.distance_to(midden) < straal + 7.0)
	if not (autos.is_empty() and mensen.is_empty() and bakken.is_empty()):
		var d := 0.4
		while d < ver and b.ruimte > 98.0:
			var q := b.plek(neus + d) + opzij
			for x in autos:
				if Spel._van_auto_af(x, q).length() < a.breedte * 0.5 + 0.1 and absf(x.hoogte - a.hoogte) < 3.0:
					b.ruimte = maxf(d - 11.0, 0.0) if _spel.hulp.ploeg.steekt_in(x) else d      # die moet zo achteruit
					b.wacht_op = x
			for l: Gebouwen.Laag in bakken:                  # een container op de weg
				if Gebouwen._binnen(l, q, a.breedte * 0.5 + 0.1) and l.bodem < a.hoogte + 2.0 and l.top > a.hoogte + 0.5:
					b.ruimte = minf(b.ruimte, d)
					b.wacht_op = l
			for m in mensen:
				if m.pos.distance_squared_to(q) < 2.2 and absf(m.hoogte - a.hoogte) < 2.5:
					b.ruimte = minf(b.ruimte, d)
					b.wacht_op = m
			d += 1.2
	# Loeit er achter hem een sirene, dan gaat hij even aan de kant (niet eindeloos, en niet midden op het kruispunt).
	var sirene := false
	if b.haast == 0.0 and not b.paden[0].is_kruising:
		for x in _spel.hulp.sirenes():
			var weg := a.pos - x.pos
			if x != a and weg.length_squared() < 1000.0 and weg.dot(x.vooruit()) > 2.0 and x.vooruit().dot(a.vooruit()) > 0.6:
				sirene = true
	if not sirene:
		b.opzij_al = 0.0
	elif b.opzij_al < 7.0:
		b.opzij = 0.3
	# Het kruispunt: alleen erop als het mag.
	if not b.paden[0].is_kruising and b.haast == 0.0:
		var tot := b.paden[0].lengte - b.s - neus
		var k := b.paden[0].naar
		if tot < ver and b.kruispunt != k and tot > -neus:
			if b.kruispunt == -1 and mag_erop(b, k):
				b.kruispunt = k
				b.bocht = b.paden[1]
				if not _op_kruispunt.has(k):
					_op_kruispunt[k] = []
				_op_kruispunt[k].append(b)
			elif tot + 1.5 < b.ruimte:
				b.ruimte = maxf(tot + 1.5, 0.0)
				b.wacht_op = null


## Bij een stoplicht: alleen met groen. Verder vrij als niemand op het kruispunt jouw bocht kruist,
## en er aan de overkant plaats is.
func mag_erop(b: Bestuurder, k: int) -> bool:
	var kleur := _spel.stoplichten.kleur(b.paden[0])
	if kleur == Stoplichten.Kleur.ORANJE or kleur == Stoplichten.Kleur.ROOD:
		return false
	for x: Bestuurder in _op_kruispunt.get(k, []):
		if x.bocht.punten[0] != b.paden[1].punten[0] and _kruisen(x.bocht, b.paden[1]):
			return false
	for x in bestuurders:
		if x != b and x.paden[0] == b.paden[2] and x.s - x.auto.lengte * 0.5 < b.auto.lengte + 2.0:
			return false
	return true


## Komen deze twee bochten ergens te dicht bij elkaar?
static func _kruisen(p: Rijbanen.Pad, q: Rijbanen.Pad) -> bool:
	for a in p.punten:
		for c in q.punten:
			if a.distance_squared_to(c) < 7.8:       # 2,8 m
				return true
	return false


func _laat_los(b: Bestuurder) -> void:
	if b.kruispunt >= 0:
		_op_kruispunt[b.kruispunt].erase(b)
		b.kruispunt = -1


func _vrij_ernaast(b: Bestuurder, opzij: float) -> bool:
	for d in range(0, 24, 2):
		var q := b.plek(d)
		var links := (b.plek(d + 1.0) - b.plek(d)).normalized().orthogonal()
		q += links * opzij
		for x in _spel.wagenpark.rond(q, 5.0):
			if x != b.auto and Spel._van_auto_af(x, q).length() < 1.1:
				return false
		for l in _spel.gebouwen.los:
			if l.pos.distance_squared_to(q) < 90.0 and Gebouwen._binnen(l, q, 1.0):
				return false
	return true


# ---------------------------------------------------------------- uitstappen

## De bestuurder stapt uit (gestolen of gestrand) en loopt als voetganger verder. De auto blijft.
func stap_uit(b: Bestuurder) -> void:
	_laat_los(b)
	bestuurders.erase(b)
	b.auto.snelheid = 0.0
	var pad := b.paden[0] if not b.paden[0].is_kruising else b.paden[1]
	_spel.voetgangers.boze_bestuurder(b.auto.pos - b.auto.rechts() * (b.auto.breedte * 0.5 + 1.2), b.auto.hoogte, pad.weg, BOOS[_rng.randi() % BOOS.size()])
