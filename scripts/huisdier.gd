class_name Huisdier
extends RefCounted
## Je eigen huisdieren (Spel.huisdier), uit het dierenasiel (de ♥ op de kaart). Er loopt er steeds een met je mee: in jouw
## voetsporen, door deuren en in de auto met zijn kop uit het raam. Aaien (E) maakt jullie betere vrienden en dan leert hij
## kunstjes. Onderweg graaft hij soms iets op. De andere dieren zijn thuis. Hij raakt nooit gewond en is nooit echt kwijt.
## Buiten staat hij gewoon in Dieren.lijst (met `blok`: hier wordt hij bewogen), binnen in Kamer.dieren.

signal geadopteerd                   ## de telefoon laat je een naam kiezen

const KLEUR := Color(0.85, 0.2, 0.4)
const WINKEL := "Asiel Poot Erop"
const NAAST := 1.9                   ## zo dicht bij jou staat hij stil (m)
const KWIJT := 30.0                  ## verder weg dan dit: dan komt hij met een sprong terug
const SNELST := 13.0
const AAI := 1.9
const AAI_RUST := 12.0               ## zo lang tussen twee aaitjes die meetellen (s)
const GRAAF_TIJD := 2.4

## id: [soort, eerste naam, maat, kleur, prijs, wat er op zijn hokje staat]. Een id nooit veranderen (opslag).
const DIEREN := {
	"bobbie": [Dieren.Soort.HOND, "Bobbie", 1.0, Color(0.55, 0.36, 0.2), 75, "Haalt alles terug. Ook dingen die je niet gooide."],
	"worst": [Dieren.Soort.HOND, "Worst", 0.68, Color(0.75, 0.42, 0.18), 60, "Klein hondje. Denkt zelf van niet."],
	"kolos": [Dieren.Soort.HOND, "Kruimel", 1.4, Color(0.93, 0.91, 0.87), 120, "Past niet op schoot. Doet het toch."],
	"schaduw": [Dieren.Soort.HOND, "Boef", 1.05, Color(0.2, 0.18, 0.18), 80, "Waakhond. Slaapt meestal door de inbraak heen."],
	"lasagne": [Dieren.Soort.KAT, "Pasta", 1.35, Color(0.92, 0.55, 0.18), 65, "Kat. Heeft een hekel aan maandag en aan dinsdag."],
	"pech": [Dieren.Soort.KAT, "Pech", 1.1, Color(0.17, 0.16, 0.17), 13, "Zwarte kat. Loop er vooral niet onderdoor."],
	"wolkje": [Dieren.Soort.KAT, "Wolkje", 1.15, Color(0.95, 0.94, 0.9), 70, "Lief, zacht en stiekem de baas."],
	"frits": [Dieren.Soort.PINGUIN, "Frits", 1.0, Color(0.13, 0.14, 0.18), 150, "Pinguïn. Denkt dat hij een hond is. Niet verklappen!"]}
const NAMEN := ["Frikandel", "Meneer Pluis", "Turbo", "Sok", "Pannenkoek", "Kapitein Kwijl", "Bitterbal", "Mop", "Prof. Poot", "Stroopwafel", "Rukwind", "Gehaktbal",
	"Vlekkie", "Knoflook", "Schroefje", "Oma", "Drop", "Bliksem", "Kaasje", "Toeter"]
## Vanaf zoveel vriendschap: [kunstje, hoe het heet, duur, wat jij leest]
const KUNSTJES := [[1, "zit", "zitten", 2.2, "%s zit! Braaf!"], [3, "poot", "pootje geven", 2.2, "%s geeft een pootje. Aangenaam!"], [6, "rol", "omrollen", 1.1, "%s rolt om. En weer terug!"],
	[10, "dans", "dansen", 2.4, "%s danst! Beter dan jij."], [15, "salto", "een salto", 1.0, "SALTO! %s landt op alle poten!"]]
const HARTJES := [1, 3, 6, 10, 15]
## Wat hij opgraaft: [bedrag, tekst]
const VONDSTEN := [[20, "een muntje"], [35, "een portemonnee. Er zit ook een kassabon in"], [50, "een oude schoen, met geld erin"], [15, "een bot. Van plastic"], [80, "een gouden tand. Van wie?"],
	[25, "jouw sok van vorige week"], [40, "een tuinkabouter. De verzamelaar betaalt"], [500, "een ECHTE SCHATKIST! Klein, maar toch"], [30, "een afstandsbediening. Ergens gaat een tv uit"], [60, "een vaas. Bijna heel"]]

var lijst: Array[Dictionary] = []    ## {id, naam, vriend}
var mee := ""                        ## id van het dier dat meeloopt ("" = ze zijn allemaal thuis)
var dier: Dieren.Dier                ## buiten, of null
var binnen: Dieren.Dier              ## in een kamer, of null
var winkel: Winkels.Winkel
var opgegraven := 0
var kunst := ""                      ## welk kunstje hij nu doet
var graaft := 0.0                    ## > 0: nog zoveel seconden
var kracht: Dierkracht               ## wat hij tegen de politie doet
var _kunst_t := 0.0
var _kunst_hoek := 0.0
var _aai := 0.0
var _sporen: Array[Vector2] = []     ## waar jij liep
var _wacht := 0.0                    ## zo lang staat hij al stil
var _klem := 0.0                     ## zo lang komt hij niet dichterbij
var _dichtst := INF
var _instap := 0.0
var _gelopen := 0.0
var _graaf_na := 160.0
var _teller := 0
var _roep := 15.0
var _spel: Spel


func _init(spel: Spel) -> void:
	_spel = spel
	kracht = Dierkracht.new(spel, self)
	var beste: Gebouwen.Gebouw = null              # een huis bij het begin, dat nog nergens voor gebruikt wordt
	for g in spel.gebouwen.gebouwen:
		if g.deur and g.soort in [Gebouwen.Soort.HUIS, Gebouwen.Soort.FLAT] and (beste == null or g.pos.distance_to(spel.wegen.start_pos) < beste.pos.distance_to(spel.wegen.start_pos)) \
				and spel.bureaus._vrij(g) and spel.bureaus.lijst.all(func(b): return b.gebouw != g):
			beste = g
	spel.winkels._nieuw(Winkels.Soort.ASIEL, WINKEL, "♥", KLEUR, spel.voordeur(beste))
	winkel = spel.winkels.winkels[-1]


# ---------------------------------------------------------------- gegevens

func bewaar() -> Dictionary:
	return {"lijst": lijst.duplicate(true), "mee": mee, "opgegraven": opgegraven, "beet": kracht.beet}


func begin(d: Dictionary) -> void:
	_weg()
	kracht.opnieuw()
	kracht.beet = int(d.get("beet", 0))
	binnen = null
	lijst.clear()
	for q in d.get("lijst", []):
		if q is Dictionary and DIEREN.has(q.get("id")) and van(q.id).is_empty():
			lijst.append({"id": q.id, "naam": str(q.get("naam", DIEREN[q.id][1])), "vriend": int(q.get("vriend", 0))})
	mee = d.get("mee", "")
	if van(mee).is_empty():
		mee = ""
	opgegraven = int(d.get("opgegraven", 0))
	_gelopen = 0.0


## De gegevens van een dier ({} = niet van jou).
func van(id: String) -> Dictionary:
	for q in lijst:
		if q.id == id:
			return q
	return {}


func naam() -> String:
	return van(mee).get("naam", "")


func hartjes(id: String) -> int:
	return HARTJES.filter(func(n): return van(id).get("vriend", 0) >= n).size()


func adopteer(id: String) -> void:
	if not van(id).is_empty():
		return
	if not _spel.betaal(DIEREN[id][4]):
		_spel.melding.emit("Lieve Lies: \"Zonder geld geen brokjes. Kom gauw terug!\"")
		return
	lijst.append({"id": id, "naam": DIEREN[id][1], "vriend": 0})
	neem_mee(id)
	_spel.geluid.emit(Dieren.GEGEVENS[DIEREN[id][0]].geluid, _spel.speler_pos(), 0.9)
	_spel.melding.emit("Lieve Lies: \"Zorg goed voor elkaar! Snif... stofje in mijn oog.\"")
	if _spel.binnen.kamer:
		_spel.binnen.vernieuw()
	geadopteerd.emit()


## Dit dier loopt vanaf nu mee ("" = iedereen blijft thuis).
func neem_mee(id: String) -> void:
	if id == mee:
		return
	_weg()
	binnen = null
	mee = id
	if _spel.binnen.kamer:
		_spel.binnen.vernieuw()


func _maak(id: String) -> Dieren.Dier:
	var g: Array = DIEREN[id]
	var d := Dieren.Dier.new()
	d.soort = g[0]
	d.maat = g[2]
	d.kleur = g[3]
	d.vast = true
	d.blok = true
	return d


## Uit de wereld (niet kwijt: hij komt vanzelf weer tevoorschijn).
func _weg() -> void:
	kracht.stop()
	if dier:
		_spel.dieren.lijst.erase(dier)
	dier = null
	kunst = ""
	graaft = 0.0
	_instap = 0.0
	_sporen.clear()


# ---------------------------------------------------------------- buiten (elke tik vanuit Spel)

func tik(dt: float) -> void:
	_teller += 1
	_aai -= dt
	if mee == "":
		return
	var s := _spel.speler
	var te_hoog := _spel.te_voet and s.in_lucht and dier != null and s.hoogte - dier.hoogte > 8.0
	if _spel.zit_vast() or _spel.trein or _spel.bus or _spel.meerit or te_hoog:
		_weg()
		return
	if dier == null and _spel.te_voet and s.in_lucht:
		return                                     # pas als je geland bent
	if dier == null:
		dier = _maak(mee)
		_spring_naar()
	if not _spel.dieren.lijst.has(dier):           # Dieren is opnieuw begonnen
		_spel.dieren.lijst.append(dier)
	if _spel.hondenles.stuurt():                   # op school: dan ben jij het dier
		return
	if _spel.ontsnapping.stuurt():                 # hij is uit de politieheli gesprongen
		return
	if not _spel.te_voet:
		_in_de_auto(dt)
		return
	if dier.mee:                                   # jij stapt uit, hij ook
		dier.mee = false
		_instap = 0.0
		_spring_naar()
	if dier.staat == Dieren.Staat.ROL:             # omver: hij staat zo weer op
		kracht.stop()
		kunst = ""
		return
	dier.staat = Dieren.Staat.LOOP
	if _spel.slee.stuurt():                        # hij trekt de slee
		return
	if kracht.tik(dt) or _doe_kunst(dier, dt) or _spel.optreden.stuurt() or _graaf(dt):      # in de hondenshow beweegt Optreden hem
		return
	if _spel.reist() and _spel.kamelen.rit == Kamelen.Rit.NIETS:      # (naast een kameel rent hij mee) hij wacht netjes bij de attractie
		_zit(dt)
		return
	_loop_mee(dt)


## Naast jou neerzetten, liefst een stukje achter je.
func _spring_naar() -> void:
	var s := _spel.speler
	var bij := s.pos if _spel.te_voet else _spel.auto.pos
	dier.pos = bij
	dier.hoogte = s.hoogte if _spel.te_voet else _spel.auto.hoogte
	dier.hoek = s.hoek
	for k: float in [2.5, -2.5, PI, 1.4, -1.4]:
		var p := bij + Vector2.from_angle(s.hoek + k) * 1.4
		var h := _spel.grond_onder(p, dier.hoogte)
		if absf(h - dier.hoogte) < 0.8 and _spel._duw_speler(p, h) == Vector2.ZERO:
			dier.pos = p
			dier.hoogte = h
			break
	dier.grond = dier.hoogte
	dier.kantel = 0.0
	dier.rol = 0.0
	dier.vz = 0.0
	dier.snelheid = 0.0
	dier.staat = Dieren.Staat.LOOP
	_sporen.clear()
	_klem = 0.0
	_dichtst = INF


func _loop_mee(dt: float) -> void:
	var s := _spel.speler
	var ver := dier.pos.distance_to(s.pos)
	if not s.in_lucht and (_sporen.is_empty() or _sporen[-1].distance_to(s.pos) > 0.8):
		_sporen.append(s.pos)
	for i in range(_sporen.size() - 1, -1, -1):
		if _sporen[i].distance_to(dier.pos) < 0.9:
			_sporen = _sporen.slice(i + 1)
			break
	# Te ver weg, op een andere verdieping of klem: hup, erbij.
	if ver < _dichtst - 0.3 or ver < NAAST + 1.0 and absf(s.hoogte - dier.hoogte) < 1.5:
		_dichtst = ver
		_klem = 0.0
	else:
		_dichtst = maxf(_dichtst, ver - 4.0)
		_klem += dt
	if not s.in_lucht and (ver > KWIJT or _klem > 3.5):
		_spring_naar()
		_praat(dier, 0.6)
		return
	if ver < NAAST:
		_sporen.clear()
	var wens := 0.0 if ver < NAAST else clampf((ver - NAAST + 0.6) * 2.2, 1.5, SNELST)
	dier.snelheid = move_toward(dier.snelheid, wens, dt * 16.0)
	if wens > 0.0:
		_wacht = 0.0
		dier.kantel = move_toward(dier.kantel, 0.0, dt * 4.0)
		var doel := _sporen[0] if not _sporen.is_empty() else s.pos
		dier.hoek = rotate_toward(dier.hoek, (doel - dier.pos).angle(), dt * 11.0)
	elif dier.snelheid < 0.1:
		_zit(dt)
	dier.pos += Vector2.from_angle(dier.hoek) * dier.snelheid * dt
	dier.stap += dier.snelheid * dt
	if _teller % 3 == 0:
		if dier.snelheid > 0.0:
			dier.pos += _spel._duw_speler(dier.pos, dier.hoogte)
		var water := Zwembad.peil(dier.pos) - 0.28 * dier.maat
		dier.grond = _spel.grond_onder(dier.pos, dier.hoogte)
		if dier.grond < water:                     # zwemmen
			dier.grond = water
			if dier.soort == Dieren.Soort.KAT and dier.roep == "" and randf() < 0.02:
				_zeg(dier, "Pffft! NAT!")
	_zak(dier, dt)
	# Na een heel eind lopen ruikt hij iets.
	_gelopen += dier.snelheid * dt
	if _gelopen > _graaf_na and dier.snelheid > 0.0 and _mag_graven():
		_gelopen = 0.0
		_graaf_na = randf_range(170.0, 330.0)
		graaft = GRAAF_TIJD
		_zeg(dier, "Snuf snuf...")
	_kletst(dier, dt)


func _zak(d: Dieren.Dier, dt: float) -> void:
	if d.hoogte > d.grond + 0.4 or d.vz != 0.0:
		d.vz -= 12.0 * dt
		d.hoogte = maxf(d.grond, d.hoogte + d.vz * dt)
		if d.hoogte <= d.grond:
			d.vz = 0.0
	else:
		d.hoogte = lerpf(d.hoogte, d.grond, minf(1.0, dt * 12.0))


## Staat hij een tijdje stil, dan gaat hij zitten en kijkt hij naar je.
func _zit(dt: float) -> void:
	dier.snelheid = 0.0
	_wacht += dt
	if _wacht > 2.5:
		dier.kantel = move_toward(dier.kantel, 0.0 if dier.soort == Dieren.Soort.PINGUIN else 0.45, dt * 2.0)
		dier.hoek = rotate_toward(dier.hoek, (_spel.speler.pos - dier.pos).angle(), dt * 3.0)


func _in_de_auto(dt: float) -> void:
	var a := _spel.auto
	kracht.stop()
	kunst = ""
	graaft = 0.0
	dier.staat = Dieren.Staat.RUST
	dier.kantel = 0.0
	dier.rol = 0.0
	if not dier.mee:
		_instap += dt
		var ver := dier.pos.distance_to(a.pos)
		if ver > a.lengte * 0.5 + 1.0 and _instap < 1.2 and ver < KWIJT and not a.in_lucht:
			dier.hoek = (a.pos - dier.pos).angle()     # rennen, straks rijden ze zonder mij!
			dier.snelheid = SNELST
			dier.pos += Vector2.from_angle(dier.hoek) * SNELST * dt
			dier.stap += SNELST * dt
			return
		dier.mee = true
		_sporen.clear()
		_zeg(dier, {Dieren.Soort.HOND: "Woef! Voorin!", Dieren.Soort.KAT: "Miauw. Chauffeur, rijden.", Dieren.Soort.PINGUIN: "Toet toet!"}[dier.soort])
	dier.snelheid = 0.0
	var p := zitplek(a, dier)
	dier.pos = a.pos + a.vooruit() * p.x + a.rechts() * p.y
	dier.hoogte = a.hoogte + p.z
	dier.grond = dier.hoogte
	dier.hoek = a.hoek + (0.0 if dier.open else 1.3 + sin(_teller * 0.03) * 0.15)      # neus in de wind
	_kletst(dier, dt)


## Waar hij zit: (naar voren, naar rechts, omhoog). In een dichte auto met zijn kop uit het rechterraam.
static func zitplek(a: Auto, d: Dieren.Dier) -> Vector3:
	d.open = a.tweewieler or a.open or a.vaart or a.soort in [Auto.Soort.SNEEUWSCOOTER, Auto.Soort.TRACTOR, Auto.Soort.RACEAUTO]
	if a.tweewieler:
		return Vector3(-0.62, 0.0, 0.82)
	if a.soort == Auto.Soort.TRACTOR:
		return Vector3(1.0, 0.0, 1.45)
	if a.vaart:
		return Vector3(1.1, 0.0, 0.62)
	if d.open:
		return Vector3(-a.lengte * 0.34, 0.0, 1.0)
	var kop: float = {Dieren.Soort.HOND: 0.68, Dieren.Soort.KAT: 0.39}.get(d.soort, 0.72) * d.maat      # zo hoog zit zijn kop
	var raam: float = {Auto.Soort.BUS: 1.95, Auto.Soort.BRANDWEER: 1.95, Auto.Soort.VUILNIS: 1.95, Auto.Soort.AMBULANCE: 1.6, Auto.Soort.BOEVENBUS: 1.5, Auto.Soort.BESTEL: 1.5,
		Auto.Soort.PASSAGIER: 2.6, Auto.Soort.VLIEGTUIG: 1.75, Auto.Soort.HELI: 1.5}.get(a.soort, 1.12)
	var voor := a.lengte * (0.33 if raam > 1.4 and raam < 2.5 and not a.vliegt else 0.05)
	var diep: float = {Dieren.Soort.HOND: 0.42, Dieren.Soort.KAT: 0.27}.get(d.soort, 0.2) * d.maat     # zijn lijf blijft binnen
	return Vector3(voor, (a.breedte * 0.5 if not a.vliegt else 1.05 if a.soort == Auto.Soort.HELI else 0.85) - diep, raam - kop)


# ---------------------------------------------------------------- graven

func _mag_graven() -> bool:
	var h := _spel.terrein.hoogte(dier.pos)
	return _spel.missies.actief == null and _spel.politie.sterren() == 0 and h > 0.6 and absf(dier.hoogte - h) < 0.3 and _spel.wegen.afstand_tot_weg(dier.pos) > 1.5 \
			and dier.pos.distance_to(_spel.speler.pos) < 12.0


func _graaf(dt: float) -> bool:
	if graaft <= 0.0:
		return false
	graaft -= dt
	dier.kantel = move_toward(dier.kantel, -0.35, dt * 3.0)
	dier.stap += dt * 5.0
	dier.snelheid = 3.0                            # alleen zijn poten bewegen
	if _teller % 14 == 0:
		_spel.geluid.emit("stap", dier.pos, 0.5)
	if dier.pos.distance_to(_spel.speler.pos) > 18.0:
		graaft = 0.0                               # jij bent al weg: hij rent erachteraan
		return false
	if graaft <= 0.0:
		dier.snelheid = 0.0
		opgegraven += 1
		var v: Array = VONDSTEN[0] if opgegraven == 1 else VONDSTEN.pick_random()
		_spel.melding.emit("%s graaft iets op: %s!" % [naam(), v[1]])
		_spel.verdien(v[0], "van %s" % naam())
		_praat(dier, 0.7)
		_vriend(1)
	return true


# ---------------------------------------------------------------- aaien en kunstjes

func _bij_je() -> bool:
	return dier != null and kracht.fase == Dierkracht.Fase.NIETS and not _spel.optreden.bezig() and not _spel.hondenles.bezig() and not dier.mee and graaft <= 0.0 and kunst == "" and _spel.te_voet and not _spel.reist() and dier.staat != Dieren.Staat.ROL \
			and not _spel.speler.in_lucht and dier.pos.distance_to(_spel.speler.pos) < AAI and absf(dier.hoogte - _spel.speler.hoogte) < 1.0


func hint() -> String:
	return "E = %s aaien" % naam() if _bij_je() else ""


func doe() -> bool:
	if not _bij_je():
		return false
	_geef_aai(dier, _spel.speler.pos)
	return true


## Een kunstje op verzoek (de hondenshow). Geeft terug hoe lang het duurt.
func toon_kunst(wat: String) -> float:
	kunst = wat
	_kunst_t = 0.0
	_kunst_hoek = dier.hoek
	_wacht = 0.0
	_praat(dier, 0.7)
	return KUNSTJES.filter(func(k): return k[1] == wat)[0][3]


## De hondenshow is klaar: vanaf hier loopt hij weer zelf met je mee.
func los() -> void:
	_sporen.clear()
	_klem = 0.0
	_dichtst = INF
	_wacht = 0.0


func hint_binnen() -> String:
	return "E = %s aaien" % naam() if binnen and kunst == "" and binnen.pos.distance_to(_spel.binnen.loper.pos) < 1.6 else ""


func doe_binnen() -> bool:
	if hint_binnen() == "":
		return false
	_geef_aai(binnen, _spel.binnen.loper.pos)
	return true


func _geef_aai(d: Dieren.Dier, bij: Vector2) -> void:
	d.hoek = (bij - d.pos).angle()
	d.snelheid = 0.0
	d.kantel = 0.0
	_praat(d, 0.8)
	_zeg(d, "♥")
	var geleerd := false
	if _aai <= 0.0:
		_aai = AAI_RUST
		geleerd = _vriend(1)
	var kan := KUNSTJES.filter(func(k): return van(mee).vriend >= k[0])
	if kan.is_empty():
		return
	var k: Array = kan[-1] if geleerd else kan.pick_random()
	kunst = k[1]
	_kunst_t = 0.0
	_kunst_hoek = d.hoek
	_wacht = 0.0
	if not geleerd:
		_spel.melding.emit(k[4] % naam())


## Betere vrienden. Waar: hij kent nu een nieuw kunstje.
func _vriend(n: int) -> bool:
	var q := van(mee)
	var oud: int = q.vriend
	q.vriend = oud + n
	for k: Array in KUNSTJES:
		if oud < k[0] and q.vriend >= k[0]:
			_spel.melding.emit("%s kan nu %s! (E bij hem in de buurt)" % [q.naam, k[2]])
			_spel.geluid.emit("geld", _spel.speler_pos(), 0.5)
			return true
	return false


func _doe_kunst(d: Dieren.Dier, dt: float) -> bool:
	if kunst == "":
		return false
	_kunst_t += dt
	var k: Array = KUNSTJES.filter(func(q): return q[1] == kunst)[0]
	var t: float = clampf(_kunst_t / k[3], 0.0, 1.0)
	d.snelheid = 0.0
	d.hoogte = d.grond
	match kunst:
		"zit":
			d.kantel = 0.5 * minf(1.0, minf(t, 1.0 - t) * 6.0)
		"poot":
			d.kantel = 0.95 * minf(1.0, minf(t, 1.0 - t) * 5.0)
			d.stap += dt * 1.6
			d.snelheid = 0.6
		"rol":
			d.rol = t * TAU
		"dans":
			d.hoek = _kunst_hoek + t * TAU * 2.0
			d.kantel = 0.6 * sin(t * PI)
			d.hoogte = d.grond + absf(sin(t * PI * 6.0)) * 0.25
		"salto":
			d.hoogte = d.grond + sin(t * PI) * 1.3
			d.kantel = t * TAU
	if t >= 1.0:
		d.kantel = 0.0
		d.rol = 0.0
		d.snelheid = 0.0
		d.hoek = _kunst_hoek
		d.hoogte = d.grond
		kunst = ""
	return true


func _praat(d: Dieren.Dier, sterkte: float) -> void:
	_spel.geluid.emit(Dieren.GEGEVENS[d.soort].geluid, _spel.speler_pos(), sterkte)
	_zeg(d, (Dieren.GEGEVENS[d.soort].roep as Array).pick_random())


func _zeg(d: Dieren.Dier, tekst: String) -> void:
	d.roep = tekst
	d.roep_tijd = 1.8


## Af en toe laat hij van zich horen.
func _kletst(d: Dieren.Dier, dt: float) -> void:
	_roep -= dt
	if _roep <= 0.0:
		_roep = randf_range(18.0, 45.0)
		_praat(d, 0.45)


# ---------------------------------------------------------------- binnen

## Een kamer is net gemaakt: wie zijn er? (vanuit Binnen._maak)
func in_kamer(k: Binnen.Kamer, w: Winkels.Winkel) -> void:
	if mee == "" or _spel.zit_vast() or w and w.soort == Winkels.Soort.INBRAAK:
		binnen = null
		return
	if binnen == null or _spel.binnen.loper == null:
		binnen = _maak(mee)
		binnen.pos = Vector2(0.9, k.maat.y * 0.5 - 0.7)
		binnen.hoek = -PI * 0.5
	_klem = 0.0
	k.dieren.append(binnen)


func tik_binnen(dt: float) -> void:
	_aai -= dt
	_teller += 1
	var b := _spel.binnen
	for d in b.kamer.dieren:
		d.roep_tijd -= dt
		if d.roep_tijd <= 0.0:
			d.roep = ""
		if d != binnen:
			if d.pos.distance_to(b.loper.pos) < 3.0:       # die in de hokjes kijken je aan
				d.hoek = rotate_toward(d.hoek, (b.loper.pos - d.pos).angle(), dt * 4.0)
				d.kantel = move_toward(d.kantel, 0.0, dt * 2.0)
				if d.roep == "" and randf() < dt * 0.35:
					_praat(d, 0.4)
	if binnen == null or _doe_kunst(binnen, dt):
		return
	var d := binnen
	var naar := b.loper.pos - d.pos
	var wens := 0.0 if naar.length() < 1.3 or b.loper.zit else clampf(naar.length() * 1.8, 1.0, 9.0)
	d.snelheid = move_toward(d.snelheid, wens, dt * 14.0)
	d.kantel = 0.0
	if wens > 0.0:
		d.hoek = rotate_toward(d.hoek, naar.angle(), dt * 9.0)
	d.pos += Vector2.from_angle(d.hoek) * d.snelheid * dt
	d.stap += d.snelheid * dt
	if d.snelheid > 0.0:
		d.pos += b.duw(d.pos)
	_klem = _klem + dt if naar.length() > 2.4 else 0.0
	if _klem > 2.5:                                # achter de bank blijven steken
		_klem = 0.0
		d.pos = b.loper.pos - b.loper.vooruit() * 0.8
		d.pos += b.duw(d.pos)
	_kletst(d, dt)


## Thuis: een mand bij het bed, en de dieren die niet mee zijn. (vanuit Binnen._maak_huis)
func richt_huis_in(b: Binnen) -> void:
	if lijst.is_empty():
		return
	var h := b.kamer.maat * 0.5
	var plek := Vector2(h.x - 3.3, -h.y + 0.8)
	b._ton(plek, 1.1, 0.16, Color(0.55, 0.36, 0.2)).botst = false
	b._ton(plek, 0.85, 0.19, KLEUR.lightened(0.45), 0.1).botst = false
	var n := 0
	for q in lijst:
		if q.id == mee or n >= 3:
			continue
		var d := _maak(q.id)
		d.pos = plek - Vector2(n * 0.95, -0.12 * n)
		d.hoogte = 0.19 if n == 0 else 0.0
		d.hoek = PI * 0.5
		d.kantel = 0.0 if d.soort == Dieren.Soort.PINGUIN else 0.4
		b.kamer.dieren.append(d)
		n += 1


## Het asiel: acht hokjes, en Lieve Lies achter de balie.
func maak_asiel(b: Binnen) -> void:
	b._ruimte(Vector2(16, 11), Color(0.8, 0.72, 0.58), Color(0.72, 0.86, 0.74))
	b._balie(0, -3.4, 2.6, KLEUR, "praten met Lieve Lies", ["Ze zoeken allemaal een baasje. Kijk maar rond!", "Niet verklappen, maar Frits is geen hond.", "Vannacht sliepen ze in mijn bed. Ik sliep in het hokje."], Color(0.95, 0.6, 0.7), "Lies: \"Aai je dier vaak. Dan leert hij kunstjes!\"")
	b.kamer.mensen[-1].pop.kapsel = 2
	b.kamer.mensen[-1].pop.haar = Color(0.85, 0.5, 0.2)
	var plekken := [Vector2(-6.6, -4.3), Vector2(-3.8, -4.3), Vector2(3.8, -4.3), Vector2(6.6, -4.3), Vector2(-6.9, -0.6), Vector2(-6.9, 2.6), Vector2(6.9, -0.6), Vector2(6.9, 2.6)]
	var hek := Color(0.45, 0.3, 0.18)
	var i := 0
	for id: String in DIEREN:
		var p: Vector2 = plekken[i]
		var uit := Vector2.DOWN if i < 4 else Vector2(-signf(p.x), 0)      # naar het midden van de zaal
		var langs := uit.orthogonal()
		b._kleed(p, Vector2(2.0, 2.0), Color(0.9, 0.82, 0.5))
		for laag: float in [0.18, 0.5]:                      # de planken van het hekje
			b._blok(p + uit * 1.05, (langs * 2.2 + uit * 0.08).abs(), laag + 0.1, hek, laag)
			for kant: float in [-1.05, 1.05]:
				b._blok(p + langs * kant, (uit * 2.1 + langs * 0.08).abs(), laag + 0.1, hek, laag)
		for kant: float in [-1.05, 1.05]:
			b._blok(p + uit * 1.05 + langs * kant, Vector2(0.14, 0.14), 0.75, hek.lightened(0.15))
		b._ton(p - uit * 0.6 + langs * 0.65, 0.36, 0.12, Color(0.3, 0.55, 0.85))      # voerbak
		var g: Array = DIEREN[id]
		var q := van(id)
		if q.is_empty():
			var d := _maak(id)
			d.pos = p
			d.hoek = uit.angle()
			b.kamer.dieren.append(d)
			b._punt(p + uit * 1.75, "%s adopteren (%s)" % [g[1], Winkels.euro(g[4])], "huisdier:" + id)
			b._bord(g[1], p - uit * (1.18 if i < 4 else 1.08), 1.75, 0.3, Color(1.0, 0.95, 0.7), uit.angle())
		else:
			b._punt(p + uit * 1.75, "leeg hokje bekijken", "Op het briefje staat: \"%s heeft nu een baasje. Dat ben jij!\"" % q.naam)
		i += 1
	b._blok(Vector2(-1.9, 2.6), Vector2(1.8, 0.6), 0.45, Color(0.7, 0.5, 0.3))
	b._punt(Vector2(-1.9, 1.6), "op het bankje kijken", "Er zit kattenhaar op. En hondenhaar. En een schub?")
	b._plant(Vector2(2.2, 2.8))


## E bij een hokje: eerst lees je het bordje, nog een keer E = adopteren.
var _gelezen := ""
func bij_hokje(id: String) -> void:
	if _gelezen != id:
		_gelezen = id
		_spel.melding.emit("%s: \"%s\"  (nog een keer E = adopteren)" % [DIEREN[id][1], DIEREN[id][5]])
		_spel.geluid.emit(Dieren.GEGEVENS[DIEREN[id][0]].geluid, _spel.speler.pos, 0.7)
		return
	_gelezen = ""
	adopteer(id)
