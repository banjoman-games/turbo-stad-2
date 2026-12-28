class_name MissiesKraak
extends RefCounted
## De eindmissie: De Vulkaankraak. Alle zes poppetjes zijn om de beurt nodig. Hoe een stap werkt, staat in missies.gd.
## Een stap met `punt` is een tussenpunt: gaat het daarna mis, dan ga je via de telefoon vanaf daar verder.

const VAK := "De Vulkaankraak"


static func schrijf(m: Missies) -> void:
	var spel := m._spel
	var wc := spel.gebouwen.winkelcentrum
	var dak := wc.lagen[0].top
	var platzak := m._op_straat(spel.gebouwen.bord_pos)
	var plein := spel.gebouwen.bord_pos + spel.gebouwen.bord_richting * 3.0
	var bus := spel.stoepplek(spel.gebouwen.bord_pos)
	var haven: Haven.Steiger = spel.gebouwen.steigers[0]
	var strand: Haven.Steiger = spel.gebouwen.steigers[3]
	var ligplaats: Array = Haven.ligplaatsen(haven)[0]
	var boot := Auto.Soort.BOOT
	var heli := Auto.Soort.HELI
	var kluis := Kraak.KLUIS - Vector2(0, 2.0)
	var feest := wc.pos + Vector2(12, 0)
	var stappen: Array[Dictionary] = [
		# Tim rijdt
		{"tekst": "Verzamel het team bij City Platzak", "wie": "tim", "doel": platzak, "straal": 10.0, "team": plein, "punt": true, "klaar": "\"Iedereen er? Oma heeft broodjes. En een testament, voor de zekerheid.\""},
		{"tekst": "Stap in de gele vluchtbus op de stoep", "soort": Auto.Soort.BESTEL, "wijs": bus[0], "klaarzet": {"soort": Auto.Soort.BESTEL, "kleur": Color(0.98, 0.78, 0.1), "plek": bus[0], "hoek": bus[1]}, "klaar": "Zes man voorin. Bas zit op schoot bij oma. Oma zegt niks. Oma kan niet meer."},
		{"tekst": "Schud de politie af en rijd naar de haven van Containerdam", "soort": Auto.Soort.BESTEL, "sterren": 2, "ontsnap": true, "doel": m._op_straat(Vector2(1843, 1330)), "straal": 10.0, "stop": true, "klaar": "\"Keurig gereden, Tim. Waar is mijn maag?\""},
		# Kees vaart
		{"tekst": "Stap in de speedboot (Kees vaart)", "wie": "kees", "plek": haven.begin - Vector2(0, 4), "punt": true, "rust": true, "uur": 16.0, "weer": Klimaat.Weer.MIST, "soort": boot, "wijs": ligplaats[0], "klaarzet": {"soort": boot, "kleur": Color(0.15, 0.3, 0.6), "plek": ligplaats[0], "hoek": ligplaats[1]}, "klaar": "\"Ik ken de weg. Mijn neus wijst naar het zuiden!\""},
		{"tekst": "Vaar de geheime route door de mist: boei 1 van 4", "soort": boot, "doel": Vector2(1950, 1590), "straal": 14.0, "tijd": 130.0},
		{"tekst": "Vaar de geheime route door de mist: boei 2 van 4", "soort": boot, "doel": Vector2(1790, 1690), "straal": 14.0, "klaar": "\"Bakboord! Of was het stuurboord?\""},
		{"tekst": "Vaar de geheime route door de mist: boei 3 van 4", "soort": boot, "doel": Vector2(1560, 1610), "straal": 14.0, "klaar": "\"Ik ruik zwavel. Of is dat Bas?\""},
		{"tekst": "Vaar de geheime route door de mist: boei 4 van 4", "soort": boot, "doel": Vector2(1490, 1730), "straal": 14.0, "klaar": "\"Land in zicht! Het rookt! Dat is normaal voor een vulkaan. Toch? TOCH?\""},
		{"tekst": "Leg aan bij de steiger van Hete Hoed", "soort": boot, "doel": strand.eind, "straal": 16.0, "stop": true, "tijd": 0.0, "klaar": "\"Allemaal uitstappen. Vergeet de broodjes niet!\""},
		# Oma lokt
		{"tekst": "Er hangt een politieheli bij de vulkaan! Lok hem weg met oma (rennen!)", "wie": "oma", "plek": strand.begin + Vector2(0, 14), "team": strand.begin + Vector2(5, 13), "punt": true, "uur": 17.2, "weer": Klimaat.Weer.ZON, "sterren": 3, "lok": true, "te_voet": true, "doel": Kraak.LOKPLEK, "straal": 5.0, "tijd": 120.0, "klaar": "\"Joehoe, agent! Hier ben ik!\""},
		{"tekst": "Sta stil en doe alsof je breit: niemand verdenkt oma", "te_voet": true, "doel": Kraak.LOKPLEK, "straal": 8.0, "team": strand.begin + Vector2(5, 13), "wacht": 7.0, "tijd": 0.0, "klaar": "Ze vliegen weg. Oma breit rustig door. Het wordt een bivakmuts."},
		# Bas duwt
		{"tekst": "Duw de stenen voor de grot weg: loop ertegenaan", "wie": "bas", "plek": Kraak.GROT - Vector2(0, 14), "hoek": PI / 2.0, "punt": true, "rust": true, "stenen": true, "te_voet": true, "klaar": "\"Warming-up gedaan. Waar is de echte training?\""},
		# Sanne kraakt
		{"tekst": "Loop met Sanne naar de kluis achter in de grot", "wie": "sanne", "te_voet": true, "doel": kluis, "straal": 2.5, "klaar": "Er ligt een skelet met een breekijzer. \"Amateur\", fluistert Sanne."},
		{"tekst": "Blijf staan en kraak de kluis", "te_voet": true, "doel": kluis, "straal": 3.0, "wacht": 22.0, "klaar": "KLIK! Hij gaat open..."},
		{"tekst": "Daar is hij! Pak de Gouden Frikandel", "te_voet": true, "doel": kluis, "straal": 3.5, "open": true, "wacht": 8.0, "klaar": "\"Hij is nog warm!\"  ...RROMMEL..."},
		# Pien vliegt
		{"tekst": "DE VULKAAN BARST UIT! Ren met Pien naar de heli", "wie": "pien", "plek": Kraak.GROT + Vector2(0, 7), "hoek": -PI / 2.0, "punt": true, "rust": true, "schat": 1, "barst": true, "uur": 17.7, "tijd": 75.0, "soort": heli, "wijs": Kraak.HELI_PLEK.get_center(), "klaarzet": {"soort": heli, "kleur": Color(0.95, 0.45, 0.1), "plek": Kraak.HELI_PLEK.get_center(), "hoek": -0.6}, "klaar": "\"Riemen vast! Frikandel vast!\""},
		{"tekst": "Vlieg weg, de politieheli zit achter je aan! (1 van 4)", "soort": heli, "vliegend": true, "boven": 35.0, "doel": Vector2(1960, 1780), "straal": 35.0, "sterren": 4, "jacht": true, "tijd": 0.0},
		{"tekst": "Sneller, Pien! (2 van 4)", "soort": heli, "vliegend": true, "boven": 50.0, "doel": Vector2(1760, 1600), "straal": 35.0, "jacht": true, "klaar": "\"Hij heeft een broodje oma op zijn ruit!\""},
		{"tekst": "Hou vol! (3 van 4)", "soort": heli, "vliegend": true, "boven": 70.0, "doel": Vector2(1420, 1640), "straal": 35.0, "jacht": true, "klaar": "\"Links! Rechts! Ik ben misselijk!\""},
		{"tekst": "Nog één stukje! (4 van 4)", "soort": heli, "vliegend": true, "boven": 50.0, "doel": Vector2(1120, 1480), "straal": 35.0, "jacht": true, "klaar": "De politieheli moet tanken. Eronder brandt een heel klein stukje van het eiland. Doei!"},
		{"tekst": "Land op het dak van City Platzak", "soort": heli, "rust": true, "barst": false, "doel": wc.pos - Vector2(9, 0), "straal": 12.0, "boven": dak - 1.0, "stop": true, "klaar": "Geland! Precies op de frikandellenbar."},
		# Feest
		{"tekst": "FEEST! Geniet ervan, dit heb je verdiend", "wie": "tim", "plek": feest + Vector2(0, 5.0), "hoek": -PI / 2.0, "team": feest, "punt": true, "rust": true, "uur": 22.0, "te_voet": true, "doel": feest, "straal": 40.0, "feest": true, "wacht": 9.0, "klaar": "Het beste team van Turbo Stad!"}]
	var missie := m._nieuw("vulkaan", "De Vulkaankraak", "Oma Snelvoet", 12500, "Mijn overgrootvader verstopte de Gouden Frikandel van Koning Kwak in een vulkaan. Vanavond halen we hem op. Met het HELE team. Neem een trui mee, het is er heet.", stappen)
	missie.vak = VAK
	missie.heel_team = true
