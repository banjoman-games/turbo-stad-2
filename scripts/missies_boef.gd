class_name MissiesBoef
extends RefCounted
## Missies: boefjes, achtervolgingen, politie en stunts. Hoe een stap werkt, staat bovenaan missies.gd.
##
## Het verhaal: de Klunsbende (Klaas Kluns, Loes Losvast en Baas Bonk) steelt alle fietsbellen van de stad.
## Daar smelten ze één Grote Bel van, om bij iedereen tegelijk belletje te trekken. Inspecteur Snor houdt ze tegen,
## of eigenlijk: jij. Volgorde: boef_bel -> boef_bus -> boef_bewijs -> boef_sluip -> boef_slot (en boef_sanne ernaast).

const VAK := "Boefjes"
const SCHUUR := Vector2(764, 1309)          ## de boerderij in Verstopwoud waar de bende zit
const SNOR := "Inspecteur Snor"


static func schrijf(m: Missies) -> void:
	var platzak := m._op_straat(m._spel.gebouwen.bord_pos)
	var bureau := m._op_straat(m._spel.politie.bureau_pos)
	var schuur := m._gebouw_bij(SCHUUR, Gebouwen.Soort.BOERDERIJ)
	_bellen(m, bureau)
	_bestelbus(m, bureau, schuur)
	_snippers(m, bureau)
	_sluipen(m)
	_grote_bel(m, platzak, bureau, schuur)
	_kluizen(m)
	_schilderij(m)
	_flitspaal(m)
	_vier_sterren(m)
	_film(m, platzak)


static func _nieuw(m: Missies, id: String, naam: String, van: String, beloning: int, na: String, uitleg: String, stappen: Array[Dictionary]) -> Missies.Missie:
	var missie := m._nieuw(id, naam, van, beloning, uitleg, stappen)
	missie.vak = VAK
	missie.na = na
	return missie


## Een plek op dezelfde straat, `meters` verderop: daar staat de auto die straks wegrijdt.
static func _verderop(m: Missies, p: Vector2, meters: float) -> Vector2:
	var pad := m._spel.verkeer.banen.dichtstbij(p, Vector2.ZERO)
	var s := pad.dichtstbij(p)
	return pad.op(s + meters if s + meters < pad.lengte - 6.0 else maxf(s - meters, 4.0))


static func _deur(m: Missies, p: Vector2, soort: int) -> Vector2:
	return m._spel.voordeur(m._gebouw_bij(p, soort))


# ---------------------------------------------------------------- de Klunsbende

static func _bellen(m: Missies, bureau: Vector2) -> void:
	var stalling := m._op_straat(m._spel.buslijn.haltes[8].pos)
	var bellen := [m._op_straat(Vector2(800, 850)), m._op_straat(Vector2(790, 930)), m._op_straat(Vector2(700, 960)), m._op_straat(Vector2(640, 900))]
	_nieuw(m, "boef_bel", "Tring Tring Boem", SNOR, 120, "", "Iemand steelt alle fietsbellen van de stad! Mijn snor trilt ervan. Ram zijn auto tot hij stopt, dan rammelen de bellen er vanzelf uit.", [
		{"tekst": "Ga kijken bij de fietsen bij de bushalte", "doel": stalling, "straal": 9.0, "stop": true, "klaar": "\"Tring! Eh... ik ben gewoon een fiets!\""},
		{"tekst": "Ram de auto van Klaas Kluns", "wagen": {"soort": Auto.Soort.GEWOON, "kleur": Color(0.95, 0.75, 0.1), "bij": _verderop(m, stalling, 35.0), "tempo": 1.3}, "ram": 3, "klaar": "Rinkeldekinkel! Overal fietsbellen!"},
		{"tekst": "Klaas rent weg! Pak hem te voet", "boef": Vector2.INF, "klaar": "Je hebt hem! O nee. Je hebt zijn jas. Klaas staat al bij de bushalte. In zijn hemd."},
		{"tekst": "Raap de weggerolde fietsbellen op", "doelen": bellen, "straal": 8.0, "klaar": "Alle bellen zijn terug. Eentje belde zelf: het was zijn moeder."},
		{"tekst": "Breng de bellen naar het politiebureau", "doel": bureau, "straal": 9.0, "stop": true, "klaar": "\"Mooi werk! Mijn snor trilt niet meer. Alleen mijn linkeroog nog.\""}])


static func _bestelbus(m: Missies, bureau: Vector2, schuur: Gebouwen.Gebouw) -> void:
	var start := m._op_straat(m._spel.buslijn.haltes[4].pos)
	var raam := m._spel.voordeur(schuur)
	_nieuw(m, "boef_bus", "Een Heel Gewone Bestelbus", SNOR, 160, "boef_bel", "Er rijdt een bestelbus rond met de tekst HIER ZITTEN GEEN BOEVEN IN. Verdacht! Volg hem naar zijn schuilplaats, maar blijf uit zijn spiegels.", [
		{"tekst": "Zoek de bestelbus bij de bushalte (zonder politie!)", "doel": start, "straal": 9.0, "ontsnap": true, "stop": true, "klaar": "Daar is hij. Doe alsof je een struik bent."},
		{"tekst": "Schaduw de bestelbus, niet te dichtbij", "wagen": {"soort": Auto.Soort.BESTEL, "kleur": Color(0.92, 0.92, 0.88), "bij": _verderop(m, start, 40.0), "tempo": 0.95, "naar": m._op_straat(schuur.pos)}, "schaduw": true, "klaar": "Een boerderij in Verstopwoud. Slim bedacht!"},
		{"tekst": "Sluip naar de boerderij", "doel": raam, "straal": 4.0, "te_voet": true, "geen_sterren": true, "klaar": "Je hoort gefluister. En heel veel getring."},
		{"tekst": "Blijf staan en luister aan de deur", "doel": raam, "straal": 4.0, "te_voet": true, "wacht": 8.0, "geen_sterren": true, "klaar": "\"Met de Grote Bel trekken we bij IEDEREEN belletje!\""},
		{"tekst": "Vertel het aan Inspecteur Snor op het bureau", "doel": bureau, "straal": 9.0, "stop": true, "klaar": "\"Belletje trekken?! De schurken!\""}])


static func _snippers(m: Missies, bureau: Vector2) -> void:
	var start := m._op_straat(m._spel.buslijn.haltes[8].pos)
	var tuinen := []
	for p: Vector2 in [Vector2(815, 850), Vector2(895, 870), Vector2(875, 945), Vector2(850, 800), Vector2(790, 955)]:
		tuinen.append(_deur(m, p, Gebouwen.Soort.HUIS))
	_nieuw(m, "boef_bewijs", "Het Plan in Stukjes", SNOR, 180, "boef_bus", "Loes Losvast heeft het geheime plan bij zich. Plak aan haar bumper, dan wordt ze zenuwachtig. En als Loes zenuwachtig is, laat ze alles vallen.", [
		{"tekst": "Zoek de roze sportwagen van Loes bij de bushalte", "doel": start, "straal": 9.0, "stop": true, "klaar": "\"Ik ben Loes niet!\" zegt Loes."},
		{"tekst": "Blijf vlak bij Loes rijden", "wagen": {"soort": Auto.Soort.SPORT, "kleur": Color(0.95, 0.4, 0.7), "bij": _verderop(m, start, 30.0), "tempo": 0.9, "naar": m._op_straat(Vector2(1558, 906))}, "volg": 25.0, "klaar": "Ze scheurt het plan kapot en gooit het uit het raam!"},
		{"tekst": "Raap de snippers op voor ze nat worden", "doelen": tuinen, "straal": 4.0, "te_voet": true, "weer": Klimaat.Weer.REGEN, "tijd": 240.0, "klaar": "Er staat: LOODS IN CONTAINERDAM. En een koffievlek."},
		{"tekst": "Breng de snippers naar het politiebureau", "doel": bureau, "straal": 9.0, "stop": true, "tijd": 0.0, "klaar": "\"Heeft iemand plakband?\""}])


static func _sluipen(m: Missies) -> void:
	var loods := Gebouwen.Soort.LOODS
	var parkeer := m._op_straat(Vector2(1860, 1012))
	var laatste := _deur(m, Vector2(1928, 1047), loods)
	_nieuw(m, "boef_sluip", "Op Sokken door Containerdam", SNOR, 220, "boef_bewijs", "In een loods in Containerdam wordt de Grote Bel gesmolten. Zoek uit welke loods. Zachtjes! Krijg je een ster, dan is alles voor niks.", [
		{"tekst": "Rijd naar de loodsen van Containerdam (zonder politie!)", "doel": parkeer, "straal": 9.0, "ontsnap": true, "stop": true, "klaar": "Middernacht. Schoenen uit, sokken aan."},
		{"tekst": "Gluur bij drie loodsen naar binnen", "doelen": [_deur(m, Vector2(1882, 1025), loods), _deur(m, Vector2(1920, 976), loods), _deur(m, Vector2(1860, 1029), loods)], "straal": 4.0, "te_voet": true, "uur": 0.0, "geen_sterren": true, "klaar": "Tuinkabouters, wc-papier, nog meer kabouters..."},
		{"tekst": "Sluip naar de loods waar rook uit komt", "doel": laatste, "straal": 4.0, "te_voet": true, "geen_sterren": true, "klaar": "Daar hangt hij: een bel zo groot als een olifant!"},
		{"tekst": "Blijf staan en maak een foto", "doel": laatste, "straal": 4.0, "te_voet": true, "wacht": 8.0, "geen_sterren": true, "klaar": "TRIIING! Je stapt op een fietsbel. Wegwezen!"},
		{"tekst": "Schud de politie af: ze denken dat jij de boef bent", "sterren": 2, "ontsnap": true, "klaar": "Pfoe. Snor was vergeten het door te geven."},
		{"tekst": "Snor wacht bij de haven, vermomd als container", "doel": m._op_straat(Vector2(1843, 1330)), "straal": 9.0, "stop": true, "klaar": "\"Psst! Ik ben de container met de snor!\""}])


static func _grote_bel(m: Missies, platzak: Vector2, bureau: Vector2, schuur: Gebouwen.Gebouw) -> void:
	var erf := m._op_straat(schuur.pos)
	var plein := m._spel.gebouwen.bord_pos + m._spel.gebouwen.bord_richting * 2.0
	_nieuw(m, "boef_slot", "De Grote Bel", SNOR, 300, "boef_sluip", "Vandaag slaat de Klunsbende toe! Baas Bonk rijdt met de Grote Bel van Verstopwoud naar City Platzak. Wees er eerder, en neem een sok mee.", [
		{"tekst": "Rijd naar de boerderij in Verstopwoud", "doel": erf, "straal": 9.0, "stop": true, "klaar": "\"Eén keer trekken en de HELE stad doet open! Rijden!\""},
		{"tekst": "Wees eerder bij City Platzak dan Baas Bonk", "wagen": {"soort": Auto.Soort.BESTEL, "kleur": Color(0.85, 0.65, 0.15), "bij": _verderop(m, erf, 25.0), "tempo": 1.15, "naar": platzak}, "race": true, "doel": platzak, "straal": 9.0, "klaar": "Eerste! Snel, die sok!"},
		{"tekst": "Ga op het plein klaarstaan met je sok", "doel": plein, "straal": 4.0, "te_voet": true, "klaar": "Wat een bel. En wat een stinksok."},
		{"tekst": "Blijf staan en prop de sok in de Grote Bel", "doel": plein, "straal": 4.0, "te_voet": true, "wacht": 8.0, "klaar": "Baas Bonk trekt aan het touw... pfft. \"MIJN BEL!\""},
		{"tekst": "Baas Bonk vlucht! Spring in een auto en geef gas", "doel": platzak, "straal": 35.0, "snelheid": 15.0, "klaar": "Erachteraan!"},
		{"tekst": "Ram de sportwagen van Baas Bonk", "wagen": {"soort": Auto.Soort.SPORT, "kleur": Color(0.45, 0.1, 0.55), "bij": _verderop(m, platzak, 40.0), "tempo": 1.6}, "ram": 5, "klaar": "\"Ik geef me over! Ik wil naar mijn mama!\""},
		{"tekst": "De politie pakt de verkeerde: jou! Schud ze af", "sterren": 3, "ontsnap": true, "klaar": "Snor belt: \"Foutje. Jij bent de held!\""},
		{"tekst": "Haal je medaille op bij het politiebureau", "doel": bureau, "straal": 9.0, "stop": true, "klaar": "De medaille is een fietsbel. Tring!"}])


static func _kluizen(m: Missies) -> void:
	var een := _deur(m, Vector2(560, 730), Gebouwen.Soort.HOOGBOUW)
	var twee := _deur(m, Vector2(650, 720), Gebouwen.Soort.HOOGBOUW)
	var bus: Vector2 = m._spel.buslijn.haltes[1].pos
	_nieuw(m, "boef_sanne", "Sanne en de Sokkenkluis", SNOR, 220, "boef_bewijs", "De bende bewaart haar buit in een kluis. Klaas is de code vergeten, wij hebben hem nooit gehad. Kan Sanne hem kraken? Zachtjes, het is nacht!", [
		{"tekst": "Rijd naar het kantoor van de bende (zonder politie!)", "doel": _verderop(m, een, 45.0), "straal": 9.0, "ontsnap": true, "stop": true, "klaar": "Elf uur. Iedereen snurkt."},
		{"tekst": "Sluip naar de deur en kraak de kluis", "doel": een, "straal": 3.0, "te_voet": true, "wacht": 12.0, "uur": 23.0, "geen_sterren": true, "klaar": "Leeg! Alleen een briefje: \"Haha, verkeerde kluis. Groetjes, Klaas. PS: ik zit opgesloten in de andere.\""},
		{"tekst": "Op het briefje staat ook het goede adres. Sluip erheen", "doel": twee, "straal": 3.0, "te_voet": true, "geen_sterren": true, "klaar": "Zacht geklop. \"Hallo? Ik zit hier sinds maandag. Ik heb twee sokken gegeten.\""},
		{"tekst": "Blijf staan en kraak de echte kluis", "doel": twee, "straal": 3.0, "te_voet": true, "wacht": 20.0, "geen_sterren": true, "klaar": "Klik! 210 sokken en Klaas. Hij knuffelt je, pikt je horloge en rent weg."},
		{"tekst": "Doe bij de bushalte alsof je op de bus wacht", "doel": bus, "straal": 4.0, "te_voet": true, "wacht": 10.0, "geen_sterren": true, "klaar": "\"Goedenavond agent. Sokken? Welke sokken?\""},
		{"tekst": "Breng de sokken naar het politiebureau", "doel": m._spel.politie.bureau_pos, "straal": 4.0, "te_voet": true, "geen_sterren": true, "klaar": "\"Eindelijk warme voeten! Waarom zitten er tanden in deze?\""}]).wie = "sanne"


# ---------------------------------------------------------------- losse klussen

static func _schilderij(m: Missies) -> void:
	var museum := m._op_straat(m._gebouw_bij(Vector2(540, 660), Gebouwen.Soort.FLAT).pos)
	var villa := _deur(m, Vector2(875, 945), Gebouwen.Soort.HUIS)
	var oprit := m._op_straat(Vector2(790, 930))          # om de hoek parkeren: sluipen hoort erbij
	_nieuw(m, "boef_nep", "Dame met Banaan", "Directeur Deftig", 200, "", "Graaf Graai heeft ons beroemdste schilderij! Ik heb zelf een kopie gemaakt. Ruil ze stiekem om, hij merkt er niets van. Denk ik.", [
		{"tekst": "Haal het nepschilderij op bij het museum", "doel": museum, "straal": 9.0, "stop": true, "klaar": "De banaan lijkt op een worst. Prima."},
		{"tekst": "Parkeer vlak bij de villa. Geen botsing (natte verf), geen politie!", "doel": oprit, "straal": 9.0, "ontsnap": true, "stop": true, "kapot": "Natte verf op de stoel! De dame heeft nu een baard.", "voorzichtig": 3, "klaar": "De graaf doet zijn dutje. Sst!"},
		{"tekst": "Sluip naar de voordeur", "doel": villa, "straal": 3.5, "te_voet": true, "uur": 22.0, "geen_sterren": true, "klaar": "Gesnurk. Heel deftig gesnurk. Naast de deur ligt een waakhond. Hij is opgezet. Of heel geduldig."},
		{"tekst": "Blijf staan en ruil de schilderijen om", "doel": villa, "straal": 3.5, "te_voet": true, "wacht": 9.0, "geen_sterren": true, "klaar": "\"MIJN BANAAN!\" De graaf is wakker!"},
		{"tekst": "Schud de politie af", "sterren": 2, "ontsnap": true, "klaar": "Hé... op de achterkant staat: OOK NEP."},
		{"tekst": "Breng de Dame met Banaan naar het museum", "doel": museum, "straal": 9.0, "stop": true, "klaar": "\"Nep? Dan hangt de echte bij mij op de wc! Al jaren! Tante Bep heeft er een bril op getekend!\""}])


static func _flitspaal(m: Missies) -> void:
	var palen := [m._op_straat(Vector2(812, 836)), m._op_straat(Vector2(1035, 815)), m._op_straat(Vector2(1383, 800))]
	_nieuw(m, "boef_flits", "Lachen naar de Flitspaal", "Stuntvrouw Sjaan", 150, "", "Ik spaar flitsfoto's, maar ik mag niet meer rijden van de rechter. En van de dokter. En van mijn auto. Rijd jij er drie keer keihard langs? Wel lachen, hè!", [
		{"tekst": "Rijd met 80 km/u langs de eerste flitspaal", "doel": palen[0], "straal": 11.0, "snelheid": 80.0, "klaar": "FLITS! Je had je ogen dicht."},
		{"tekst": "Rijd met 95 km/u langs de tweede flitspaal", "doel": palen[1], "straal": 11.0, "snelheid": 95.0, "klaar": "FLITS! Er zat een vlieg op de lens."},
		{"tekst": "Nu met 125 km/u langs de derde! Gebruik de turbo", "doel": palen[2], "straal": 11.0, "snelheid": 125.0, "klaar": "FLITS! Prachtig! Je bent precies de duizendste. Er is een cadeau: politie!"},
		{"tekst": "Schud de politie af", "sterren": 3, "ontsnap": true, "praat": ["Politieradio: \"Hij lacht op ALLE foto's. Het is doodeng.\"", "Sjaan: \"Als ze je pakken, vraag dan om een grote afdruk!\""], "klaar": "Ze zijn je kwijt. Je hebt nog steeds die lach op je gezicht."},
		{"tekst": "Haal te voet de foto's op bij het politiebureau", "doel": m._spel.politie.bureau_pos, "straal": 4.0, "te_voet": true, "klaar": "\"Uw foto's, en uw boete. De boete is ingelijst.\" Sjaan hangt alles boven haar ziekenhuisbed."}])


static func _vier_sterren(m: Missies) -> void:
	var keuken := m._op_straat(m._gebouw_bij(Vector2(735, 700), Gebouwen.Soort.FLAT).pos)
	var recensent := _deur(m, Vector2(560, 850), Gebouwen.Soort.HOOGBOUW)
	_nieuw(m, "boef_sterren", "Restaurant met Vier Sterren", "Kok Karel", 260, "", "Mijn restaurant heeft nul sterren. Nul! Jij schijnt heel goed te zijn in sterren krijgen. Haal er vier voor me, dan mag je gratis soep.", [
		{"tekst": "Ga langs bij het restaurant van Kok Karel", "doel": keuken, "straal": 9.0, "stop": true, "klaar": "\"Vier sterren graag! Hier, neem de soep vast mee.\""},
		{"tekst": "Je hebt er vier! Schud de politie af (bosjes helpen)", "sterren": 4, "ontsnap": true, "klaar": "\"O... ik bedoelde ándere sterren.\""},
		{"tekst": "Breng de soep naar de proever. Niet morsen!", "doel": m._op_straat(recensent), "straal": 9.0, "stop": true, "kapot": "Alle soep ligt op de vloer. En in je schoen.", "voorzichtig": 3, "klaar": "Er zit nog bijna een half kopje in. En een pleister. Die zat er al in."},
		{"tekst": "Zet de soep te voet voor de deur", "doel": recensent, "straal": 3.5, "te_voet": true, "klaar": "\"Smaakt naar bosjes. VIER STERREN!\""},
		{"tekst": "Vertel het goede nieuws aan Kok Karel", "doel": keuken, "straal": 9.0, "stop": true, "klaar": "\"Hier, je gratis soep.\" De plant naast je krijgt hem. De plant is nu dood."}])


static func _film(m: Missies, platzak: Vector2) -> void:
	var politie := Auto.Soort.POLITIE
	var opname := m._op_straat(Vector2(1150, 812))
	_nieuw(m, "boef_film", "Politie in Pyjama", "Regisseur Flop", 260, "", "Mijn nieuwe film heet Politie in Pyjama, maar ik heb geen politieauto. Leen er eentje! Als een agent achter je aan rent, staat zijn auto leeg.", [
		{"tekst": "Haal het script op bij City Platzak", "doel": platzak, "straal": 9.0, "stop": true, "klaar": "Bladzijde 1: \"Tatuu tatuu.\" De rest is leeg."},
		{"tekst": "Stap uit, lok de agent en pik zijn auto! (geen politie? bots wat)", "sterren": 2, "soort": politie, "klaar": "\"Hé! Mijn boterhammen liggen er nog in!\""},
		{"tekst": "Schud de politie af", "sterren": 3, "ontsnap": true, "klaar": "Tatuu! Op naar de filmset."},
		{"tekst": "Rijd de politieauto naar de filmset in Niksveld", "doel": opname, "straal": 9.0, "soort": politie, "stop": true, "klaar": "\"Camera loopt! Daar gaat de boef!\""},
		{"tekst": "Ram de boef met de plaksnor", "soort": politie, "wagen": {"soort": Auto.Soort.TAXI, "kleur": Color(0.2, 0.75, 0.7), "bij": _verderop(m, opname, 40.0), "tempo": 1.3}, "ram": 3, "klaar": "\"CUT! Zijn snor viel eraf. Laatste scène!\""},
		{"tekst": "Laatste scène: rijd 110 km/u in je pyjama", "soort": politie, "snelheid": 110.0, "klaar": "\"Geweldig! O, de camera stond uit. En dat was een echte boef. En ik ben geen echte regisseur.\""}])
