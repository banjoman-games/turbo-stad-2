class_name Voetganger
extends Poppetje
## Iemand die over de stoep loopt. Het gedrag zit in Voetgangers; hier staan de gegevens en het uiterlijk.

enum Staat {LOOPT, VLUCHT, LIGT, BOOS, WACHT, INSTAP, AGENT, WERK, BOER, HULP, BOEF, BRAND, GEBETEN, AAIT}

const HUIDEN: Array[Color] = [Color(0.96, 0.8, 0.68), Color(0.9, 0.7, 0.55), Color(0.78, 0.57, 0.4), Color(0.58, 0.39, 0.26), Color(0.4, 0.26, 0.18)]
const HAREN: Array[Color] = [Color(0.12, 0.09, 0.07), Color(0.35, 0.2, 0.1), Color(0.85, 0.68, 0.32), Color(0.65, 0.28, 0.12),
	Color(0.7, 0.7, 0.7), Color(0.95, 0.35, 0.65), Color(0.2, 0.65, 0.6)]
const BROEKEN: Array[Color] = [Color(0.18, 0.27, 0.5), Color(0.14, 0.14, 0.17), Color(0.5, 0.42, 0.3), Color(0.35, 0.37, 0.4), Color(0.45, 0.16, 0.2), Color(0.25, 0.38, 0.25)]
const SHIRTS: Array[Color] = [Color(0.85, 0.2, 0.2), Color(0.2, 0.45, 0.8), Color(0.95, 0.95, 0.92), Color(0.2, 0.6, 0.35),
	Color(0.95, 0.6, 0.15), Color(0.55, 0.3, 0.65), Color(0.2, 0.2, 0.25), Color(0.95, 0.75, 0.8)]

var heeft_paraplu := false
var paraplu_op := false
var paraplu_kleur := Color.RED
var omweg := 0.0                   ## agent: zo lang loopt hij nog opzij, om iets heen
var omweg_kant := 1.0
var ijkpunt := Vector2.INF         ## agent: waar hij een halve seconde geleden was
var staat := Staat.LOOPT
var tijd := 0.0                 ## hoe lang deze staat nog duurt
var weg := 0                    ## nummer van de weg waar je langs loopt
var punt := 0                   ## het volgende punt van die weg
var richting := 1               ## 1 = met de weg-punten mee, -1 = terug
var kant := 1.0                 ## aan welke kant van de weg
var vlucht := Vector2.ZERO      ## springt deze kant op
var worp := Vector2.ZERO        ## door de lucht na een aanrijding (m/s)
var oplettend := 1.0            ## zoveel seconden van tevoren ziet hij een auto aankomen
var roep := ""                  ## tekstballonnetje
var roep_tijd := 0.0
var maat := 1.0
var grond := 0.0                ## hoogte van de grond bij de laatste controle
var halte: Buslijn.Halte        ## wacht hier op de bus
var klim := 0.0                 ## zo lang klimt hij al tegen een hek op (s)
var erf: Erven.Erf              ## alleen boeren: hier werkt hij
var boos := 0.0                 ## boer: zo lang jaagt hij nog (s)
var prik := 0.0                 ## boer: wanneer hij weer kan prikken
var prikken := 0
var steek := 0.0                ## > 0: de hooivork schiet naar voren (voor de weergaven)
var licht := -1                 ## wacht bij het stoplicht van dit kruispunt (-1 = nee)
var helm := false               ## brandweerman
var plat := false               ## onder een container geweest: zo plat als een pannenkoek, tot hij weer opstaat
var vonk := 0                   ## zoveel keer is het vuur al overgesprongen
var geblakerd := false          ## zijn kleren zijn zwart van het roet
var weg_ermee := false          ## ingestapt: mag verdwijnen
var vast := 0.0                 ## hoe lang hij al niet vooruitkomt
var huid_nr: int
var haar_nr: int
var broek_nr: int


func _init(rng: RandomNumberGenerator) -> void:
	naam = "Voetganger"
	huid_nr = rng.randi() % HUIDEN.size()
	haar_nr = rng.randi() % HAREN.size()
	broek_nr = rng.randi() % BROEKEN.size()
	huid = HUIDEN[huid_nr]
	haar = HAREN[haar_nr]
	broek = BROEKEN[broek_nr]
	shirt = SHIRTS[rng.randi() % SHIRTS.size()]
	maat = rng.randf_range(0.9, 1.08)
	loop_snelheid = rng.randf_range(1.1, 1.7)
	ren_snelheid = 5.5
	oplettend = rng.randf_range(0.45, 1.2)
	heeft_paraplu = rng.randf() < 0.65
	paraplu_kleur = SHIRTS[rng.randi() % SHIRTS.size()]


## Van de brand in zijn broek worden zijn kleren zwart.
func blaker() -> void:
	geblakerd = true
	shirt = shirt.darkened(0.82)
	broek_nr = 1
	broek = BROEKEN[1]


func zeg(tekst: String) -> void:
	roep = tekst
	roep_tijd = 2.2
