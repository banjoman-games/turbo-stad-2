class_name Optreden
extends RefCounted
## Meedoen met hondenshow De Gouden Bot (Spel.optreden), samen met het huisdier dat met je meeloopt. Eerst het parcours:
## hij rent zelf over de baan (Hondenshow.op), jij rent mee en geeft op het goede moment een commando (E). Daarna drie
## kunstjes op het podium en dan de cijfers van de jury. Er zijn drie klassen. Verdwijnt je dier of loop je weg, dan stopt
## de show vanzelf.

enum Fase {NIETS, NAAR_START, OPSTELLEN, AFTELLEN, PARCOURS, NAAR_PODIUM, KUNST, JURY}
enum Proef {HORDE, HOEPEL, WIP, TUNNEL, TAFEL, SLALOM, LEKKERS}

const PRIJS := 10
const ZIET := 60.0
const WEG := 42.0                    ## verder weg = opgeven
const BIJ := 7.0                     ## is de baas verder weg dan dit, dan wacht hij
const RAAK := 1.1                    ## zoveel meter voor of na de ring telt een commando nog
const PRECIES := 0.4
const RAAK_PAAL := 0.7
const PALEN := 5
const PAAL_AF := 2.0                 ## afstand tussen twee palen van de slalom
const ZIT_TIJD := 3.0
const WISSEL := 0.75                 ## zo lang staat elk kunstje in beeld
const CIJFER_TIJD := 2.3

## naam, tempo (m/s), prijzengeld, wat je wint, hoe vaak je roept bij de tunnel, afleiding halverwege
const KLASSEN := [
	{"naam": "Puppyklasse", "tempo": 3.4, "prijs": 3000, "beker": "bot1", "roep": 3, "kat": false, "tegen": [14.0, 16.5, 19.0]},
	{"naam": "Middenklasse", "tempo": 4.0, "prijs": 6000, "beker": "bot2", "roep": 5, "kat": true, "tegen": [17.0, 20.5, 23.0]},
	{"naam": "Kampioensklasse", "tempo": 4.7, "prijs": 12000, "beker": "bot3", "roep": 7, "kat": true, "tegen": [20.0, 23.5, 26.0]}]
## De tegenstanders: [naam, soort, maat, kleur, wat het baasje zegt]
const TEGEN := [["Brutus", Dieren.Soort.HOND, 1.5, Color(0.25, 0.2, 0.18), ["Brutus is gevaarlijk! Alleen nu even niet, hij is bang voor de fluit.", "Af, Brutus! Nee, van mijn voet af."]],
	["Kater Karel", Dieren.Soort.KAT, 1.3, Color(0.6, 0.6, 0.64), ["Karel doet niks. Dat is zijn kunstje.", "Karel luistert altijd. Hij gehoorzaamt alleen nooit."]],
	["Prinses Fifi", Dieren.Soort.HOND, 0.62, Color(0.98, 0.9, 0.92), ["Fifi drinkt alleen water uit de bergen.", "Niet naar Fifi kijken. Dat kost geld."]]]
## Punten per kunstje; "lief" kan ieder dier, de rest moet je hem eerst leren (Huisdier.KUNSTJES)
const PUNTEN := {"lief": 3.0, "zit": 5.0, "poot": 6.5, "rol": 8.0, "dans": 9.0, "salto": 10.0}
const TITEL := {"lief": "LIEF KIJKEN", "zit": "ZITTEN", "poot": "POOTJE", "rol": "OMROLLEN", "dans": "DANSEN", "salto": "SALTO"}
const JURY := ["Barones Von Kwast", "Stopwatch Sjaak", "Oma Kef"]
## Wat ze zeggen bij een laag, gewoon en hoog cijfer
const OORDEEL := [["Mijn gordijnen hebben meer gevoel voor stijl.", "Netjes. Bijna zo netjes als ik.", "PERFECT! Er zit een traan in mijn monocle."],
	["Ik heb tussendoor een ei gekookt. En opgegeten.", "Vlot! Mijn stopwatch zweet ervan.", "Zo snel! Ik heb alleen een streep gezien."],
	["Och. Mijn kunstgebit kan meer kunstjes.", "Enig! Ik wil hem mee naar huis.", "Ik huil. Ik lach. Ik moet naar de wc!"]]
const OMROEPER := ["Dames, heren en honden! Welkom bij De Gouden Bot!", "Wie heeft er op het podium geplast? Eerlijk zeggen. Meneer?", "De tunnel is weer vrij. De vorige hond is er na een uur uitgekomen."]
const FOUT := {Proef.HORDE: "KLETTER! De lat ligt eraf", Proef.HOEPEL: "%s loopt om de hoepel heen. Slim. Maar fout", Proef.WIP: "BOING! %s wordt gelanceerd!", Proef.LEKKERS: "%s stopt voor een hapje. Hap, slok, weg"}

var fase := Fase.NIETS
var klasse := {}
var gewonnen := 0                    ## zoveel klassen gewonnen (0..3), bewaard
var record := 0                      ## zo vaak gewonnen, bewaard
var beste := 0.0                     ## hoogste totaal, bewaard
var s := 0.0                         ## waar je dier op de baan is (m)
var v := 0.0
var tijd := 0.0                      ## van deze fase
var proeven: Array[Dictionary] = []  ## {soort, s, ring, naam, woord, cijfer (-1 = nog niet)}
var nu := 0                          ## welke proef
var wip := -1.0                      ## stand van de wip: -1 = begin laag, 1 = eind laag
var cijfers: Array[float] = []       ## van de jury
var getoond := 0
var stand: Array = []                ## na afloop: [naam, punten], de beste eerst
var getoond_kunst: Array[String] = []
var keuze := 0
var uitgaan := 0.0                   ## > 0: nog zo lang confetti
var tegenstanders: Array[Dieren.Dier] = []
var _bezet := 0.0                    ## > 0: even stil (hapje, kunstje)
var _roep := 0                       ## zo vaak nog roepen bij de tunnel
var _roep_t := 0.0
var _zit := 0.0
var _palen: Array[bool] = []
var _extra := 0                      ## te vaak gedrukt bij de slalom
var _mensen: Array[Voetganger] = []
var _praat := 2.0
var _wacht_zei := 0.0
var _spel: Spel
var _rng := RandomNumberGenerator.new()


func _init(spel: Spel) -> void:
	_spel = spel
	_rng.seed = 92


func bewaar() -> Dictionary:
	return {"gewonnen": gewonnen, "record": record, "beste": beste}


func begin(d: Dictionary) -> void:
	_klaar()
	uitgaan = 0.0
	gewonnen = clampi(int(d.get("gewonnen", 0)), 0, KLASSEN.size())
	record = int(d.get("record", 0))
	beste = float(d.get("beste", 0.0))


func bezig() -> bool:
	return fase != Fase.NIETS


## Beweegt het huisdier nu hier (en niet in Huisdier)?
func stuurt() -> bool:
	return fase >= Fase.OPSTELLEN


func volgende_klasse() -> Dictionary:
	return KLASSEN[mini(gewonnen, KLASSEN.size() - 1)]


func proef() -> Dictionary:
	return proeven[nu] if fase == Fase.PARCOURS and nu < proeven.size() else {}


## De plek van de ring op het gras waar je E moet drukken (eigen meters), of INF.
func ring() -> Vector2:
	var p := proef()
	if p.is_empty() or p.soort in [Proef.TUNNEL, Proef.TAFEL]:
		return Vector2.INF
	if p.soort == Proef.SLALOM:
		var i := _paal()
		return Hondenshow.op(p.s + i * PAAL_AF) if i < PALEN else Vector2.INF
	return Hondenshow.op(p.ring) if p.cijfer < 0.0 else Vector2.INF


## Is dit het goede moment?
func raak() -> bool:
	var p := proef()
	if p.is_empty():
		return false
	match p.soort:
		Proef.TUNNEL, Proef.TAFEL:
			return false
		Proef.SLALOM:
			var i := _paal()
			return i < PALEN and absf(s - p.s - i * PAAL_AF) <= RAAK_PAAL
	return p.cijfer < 0.0 and absf(s - p.ring) <= RAAK


## De eerstvolgende paal van de slalom die nog kan.
func _paal() -> int:
	var p := proeven[nu]
	for i in PALEN:
		if not _palen[i] and s <= p.s + i * PAAL_AF + RAAK_PAAL:
			return i
	return PALEN


## Gemiddelde van alle proeven tot nu toe.
func netjes() -> float:
	var klaar := proeven.filter(func(p): return p.cijfer >= 0.0)
	return klaar.reduce(func(som, p): return som + p.cijfer, 0.0) / klaar.size() if not klaar.is_empty() else 10.0


static func komma(x: float) -> String:
	return ("%.1f" % x).replace(".", ",")


# ---------------------------------------------------------------- tekst en de knop E

func _bij(p: Vector2, ver: float) -> bool:
	var sp := _spel.speler
	return _spel.te_voet and not _spel.reist() and not sp.in_lucht and absf(sp.hoogte - Hondenshow.VLOER) < 1.0 and Hondenshow.eigen(sp.pos).distance_to(p) < ver


func _bij_omroeper() -> bool:
	return _bij(Hondenshow.OMROEPER, 2.4) and not _spel.missies.actief


func tekst() -> String:
	var kop: String = "De Gouden Bot: %s" % klasse.naam
	match fase:
		Fase.NAAR_START:
			return "%s\nGa naar het gele vak bij de start" % kop
		Fase.PARCOURS:
			return "%s\nNetjes %s   Tijd %d s" % [kop, komma(netjes()), floori(tijd)]
		Fase.NAAR_PODIUM:
			return "%s\nGa naar het gele vak bij het podium" % kop
		Fase.KUNST:
			return "%s\nKunstje %d van 3" % [kop, mini(getoond_kunst.size() + 1, 3)]
		Fase.JURY:
			return "%s\nDe jury geeft cijfers..." % kop
	return kop


func hint() -> String:
	var naam := _spel.huisdier.naam()
	match fase:
		Fase.NIETS:
			if not _bij_omroeper():
				return ""
			return "E = meedoen met %s (%s)" % ["de " + volgende_klasse().naam, Winkels.euro(PRIJS)]
		Fase.NAAR_START:
			return "Loop naar de start (geel vak)"
		Fase.OPSTELLEN:
			return "%s gaat klaarstaan..." % naam
		Fase.AFTELLEN:
			return "%d..." % ceili(3.0 - tijd)
		Fase.NAAR_PODIUM:
			return "Loop naar het podium (geel vak)"
		Fase.KUNST:
			return "" if _bezet > 0.0 else "E = %s!" % TITEL[kan()[keuze]]
		Fase.PARCOURS:
			return _hint_parcours(naam)
	return ""


func _hint_parcours(naam: String) -> String:
	if _te_ver():
		return "%s wacht op je. Ren mee!" % naam
	var p := proef()
	if p.is_empty():
		return "Naar de finish!"
	match p.soort:
		Proef.TUNNEL:
			return "E = roepen! (nog %d keer)" % _roep if _in_tunnel() and _roep > 0 else "Straks: de tunnel"
		Proef.TAFEL:
			return ("BLIJF... niets doen!" if _zit > ZIT_TIJD * 0.65 else "E = koekje geven (NIET DOEN!)") if _zit > 0.0 else "Straks: de tafel. Dan NIET drukken"
	if raak():
		return "E = %s!" % p.woord
	if p.cijfer >= 0.0 and p.soort != Proef.SLALOM:
		return "Goed zo!" if p.cijfer > 6.0 else "Oeps..."
	return "Slalom: E bij elke paal!" if p.soort == Proef.SLALOM else "%s... wacht op de ring" % p.naam


func doe() -> bool:
	match fase:
		Fase.NIETS:
			if not _bij_omroeper():
				return false
			_meld_aan()
		Fase.PARCOURS:
			_commando()
		Fase.KUNST:
			_kies()
	return true


func _meld_aan() -> void:
	var h := _spel.huisdier
	if _spel.politie.sterren() > 0:
		_spel.melding.emit("Omroeper Kees: \"Met zwaailichten erbij? Nee. Daar gaan de honden van zingen.\"")
	elif h.lijst.is_empty():
		_spel.melding.emit("Omroeper Kees: \"Waar is uw dier? Bij het asiel wacht er een op u!\" (het ♥ op de kaart)")
	elif h.mee == "" or h.dier == null:
		_spel.melding.emit("Omroeper Kees: \"Uw dier zit nog thuis!\" (T = telefoon, bladzijde Huisdier)")
	elif not _spel.betaal(PRIJS):
		_spel.melding.emit("Niet genoeg geld. %s kijkt teleurgesteld" % h.naam())
	else:
		klasse = volgende_klasse()
		uitgaan = 0.0
		cijfers.clear()
		getoond = 0
		_zet(Fase.NAAR_START)
		_spel.geluid.emit("dingdong", _spel.speler.pos, 0.7)
		_spel.melding.emit("Omroeper Kees: \"Applaus voor %s! En voor die persoon ernaast.\"" % h.naam())
		_spel.melding.emit("Ren met %s mee. Is hij bij de ring en wordt die groen? Druk dan op E" % h.naam())


func _zet(f: Fase) -> void:
	fase = f
	tijd = 0.0


# ---------------------------------------------------------------- elke tik (na Huisdier)

func tik(dt: float) -> void:
	var ver := _spel.speler_pos().distance_to(Hondenshow.MIDDEN)
	_tik_mensen(dt, ver)
	uitgaan = maxf(0.0, uitgaan - dt)
	if fase == Fase.NIETS:
		wip = move_toward(wip, -1.0, dt * 2.0)
		return
	var d := _spel.huisdier.dier
	if d == null or not _spel.te_voet or _spel.reist() or _spel.binnen.kamer or _spel.missies.actief or ver > WEG or _spel.politie.sterren() > 0 or _spel.zit_vast() or not _spel.dieren.lijst.has(d):
		_spel.melding.emit("Omroeper Kees: \"Ze zijn weg! Nou ja. Dan is de volgende aan de beurt.\"")
		_klaar()
		return
	tijd += dt
	match fase:
		Fase.NAAR_START:
			if _bij(Hondenshow.START_IN, 1.3):
				_zet(Fase.OPSTELLEN)
				_spel.huisdier.kunst = ""
				_spel.huisdier.graaft = 0.0
		Fase.OPSTELLEN:
			if _ren_naar(d, Hondenshow.op(0.0), 0.0, dt):
				_zet(Fase.AFTELLEN)
				_spel.geluid.emit("piep", d.pos, 0.6)
		Fase.AFTELLEN:
			_sta(d, Hondenshow.HOEK, dt)
			if floori(tijd) > floori(tijd - dt) and tijd < 2.9:
				_spel.geluid.emit("piep", d.pos, 0.6)
			if tijd >= 3.0:
				_start_parcours()
		Fase.PARCOURS:
			_tik_parcours(d, dt)
		Fase.NAAR_PODIUM:
			if _ren_naar(d, Hondenshow.PODIUM.get_center(), Hondenshow.PODIUM_HOOG, dt):
				_sta(d, Hondenshow.HOEK, dt)
				if _bij(Hondenshow.PODIUM_IN, 1.4):
					getoond_kunst.clear()
					keuze = 0
					_bezet = 0.0
					_zet(Fase.KUNST)
					_spel.melding.emit("Drie kunstjes! Druk op E als het goede woord in beeld is. Drie verschillende geeft meer")
		Fase.KUNST:
			_tik_kunst(d, dt)
		Fase.JURY:
			_sta(d, Hondenshow.HOEK, dt)
			_tik_jury()


## Rennen naar een plek (eigen meters). Waar: hij is er.
func _ren_naar(d: Dieren.Dier, p: Vector2, hoog: float, dt: float) -> bool:
	var doel := Hondenshow.plek(p)
	var naar := doel - d.pos
	d.kantel = move_toward(d.kantel, 0.0, dt * 4.0)
	d.rol = 0.0
	if naar.length() < 0.15:
		d.pos = doel
		_hoogte(d, hoog)
		return true
	d.snelheid = minf(6.5, naar.length() * 4.0 + 0.6)
	d.hoek = rotate_toward(d.hoek, naar.angle(), dt * 12.0)
	d.pos = d.pos.move_toward(doel, d.snelheid * dt)
	d.stap += d.snelheid * dt
	var bij := clampf(1.0 - naar.length() / 3.4, 0.0, 1.0)
	_hoogte(d, hoog * minf(1.0, bij * 4.0))
	return false


func _sta(d: Dieren.Dier, hoek: float, dt: float) -> void:
	d.snelheid = 0.0
	d.hoek = rotate_toward(d.hoek, hoek if fase == Fase.AFTELLEN or getoond_kunst.size() == 3 else Hondenshow.HOEK + PI, dt * 6.0)


func _hoogte(d: Dieren.Dier, h: float) -> void:
	d.hoogte = Hondenshow.VLOER + h
	d.grond = d.hoogte
	d.vz = 0.0


# ---------------------------------------------------------------- het parcours

func _start_parcours() -> void:
	s = 0.0
	v = 0.0
	nu = 0
	getoond_kunst.clear()
	wip = -1.0
	_bezet = 0.0
	_zit = 0.0
	_extra = 0
	_roep = klasse.roep
	_roep_t = 0.0
	_wacht_zei = 0.0
	_palen.assign(range(PALEN).map(func(_i): return false))
	proeven.clear()
	_proef(Proef.HORDE, 8.0, "Horde", "HOP", -2.2)
	_proef(Proef.HOEPEL, 13.6, "Hoepel", "SPRING", -2.2)
	_proef(Proef.WIP, Hondenshow.WIP_S, "Wip", "RUSTIG", 0.0)
	if klasse.kat:
		_proef(Proef.LEKKERS, 35.5, "Een hamburger", "NEE", -2.2)
	_proef(Proef.TUNNEL, 48.0, "Tunnel", "KOM", 0.0)
	_proef(Proef.TAFEL, Hondenshow.TAFEL_S, "Tafel", "BLIJF", 0.0)
	_proef(Proef.LEKKERS, 72.5, "Een worst", "NEE", -2.2)
	_proef(Proef.SLALOM, 82.0, "Slalom", "ZIG", 0.0)
	_proef(Proef.HOEPEL, 96.0, "Vuurhoepel", "SPRING", -2.2)
	_proef(Proef.HORDE, 101.5, "Hoge horde", "HOP", -2.2)
	_zet(Fase.PARCOURS)
	_spel.geluid.emit("fluit", _spel.speler.pos, 0.8)
	_spel.melding.emit("START! Ren mee!", true)


func _proef(soort: Proef, waar: float, naam: String, woord: String, ring_af: float) -> void:
	proeven.append({"soort": soort, "s": waar, "ring": waar + ring_af, "naam": naam, "woord": woord, "cijfer": -1.0})


func _te_ver() -> bool:
	return _spel.huisdier.dier.pos.distance_to(_spel.speler.pos) > BIJ


func _in_tunnel() -> bool:
	return s > Hondenshow.TUNNEL_S.x + 1.0


func _commando() -> void:
	var p := proef()
	if p.is_empty():
		return
	var h := _spel.huisdier
	match p.soort:
		Proef.TUNNEL:
			if _in_tunnel() and _roep > 0:
				_roep -= 1
				h._zeg(h.dier, ["KOM!", "HIER!", "BROKJES!", "KOM NOU!"][_roep % 4])
				_spel.geluid.emit("klik", _spel.speler.pos, 0.8)
		Proef.TAFEL:
			if _zit > 0.0 and p.cijfer < 0.0:
				p.cijfer = 2.0
				_zit = 0.0
				_oeps("%s pakt het koekje en gaat ervandoor. Je mocht NIET drukken!" % h.naam())
		Proef.SLALOM:
			if s < p.s - 2.0:
				return
			var i := _paal()
			if i < PALEN and absf(s - p.s - i * PAAL_AF) <= RAAK_PAAL:
				_palen[i] = true
				h._zeg(h.dier, "ZIG!" if i % 2 == 0 else "ZAG!")
				_spel.geluid.emit("klik", h.dier.pos, 0.8)
			else:
				_extra += 1
		_:
			var af := absf(s - p.ring)
			if p.cijfer >= 0.0 or s < p.ring - 4.5:
				return                             # nog veel te vroeg: dat telt niet
			p.cijfer = 10.0 if af <= PRECIES else 8.0 if af <= RAAK else 4.0
			h._zeg(h.dier, "PERFECT!" if p.cijfer > 9.0 else "Goed!" if p.cijfer > 7.0 else "Te vroeg!")
			_spel.geluid.emit("startpiep" if p.cijfer > 9.0 else "klik", h.dier.pos, 0.5)


func _oeps(wat: String) -> void:
	_spel.melding.emit(wat, true)
	_spel.geluid.emit("oef", _spel.speler.pos, 0.6)


func _tik_parcours(d: Dieren.Dier, dt: float) -> void:
	var tempo: float = klasse.tempo
	var wens := tempo
	var p := proef()
	_bezet = maxf(0.0, _bezet - dt)
	if _te_ver():
		wens = 0.0
		if _wacht_zei <= 0.0:
			_wacht_zei = 3.0
			_spel.huisdier._praat(d, 0.6)
	_wacht_zei -= dt
	if _bezet > 0.0:
		wens = 0.0
	if not p.is_empty():
		match p.soort:
			Proef.TUNNEL:
				if _in_tunnel() and _roep > 0:          # daarbinnen is het gezellig
					_roep_t += dt
					wens = 0.0 if s >= p.s else wens
				elif p.cijfer < 0.0 and _roep == 0:
					p.cijfer = clampf(11.0 - _roep_t * 5.0 / klasse.roep, 2.0, 10.0)
			Proef.TAFEL:
				if s >= p.s and p.cijfer < 0.0:
					wens = 0.0
					v = 0.0
					_zit = ZIT_TIJD if _zit <= 0.0 else _zit - dt
					if _zit <= 0.0:
						p.cijfer = 10.0
						_spel.huisdier._zeg(d, "Braaf!")
						_spel.geluid.emit("startpiep", d.pos, 0.5)
			Proef.SLALOM:
				if s > p.s - 1.5:
					wens *= 0.75
				if s > p.s + (PALEN - 1) * PAAL_AF + RAAK_PAAL and p.cijfer < 0.0:
					p.cijfer = clampf(_palen.count(true) * 10.0 / PALEN - _extra, 1.0, 10.0)
					if p.cijfer < 5.0:
						_oeps("%s loopt er gewoon langs. Die palen staan in de weg, vindt hij" % _spel.huisdier.naam())
			_:
				if p.cijfer < 0.0 and s > p.ring + RAAK:      # te laat
					p.cijfer = 1.0
					p["mis"] = true
					_oeps(FOUT[p.soort] % _spel.huisdier.naam() if "%s" in FOUT[p.soort] else FOUT[p.soort])
					match p.soort:
						Proef.HORDE:
							_spel.geluid.emit("klap", d.pos, 0.5)
						Proef.WIP:
							_spel.geluid.emit("boing", d.pos, 0.9)
						Proef.LEKKERS:
							_bezet = 2.2
							_spel.huisdier._zeg(d, "Hap! Slok!")
				if p.get("mis", false):
					wens *= 0.6
		if s > _eind(p) and p.cijfer >= 0.0:
			nu += 1
	v = move_toward(v, wens, dt * 14.0)
	s += v * dt
	if s > Hondenshow.WIP_S:
		wip = move_toward(wip, 1.0, dt * 5.0)
	_zet_op_baan(d, dt)
	if s >= Hondenshow.LENGTE - 1.5:
		_finish()


## Voorbij dit punt komt de volgende proef in beeld.
func _eind(p: Dictionary) -> float:
	match p.soort:
		Proef.TUNNEL:
			return Hondenshow.TUNNEL_S.y
		Proef.SLALOM:
			return p.s + (PALEN - 1) * PAAL_AF + 1.0
		Proef.WIP:
			return p.s + 2.6
	return p.s + 1.3


## Zijn plek, hoogte en houding volgen uit s en uit hoe de proeven gingen.
func _zet_op_baan(d: Dieren.Dier, dt: float) -> void:
	var hoog := 0.0
	var opzij := 0.0
	var kantel := 0.0
	for p in proeven:
		var af: float = s - p.s
		var mis: bool = p.get("mis", false)
		match p.soort:
			Proef.HORDE:
				if absf(af) < 1.1 and not mis:
					hoog = cos(af / 1.1 * PI * 0.5) * (1.15 if p.s > 50.0 else 0.8)
					kantel = -sin(af / 1.1 * PI * 0.5) * 0.5
			Proef.HOEPEL:
				if absf(af) < 1.1 and not mis:
					hoog = cos(af / 1.1 * PI * 0.5) * 0.85
					kantel = -sin(af / 1.1 * PI * 0.5) * 0.5
				elif mis and af > -1.1 and af < 1.3:
					opzij = sin((af + 1.1) / 2.4 * PI) * 1.5
			Proef.WIP:
				if absf(af) < 2.0 and not (mis and af > RAAK):
					hoog = plank(af)
					kantel = atan(-wip * 0.25)
				elif absf(af) < 2.6 and not mis:           # er netjes op en af
					hoog = plank(2.0 * signf(af)) * (2.6 - absf(af)) / 0.6
				elif mis and af < 4.2:
					var t := clampf((af - RAAK) / (4.2 - RAAK), 0.0, 1.0)
					hoog = sin(t * PI) * 2.0
					kantel = t * TAU
			Proef.TAFEL:
				if absf(af) < 1.5:
					hoog = 0.5 * smoothstep(1.5, 0.7, absf(af))
					if _zit > 0.0:
						kantel = 0.45 if d.soort != Dieren.Soort.PINGUIN else 0.0
			Proef.SLALOM:
				if af > -PAAL_AF * 0.5 and af < (PALEN - 0.5) * PAAL_AF:
					opzij = cos(af / PAAL_AF * PI) * 0.6
			Proef.LEKKERS:
				if mis and absf(af) < 1.1:
					opzij = cos(af / 1.1 * PI * 0.5) * 0.4
					kantel = -0.3 if _bezet > 0.0 else 0.0
	var hoek := Hondenshow.richting(s)
	var was := d.pos
	d.pos = Hondenshow.plek(Hondenshow.op(s) + Vector2.from_angle(hoek + PI * 0.5) * opzij)
	var vaart := (d.pos - was)
	d.hoek = rotate_toward(d.hoek, vaart.angle() if vaart.length() > 0.01 else hoek + Hondenshow.HOEK, dt * 14.0)
	d.snelheid = v
	d.stap += v * dt
	d.rol = 0.0
	d.kantel = kantel if absf(kantel) > 1.0 else move_toward(d.kantel if absf(d.kantel) < 1.0 else 0.0, kantel, dt * 7.0)
	_hoogte(d, hoog)


## Hoogte van de plank van de wip, `af` meter voorbij het midden.
func plank(af: float) -> float:
	return 0.55 - wip * af * 0.25


## Zo lang duurt een goede ronde (s).
func richttijd() -> float:
	return Hondenshow.LENGTE / klasse.tempo + 10.0 / klasse.tempo * 0.33 + ZIT_TIJD + klasse.roep * 0.25 + 0.8


func _finish() -> void:
	cijfers.clear()
	cijfers.append(snappedf(netjes(), 0.1))
	cijfers.append(snappedf(clampf(10.0 - maxf(0.0, tijd - richttijd()) * 0.45, 1.0, 10.0), 0.1))
	_spel.melding.emit("Finish in %s seconden! Nu naar het podium" % komma(tijd), true)
	_spel.geluid.emit("juich", _spel.speler.pos, 0.7)
	_zet(Fase.NAAR_PODIUM)


# ---------------------------------------------------------------- kunstjes

## Wat hij kan, van makkelijk naar moeilijk.
func kan() -> Array[String]:
	var uit: Array[String] = ["lief"]
	for k: Array in Huisdier.KUNSTJES:
		if _spel.huisdier.van(_spel.huisdier.mee).get("vriend", 0) >= k[0]:
			uit.append(k[1])
	return uit


func _tik_kunst(d: Dieren.Dier, dt: float) -> void:
	if _bezet > 0.0:
		_bezet -= dt
		if _bezet > 0.0:
			return
		if getoond_kunst.size() == 3:
			cijfers.append(snappedf(kunst_cijfer(), 0.1))
			getoond = 0
			_zet(Fase.JURY)
			_spel.geluid.emit("roffel", _spel.speler.pos, 0.7)
			return
		tijd = 0.0
	_sta(d, Hondenshow.HOEK, dt)
	keuze = floori(tijd / WISSEL) % kan().size()


func _kies() -> void:
	if _bezet > 0.0:
		return
	var wat := kan()[keuze]
	var h := _spel.huisdier
	h.dier.hoek = Hondenshow.HOEK + PI
	if wat in getoond_kunst:
		_spel.melding.emit("Oma Kef: \"Die hebben we al gezien, schat.\"")
	getoond_kunst.append(wat)
	if wat == "lief":
		_bezet = 2.0
		h._zeg(h.dier, "♥")
		_spel.melding.emit("%s kijkt heel lief. Meer niet. Maar wel HEEL lief" % h.naam())
	else:
		_bezet = h.toon_kunst(wat) + 0.6
	_spel.geluid.emit("juich", _spel.speler.pos, 0.35)


## Gemiddelde van drie kunstjes; hetzelfde nog een keer telt voor de helft. Drie verschillende: een punt erbij.
func kunst_cijfer() -> float:
	var som := 0.0
	var gehad := {}
	for k in getoond_kunst:
		som += PUNTEN[k] * (0.5 if gehad.has(k) else 1.0)
		gehad[k] = true
	return clampf(som / 3.0 + (1.0 if gehad.size() == 3 else 0.0), 1.0, 10.0)


# ---------------------------------------------------------------- de jury

func _tik_jury() -> void:
	if getoond < 3:
		if tijd >= (getoond + 1) * CIJFER_TIJD:
			var c := cijfers[getoond]
			var zegt: String = OORDEEL[getoond][0 if c < 5.5 else 1 if c < 8.5 else 2]
			if _mensen.size() > getoond + 1:
				_mensen[getoond + 1].zeg(zegt)
			_spel.melding.emit("%s: %s! \"%s\"" % [JURY[getoond], komma(c), zegt], true)
			getoond += 1
			_spel.geluid.emit("startpiep", _spel.speler.pos, 0.6)
			if getoond < 3:
				_spel.geluid.emit("roffel", _spel.speler.pos, 0.7)
	elif tijd >= CIJFER_TIJD * 3.0 + 2.5:
		_uitslag()


func _uitslag() -> void:
	var h := _spel.huisdier
	var totaal: float = cijfers[0] + cijfers[1] + cijfers[2]
	var naam := h.naam()
	stand = [[naam, totaal]]
	for i in TEGEN.size():
		stand.append([TEGEN[i][0], klasse.tegen[i]])
	stand.sort_custom(func(a, b): return a[1] > b[1])
	var n := stand.find(stand.filter(func(r): return r[0] == naam and r[1] == totaal)[0]) + 1
	var wat := klasse
	_klaar()
	beste = maxf(beste, totaal)
	_spel.missies.uitslag.emit(["GEWONNEN!", "TWEEDE!", "DERDE!", "LAATSTE!"][n - 1], "%s: %s punten   1e: %s met %s" % [naam, komma(totaal), stand[0][0], komma(stand[0][1])] if n > 1 \
			else "%s: %s punten   2e: %s met %s" % [naam, komma(totaal), stand[1][0], komma(stand[1][1])], n <= 3)
	var geld: int = [wat.prijs, wat.prijs / 2, wat.prijs / 4, 0][n - 1]
	if geld > 0:
		_spel.verdien(geld, ["Kees: \"De winnaar! Mag ik een pootje? Nee, niet van u.\"", "Kees: \"Tweede! %s is tevreden. U ook, hoop ik.\"" % naam, "Kees: \"Derde! Er is een zak brokjes. Voor het baasje.\""][n - 1])
	else:
		_spel.melding.emit("Kees: \"Laatste. Maar wel de liefste. Zeg ik tegen iedereen.\"")
	_spel.geluid.emit("juich", _spel.speler.pos, 1.0)
	h._vriend(3 if n == 1 else 1)
	if n > 1:
		_spel.melding.emit("Tip: aai %s vaak (E), dan leert hij betere kunstjes" % naam if cijfers[2] < 7.0 else "Tip: wacht tot de ring groen is, en ren goed mee")
		return
	uitgaan = 9.0
	record += 1
	_spel.geluid.emit("fanfare", _spel.speler.pos, 0.8)
	h.toon_kunst("dans")
	if wat == KLASSEN[mini(gewonnen, KLASSEN.size() - 1)] and gewonnen < KLASSEN.size():
		gewonnen += 1
		_spel.meubels.dozen.append(wat.beker)
		var bot: String = Meubels.LIJST[wat.beker].naam
		_spel.melding.emit("%s gewonnen! Hij zit in een doos bij de deur van je huis" % bot if _spel.bezit.huis_van(_spel.team.wie) else "%s gewonnen! Koop een huis (W op de kaart) om hem in te zetten" % bot)
		if gewonnen < KLASSEN.size():
			_spel.melding.emit("Volgende keer: de %s" % volgende_klasse().naam)


## Klaar of gestopt: je dier loopt weer gewoon met je mee.
func _klaar() -> void:
	if fase == Fase.NIETS:
		return
	var stuurde := stuurt()
	fase = Fase.NIETS
	tijd = 0.0
	var h := _spel.huisdier
	if stuurde and h.dier:
		h.kunst = ""
		h.dier.kantel = 0.0
		h.dier.rol = 0.0
		h.dier.snelheid = 0.0
		h.los()


# ---------------------------------------------------------------- mensen en de andere dieren

func _tik_mensen(dt: float, ver: float) -> void:
	var vg := _spel.voetgangers
	if _mensen.is_empty():
		if ver < minf(ZIET, vg.afstand) and [Hondenshow.TERREIN.position, Hondenshow.TERREIN.end, Vector2(21, -17), Vector2(-21, 17), Vector2.ZERO].all(func(p): return _spel.terrein.is_klaar(Hondenshow.plek(p))):
			_maak_mensen()
		return
	if ver > ZIET + 30.0 or not vg.mensen.has(_mensen[0]):
		for w in _mensen:
			w.weg_ermee = true
		_mensen.clear()
		for d in tegenstanders:
			_spel.dieren.lijst.erase(d)
		tegenstanders.clear()
		return
	for d in tegenstanders:
		if not _spel.dieren.lijst.has(d):          # Dieren is opnieuw begonnen
			_spel.dieren.lijst.append(d)
		if d.staat == Dieren.Staat.ROL:
			continue
		d.staat = Dieren.Staat.RUST
		d.kantel = 0.4                             # netjes zitten
	for w in _mensen:
		if w.staat == Voetganger.Staat.LOOPT:
			w.staat = Voetganger.Staat.WACHT
	_praat -= dt
	if _praat > 0.0 or fase == Fase.JURY:
		return
	_praat = 4.5
	var i: int = [0, 4, 5, 6][_rng.randi() % 4]
	var w := _mensen[i]
	if w.pos.distance_to(_spel.speler_pos()) < 13.0 and w.staat == Voetganger.Staat.WACHT:
		w.zeg(OMROEPER[_rng.randi() % OMROEPER.size()] if i == 0 else TEGEN[i - 4][4][_rng.randi() % 2])
	elif not tegenstanders.is_empty():
		var d: Dieren.Dier = tegenstanders[_rng.randi() % tegenstanders.size()]
		if d.pos.distance_to(_spel.speler_pos()) < 16.0:
			_spel.huisdier._zeg(d, (Dieren.GEGEVENS[d.soort].roep as Array).pick_random())


func _maak_mensen() -> void:
	_mens(Hondenshow.OMROEPER, PI, Hondenshow.ROOD, 1)
	for i in 3:
		_mens(Hondenshow.JURY[i], PI, [Hondenshow.PAARS, Hondenshow.BLAUW, Color(0.95, 0.6, 0.75)][i], [3, 0, 4][i])
	for i in 3:
		_mens(Hondenshow.BAASJES[i], -PI * 0.5, Voetganger.SHIRTS[i * 2 + 1], i)
		var d := Dieren.Dier.new()
		d.soort = TEGEN[i][1]
		d.maat = TEGEN[i][2]
		d.kleur = TEGEN[i][3]
		d.vast = true
		d.blok = true
		d.pos = Hondenshow.plek(Hondenshow.BAASJES[i] + Vector2(1.1, -0.3))
		d.hoogte = Hondenshow.VLOER
		d.grond = d.hoogte
		d.hoek = Hondenshow.HOEK - PI * 0.5
		tegenstanders.append(d)
		_spel.dieren.lijst.append(d)


func _mens(p: Vector2, hoek: float, shirt: Color, haar: int) -> void:
	var w := Voetganger.new(_rng)
	w.pos = Hondenshow.plek(p)
	w.hoogte = Hondenshow.VLOER
	w.grond = w.hoogte
	w.hoek = hoek + Hondenshow.HOEK
	w.shirt = shirt
	w.haar_nr = haar
	w.haar = Voetganger.HAREN[haar]
	w.heeft_paraplu = false
	w.staat = Voetganger.Staat.WACHT
	_spel.voetgangers.op_weg_bij(w, _spel.verkeer.banen.dichtstbij(w.pos, Vector2.ZERO).weg)
	_spel.voetgangers.mensen.push_front(w)
	_mensen.append(w)
