class_name Geluid
extends Node
## Al het geluid: motor, gierende banden, sirenes, botsingen, regen, vogels, voetstappen en de radio.
## Leest net als de weergaven alleen uit Spel. Losse geluiden komen binnen via het signaal `Spel.geluid`.
## De bestanden staan in res://assets/geluid (gemaakt met gereedschap/maak_geluiden.py).

const MAP := "res://assets/geluid/%s.ogg"
const HOORBAAR := 70.0              ## verder weg hoor je niets meer (m)
const ZENDERS := ["Radio uit", "Radio Platzak", "Turbo FM", "Kneus Klassiek", "Boer Bas FM"]
const VERSNELLINGEN := [0.0, 8.0, 16.0, 26.0, 38.0, 70.0]   ## m/s
const LUSSEN := ["motor", "gier", "sirene", "regen", "vogels", "krekels", "trein", "heli", "rommel", "straal", "kermis", "water", "ratel", "baan", "orgel", "gitaar", "ski", "optocht", "tjoek", "roof", "ontsnapt"]
const TEGELIJK := 6                 ## zoveel losse geluiden door elkaar

signal zender_gekozen(naam: String)

var spel: Spel
var _lus := {}                      ## naam -> AudioStreamPlayer
var _los: Array[AudioStreamPlayer] = []
var _volgende := 0
var _streams := {}
var _radio := AudioStreamPlayer.new()
var _speelt := -1                   ## welke zender er nu echt klinkt (-1 = geen)
var _toon := 0.6
var _stap := 0


func start(s: Spel) -> void:
	spel = s
	for naam: String in LUSSEN:
		var p := AudioStreamPlayer.new()
		p.name = naam.capitalize()
		p.stream = _laad(naam, true)
		p.bus = &"Effecten"
		p.volume_db = -80.0
		add_child(p)
		_lus[naam] = p
	for i in TEGELIJK:
		var p := AudioStreamPlayer.new()
		p.bus = &"Effecten"
		add_child(p)
		_los.append(p)
	_radio.name = "Radio"
	_radio.bus = &"Radio"
	add_child(_radio)
	spel.geluid.connect(_speel_los)


func _laad(naam: String, lus := false) -> AudioStream:
	if not _streams.has(naam):
		var st: AudioStreamOggVorbis = load(MAP % naam)
		st.loop = lus
		_streams[naam] = st
	return _streams[naam]


func volgende_zender() -> void:
	Instellingen.zet_zender((Instellingen.zender + 1) % ZENDERS.size())
	zender_gekozen.emit(ZENDERS[Instellingen.zender])


## Hoe hard hoor je iets op plek p? 1 = vlakbij, 0 = te ver weg.
func _hard(p: Vector2) -> float:
	return pow(clampf(1.0 - p.distance_to(spel.speler_pos()) / HOORBAAR, 0.0, 1.0), 2.0)


func _speel_los(naam: String, plek: Vector2, sterkte: float) -> void:
	var v := _hard(plek) * clampf(sterkte, 0.0, 1.0)
	if v < 0.01 or not spel.bediening:
		return
	var p := _los[_volgende]
	_volgende = (_volgende + 1) % TEGELIJK
	p.stream = _laad(naam)
	p.volume_db = linear_to_db(v)
	p.pitch_scale = randf_range(0.92, 1.08) if naam != "gepakt" else 1.0
	p.play()


## Zet een lus op dit volume (0..1), vloeiend. Stille lussen staan echt uit, dat scheelt rekenwerk.
func _zet(naam: String, doel: float, dt: float, toon := 1.0) -> void:
	var p: AudioStreamPlayer = _lus[naam]
	var nu := db_to_linear(p.volume_db) if p.playing else 0.0
	nu = move_toward(nu, doel, dt * 3.0)
	if nu < 0.004:
		if p.playing:
			p.stop()
		return
	p.volume_db = linear_to_db(nu)
	p.pitch_scale = toon
	if not p.playing:
		p.play()


func _process(dt: float) -> void:
	if spel == null:
		return
	var a := spel.bus.auto if spel.bus else spel.meerit if spel.meerit else spel.auto      # in de bus hoor je de motor van de bus
	var speel := spel.bediening and spel.gepakt_tijd <= 0.0
	var rijdt := speel and (not spel.te_voet or spel.bus != null or spel.meerit != null)
	var v := absf(a.snelheid)

	# Motor: de toon loopt per versnelling op en zakt bij het schakelen weer terug.
	var nr := 1
	while nr < VERSNELLINGEN.size() - 1 and v > VERSNELLINGEN[nr]:
		nr += 1
	var deel := clampf(inverse_lerp(VERSNELLINGEN[nr - 1], VERSNELLINGEN[nr], v), 0.0, 1.0)
	var toon := (0.6 + 0.75 * v / 8.0 if nr == 1 else 0.95 + 0.5 * deel) + nr * 0.05
	if a.vliegt:                                 # een vliegtuig schakelt niet
		toon = 0.8 + v * 0.012 + (0.2 if a.in_lucht else 0.0)
	elif a.vaart:
		toon = 0.7 + v * 0.02
	elif a.in_lucht:
		toon += 0.35
	elif a.tweewieler:
		toon += 0.45                             # scootertje
	if a.turbo_actief:
		toon *= 1.15
	toon *= lerpf(1.1, 0.7, clampf((a.massa - 0.8) / 3.0, 0.0, 1.0))     # een bus bromt lager
	_toon = lerpf(_toon, toon, minf(1.0, dt * 9.0))
	_zet("motor", (0.2 + 0.14 * clampf(v / 25.0, 0.0, 1.0) + (0.08 if a.turbo_actief else 0.0)) if rijdt and a.soort != Auto.Soort.FIETS and a.soort != Auto.Soort.HOBBELSLAK else 0.0, dt, _toon)

	var glijdt := absf(a.zijslip) - 2.2
	_zet("gier", clampf(glijdt * 0.12, 0.0, 0.35) * (1.0 - spel.klimaat.sneeuw_dek) if rijdt and a.op_weg and not a.in_lucht else 0.0, dt, 0.9 + minf(v, 40.0) * 0.006)

	var sirene := 0.0
	for w in spel.politie.wagens:
		sirene = maxf(sirene, _hard(w.auto.pos))
	var hoog := 1.0                                # de brandweer klinkt lager, de ambulance hoger
	for x in spel.hulp.sirenes():
		if _hard(x.pos) > sirene:
			sirene = _hard(x.pos)
			hoog = {Auto.Soort.AMBULANCE: 1.18, Auto.Soort.BRANDWEER: 0.8}.get(x.soort, 1.0)
	var aan_dek := spel.spookschip.aan_dek()
	_zet("orgel", 0.3 if speel and spel.spook.bezig else 0.18 if speel and aan_dek else 0.0, dt, 0.8 if aan_dek else 1.0)       # in het spookhuis en op het spookschip
	speel = speel and spel.binnen.kamer == null and not spel.spook.bezig
	_zet("sirene", sirene * 0.35 if speel else 0.0, dt, hoog)

	# Rotor van de politieheli, of van je eigen heli.
	var rotor := 0.0
	if spel.politie.heli:
		rotor = _hard(spel.politie.heli.auto.pos) * 0.5
	if rijdt and a.soort == Auto.Soort.HELI:
		rotor = maxf(rotor, 0.25)
	var vulkaan := clampf(1.0 - spel.speler_pos().distance_to(Eilanden.HOED) / 700.0, 0.0, 1.0)
	_zet("rommel", spel.kraak.uitbarsting * vulkaan if speel else 0.0, dt)
	_zet("heli", rotor if speel else 0.0, dt)

	# Straalmotoren: van jezelf, of van wat er overvliegt.
	var straal := 0.0
	var boven := spel.lucht.dichtste()
	if boven and boven.soort == Auto.Soort.PASSAGIER:
		straal = pow(clampf(1.0 - Vector2(boven.pos.distance_to(spel.speler_pos()), boven.hoogte * 0.6).length() / 260.0, 0.0, 1.0), 2.0) * 0.6
	if rijdt and a.soort == Auto.Soort.PASSAGIER:
		straal = maxf(straal, 0.16 + 0.16 * clampf(v / 60.0, 0.0, 1.0))
	_zet("straal", straal if speel else 0.0, dt, 0.8 + (minf(v, 80.0) * 0.005 if rijdt else 0.2))

	var trein := 0.0
	for t in spel.spoor.treinen:
		trein = maxf(trein, _hard(t.lagen[1].pos) * clampf(t.v / 12.0, 0.0, 1.0))
	_zet("trein", trein * (0.22 if spel.trein else 0.35) if speel else 0.0, dt)

	var k_ski := spel.skien
	if spel.slee.rit != Slee.Rit.NIETS:
		_zet("ski", clampf(spel.slee.snelheid() / 16.0, 0.0, 1.0) * 0.4 if speel else 0.0, dt, 0.7 + spel.slee.snelheid() * 0.02)
	else:
		_zet("ski", clampf(k_ski.v / 20.0, 0.0, 1.0) * (0.1 if k_ski.in_lucht else 0.45) if speel and k_ski.racet() and k_ski.rit != Skien.Rit.AF else 0.0, dt, 0.8 + k_ski.v * 0.02)
	_zet("gitaar", _hard(Camping.plek(Camping.VUUR)) * 0.35 if speel else 0.0, dt)      # bij het kampvuur
	_zet("kermis", _hard(Kermis.MIDDEN) * 0.4 if speel else 0.0, dt)       # het draaiorgel

	# De achtbaan: tik-tik-tik omhoog, en daarna geraas.
	var ab := spel.achtrit
	var abt := ab.wagen(1).origin
	var abh := (0.8 if ab.mee else _hard(Vector2(abt.x, abt.z))) if speel and ab.rijdt else 0.0
	var omhoog := ab.s > 24.0 and ab.s < Achtbaan.top_s
	var tr := spel.treintje                       # tjoeke-tjoeke: sneller als hij harder rijdt
	var tv := absf(tr.loc.snelheid)
	_zet("tjoek", _hard(tr.loc.pos) * 0.4 * clampf(tv / 3.0, 0.0, 1.0) if speel else 0.0, dt, 0.6 + tv * 0.045)
	_zet("ontsnapt", 0.26 if speel and spel.ontsnapping.fase == Ontsnapping.Fase.ZOEK else 0.0, dt, 1.15 if spel.ontsnapping.nog() < 60.0 else 1.0)
	var roof := spel.treinroof.fase
	_zet("roof", 0.3 if speel and (roof == Treinroof.Fase.DAK or roof == Treinroof.Fase.KIST) else 0.0, dt, 1.12 if roof == Treinroof.Fase.KIST else 1.0)
	var stoet := spel.optocht                     # de vals spelende fanfare; stokt er iets, dan zakt hij in
	_zet("optocht", _hard(stoet.op(stoet.waar("fanfare"))) * (0.45 if stoet.pech != "fanfare" else 0.0) if speel and stoet.te_zien() else 0.0, dt, 0.92 if stoet.pech != "" else 1.0)
	_zet("ratel", abh * 0.35 if omhoog else 0.0, dt)
	_zet("baan", 0.0 if omhoog else abh * clampf(ab.v / 38.0, 0.0, 1.0) * 0.8, dt, 0.7 + ab.v * 0.016)

	var bad := _hard(Zwembad.MIDDEN) * 0.12                                # het zwembad, en geraas in de glijbaan
	if spel.zwempret.rit == Zwempret.Rit.GLIJ:
		bad = 0.2 + spel.zwempret.v * 0.03
	_zet("water", bad if speel else 0.0, dt, 0.9 + (spel.zwempret.v * 0.03 if spel.zwempret.rit == Zwempret.Rit.GLIJ else 0.0))

	# Sfeer: regen, overdag vogels en 's nachts krekels, vooral buiten de stad.
	var k := spel.klimaat
	var buiten := clampf((spel.speler_pos().distance_to(Terrein.STAD_MIDDEN) - 120.0) / 150.0, 0.15, 1.0)
	buiten = minf(buiten, clampf((spel.speler_pos().distance_to(Terrein.HAVENSTAD) - 120.0) / 150.0, 0.15, 1.0))
	var rustig := (1.0 - k.regen) * (1.0 - k.sneeuw_dek) * buiten
	if spel.binnen.kamer or spel.spook.bezig:    # binnen hoor je buiten maar zachtjes
		rustig = 0.0
	_zet("regen", k.regen * (0.1 if spel.binnen.kamer or spel.spook.bezig else 0.3), dt)
	_zet("vogels", (1.0 - k.nacht()) * rustig * 0.3, dt)
	_zet("krekels", k.nacht() * rustig * 0.22, dt)

	# Voetstappen: elke halve looppas een tik.
	var stap := floori((spel.binnen.loper if spel.binnen.kamer else spel.speler).stap * Poppetje3D.PAS / PI)
	if stap != _stap:
		_stap = stap
		if spel.te_voet and not spel.speler.in_lucht:
			var nat := not spel.binnen.kamer and spel.speler.hoogte < spel.speler.peil - 0.15
			_speel_los("plons" if nat else "stap", spel.speler.pos, 0.14 if nat else 0.3)
	_werk_radio_bij()


## De radio speelt in de auto. In het startmenu hoor je altijd Radio Platzak.
func _werk_radio_bij() -> void:
	var wens := Instellingen.zender if spel.bediening else 1
	if wens == 0 or (spel.bediening and (spel.te_voet or spel.auto.soort == Auto.Soort.FIETS or spel.gepakt_tijd > 0.0)):
		wens = -1
	if wens == _speelt:
		return
	_speelt = wens
	if wens < 0:
		_radio.stop()
		return
	_radio.stream = _laad("zender_%d" % wens, true)
	# Een echte zender gaat door als jij niet luistert: begin waar hij nu zou zijn.
	_radio.play(fmod(Time.get_ticks_msec() / 1000.0 + wens * 17.0, _radio.stream.get_length()) if spel.bediening else 0.0)


## Bij het afsluiten alles stilzetten, anders houdt Godot de geluiden vast.
func _exit_tree() -> void:
	for p in _los + _lus.values() + [_radio]:
		p.stop()
		p.stream = null
	_streams.clear()
	OS.delay_msec(80)               # de geluidsthread nog één beurt geven om los te laten
