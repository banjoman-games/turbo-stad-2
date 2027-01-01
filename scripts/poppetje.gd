class_name Poppetje
extends RefCounted
## Een poppetje dat loopt of rent. Alles in meters en seconden; assen en hoeken net als bij Auto.
## Botsen, grond en zwaartekracht regelt Spel; dit script gaat alleen over het lopen zelf.

const STRAAL := 0.35            ## voor botsingen
const LENGTE := 1.8

var naam := "Turbo Tim"
var pos := Vector2.ZERO
var hoogte := 0.0
var vz := 0.0
var in_lucht := false
var springt := false            ## zelf gesprongen: dan kun je in de lucht nog sturen
var zit := false                ## zit op een stoel (restaurant van Shitea)
var slaapt := false             ## ligt op zijn rug in bed (Dienst)
var rolt := false               ## uit een rijdende auto gesprongen: koprollen over de straat (Spel._tik_rol)
var rol_v := Vector2.ZERO       ## zo hard en die kant op (m/s)
var rol_hoek := 0.0             ## 0 .. TAU = een hele koprol
var geboeid := false            ## handboeien om: armen op zijn rug (Arrestatie)
var in_stoel := false           ## hangt in de Show Time: dan geldt `stoel` (3D) in plaats van pos en hoek
var stoel := Transform3D()
var stuurt := false             ## zit achter het stuur van een botsauto
var draagt := 0                 ## een doos voor zijn buik (Bezorgdienst): 1 = gewoon, 2 = te zwaar om te rennen
var houdt := false                    ## iets lichts in zijn handen (hengel, stok)
var ruiter := false             ## zit op een kameel (Kamelen)
var skiet := false              ## ski's onder en stokken in zijn handen (Skien)
var hurkt := false              ## diep door de knieën: dan ga je harder
var bukt := false               ## diep in elkaar gedoken (Treinroof)
var gooit := 0.0                ## 1..0: hij gooit net een sneeuwbal
var juicht := false             ## handen in de lucht (achtbaan)
var boevenpak := false          ## strepen over zijn kleren (Ontsnapping)
var badpak := false             ## in het zwembad: gestreept badpak en een badmuts
var duikt := false              ## van een duikplank gesprongen (Zwempret)
var salto := 0.0                ## zo ver is hij voorover gedraaid (rad), negatief = achterover
var schroef := 0.0              ## en om zijn lengteas
var opgerold := 0.0             ## 0 = gestrekt .. 1 = knieën tegen je borst
var peil := 0.0                 ## zo hoog staat het water hier (zee = 0)
var glijdt := false             ## langs de paal van de kazerne
var hoek := 0.0
var snelheid := 0.0             ## m/s in de kijkrichting (negatief = achteruit)
var stap := 0.0                 ## loopt op met de afgelegde afstand: de weergaven zwaaien hiermee armen en benen

# Eigenschappen (zie Team voor de talenten)
var ren_basis := 6.5
var vorm := Vector3.ONE         ## breed en lang of juist klein
var extra := ""                 ## baard, bril, pilotenbril of masker
var loop_snelheid := 2.2
var ren_snelheid := 6.5
var draai_snelheid := 3.2       ## rad/s in 3D

# Uiterlijk (te koop bij de kapper en de kledingwinkel)
var huid := Color(0.93, 0.73, 0.58)
var haar := Color(0.35, 0.2, 0.1)
var shirt := Color(0.95, 0.75, 0.1)
var broek := Color(0.2, 0.3, 0.6)
const KAPSELS := ["Kort", "Lang", "Hanenkam", "Krullen", "Pet", "Kaal"]
var kapsel := 0
# Gadgets (Gadgets zet deze)
var parachute := false          ## hij hangt aan een open parachute
var schaatsen := false
var wiel_factor := 1.0          ## zoveel harder ga je op je rolschaatsen

var zwemt := false              ## het water is hier te diep om te staan

var klimt: Gebouwen.Laag = null ## tegen dit hek klimt hij omhoog

var conditie := 0               ## 0..5, van de sportschool


func zet_conditie(c: int) -> void:
	conditie = c
	ren_snelheid = ren_basis + 0.4 * c


## Alles wat je in de winkels kunt veranderen, om te bewaren of te passen.
func uiterlijk() -> Dictionary:
	return {"haar": haar.to_html(false), "shirt": shirt.to_html(false), "broek": broek.to_html(false), "kapsel": kapsel, "conditie": conditie}


func zet_uiterlijk(d: Dictionary) -> void:
	for veld: String in ["haar", "shirt", "broek"]:
		if d.has(veld):
			set(veld, Color.from_string("#" + str(d[veld]), get(veld)))
	kapsel = clampi(int(d.get("kapsel", 0)), 0, KAPSELS.size() - 1)
	zet_conditie(clampi(int(d.get("conditie", 0)), 0, 5))


func vooruit() -> Vector2:
	return Vector2.from_angle(hoek)


## 3D: de camera hangt achter je. Links/rechts draait, vooruit/achteruit loopt.
func tik_draaien(dt: float, voor: float, sturen: float, rennen: bool) -> void:
	hoek = wrapf(hoek + sturen * draai_snelheid * dt, -PI, PI)
	var doel := voor * wiel_factor * (ren_snelheid if rennen and draagt < 2 else loop_snelheid)
	_loop(dt, doel if voor > 0.0 else voor * loop_snelheid * 0.7)


## 2D: je kijkt van boven. Je loopt gewoon de kant op die je indrukt.
func tik_richting(dt: float, richting: Vector2, rennen: bool) -> void:
	var kracht := minf(richting.length(), 1.0)
	if kracht > 0.05:
		hoek = rotate_toward(hoek, richting.angle(), 14.0 * dt)
	_loop(dt, kracht * wiel_factor * (ren_snelheid if rennen and draagt < 2 else loop_snelheid))


func _loop(dt: float, doel: float) -> void:
	snelheid = move_toward(snelheid, doel, 22.0 * dt)
	pos += vooruit() * snelheid * dt
	stap += snelheid * dt
