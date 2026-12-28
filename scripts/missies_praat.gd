class_name MissiesPraat
extends RefCounted
## Wat er onderweg gezegd wordt. Per missie (id) en per stap (0 = de eerste): een rijtje zinnen, die om de paar seconden
## in beeld komen. Zelf een grap erbij? Gewoon een zin toevoegen! (Een stap met een eigen `praat` houdt die.)

const ZINNEN := {
	"pizza": {1: ["Gino: \"Niet snoepen van de salami. Ik heb ze geteld.\""], 2: ["Gino: \"Kijk streng als je de doos geeft. Strenger. Je hebt een vriendelijk hoofd, dat is het probleem.\""]},
	"race": {2: ["Jelle: \"Ik zag je starten. Mijn oma lachte. En die is al jaren niet vrolijk.\""], 6: ["Jelle: \"De vorige die dit probeerde, rijdt nu een kruiwagen.\""]},
	"taxi": {2: ["Truus: \"Die alarmbel? Dat is mijn gehoorapparaat, lieverd.\"", "Truus: \"In mijn tijd deden we dit nog te paard.\"", "Truus: \"Wil je een pepermuntje? Pak maar, ik rij wel even.\""], 3: ["Truus: \"Die tas is zwaar, hè? Breiwol. Allemaal breiwol van vijftig euro per stuk.\""]},
	"bus": {1: ["Een passagier: \"Dit is niet de weg naar de markt!\"", "Politieradio: \"We zoeken een bus. Hij is te laat, dus het kan elke bus zijn.\""], 2: ["Een passagier: \"Ik zit hier al sinds dinsdag. Het is best gezellig.\""]},
	"sprong": {0: ["Sjaan: \"Ik heb alles al eens gebroken. Zelfs de weegschaal van de dokter.\""], 1: ["Sjaan: \"Niet remmen! Remmen is voor mensen met een verzekering.\""]},
	"pien": {2: ["Pien: \"Niet naar beneden kijken. De kat doet dat ook niet. Die kijkt naar JOU.\""], 3: ["De kat kijkt naar het rode knopje. De kat steekt zijn poot uit. \"NEE!\""]},
	"kees": {4: ["Kees: \"Ruikt het naar vis? Mooi. Dan leven we nog.\""], 8: ["Kees: \"De meeuwen volgen je. Meeuwen vergeten nooit.\""]},
	"sanne": {1: ["Sanne: \"Als het gaat piepen, was jij het.\""], 2: ["Politieradio: \"Verdachte draagt een broodtrommel. Benader voorzichtig.\""]},
	"bas": {2: ["Bas: \"Pijn is gewoon zwakte die een taxi neemt!\""], 4: ["Bas: \"Ik zie zweet! Of huil je? Allebei is goed!\""]},
	"oma": {1: ["Oma: \"Vraag naar Henk. Zeg dat ik je stuur. Kijk niet naar zijn duim. Die heeft hij niet meer.\""], 2: ["Oma: \"Als je valt, red dan eerst het gehakt.\""]},
	"lijn1": {1: ["Bertus: \"Ik stop NERGENS voor! Behalve voor haltes. En oma's.\""], 4: ["Een passagier: \"Chauffeur, ik wilde er drie straten geleden al uit!\""]},
	"ijsco": {2: ["Ies: \"Ik verkoop al dertig jaar ijs, en ik heb nog NOOIT iemand laten winnen!\"", "Ies: \"De vorige die won, kreeg pistache. Niemand wil pistache.\""]},
	"baron": {2: ["Baron: \"Mijn auto kostte meer dan jouw hele familie!\"", "Baron: \"Ik rem nooit. Mijn butler remt voor mij!\"", "Baron: \"Waar IS mijn butler?\""], 3: ["Butler: \"Ik lag in de kofferbak, meneer. Zoals altijd, meneer.\""]},
	"boef_bel": {1: ["Klaas: \"Ik heb geen bellen! TRING! Dat was mijn buik!\"", "Klaas: \"Mijn moeder zei nog: word tandarts!\""]},
	"boef_bus": {1: ["Loes: \"Klaas, rijdt daar iemand achter ons?\" Klaas: \"Nee joh. Al tien minuten niet.\"", "Klaas: \"Hij zwaait. Moet ik terugzwaaien?\""]},
	"boef_bewijs": {1: ["Loes: \"Ik ben niet zenuwachtig! IK BEN NIET ZENUWACHTIG!\"", "Loes: \"Als ik dit plan opeet, is er geen bewijs. Bah. Paarse inkt.\""]},
	"boef_sluip": {4: ["Snor op de radio: \"Alle wagens! Grijp die insluiper! ...O wacht. Hoe zag onze spion er ook alweer uit?\""]},
	"boef_slot": {1: ["Bonk: \"Vanavond gaan ALLE deuren open! En dan rennen we HEEL HARD WEG!\""], 5: ["Bonk: \"Ik ben niet dik! Dat is een airbag!\"", "Bonk: \"Weet je wat dit kost om over te spuiten?!\""], 6: ["Snor: \"Mannen, pak die held!\" \"Held, chef?\" \"BOEF zei ik! Boef!\""]},
	"boef_nep": {1: ["Deftig: \"Zit de verf goed? Aan het doek bedoel ik. Niet aan jou.\""], 4: ["Graaf Graai: \"Wie steelt er nou iets dat ik al eerlijk gestolen had?!\""]},
	"boef_sterren": {1: ["Kok Karel: \"Ik zie blauwe lampen! Zijn dat de proevers?\"", "Kok Karel: \"Ze hebben honden bij zich. Eten die ook mee?\""]},
	"boef_film": {2: ["Flop: \"Prachtig! Wat een acteurs! Ze lijken net écht boos!\""], 4: ["Flop: \"Meer gevoel! Denk aan iets zieligs! Aan je bankrekening!\""]},
	"ambulance2": {1: ["Dokter Dop: \"Wie is er het ergst aan toe? O, de chauffeur.\""]},
	"brand2": {1: ["Vonk: \"Vuur met vuur bestrijden hebben we geprobeerd. Daarom zijn het er nu vier.\""]},
	"vuilnis2": {1: ["Bombast: \"Mijn vrouw weet van niets. Mijn vrouw LEEST DIT TOCH NIET MEE?\""]},
}


static func vul(m: Missies) -> void:
	for missie in m.lijst:
		var regels: Dictionary = ZINNEN.get(missie.id, {})
		for nr: int in regels:
			if nr < missie.stappen.size() and not missie.stappen[nr].has("praat"):
				missie.stappen[nr]["praat"] = regels[nr]
