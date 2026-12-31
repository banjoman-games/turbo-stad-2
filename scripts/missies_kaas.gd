class_name MissiesKaas
extends RefCounted
## Missies: de oorlog tussen De Frituurfamilie (Don Frikandello, baas van een frietkraam) en de Gouda Nostra, de
## kaasmaffia van de Peetkaas. Volgorde: kaas1 -> kaas5. Hoe een stap werkt, staat bovenaan missies.gd.

const VAK := "Gouda Nostra"
const DON := "Don Frikandello"
const GEEL := Color(0.98, 0.78, 0.15)


static func schrijf(m: Missies) -> void:
	var kraam := m._op_straat(Vector2(700, 960))
	_busjes(m, kraam)
	_rat(m, kraam)
	_afleiding(m, kraam)
	_touwtje(m)
	_trein(m, kraam)


static func _nieuw(m: Missies, id: String, naam: String, beloning: int, na: String, uitleg: String, stappen: Array[Dictionary]) -> void:
	var missie := m._nieuw(id, naam, DON, beloning, uitleg, stappen)
	missie.vak = VAK
	missie.na = na


static func _busjes(m: Missies, kraam: Vector2) -> void:
	var busjes := []
	for p: Vector2 in [Vector2(640, 900), Vector2(800, 850), Vector2(790, 930), Vector2(700, 890), Vector2(840, 860), Vector2(620, 860), Vector2(772, 768)]:
		var plek := m._spel.stoepplek(p)
		if busjes.size() < 3 and plek[0] != Vector2.INF and busjes.all(func(b): return b[0].distance_to(plek[0]) > 25.0):
			busjes.append(plek)
	_nieuw(m, "kaas1", "Een Aanbod met Gaten", 220, "", "De Gouda Nostra gooit kaas over mijn patat. Zonder het te vragen! Dat is oorlog. Kom naar mijn frietkraam. Kom alleen. En neem servetjes mee.", [
		{"tekst": "Rijd naar de frietkraam van Don Frikandello", "doel": kraam, "straal": 9.0, "stop": true, "klaar": "\"Jij hebt een eerlijk gezicht. Dat kunnen we repareren.\""},
		{"tekst": "Steek de kaasbusjes aan: ga ervoor staan, G = vuur spuwen", "knal": busjes, "knal_auto": {"soort": Auto.Soort.BESTEL, "kleur": GEEL}, "geef": {"peper": 8},
			"praat": ["Don: \"Drie busjes, vol jong belegen. Maak er oud belegen van.\"", "Don: \"Ren daarna wel weg. Vorige week bleef Tony staan. Tony heeft nu geen wenkbrauwen meer.\""], "klaar": "Drie keer fondue! De hele straat ruikt heerlijk."},
		{"tekst": "Schud de politie af", "sterren": 3, "ontsnap": true, "praat": ["Politieradio: \"Verdachte ruikt naar kaas. Ik herhaal: naar kaas.\"", "Politieradio: \"Mogen we eerst even dippen?\""], "klaar": "\"Ze zijn weg. Er was nog stokbrood.\""},
		{"tekst": "Ga terug naar de Don", "doel": kraam, "straal": 9.0, "stop": true, "klaar": "\"Er is niemand gewond. Behalve de kaas. De kaas heeft het niet gehaald.\""}])


static func _rat(m: Missies, kraam: Vector2) -> void:
	var steiger := m._op_straat(Vector2(1843, 1330))
	_nieuw(m, "kaas2", "Slapen bij de Vissen", 260, "kaas1", "Kasper de Rat klikt. Hij vertelt de Gouda Nostra alles, zelfs het recept van mijn mayonaise. Vang hem. Vannacht slaapt hij bij de vissen.", [
		{"tekst": "Haal bij de kraam op waar Kasper is", "doel": kraam, "straal": 9.0, "stop": true, "klaar": "\"Daar rijdt hij! In een grijze auto. Zo grijs als zijn geweten.\""},
		{"tekst": "Ram de auto van Kasper de Rat", "wagen": {"soort": Auto.Soort.GEWOON, "kleur": Color(0.45, 0.45, 0.47), "bij": MissiesBoef._verderop(m, kraam, 35.0), "tempo": 1.35}, "ram": 4,
			"praat": ["Kasper: \"Ik heb een vrouw! En zeven goudvissen!\"", "Kasper: \"Dit is een LEASEAUTO!\""], "klaar": "Zijn bumper ligt eraf. Hij ook bijna."},
		{"tekst": "Kasper rent weg! Pak hem te voet", "boef": Vector2.INF, "klaar": "\"Oké, oké! Het was een kwart citroen en een snuf paprika!\""},
		{"tekst": "Breng Kasper naar de haven", "doel": steiger, "straal": 10.0, "stop": true,
			"praat": ["Kasper: \"Waar gaan we heen?\"", "Kasper: \"Waarom gaan we naar het WATER?\"", "Kasper: \"Slapen bij de vissen? Ik kan niet eens zwemmen!\"", "Kasper: \"Zeg tegen mijn goudvissen dat ik van ze hou.\"", "Kasper: \"Behalve tegen Gerrit. Gerrit weet wat hij gedaan heeft.\""],
			"klaar": "HOTEL AQUARIUM. Eén nacht bij de vissen, inclusief ontbijt. Kasper huilt van geluk."}])


static func _afleiding(m: Missies, kraam: Vector2) -> void:
	var bureau := m._spel.politie.bureau_pos
	_nieuw(m, "kaas3", "De Afleiding", 300, "kaas2", "Ik moet mijn frituurpan verhuizen. Hij is niet helemaal... van mij. Zorg dat de politie een minuutje de andere kant op kijkt. Jouw kant dus.", [
		{"tekst": "Loop naar de deur van het politiebureau", "doel": bureau, "straal": 4.0, "te_voet": true, "klaar": "Je schraapt je keel."},
		{"tekst": "Blijf staan en zing een heel lelijk lied", "doel": bureau, "straal": 4.0, "te_voet": true, "wacht": 6.0, "praat": ["\"OOOH, INSPECTEUR SNOR, UW SNOR ZIT SCHEEEF!\""], "klaar": "Binnen valt een kopje koffie kapot. Dat was het lievelingskopje."},
		{"tekst": "Houd het vol! Laat je niet pakken", "sterren": 4, "volhouden": 60.0,
			"praat": ["Don: \"Mooi zo. We tillen hem nu op.\"", "Don: \"Au. Mijn rug. Even pauze.\"", "Snor: \"Mijn snor zit NIET scheef! Toch? Agent? Waarom zeg je niks?\"", "Don: \"Hij past niet door de deur. Nog even volhouden!\"", "Don: \"Wie heeft de deksel? WIE HEEFT DE DEKSEL?\"", "Don: \"We zijn weg! Tony zit onder het vet, maar dat was hij al.\""], "klaar": "De frituurpan is verhuisd. Nu jij nog."},
		{"tekst": "Schud de politie af", "ontsnap": true, "klaar": "\"Verdachte ontsnapt. Zijn stem spoort ons nog in dromen na.\""},
		{"tekst": "Ga een patatje halen bij de Don", "doel": kraam, "straal": 9.0, "stop": true, "klaar": "\"Voor jou gratis. De saus is vijftig cent. We zijn geen gekken.\""}])


static func _touwtje(m: Missies) -> void:
	var heli := Auto.Soort.HELI
	var plek := m._spel.stoepplek(Vector2(1340, 850))
	_nieuw(m, "kaas4", "Auto aan een Touwtje", 340, "kaas3", "De Peetkaas rijdt in een gepantserde auto. Kogelvrij. Brandvrij. Eivrij. Maar aan één ding heeft hij niet gedacht: omhoog.", [
		{"tekst": "Ga naar het vliegveld", "doel": MissiesReis.PLATFORM, "straal": 28.0, "klaar": "\"Pak een heli met magneet. Zeg dat je van de schoonmaak bent.\""},
		{"tekst": "Stap in een heli", "soort": heli, "klaar": "Je hebt geen dweil bij je. Niemand zegt er iets van."},
		{"tekst": "Til de gouden auto van de Peetkaas op (G = magneet)", "soort": heli, "til": {"soort": Auto.Soort.SPORT, "kleur": GEEL, "plek": plek[0], "hoek": plek[1]}, "klaar": "Peetkaas: \"Hé. Waarom worden de huizen kleiner?\""},
		{"tekst": "Vlieg met hem naar de haven", "soort": heli, "draag": true, "doel": Haven.HELI + Vector2(30, 0), "straal": 30.0, "vliegend": true,
			"praat": ["Peetkaas: \"ZET ME NEER!\"", "Peetkaas: \"Nee! Niet HIER! Ik bedoelde: ZACHTJES!\"", "Peetkaas: \"Ik ga jou raspen! Ik ga jou RASPEN, hoor je me?\"", "Peetkaas: \"...Mag ik misschien even plassen?\""], "klaar": "Daar is de kade. Nu komt het aan op liefde."},
		{"tekst": "Zet hem op de kade neer (langzaam zakken, G = loslaten)", "soort": heli, "draag": true, "neer": true, "doel": Haven.HELI + Vector2(30, 0), "straal": 38.0, "vliegend": true,
			"klaar": "Peetkaas: \"Goed. Ik geef jullie de helft van de stad.\" Don: \"Welke helft?\" Peetkaas: \"De natte.\""}])


static func _trein(m: Missies, kraam: Vector2) -> void:
	var heli := Auto.Soort.HELI
	var veld := _open_veld(m, Vector2(1290, 1010))
	_nieuw(m, "kaas5", "De Grote Treinroof", 500, "kaas4", "De Peetkaas heeft gelogen. Vannacht smokkelt hij veertigduizend kilo kaas de stad uit. Per trein. Andere bendes beroven een trein. Wij nemen hem gewoon mee.", [
		{"tekst": "Ga naar het vliegveld", "doel": MissiesReis.PLATFORM, "straal": 28.0, "klaar": "\"Weer van de schoonmaak?\" \"Ja. Grote klus.\""},
		{"tekst": "Stap in een heli", "soort": heli, "klaar": "Don: \"Volg het spoor. Hang de magneet boven op een wagon.\""},
		{"tekst": "Til de trein van het spoor (G = magneet)", "soort": heli, "til_trein": true, "praat": ["Don: \"Bij een station staat hij stil. Dat is makkelijker.\"", "Don: \"Tony vroeg of dit legaal is. Tony mag nu buiten wachten.\""], "klaar": "Don: \"Mamma mia. Hij doet het echt.\""},
		{"tekst": "Breng de trein naar het veld van de Don", "soort": heli, "draag": true, "doel": veld, "straal": 35.0, "vliegend": true, "klaar": "Don: \"Hier! Zachtjes, er zit brie bij!\""},
		{"tekst": "Zet de trein neer in het veld (G = loslaten)", "soort": heli, "draag": true, "neer": true, "doel": veld, "straal": 55.0, "vliegend": true, "klaar": "KA-DOENK! Conducteur: \"Station Weiland. Denk aan uw koeien.\""},
		{"tekst": "Schud de politie af", "sterren": 4, "ontsnap": true, "praat": ["Politieradio: \"We zoeken een trein. Geel. Ongeveer vijftig meter. Hij kan overal zijn.\"", "Politieradio: \"Heeft iemand al op het SPOOR gekeken?\"", "Peetkaas: \"Mijn kaas... mijn baby's...\""], "klaar": "Politieradio: \"Zoek hem morgen maar. Het is etenstijd.\""},
		{"tekst": "Vier het bij de frietkraam", "doel": kraam, "straal": 9.0, "stop": true, "klaar": "\"De oorlog is voorbij. Vanaf vandaag: patat MET kaas. Maar nu vragen we het eerst.\""}])


## Een stuk gras van ongeveer 50 m zonder huizen, wegen of water, zo dicht mogelijk bij p.
static func _open_veld(m: Missies, p: Vector2) -> Vector2:
	var spel := m._spel
	var beste := p
	var minst := 999
	for i in 160:
		var q := p + Vector2.from_angle(i * 2.4) * sqrt(i) * 14.0
		var h := spel.terrein.bereken(q.x, q.y)
		var mis := 0
		for k in 12:
			var r := q + Vector2.from_angle(k * TAU / 6.0) * (14.0 if k < 6 else 28.0)
			var g := spel.terrein.bereken(r.x, r.y)
			if g < 1.0 or absf(g - h) > 4.0 or Circuit.op_terrein(r, 5.0) or spel.wegen.afstand_tot_weg(r) < 3.0 or not spel.gebouwen.vrij(r, 5.0) or spel.gebouwen.spoor.pos(spel.gebouwen.spoor.dichtste_s(r)).distance_to(r) < 45.0:
				mis += 1
		if mis < minst:
			minst = mis
			beste = q
			if mis == 0:
				break
	return beste
