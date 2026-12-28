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
	"bas": {2: ["Bas: \"Pijn is gewoon zwakte die een taxi neemt!\""], 4: ["Bas: \"Ik zie zweet! Of huil je? Kevin huilde ook. Eerst.\""]},
	"oma": {1: ["Oma: \"Kijk niet naar Henks duim. Die heeft hij niet meer.\""], 3: ["Oma: \"Als je valt, red dan eerst het gehakt.\""]},
	"lijn1": {1: ["Bertus: \"Ik stop NERGENS voor! Behalve voor haltes. En oma's.\""], 4: ["Een passagier: \"Chauffeur, ik wilde er drie straten geleden al uit!\""]},
	"ijsco": {2: ["Ies: \"Ik verkoop al dertig jaar ijs, en ik heb nog NOOIT iemand laten winnen!\"", "Ies: \"De vorige die won, kreeg pistache. Niemand wil pistache.\""]},
	"baron": {2: ["Baron: \"Mijn auto kostte meer dan jouw hele familie!\"", "Baron: \"Ik rem nooit. Mijn butler remt voor mij!\"", "Baron: \"Waar IS mijn butler?\""]},
	"boef_bel": {1: ["Klaas: \"Ik heb geen bellen! TRING! Dat was mijn buik!\"", "Klaas: \"Mijn moeder zei nog: word tandarts!\""]},
	"boef_bus": {1: ["Loes: \"Klaas, rijdt daar iemand achter ons?\" Klaas: \"Nee joh. Al tien minuten niet.\"", "Klaas: \"Hij zwaait. Moet ik terugzwaaien?\""]},
	"boef_bewijs": {1: ["Loes: \"Ik ben niet zenuwachtig! IK BEN NIET ZENUWACHTIG!\"", "Loes: \"Als ik dit plan opeet, is er geen bewijs. Bah. Paarse inkt.\""]},
	"boef_sluip": {4: ["Snor op de radio: \"Alle wagens! Grijp die insluiper! ...O wacht. Hoe zag onze spion er ook alweer uit?\""]},
	"boef_slot": {1: ["Bonk: \"Vanavond gaan ALLE deuren open! En dan rennen we HEEL HARD WEG!\""], 5: ["Bonk: \"Ik ben niet dik! Dat is een airbag!\"", "Bonk: \"Weet je wat dit kost om over te spuiten?!\""], 6: ["Snor: \"Mannen, pak die held!\" \"Held, chef?\" \"BOEF zei ik! Boef!\""]},
	"boef_nep": {1: ["Deftig: \"Zit de verf goed? Aan het doek bedoel ik. Niet aan jou.\""], 4: ["Graaf Graai: \"Wie steelt er nou iets dat ik al eerlijk gestolen had?!\""]},
	"boef_sterren": {1: ["Kok Karel: \"Ik zie blauwe lampen! Zijn dat de proevers?\"", "Kok Karel: \"Ze hebben honden bij zich. Eten die ook mee?\""]},
	"boef_film": {2: ["Flop: \"Prachtig! Wat een acteurs! Ze lijken net écht boos!\""], 4: ["Flop: \"Meer gevoel! Denk aan iets zieligs! Aan je bankrekening!\""]},
	"ambulance2": {1: ["Dokter Dop: \"Wie is er het ergst aan toe? O, de chauffeur.\""], 4: ["Opa Hik: \"Hik!\" Tante Hoofdpijn: \"Nog één keer, en ik word de reden van je pijn.\"", "Dop: \"Niet vechten! Vechten is extra!\""]},
	"brand2": {1: ["Vonk: \"Vuur met vuur bestrijden hebben we geprobeerd. Daarom zijn het er nu vier.\""]},
	"vuilnis2": {1: ["Bombast: \"Mijn vrouw weet van niets. Mijn vrouw LEEST DIT TOCH NIET MEE?\""]},
	"boef_flits": {0: ["Sjaan: \"Tanden laten zien! Niet zo. Nu lijk je op mijn tandarts.\""]},
	"boef_sanne": {3: ["Klaas, in de kluis: \"Kun je iets harder kraken? Ik moet heel nodig.\""], 5: ["Sanne: \"Niet aan de sokken ruiken. Ik zei NIET... oké, ga maar even liggen.\""]},
	"ambulance1": {2: ["Meneer Teen: \"Is dat een ZAAG?\"", "Dop: \"Rustig maar, ik heb dit vaak gedaan. Op hout.\""], 4: ["Mevrouw Hoest: \"Miauw. Pardon.\""]},
	"brand1": {1: ["Ome Kees: \"Hij was nog zo jong.\" Hij heeft het over het worstje."]},
	"vuilnis1": {1: ["Fred: \"Oeh, een heel gebit! Dat is al het derde deze week.\""], 2: ["Een zak achterin: \"Hallo?\" Fred: \"Stil jij, je bent een pop.\""]},
	"ringen": {3: ["Vlerk: \"Dat rode lampje? Negeren. Als het zwart wordt, moet je bidden.\""], 6: ["Vlerk: \"Mijn vorige leerling kwam tot hier! Mooie krater trouwens, links.\""]},
	"luchtpost": {2: ["Pieter: \"Niet op mevrouw De Wit mikken! Weer raak. Ze gaat verhuizen, denk ik.\""], 4: ["Pieter: \"Hoor je geblaf? Zeg dat je geen geblaf hoort.\""]},
	"boeien": {3: ["Bubbels: \"Zie je een boot met blauwe lampjes? Zwaaien. En dan HEEL hard varen.\""], 7: ["Een pakketje lekt. De vissen eromheen zwemmen achteruit."]},
	"schatkaart": {3: ["Kees: \"Opa voer uit met tien man. Hij kwam terug met tien hoeden.\""], 6: ["Het skelet lijkt je aan te kijken. Net keek hij nog de andere kant op."]},
	"kokos": {1: ["Bert, van onder de tafel: \"Zijn ze weg? Wie zei dat? BEN JIJ EEN KOKOSNOOT?\""]},
	"pinguins": {1: ["IJspegel: \"Kijk ze recht aan. Wie het eerst knippert, is schuldig.\""], 2: ["Een pinguïn trekt langzaam zijn vleugel langs zijn keel. \"Noot noot.\""]},
	"glibber": {4: ["Gerda: \"Niet naar beneden kijken! Dan gaat Henk zwaaien.\""]},
	"snert": {2: ["Dirk over de radio: \"Ze vragen of ik van peterselie houd. Hoezo vragen ze dat?\"", "Dirk: \"Nu masseren ze me. Met BOTER!\""], 4: ["Dirk: \"NEEM ME MEE!\""]},
	"vloek": {2: ["Schepje: \"Voel je al iets? Bulten? Eén of twee?\""], 4: ["Schepje: \"Niet achterom kijken! Mijn collega keek achterom. En die spuugt nu.\""]},
	"duinrally": {2: ["Rita: \"Zie je die botten? Die dacht ook dat hij kon sturen!\""]},
	"vulkaan": {2: ["Politieradio: \"Zes verdachten in één bus. Eentje breit.\"", "Bas: \"Oma, je naald prikt.\" Oma: \"Weet ik.\""], 5: ["Kees: \"Vertrouw me, ik ben hier maar drie keer gezonken!\""], 13: ["Tim, achter Sanne: \"Hoor jij ook gerommel?\" \"Dat is Bas. Stil.\""]},
}


static func vul(m: Missies) -> void:
	for missie in m.lijst:
		var regels: Dictionary = ZINNEN.get(missie.id, {})
		for nr: int in regels:
			if nr < missie.stappen.size() and not missie.stappen[nr].has("praat"):
				missie.stappen[nr]["praat"] = regels[nr]
