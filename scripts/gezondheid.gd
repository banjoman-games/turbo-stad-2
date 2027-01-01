class_name Gezondheid
extends RefCounted
## Het leven van de speler (0..100): vallen, harde klappen en aangereden worden doen pijn.
## Na een tijdje rust komt het vanzelf terug. Op = knock-out: je wordt wakker in het ziekenhuis.

signal knock_out

const MAX := 100.0
const RUST := 6.0                   ## zo lang na de laatste klap begin je op te knappen (s)
const HERSTEL := 2.0                ## leven per seconde
const VEILIGE_VAL := 9.0            ## zachter neerkomen dan dit doet geen pijn (m/s, ongeveer 3 meter)
const VAL_PIJN := 6.0               ## leven per m/s daarboven

var leven := MAX
var schrik := 0.0                   ## 1 direct na een klap, zakt naar 0 (rode flits in beeld)
var ziekenhuis: Gebouwen.Gebouw
var ziekenhuis_pos := Vector2.ZERO
var _rust := 0.0
var _veilig := 0.0                  ## na een aanrijding even niet nog een keer
var _spel: Spel


func _init(spel: Spel) -> void:
	_spel = spel
	ziekenhuis = spel.winkels._gebouw_bij(Vector2(560, 880), [Gebouwen.Soort.FLAT])
	ziekenhuis.kleur = Color(0.93, 0.95, 0.96)
	ziekenhuis_pos = spel.voordeur(ziekenhuis)
	for a in spel.wagenpark.rond(ziekenhuis_pos, 4.0):
		spel.wagenpark.verwijder(a)


func pijn(hoeveel: float) -> void:
	if hoeveel <= 0.0 or not _spel.botsen or not _spel.mag_sturen() or _spel.hondenles.bezig():      # dieren raken nooit gewond
		return
	leven = maxf(0.0, leven - hoeveel)
	_rust = 0.0
	schrik = 1.0
	if hoeveel > 4.0:
		_spel.geluid.emit("oef", _spel.speler_pos(), 0.8)
	if leven <= 0.0:
		knock_out.emit()


## Neergekomen met v m/s (te voet).
func val(v: float) -> void:
	pijn((v - VEILIGE_VAL) * VAL_PIJN)


func beter() -> void:
	leven = MAX
	schrik = 0.0


## Binnen kan je niets gebeuren: alleen opknappen.
func rust(dt: float) -> void:
	schrik = maxf(0.0, schrik - dt * 2.0)
	leven = minf(MAX, leven + HERSTEL * dt)


func tik(dt: float) -> void:
	schrik = maxf(0.0, schrik - dt * 2.0)
	_veilig -= dt
	_rust += dt
	if _rust > RUST:
		leven = minf(MAX, leven + HERSTEL * dt)
	if _spel.te_voet and not _spel.reist() and _veilig <= 0.0:
		_kijk_auto()


## Rijdt er iets tegen de speler aan?
func _kijk_auto() -> void:
	var s := _spel.speler
	for a in _spel.wagenpark.rond(s.pos, 6.5):
		if is_nan(a.hoogte) or absf(a.hoogte - s.hoogte) > 1.5:
			continue
		var v := a.vooruit() * a.snelheid + a.glij
		var weg := Spel._van_auto_af(a, s.pos)
		if v.length() < 4.0 or weg.length() > Poppetje.STRAAL + 0.25 or v.dot(s.pos - a.pos) <= 0.0:
			continue
		_veilig = 1.2
		s.vz = minf(2.0 + v.length() * 0.12, 5.0)      # hop, omver
		s.in_lucht = true
		pijn(v.length() * 1.8)
		return
