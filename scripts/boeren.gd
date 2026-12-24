class_name Boeren
extends RefCounted
## De boeren en boerinnen op de erven (zie Erven). Het zijn gewone `Voetganger`s in Voetgangers.mensen, met een `erf`:
## WERK = van klusje naar klusje lopen, BOER = woedend achter je aan met de hooivork. Dat gebeurt als een boer
## ziet dat je een koe of schaap omver rijdt, of als je hem zelf raakt.

const ZIET := 55.0                   ## zo ver kijkt een boer
const BOOS := 40.0                   ## zo lang blijft hij boos (s)
const PRIKKEN := 3                   ## daarna is hij tevreden
const PIJN := 12.0
const KOEIEN := 3
const PRAAT := ["Moin!", "Mooi weertje voor de bieten.", "Heb jij mijn klomp gezien?", "Pas op, vers gemest!", "De koe heet Klaartje.", "Vroeg op, hè? Ik ook. Altijd."]
const WOEST := ["MIJN KOE!", "Dat zag ik!", "Kom jij eens hier!", "Blijf van mijn beesten af!", "Ik krijg je wel, stadse piloot!"]
const KLAAR := ["En wegblijven!", "Zo. En nu sorry zeggen tegen de koe.", "Pfoe, mijn rug...", "Volgende keer REMMEN!"]

var actief: Array[Voetganger] = []  ## voor de weergaven: hoed en hooivork
var _koeien := {}                   ## Erf -> Array[Dieren.Dier]
var _van := {}                      ## Erf -> Array[Voetganger]
var _spel: Spel
var _rng := RandomNumberGenerator.new()
var _teller := 0


func _init(spel: Spel) -> void:
	_spel = spel
	_rng.seed = 36
	spel.dieren.omgereden.connect(_dier_geraakt)


func tik(dt: float) -> void:
	_teller += 1
	if _teller % 20 == 1:
		_kijk_erven()
	for i in range(actief.size() - 1, -1, -1):
		if not _spel.voetgangers.mensen.has(actief[i]):
			actief.remove_at(i)
	for v in actief:
		v.steek = maxf(0.0, v.steek - dt)
		v.prik -= dt


## Kom je bij een erf in de buurt, dan staan de boer, de boerin en hun koeien klaar.
func _kijk_erven() -> void:
	var p := _spel.speler_pos()
	for e in _spel.gebouwen.erven.lijst:
		if e.midden.distance_to(p) > _spel.voetgangers.afstand:
			continue
		if not _spel.terrein.is_klaar(e.midden) or not _spel.terrein.is_klaar(e.wei.pos):
			continue
		var mensen: Array = _van.get(e, []).filter(func(v): return _spel.voetgangers.mensen.has(v))
		while mensen.size() < 2:
			mensen.append(_nieuw(e, mensen.size()))
		_van[e] = mensen
		var koeien: Array = _koeien.get(e, []).filter(func(d): return _spel.dieren.lijst.has(d))
		while koeien.size() < KOEIEN:
			var d := _spel.dieren.maak(Dieren.Soort.KOE, e.wei.plek(Vector2(_rng.randf_range(-9, 9), _rng.randf_range(-6, 6))))
			_spel.dieren.lijst.append(d)
			koeien.append(d)
		_koeien[e] = koeien


func _nieuw(e: Erven.Erf, nr: int) -> Voetganger:
	var v := Voetganger.new(_rng)
	v.erf = e
	v.naam = "Boer" if nr == 0 else "Boerin"
	v.shirt = Color(0.75, 0.2, 0.18) if nr == 0 else Color(0.35, 0.55, 0.8)
	v.broek_nr = 0
	v.broek = Voetganger.BROEKEN[0]
	v.heeft_paraplu = false
	v.maat = 1.05 if nr == 0 else 0.98
	v.loop_snelheid = 1.3
	v.ren_snelheid = 6.0                       # jij rent 6,5: het scheelt maar weinig!
	v.staat = Voetganger.Staat.WERK
	v.pos = e.punten[(nr * 3 + _rng.randi() % 3) % e.punten.size()]
	v.pos += _spel._duw_speler(v.pos, _spel.terrein.hoogte(v.pos))
	v.hoogte = _spel.terrein.hoogte(v.pos)
	v.grond = v.hoogte
	v.vlucht = v.pos
	v.tijd = _rng.randf_range(1.0, 5.0)
	v.hoek = _rng.randf_range(-PI, PI)
	_spel.voetgangers.mensen.push_front(v)
	actief.append(v)
	return v


# ---------------------------------------------------------------- aangeroepen door Voetgangers

## Rustig aan het werk: naar een klusje lopen (`vlucht` = de plek), even bezig zijn, en weer verder.
func werk(v: Voetganger, dt: float) -> void:
	var naar := v.vlucht - v.pos
	if naar.length() < 0.7:
		v.tik_richting(dt, Vector2.ZERO, false)
		if v.roep == "" and v.pos.distance_to(_spel.speler_pos()) < 6.0 and _rng.randf() < dt * 0.3:
			v.zeg(PRAAT[_rng.randi() % PRAAT.size()])
		if v.tijd <= 0.0:
			v.vlucht = v.erf.punten[_rng.randi() % v.erf.punten.size()]
			v.tijd = 30.0
			v.ijkpunt = v.pos
		return
	v.tik_richting(dt, naar.normalized(), false)
	_spel.voetgangers._klim(v, naar.normalized(), dt)
	if v.tijd <= 0.0:                          # daar kom ik niet: iets anders doen
		v.vlucht = v.erf.punten[_rng.randi() % v.erf.punten.size()]
		v.tijd = 30.0
	elif naar.length() < 0.9 or v.vast > 1.0:
		v.vast = 0.0
		v.vlucht = v.pos
		v.tijd = _rng.randf_range(3.0, 9.0)


## Woedend. Geeft de kant op waar hij heen rent.
func jaag(v: Voetganger, dt: float) -> Vector2:
	var s := _spel
	var naar := s.speler_pos() - v.pos
	v.boos -= dt
	var h := s.speler.hoogte if s.te_voet else s.auto.hoogte
	if v.boos <= 0.0 or naar.length() > 80.0 or s.reist() or s.speler.zwemt or s.gevangenis.zit:
		bedaar(v)
		return Vector2.ZERO
	var ver := naar.length() if s.te_voet else Spel._van_auto_af(s.auto, v.pos).length()
	if ver < 1.5 and absf(h - v.hoogte) < 1.6:
		v.hoek = rotate_toward(v.hoek, naar.angle(), 10.0 * dt)
		if v.prik <= 0.0 and s.mag_sturen():
			_prik(v, naar)
		return Vector2.ZERO
	return naar


func _prik(v: Voetganger, naar: Vector2) -> void:
	v.prik = 1.4
	v.steek = 0.35
	v.prikken += 1
	var s := _spel
	if s.te_voet or s.auto.open:
		s.gezond.pijn(PIJN)
		s.melding.emit(["AU! Precies in je broek!", "AUW! Dat was je linkerbil!", "PRIK! Je hebt nu een broek met luchtgaatjes"][_rng.randi() % 3])
		if s.te_voet and not s.speler.in_lucht:         # een sprongetje van schrik
			s.speler.hoek = naar.angle()
			s.speler.snelheid = 5.0
			s.speler.vz = 3.0
			s.speler.in_lucht = true
			s.speler.hoogte += 0.05
	else:
		s.auto.deuk(4.0)
		s.geluid.emit("klap", v.pos, 0.4)
		s.melding.emit("KRAS! De boer prikt in je %s. Rijden!" % s.auto.naam())
	var samen := actief.filter(func(b): return b.erf == v.erf and b.staat == Voetganger.Staat.BOER)
	if samen.reduce(func(som, b): return som + b.prikken, 0) >= PRIKKEN:      # met z'n tweeën prikken ze niet dubbel
		for b: Voetganger in samen:
			bedaar(b)


func bedaar(v: Voetganger) -> void:
	v.staat = Voetganger.Staat.WERK
	v.boos = 0.0
	v.prikken = 0
	v.vlucht = v.erf.punten[0]
	v.tijd = 60.0
	v.zeg(KLAAR[_rng.randi() % KLAAR.size()])


func maak_boos(v: Voetganger) -> void:
	v.staat = Voetganger.Staat.BOER
	v.boos = BOOS
	v.prikken = 0
	v.prik = 0.5
	v.omweg = 0.0
	v.zeg(WOEST[_rng.randi() % WOEST.size()])


func _dier_geraakt(d: Dieren.Dier) -> void:
	if not d.soort in [Dieren.Soort.KOE, Dieren.Soort.SCHAAP]:
		return
	var boos := 0
	for v in actief:
		if v.staat in [Voetganger.Staat.WERK, Voetganger.Staat.BOER] and v.pos.distance_to(d.pos) < ZIET and _spel.politie.vrij_zicht(v.pos, d.pos):
			if v.staat == Voetganger.Staat.WERK:
				boos += 1
			maak_boos(v)
	if boos > 0:
		_spel.melding.emit("De boer zag dat! Hij komt achter je aan met zijn hooivork!")
