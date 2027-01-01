# Turbo Stad 2 – Plan en voortgang

## Waar zijn we nu?
**Fase: bouwen.** Het plan is goedgekeurd (2026-12-21).
**Stap 1 t/m 12 zijn klaar (gepusht): deel B is af! Bezig met deel C: stap 13 (de grotere kaart) en stap 14 (vliegveld, vliegtuig en heli) zijn klaar. Stap 15 (boot, haven en eilanden) is ook klaar. Stap 16 (fiets, scooter en trein) is ook klaar. Stap 17 (huizen, garages, upgrades en eigen voertuigen) is ook klaar. Stap 18 (poppetjes vrijspelen en wisselen) is ook klaar. Stap 19 (verre landen met ticket, sneeuwscooter en buggy) is klaar. Stap 20 (dieren, politieheli, wegversperringen, omkleden) is klaar. Stap 21 (alle 40 missies) is klaar. Stap 22 (De Vulkaankraak) is klaar. Stap 23 (afwerking) is klaar. Bezig met deel E: stap 24 (leven, schade, ziekenhuis, gevangenis) is klaar, stap 25 (parachute en gadgets) ook; stap 26 (telefoonknop "Volgende missie" en meerijden met de bus) ook; stap 27 (dieren, deuren en een eigen huis per poppetje) ook; stap 28 (naar binnen) ook: deel E is af! Deel F (stap 29-32) ook.** Sinds 5a werkt Claude zelfstandig door: elke geteste stap wordt meteen gecommit en gepusht.
- 15b: haven met kade, kranen en vrachtschip, vier steigers (H op de kaart: Haven, Verstopwoud, Palmpje, Hete Hoed) met elk twee speedboten. Uitstappen kan op een steiger of vlak bij een strand. Gemeten: stad 3D 93 / 73 / 35, 2D 98 FPS; haven 3D 99 / 81 / 39, 2D 136 FPS.
- 15a: drie eilanden in het zuiden. Palmpje (palmen, strandhutjes), Hete Hoed (vulkaan met lava en rook) en een geheim eiland dat pas op de kaart komt als je het vindt. Daar ligt een schatkist met € 500. Gemeten in de stad: 3D 95 / 73 / 35, 2D 102 FPS.
- 14b: vliegtuig en heli besturen. Spatie = omhoog, Shift = omlaag (controller: linkerstick indrukken). Een vliegtuig heeft eerst vaart nodig; een heli kan overal opstijgen en landen, ook op daken. Vliegen levert geen stuntgeld op, en een missiedoel telt pas na de landing. Gemeten in de stad: 3D 95 / 74 / 36, 2D 104 FPS; tijdens een snelle vlucht (Middel) steeds 60 FPS, de grens van het scherm.
- 14a: Vliegveld Havermouth: startbaan van 340 m, platform, terminal, verkeerstoren, twee hangars en twee heliplekken (V op de kaart). Gemeten in de stad: 3D 96 / 75 / 37, 2D 102 FPS.
- 13b: Containerdam is een industriegebied: fabrieken met schoorstenen, loodsen, opslagtanks en gestapelde containers op beton. Kades en kranen komen bij stap 15 (boot en haven). Gemeten: stad 3D 95 / 75 / 37, 2D 102 FPS; haven 3D 104 / 84 / 42, 2D 140 FPS.
- 13a: de kaart is nu 2560 x 2560 m, met in het oosten het haveneiland (Containerdam en Havermouthaven). Een dam verbindt het met de stad. Rechte straten, plus een lus waar het vliegveld komt. Het oude eiland is gelijk gebleven, op de kust bij de dam na. Gemeten in de oude stad: 3D 96 / 74 / 36, 2D 103 FPS.
- 12: telefoon (T, controller rechterstick indrukken) met missies, je geld en opslaan. Missiesysteem: een missie is een lijstje stappen. De eerste 5: Pizza Panique (€ 80), Rondje Stad (€ 120), Taxi voor Tante Truus (€ 100), Buslading (€ 160), De Sprong van Mount Puf (€ 200). Lichtzuil bij het doel en een paarse route op de kaart. Nog een keer doen levert een kwart op. Gemeten: 3D 96 / 75 / 37, 2D 92 FPS.
- 11: geld (begin € 50): 70 briefjes in de stad (komen na 4 minuten terug), stuntbonus vanaf 0,9 s in de lucht, 10% boete als je gepakt wordt. Winkels (te voet, E voor de deur, niet met sterren): kledingwinkel Broek op Maat en kapper Knip en Weg bij City Platzak (6 kapsels, 8 kleuren, met draaiend voorbeeld) en Bas Biceps Gym (5 trainingen, sneller rennen). Alles wordt bewaard. Gemeten: 3D 95 / 72 / 36, 2D 86 FPS.
- 10: geluid. Motor met versnellingen, gierende banden, botsingen, landing, plons, sirene, toeter, autodeur, voetstappen, regen, vogels en krekels. Autoradio (R, controller RB) met Radio Platzak, Turbo FM, Kneus Klassiek (Bach) en Boer Bas FM. Volume van geluid en radio apart in te stellen. Alles zelf gemaakt met `gereedschap/maak_geluiden.py` (1,2 MB, geen licenties). Gemeten: 3D 98 / 76 / 37, 2D 93 FPS.
- 9b: weer dat vanzelf omslaat: zon, bewolkt, regen, mist, sneeuw (staat bij de klok, wordt bewaard). Regen: gladde natte straten, minder mensen, paraplu's. Sneeuw blijft liggen op grond, daken en bomen, met bandensporen op de weg; nog gladder. Mist: de politie ziet minder ver. Verkeer rijdt dan rustiger. Gemeten bij zon: 3D 96 / 73 / 35, 2D 90 FPS; bij regen: 94 / 73 / 36, 2D 93 FPS.
- 9a: dag en nacht. Een dag duurt 24 minuten (klok boven de minikaart, wordt bewaard). Zon en maan, oranje schemer, verlichte ramen, 166 lantaarns en koplampen, in 3D en 2D. 's Nachts minder mensen en verkeer, en de politie ziet minder ver. Gemeten overdag: 3D 97 / 74 / 36, 2D 96 FPS; om 23 uur: 97 / 76 / 38, 2D 108 FPS.
- 8: politie. Sterren (max 5) voor stelen, mensen aanrijden en botsen, als iemand het ziet. Per ster een politieauto met zwaailicht die je over de weg achtervolgt; agenten stappen uit als je te voet bent. Achter een gebouw of in een bosje raken ze je kwijt: dan zoeken ze, het balkje onder de sterren loopt leeg. Klemgezet = gepakt, en dan sta je voor het politiebureau (B op de grote kaart). Sterren worden bewaard. Gemeten (zonder achtervolging): 3D 98 / 73 / 35, 2D 97 FPS; een achtervolging met 3 wagens kost ongeveer 0,3 ms per tik extra. Heli en wegversperringen komen bij stap 20.
- 7: laadscherm, startmenu (de stad leeft op de achtergrond), 3 opslagvakken (ook automatisch elke minuut en bij afsluiten), pauzemenu (Esc, controller Start), instellingen (kwaliteit, volledig scherm, FPS-meter, geluid) en eigen toetsen kiezen. Gemeten: 3D 97 / 75 / 36, 2D 97 FPS.
- 6: ronde minikaart (draait mee in 3D), grote kaart (M, controller Back; het spel staat dan stil) en gebiedsnamen in beeld: Hoogbouwhausen, Rijtjesdorp, Villa Vervelingen, Mount Puf, Meer van Minder, Boskop-Bibber, Verstopwoud, Niksveld. Gemeten: 3D 97 / 75 / 36, 2D 96 FPS.
- 5c: buslijn 1 met 3 bussen, een ronde van 1,5 km en 9 haltes met bushokje en naam. Mensen wachten, stappen in en uit. Je kunt de bus ook stelen ("stadsbus"). Gemeten: 3D 105 / 80 / 37, 2D 102 FPS.
- 5b: stoplichten bij 21 kruispunten in de stad (waar een hoofdweg langs komt), met stopstrepen. Verkeer en voetgangers wachten op groen; jij mag door rood (politie komt bij stap 8). Voetgangers lopen de hoek om zonder het plein op te gaan. Gemeten: 3D 105 / 78 / 36, 2D 109 FPS.
- 5a: rijdend verkeer (Laag 10, Middel 17, Hoog 24; buiten de stad minder). Rijdt rechts, remt voor bochten, houdt afstand, stopt voor mensen en voor jou, wacht op zijn beurt bij kruispunten en rijdt om een lege auto heen. Te stelen als hij (bijna) stilstaat: de bestuurder stapt mopperend uit. Gemeten (Godot dicht): 3D 107 / 80 / 36, 2D 122 FPS.
- 4c: voetgangers op de stoep (Laag 16, Middel 28, Hoog 40; druk in het centrum, bijna niemand buiten de stad). Ze springen weg voor auto's, vallen om als je ze raakt, staan mopperend op en roepen iets in een tekstballonnetje. Alle voetgangers samen = één tekenopdracht.
- **Eerlijke FPS-meting (Godot dicht)**, 3D Laag / Middel / Hoog en 2D: 3c 127-132 / 86-92 / 47-48 en 202-215; 4a 124-129 / 88 / 46-47 en 211-218; 4b 116-124 / 83-86 / 41-44 en 180-191; 4c 113 / 84 / 40 en 130.
- 4b: ~300 geparkeerde auto's langs de straat (en soms bij een huisje buiten): gewone auto, sportwagen (snel), bestelbus (traag, zwaar) en taxi, elk met eigen maten en rijgedrag. Met E steel je ze; je oude auto blijft staan. Aangereden auto's glijden weg en draaien, naar hun gewicht. Alleen auto's in de buurt worden getekend (100/150/230 m).
- 4a: met E (controller: LB) stap je uit en in. Turbo Tim loopt, en rent met spatie/Shift (controller: X). In 3D draai je met links/rechts, in 2D loop je de kant op die je indrukt. Botsen tegen muren, bomen en de auto; van een dak vallen kan; het water in niet. De camera komt te voet dichterbij.
- 3d: bossen buiten de stad (loofbomen laag, dennen hoger op de berg), parken in de stad met bomen, bloemperken en bankjes, losse bomen in tuinen en velden. Tegen een stam bots je. In een bosje kun je rijden: je gaat langzamer en er staat "Verstopt!" in beeld (de politie van stap 8 gebruikt dat straks). In 2D worden kruinen boven de auto doorzichtig.
- Gemeten (met Turbo Stad 1 tegelijk open, dus te laag en met veel ruis), 3c -> 3d: 3D Laag 70 -> 57-61, Middel 56 -> 48-49, Hoog 31 -> 24-29 FPS; 2D 118 -> 89-109 FPS. Geheugen +1 tot 3 MB.
- 3c: ~380 gebouwen, met code gemaakt. Hoogbouw in het centrum (blokken, ronde torens, getrapte torens), flats eromheen, huizen met puntdaken in de woonwijken, af en toe een huisje of boerderij buiten de stad. Hier en daar een open plek voor parken (3d). City Platzak vlak bij het centrum, met etalages en een bord "City Platzak" boven de ingang (ook in 2D op het dak). Ramen tekent een shader (geen extra driehoeken).
- Botsen: de auto kaatst terug en remt af. Op platte daken kun je landen (bv. na een sprong). De 3D-camera schuift naar voren als er een muur tussen auto en camera staat.
- Gemeten (weer met het spel tegelijk open, dus te laag): 3D Laag ~44, Middel ~42, Hoog ~22 FPS; 2D ~71 FPS. Opstarten ~1 s langer (gebouwen maken); later een laadscherm (stap 7).
- Ideeën voor later: binnenkant van de blokken (tuinen, pleintjes), deuren, dakdetails.

- 3b: 36 wegen, ~9 km. Kronkelstraten in de stad (verschoven raster, hoofdstraten met strepen, kruispunten als asfaltplein), een kustweg rond het eiland, verbindingswegen die met A* om steile hellingen heen zoeken (naar west-, zuid- en oostkust, het meer en de bergvoet), en een bergweg met haarspeldbochten naar een uitzichtpunt op de top (~103 m). Wegen zijn nooit steiler dan 10-15%; het landschap past zich aan (taluds tot 34 m breed, vloeiend tussen haarspeldbenen).
- Naast de weg: max. 75% snelheid en minder grip.
- Landschap aangepast: gladde bergtop (kegel) voor de bergweg, rondere kammen, meer verplaatst naar (1160, 610).
- "Verre grond": één grof model van het hele eiland onder de chunks, zichtbaar waar (nog) geen chunk ligt. Gedetailleerde chunks alleen tot `detail_afstand` (Laag 200 / Middel 300 / Hoog 420 m).
- Gemeten (met het spel tegelijk open in de editor, dus te laag): 3D Laag ~54, Middel ~47, Hoog ~25 FPS; 2D ~97 FPS.
- (Het Kenney Car Kit-model kwam in stap 38.) Nog open: een eerlijke FPS-meting zonder tweede spel.

## Stappen
- [x] Leeg Godot-project aangemaakt (Godot 4.8, Compatibility)
- [x] Project op GitHub gezet (`banjoman-games/turbo-stad-2`)
- [x] De gebruiker vertelt over het spel
- [x] Het plan per onderwerp uitwerken
- [x] Poppetjes + stappenplan goedkeuren
- [x] Plan compleet

## Besluiten tot nu toe
| Onderwerp | Besluit |
|---|---|
| Relatie met Turbo Stad 1 | Vervolg, maar met **nieuwe code** (deel 1 dient alleen als inspiratie) |
| Weergave | **2D en 3D**, net als in deel 1 |
| Grafische stijl | **Mix**: gratis modellen waar het mooier is (auto's, vliegtuigen, poppetjes), en zelfgemaakt in code waar dat handig is (gebouwen, wegen) |
| Omvang | **Klein beginnen en laten groeien**: eerst een kern die goed werkt |
| 2D-weergave | **Echte 2D-tekeningen**: een aparte platte wereld, zoals in deel 1 (alles wordt dus twee keer gemaakt) |
| Computer | **Allebei**: mooi op een snelle pc, en het moet ook draaien op de oude laptop (zie "Prestaties") |
| Vervoer | **Auto's** (gewoon, sport, bus, politie, taxi), **vliegtuig en heli**, **boot**, **trein**, **fiets en scooter** |
| Kaartgrootte | **3-4x zo groot** als deel 1 (dat was 130x90 tegels): een land met meerdere steden en wegen ertussen. Let op de prestaties op de laptop (alleen tekenen/bijwerken wat dichtbij is) |
| Gebieden vasteland | **Centrum en hoogbouw** (City Platzak, ronde torens), **woonwijken**, **bos en natuur** (meer, heuvels, bosjes), **haven en industrie** (containers, fabrieken, luchthaven). Elk gebied krijgt een grappige naam in beeld |
| Wegen | **Kronkelig**: bochtige wegen die over het landschap lopen (geen strak raster). Wegen worden lijnen/curves met een breedte, geen tegels |
| Eilanden bereiken | **Allebei**: eilanden dichtbij bereik je zelf door te vliegen of te varen (zelfde kaart), verre landen met een ticket op het vliegveld |
| Eilanden | **Palmpje** (tropisch), **Brrrland** (sneeuw), **Zandbak** (woestijn), **Hete Hoed** (vulkaan), **geheim eiland** (naam volgt). Dichtbij (zelf vliegen/varen) = Palmpje en Hete Hoed; ver weg (ticket) = Brrrland en Zandbak; het geheime eiland ligt verstopt dichtbij en is pas te vinden na een bepaalde missie |
| Gebiedsnamen | Claude's voorstellen: **Hoogbouwhausen** / **Torenkoek** (centrum), **Rijtjesdorp** / **Villa Vervelingen** (woonwijken), **Boskop-Bibber** / **Verstopwoud** (bos), **Containerdam** / **Havermouthaven** (haven). Meer namen bedenken we als de kaart er is |
| Verhaal/missies | **Mix van alles**: grappige klusjes, races, bezorgen, achtervolgingen en een beetje boef |
| Eindmissie | **De Vulkaankraak**: met **alle poppetjes samen** een schat van het vulkaaneiland halen, met de politieheli achter je aan. Er moet dus een **vulkaaneiland** in het spel komen |
| Land | Het hele land heet **Turbo Stad** |
| Poppetjes | Je **begint met 1**. Via missies speel je er **5** vrij, en daarna kun je ermee wisselen. Elk poppetje heeft een **eigen talent**, dat nodig is bij de Vulkaankraak (zie hieronder) |
| Politie | **Sterren** zoals in deel 1, plus een **zichtlijn**: uit zicht gaat de politie **zoeken**, en je kunt je verstoppen in bosjes en bossen. Bij veel sterren komen er een **politieheli** en **wegversperringen**. Je **omkleden of een ander kapsel** laat je sterren zakken |
| Kopen | **Kleding en kapsels**, **huizen en garages**, **auto's en upgrades**, een **eigen vliegtuig, boot en heli** |
| Levendig | **Weer en tijd** (regen, mist, sneeuw, dag/nacht; bij regen minder mensen en paraplu's), **mensen met een dagritme**, **verkeer dat reageert** (stoplichten, bushaltes, files, ambulances), **dieren en details** (vogels, honden, eenden, wuivende bomen) |
| Besturing | **Toetsenbord en controller** (gamepad) |
| Geluid | **Gratis geluiden en muziek** (bv. Kenney-audio) |
| Menu's | **3 opslagvakken**, **telefoon**, **grote kaart en minikaart** (met gebiedsnamen), **instellingen** (geluid, kwaliteit, besturing) |

## Poppetjes (bedacht door Claude, goedgekeurd)
| Poppetje | Hoe krijg je het? | Talent | Rol in de Vulkaankraak |
|---|---|---|---|
| **Turbo Tim** | Startpoppetje | Alleskunner, beste coureur (auto's sturen strakker) | Rijdt de vluchtauto naar de haven |
| **Pien Propeller** | Missie op het vliegveld | Piloot: vliegtuig en heli vliegen sneller en stabieler | Vliegt de heli met de schat weg van de vulkaan |
| **Kapitein Kees Kabeljauw** | Missie in de haven | Boten varen sneller, kent de zeeroutes | Brengt het team per boot naar Hete Hoed |
| **Sanne Slot** | Missie in Hoogbouwhausen | Kraakt sloten en kluizen sneller | Kraakt de schatkluis in de vulkaan |
| **Bas Biceps** | Missie bij de sportschool | Supersterk: duwt dingen weg en rent langer | Duwt de steenblokken voor de vulkaangrot weg |
| **Oma Snelvoet** | Missie in Rijtjesdorp | De politie verdenkt haar niet (krijgt langzamer sterren), en ze kan zich overal verstoppen | Leidt de politie af en lokt de heli de verkeerde kant op |

## Prestaties (harde eis)
- **Laptop om op te testen**: Intel Xeon E3-1200 v5, **Intel HD Graphics 510**, **3,7 GB RAM**. Het spel moet hierop soepel draaien.
- Het project staat bewust op de **Compatibility-renderer** (OpenGL), en dat blijft zo.
- In het spel komt een **kwaliteitsinstelling** (bv. Laag / Middel / Hoog), met kijkafstand, schaduwen, aantal mensen en auto's, effecten (regen, deeltjes) en resolutieschaal.
- Gevolgen voor de bouw:
  - De grote kaart wordt opgedeeld in **stukken (chunks)**. Alleen wat dichtbij is, wordt geladen, getekend en bijgewerkt.
  - Weinig geheugen: alleen **low-poly modellen** en kleine textures, en het geheugengebruik houden we in de gaten.
  - Na elke grote stap **meten we de FPS en het geheugengebruik** op de laptop.

## Wensen van Benjamin (ronde 1)
- **Zelfde stijl** als Turbo Stad 1, maar **uitgebreider** dan het oude spel.
- **Nieuwe poppetjes** (personages).
- **Andere missies**: **40 gewone missies** plus **1 grote eindmissie**.
- Weer een **vliegveld**, en **andere eilanden** om naartoe te gaan.
- **Mooiere vliegtuigen**.
- **Winkelcentrum** in de stijl van City Plaza Nieuwegein, met een bord **"City Platzak"** bij de ingang.
- **Kapper**: haar in andere kleuren en stijlen kopen.
- **Sportschool**.
- **Levendiger en echter**: de stad reageert op wat er gebeurt. Voorbeeld: als het regent, lopen er minder mensen op straat.
- **Grotere kaart**, verdeeld in gedeeltes (wijken/steden). Kom je in een ander gedeelte, dan verschijnt de **grappige naam** van die plek in beeld.
- **Poppetjes vrijspelen**: bepaalde missies leveren een nieuw poppetje op. Daarna kun je ook met dat poppetje spelen (wisselen).
- **Afwisselende gebouwen**: niet alleen vierkant, ook **ronde gebouwen** (en andere vormen), zodat het niet saai is.
- **Heuvels en hoogteverschillen** (wens van 2026-12-21): het landschap is niet plat, met heuvels vooral in het bos- en natuurgebied (en op eilanden zoals de vulkaan). De stad zelf blijft grotendeels vlak. Auto's rijden echt omhoog en omlaag. In 2D worden heuvels zichtbaar met schaduw en hoogtelijnen.
- **Verstoppen voor de politie**: in parken staan **bosjes** en er zijn ook **bossen**. Heeft de politie je nog niet gezien, dan kun je je daar verstoppen en vindt de politie je niet.

## Nog te bespreken
- Later, tijdens het bouwen: de 40 missies uitwerken en de naam van het geheime eiland

## Stappenplan bouwen (goedgekeurd)
Elke stap is klein genoeg voor één sessie. Na elke stap test de gebruiker het spel, en pas na goedkeuring gaan we verder. Elke stap werkt meteen in **2D én 3D**.

**Deel A – De basis**
1. ✅ Projectopbouw + één auto die rijdt op een klein testveld; wisselen tussen 2D en 3D (V); toetsenbord + controller.
2. ✅ FPS- en geheugenmeter + kwaliteitsinstelling (Laag/Middel/Hoog), meteen getest op de laptop.
3. ✅ De wereld, in deelstappen:
   - 3a. ✅ **Landschap met hoogteverschil**: eiland met heuvels, een vlak stuk voor de stad, een meer, strand en zee. Chunks (64 m) die alleen dichtbij worden geladen, met LOD. De auto rijdt de heuvels op en af. 2D: hoogte zichtbaar met schaduw en hoogtelijnen (shader).
   - 3b. ✅ **Kronkelige wegen** over het landschap (curves met breedte, kruispunten).
   - 3c. ✅ **Gebouwen** langs de wegen, ook ronde torens en andere vormen, waar je tegen botst.
   - 3d. ✅ **Parken, bomen en bosjes** (bosjes: je kunt erin om je te verstoppen).
4. ✅ Te voet, in deelstappen:
   - 4a. ✅ **Uitstappen, lopen, rennen en instappen**.
   - 4b. ✅ **Geparkeerde auto's** langs de straat, die je kunt stelen.
   - 4c. ✅ **Voetgangers** op de stoep, die wegspringen als je eraan komt.
5. ✅ Verkeer, in deelstappen:
   - 5a. ✅ **Rijdende auto's** die elkaar, voetgangers en jou ontwijken.
   - 5b. ✅ **Stoplichten** bij de grote kruispunten.
   - 5c. ✅ **Bussen** met haltes.
6. ✅ HUD, minikaart, grote kaart en gebiedsnamen in beeld.
7. ✅ Startmenu, 3 opslagvakken, pauzemenu, instellingen.

**Deel B – Een levende stad**
8. ✅ Politie: sterren, zichtlijn, zoeken, verstoppen in bosjes.
9. ✅ Dag en nacht + weer (regen = minder mensen, paraplu's).
10. ✅ Geluid en muziek (gratis geluiden, radio).
11. ✅ Geld + City Platzak (met het bord), kapper, kleding, sportschool.
12. ✅ Telefoon + missiesysteem + de eerste 5 missies.

**Deel C – Het hele land**
13. ✅ De kaart uitbreiden naar alle vier de gebieden (3-4x deel 1), **met heuvels** in het bos- en natuurgebied.
14. ✅ Vliegveld, vliegtuig (mooie modellen) en heli.
15. ✅ Boot, haven, eilanden dichtbij (Palmpje, Hete Hoed, geheim eiland).
16. Trein met stations, fiets en scooter.
    - 16a (klaar): fietsen en scooters bij haltes, winkels, haven en vliegveld; je ziet je poppetje erop, en na een harde klap val je eraf.
    - 16b (klaar): viaduct van de stad via Niksveld en Containerdam naar het vliegveld, vier stations met trappen, twee treinen (dienstregeling), meereizen voor € 2, T op de kaart.
17. Huizen, garages, auto-upgrades, eigen vliegtuig/boot/heli kopen.
    - 17a (klaar): zes huizen te koop (W op de kaart) met samen 13 garageplekken, slapen tot 8 uur, eigen auto's laten klaarzetten, gestolen auto op je naam zetten (halve prijs), autozaak Blik op Wielen (D) om te kopen en te verkopen (40%).
    - 17b (klaar): werkplaats Sleutel & Zoon (G; in de stad en in Containerdam) met motor, remmen en banden in 3 niveaus (€ 150/300/450) en overspuiten (€ 60); Vleugels van Wim op het vliegveld (heli € 2500, vliegtuig € 3000) en Boten van Bonnie op de kade (€ 900). Gemeten met de editor open: 84 / 67 / 32, 2D 84 FPS; stap 16 onder dezelfde omstandigheden 87 / 67 / 33, 86.
18. Poppetjes vrijspelen en wisselen.
    - (klaar): zes poppetjes met eigen uiterlijk en talent, wisselen via "Mijn team" in de telefoon (niet met sterren), en vijf missies om ze vrij te spelen: De Kat in de Wolken (Pien), Kabeljauw Overboord (Kees), Kluis zonder Sleutel (Sanne), Rennen met Bas (Bas) en Oma's Gehaktballen (Oma). Er zijn nu 10 missies. Gemeten: 90 / 70 / 34, 2D 90 FPS, 154-165 MB.
19. Verre eilanden met ticket (Brrrland, Zandbak).
    - 19a (klaar): Krappe Stoel Airlines op het vliegveld (heen € 100, terug gratis), een vlucht met praatjes van de piloot, en twee landen met vliegveld, dorp, rondweg, verkeer, mensen en eigen weer. Brrrland: altijd sneeuw, iglo's, reuzensneeuwpop, De Snotterhorn, spekglad Glibbermeer. Zandbak: duinen, cactussen, piramides, sfinks, markt, oase, zandstorm. Gemeten: thuis 87 / 68 / 33, 2D 88 FPS; Brrrland 97 / 86 / 44, 2D 122; Zandbak 98 / 95 / 42, 2D 164. Geheugen 154-169 MB, laden + 0,35 s.
    - 19b (klaar): sneeuwscooter (Brrrland) en woestijnbuggy (Zandbak). Gratis te leen bij het vliegveld, het dorp, het meer/de oase en de berg/piramides; naast de weg net zo snel als erop. De buggy is ook te koop bij de autozaak (€ 800). Gemeten: thuis 87 / 69 / 33, 2D 88 FPS; Brrrland 99 / 89 / 43, 2D 130; Zandbak 98 / 91 / 43, 2D 161. Geheugen 157-170 MB.

**Deel D – Afmaken**
20. Dieren en details; politieheli en wegversperringen; ontsnappen door je om te kleden.
    - 20a (klaar): tien soorten dieren (hond, kat, duif, eend, meeuw, koe, schaap, hert, pinguïn, kameel), elk op hun eigen plek. Ze springen altijd op tijd weg, een koe houdt je auto flink tegen, duiven vliegen op, en je kunt ze aaien met E (een hond of pinguïn loopt dan 40 s mee). Eigen geluiden. Bomen wuiven in de wind. Gemeten: 84 / 65 / 32, 2D 84 FPS, 161-171 MB.
    - 20b (klaar): vanaf 3 sterren een politieheli met zoeklicht (ziet je van bovenaf, niet in een bosje; moet na 55 s tanken), vanaf 4 sterren wegversperringen op de weg voor je (rammen of eromheen). Allebei op de minikaart.
    - 20c (klaar): omkleden tegen sterren. Ook met sterren mag je naar de kledingwinkel, de kapper en je eigen huis, maar alleen als ze je niet zien. Elk nieuw ding (shirt, broek, kapsel, haarkleur) scheelt een ster; thuis is omkleden gratis (2 sterren). Gemeten: 85 / 65 / 32, 2D 83 FPS, 162-172 MB; stilstaand met heli, versperring en 0-2 politieauto's 69 / 53 / 26, 2D 67 (zelfde plek zonder politie: 79 / 57 / 29, 2D 73).
21. De rest van de 40 missies.
    - (klaar): 30 nieuwe missies, dus nu 40. In de telefoon staan ze per groep: Turbo Stad (10), Klusjes (10: hondjes, kranten, taart, race tegen de bus...), Boefjes (10: het verhaal van de Klunsbende en de Grote Bel, plus vier losse) en Verre reizen (10: vliegen, varen, Palmpje, Brrrland, Zandbak). Nieuwe soorten opdrachten: rammen of klemrijden, volgen, schaduwen, racen tegen iemand, dieren aaien, een snelheid halen, met de trein, sluipen zonder sterren. Sommige missies gaan pas open na een andere missie, met een bepaald poppetje of in een ver land. Bij het politiebureau staat nu altijd een politieauto. Getest met een script dat de speler verplaatst; nog niet allemaal echt gespeeld, dus tijden en moeilijkheid nalopen in stap 23. Gemeten: 84 / 65 / 32, 2D 83 FPS, 164-174 MB; opstarten ongeveer 0,14 s langer.
22. De Vulkaankraak.
    - (klaar): de eindmissie met alle zes poppetjes (pas te spelen met het hele team). Tim rijdt de vluchtbus naar de haven, Kees vaart door de mist, Oma lokt de politieheli weg, Bas duwt de stenen voor de grot kapot, Sanne kraakt de kluis met de Gouden Frikandel, de vulkaan barst uit en Pien vliegt weg met de politieheli achter zich aan. Feest op het dak van City Platzak, een gouden sportwagen als cadeau, € 5000 en een eindscherm met aftiteling. Het team loopt met je mee. Tussenpunten: na een mislukking ga je verder via de telefoon. Gemeten in de stad: 83 / 65 / 32, 2D 81 FPS, 167-178 MB.
23. Afwerking: balans, bugs, prestaties nalopen op de laptop.
    - (klaar): twee foutenjachten (spellogica en beeld/menu's), alle gevonden fouten gerepareerd: opgesloten in de vulkaangrot, heli's die in de lucht bleven hangen of onder water vlogen, dieren die niet terugkwamen, spookauto's, lege steigers en vliegveld, toetsen kiezen dat de besturing sloopte, meldingen die elkaar wegdrukten, tekst door de sterren, geen missiedoel op de kaart van de verre landen, politiebureau zonder naam in 2D.
    - Missieroutes 15% korter; krappe missietijden ruimer; tegenstanders in de races iets langzamer.
    - Sneller: auto's en grond worden alleen bijgewerkt als er iets verandert. Gemeten: 91 / 71 / 36 (was 83 / 65 / 32), 2D 82 FPS, 168-178 MB.
    - Nog door de speler zelf te proberen: een echte controller, de geluiden, en of de missies leuk moeilijk zijn.

**Deel E – Meer te beleven** (gevraagd op 2026-12-23)
24. Leven, schade, ziekenhuis en gevangenis.
    - 24a (klaar): levensbalk (vallen, harde klappen, aangereden worden, lava; komt langzaam terug) en een schadebalk als je in een voertuig zit. Een kapot voertuig rijdt langzamer, rookt en valt stil; maken kan bij Sleutel & Zoon.
    - 24b (klaar; gemeten 89 / 74 / 35, 2D 80 FPS, 171-183 MB): ziekenhuis (Z op de kaart): is je leven op, dan word je daar wakker.
    - 24c (klaar): gevangenis De Kromme Tralie op het haveneiland (C op de kaart). Gepakt = de cel in: 15 s plus 9 s per ster. Borg met E (€ 15 plus € 20 per ster), of de tralies en daarna de poort openwrikken (Bas en Sanne 3x zo snel; dan 2 sterren). Netjes vrij = je auto staat voor de poort. Gemeten: stad 90 / 72 / 37, 2D 80 FPS; haven 98 / 81 / 41, 2D 103; 174-186 MB.
25. (klaar) Springen, parachutes en gadgets.
    - Met E spring je altijd uit een vliegtuig of heli; het toestel landt vanzelf. Zonder parachute doet de val pijn (12 m = nog 47 leven, van heel hoog = ziekenhuis). E tijdens het vallen = parachute open, sturen kan. In zee = aanspoelen op het dichtstbijzijnde strand.
    - Gekke Gerrits Gadgets (X op de kaart): in de stad en op het vliegveld. Parachute € 25, pleisterdoos € 20, rookbom € 40, springschoenen € 180, rolschaatsen € 120. Kiezen in de telefoon (Rugzak), gebruiken met G (controller: RB, te voet).
    - Gemeten: 89 / 72 / 36, 2D 80 FPS, 175-187 MB.
26. (klaar) Telefoon en bus.
    - Grote groene knop "Volgende missie": meteen het verhaal en de beloning zien, met Start!, Een andere missie of Later. De hele lijst staat onder "Alle missies".
    - Meerijden met lijn 1 (€ 2): wacht bij een halte (de teller zegt ongeveer hoe lang nog, meestal een halve minuut), E = instappen, E bij de volgende halte = uitstappen. Met sterren mag je er niet in.
    - Gemeten: 88 / 73 / 36, 2D 81 FPS, 176-187 MB. Alle 9 haltes getest.
27. (klaar) Dieren, deuren en huizen.
    - Dieren aanrijden: ze rollen om, liggen even te spartelen met sterretjes boven hun kop en staan weer op (nooit gewond). Soms springen ze nog op tijd weg. Een koe of kameel remt je auto flink af.
    - 569 gebouwen hebben een voordeur aan de straatkant: huisdeuren, glazen deuren bij flats en roldeuren bij loodsen. In 2D ligt er een deurmat. Winkels en missies beginnen nu ook echt bij die deur.
    - Elk poppetje koopt zijn eigen huis (6 huizen, 6 poppetjes, hoogstens een per poppetje). Groen = van jou, blauw = van een teamgenoot (op bezoek, garage gebruiken). Verhuizen: 80% van de prijs terug. De garages zijn van het hele team. Oude vakken worden vanzelf verdeeld.
    - Gemeten: 90 / 71 / 35, 2D 79 FPS, 177-188 MB.
28. (klaar) Naar binnen.
    - Alle winkels, de zes huizen, het ziekenhuis en de vertrekhallen (thuis, Brrrland, Zandbak) hebben een echte kamer waar je in rondloopt, in 2D en 3D. E bij de deur = naar binnen; door de deur lopen (of E) = naar buiten. Gele ringen = hier kun je iets doen; bij de balie gaat het winkelscherm open.
    - Vertrekhal: vertrekbord, gate, bagageband, wachtende reizigers en een balie voor je ticket. Ziekenhuis: na een knock-out word je naast je bed wakker; Zuster Pleister maakt je beter voor € 25. Een huis dat te koop staat mag je eerst bekijken (met makelaar), en bij een teamgenoot thuis zit die er zelf.
    - Zolang je binnen bent staat de straat stil (ook de tijd van een missie), net als eerst bij het winkelscherm.
    - Gemeten: buiten 90 / 73 / 34, 2D 80 FPS, 179-191 MB; in de vertrekhal 128-134 FPS (3D, Middel) en 102-104 (2D). Alle 20 deuren getest.

**Deel F – Nog meer wensen** (gevraagd op 2026-12-24)
29. (klaar) Zwemmen: loop gewoon de zee of een meer in. Ondiep = waden, diep = borstcrawl (turbo = sneller, Kapitein Kees is het snelst). Tegen een steiger of kade aan zwemmen = eropklimmen, uit de boot stappen kan nu ook op zee, en E = de reddingsboot brengt je naar het strand (niet met sterren). In zee vallen = verder zwemmen.
30. (klaar) Mooiere huizen: bakstenen of planken, witte kozijnen met kruis, gekleurde luiken, vensterbanken, dakpannen, dakgoten, schoorstenen, dakkapellen, een afdakje boven de deur en bloembakken. Flats krijgen een dakrand, een luifel en vaak balkons. Ook in 2D (dakkapel, schoorsteen, rijen pannen).
    - Gemeten: 90 / 71 / 36, 2D 82 FPS, 180-192 MB (alles zit in dezelfde mesh en shader, dus evenveel tekenopdrachten).
31. (klaar) Wissel je op de telefoon van poppetje, dan sta je in het huis van dat poppetje, naast het bed. Geen huis? Dan loopt het ergens in de stad of op het haveneiland op straat, elke keer ergens anders. Tijdens een missie wissel je gewoon op je plek.
32. (klaar) Politiebureau: gepakt met 1 t/m 4 sterren = een cel op het bureau (straf 15-30 s, borg € 20-50, of de tralies openwrikken en langs de slapende Inspecteur Snor sluipen). Je kunt er ook gewoon op bezoek (B op de kaart). Met 5 sterren ga je naar de gevangenis: daar lopen drie bewakers over het plein. Het gele licht is wat ze zien; verstop je achter de stapels kratten en ren niet. Gezien = terug in de cel en 10 s extra straf.
    - Getest: vanuit elke cel is er een ongeziene route naar de poort. Gemeten: 91 / 71 / 35, 2D 82 FPS, 183-195 MB.
    - Nog te proberen door de speler: is het ontsnappen leuk moeilijk? (`ZICHT`, `HOEK` en `LOOP` bovenaan `bewakers.gd`)

**Deel G – Boeren, hekken en echte prijzen** (gevraagd op 2026-12-24)
33. (klaar) Daken: de topgevels stonden omgekeerd (je keek erdoor naar binnen) en daken kregen hun licht van onderen. Nu dicht, met een onderkant onder de dakrand, en er blijft weer sneeuw op liggen.
34. (klaar) Vliegveld: de ingangen (tickets, Wim en Gekke Gerrit) zitten nu aan de straatkant. Er staat een gaashek omheen. Loop ertegenaan en blijf lopen = eroverheen klimmen (agenten kunnen dat ook!). De poort gaat open met een eigen vliegtuig of heli, met een politieauto, en van binnenuit altijd.
35. (klaar) 16 boerderijen met een schuur, silo, hooibalen, een wei met hek en koeien, en een akker met mais, kool of zonnebloemen. Op elk erf lopen een boer en een boerin met strohoed van klusje naar klusje. Op de kaart zie je de weilanden (groen) en akkers (bruin).
36. (klaar) Rijd je een koe of schaap (of de boer zelf) omver en ziet een boer dat, dan rent hij achter je aan met zijn hooivork. Hij klimt over hekken, prikt in je broek of in je auto, en is na drie prikken tevreden. Wegrijden of in zee springen helpt ook.
    - Gemeten: 89 / 71 / 35, 2D 82 FPS, 187-201 MB. Het laden duurt ongeveer 1 seconde langer.
37. (klaar) Realistische prijzen, met puntjes (€ 1.450.000). Huizen van € 95.000 tot € 1.450.000, een gewone auto € 23.950, sportwagen € 129.000, heli € 465.000, fiets € 650, kapper € 32 tot € 65, bus € 3. Missies leveren € 16.000 tot € 60.000 op, de Vulkaankraak € 2.500.000. Je begint met € 500. Spaargeld in oude vakken wordt één keer omgerekend (x 200). Het ziekenhuis kost hoogstens € 385.
    - Gemeten: 89 / 72 / 36, 2D 83 FPS, 187-201 MB.
38. (klaar) Mooiere automodellen uit de Kenney Car Kit (gratis, CC0): sedan, terreinwagen, gezinsauto, pick-up, busje, coupé, hatchback, taxi, politieauto en bestelbus. In de autozaak kies je het model, overspuiten werkt nog, en in 2D zie je dezelfde auto's van bovenaf. De stadsbus is in code opnieuw gemaakt (zit niet in de Car Kit).
    - Gemeten: 87 / 70 / 34, 2D 82 FPS, 201-214 MB.
39. (klaar) Wielen draaien mee met de snelheid en de voorwielen sturen, ook bij het verkeer, de bus, de buggy en de fietsen. De velgen hebben spaken.
40. (klaar) Elke boerderij heeft een tractor (groen, rood, blauw of geel). De boer rijdt er rondjes mee over de akker. Steel je hem of ram je hem, dan komt hij achter je aan. Tractors rijden 40 km/u, gaan overal doorheen en zijn te koop voor € 74.500.
    - Gemeten: 87 / 67 / 32, 2D 82 FPS, 188-202 MB.
41. (klaar) Ambulance, brandweerauto en vuilniswagen rijden mee in het verkeer en doen hun werk. Rijd je iemand hard omver, dan komt de ambulance met een dokter. Is je auto kapot (nu met vlammen), dan komt de brandweer blussen en rijdt hij weer. De vuilniswagen haalt overdag zakken op. Je kunt ze zelf besturen: G = sirene (ook in de politieauto), en dan gaan auto's voor je aan de kant. Bij het ziekenhuis staat altijd een ambulance.
    - Gemeten: 85 / 65 / 33, 2D 81 FPS, 190-203 MB.
42. (klaar) Zes missies "Sirenes en stank": twee met de ambulance (patiënten ophalen en heel naar het ziekenhuis brengen), twee met de brandweer (vuurtjes blussen) en twee met de vuilniswagen (zakken ophalen). De wagen staat klaar; je maat stapt zelf uit. Er zijn nu 47 missies.
    - Gemeten: 85 / 66 / 33, 2D 81 FPS, 191-204 MB.
43. (klaar) Brandweerkazerne naast het politiebureau (K op de kaart): een hal waar je in rijdt, twee roldeuren die vanzelf opengaan (met geluid), een slangentoren en altijd een brandweerauto. De brandweermissies beginnen hier.
    - Gemeten: 82 / 66 / 32, 2D 80 FPS, 196-209 MB (de vorige versie op hetzelfde moment: 84 / 67 / 33 / 82).
44. (klaar) Drie brandweermannen lopen rond in de kazerne. Bij brand gaat de bel, rennen ze naar de wagen, rijden ze door de roldeur naar buiten, blussen ze en steken ze achteruit weer in. Af en toe brandt er een prullenbak in de stad; blus je die zelf met een brandweerauto, dan krijg je € 2.500.
    - Gemeten: 83 / 65 / 33, 2D 78 FPS, 197-211 MB.
45. (klaar) Slaapkamer boven de brandweerkazerne, met ladder en werkende glijpaal. 's Nachts (22:00-6:30) slapen de mannen; bij alarm glijden ze naar beneden. De speler kan er ook op en af. Springen (F, controller A), ook binnen.
    - Controller: A = springen, B = E, X = kaart, Y = telefoon. Daardoor verhuisd: turbo/rennen/stijgen naar LB, 2D/3D naar Back; gas en rem alleen nog op RT en LT.
    - Gemeten: 79 / 63 / 31, 2D 77 FPS, 199-212 MB (de vorige versie op hetzelfde moment: 80 / 64 / 32 / 78).
46. (klaar) Controllerknoppen in beeld: speel je met de controller, dan staat links wat A, B, X en Y nu doen en staan in alle teksten de knoppen ("B = instappen"). Bij het toetsenbord komen de toetsen vanzelf terug. In een voertuig is A boost (vliegtuig en heli: omhoog); LB werkt ook nog.
    - Gemeten: 81 / 65 / 32, 2D 79 FPS (de vorige versie op hetzelfde moment: 81 / 65 / 32 / 78).
    - Opgelost: bij B en A klikte er van alles buiten het spel aan. Op de laptop maakt `xserver-xorg-input-joystick` van de controller ook een muis (knuppel = pijl, A = linkerklik, B = middelklik). Het spel houdt de muis nu vast zolang je met de controller speelt en negeert die nepklikken; een toets of de echte muis geeft de pijl terug. Bevestigd door de speler: de tabs zijn weg.
47. (klaar) Winkelnamen en trillen.
    - De naamborden boven de deuren draaien nog steeds naar je toe, maar nooit meer met een rand de muur in (alle 19 borden van 24 kanten getest).
    - De controller trilt bij botsen, hard landen, vallen, aangereden worden en zachtjes bij turbo. Uit te zetten bij Instellingen ("Controller trilt"). Let op: de Logitech F310 van de speler heeft zelf geen trilmotoren (de F510 en F710 wel), dus het trillen is nog nooit echt gevoeld.
    - Gemeten terwijl er in Firefox een video speelde: 46-66 / 49-50 / 21-25, 2D 58-64 FPS; de vorige versie op hetzelfde moment 44-64 / 34-51 / 12-23 / 39-60. Dus niet trager; met een rustige laptop nog een keer meten.
48. (klaar) Het beeld schudt bij harde klappen (vanaf ongeveer 20 km/u), harde landingen en als je pijn hebt, in 3D en 2D. Harder = meer. Uit te zetten bij Instellingen ("Beeld schudt").
    - Gemeten (stap 47 en 48 samen, rustige laptop): 79 / 64 / 31, 2D 77 FPS, 199-212 MB.
49. (klaar) Zelf brandweer spelen: klim in de kazerne (K op de kaart) naar de slaapkamer en druk op E bij het gele bed. Je slaapt tot de bel gaat, glijdt langs de paal, springt in de wagen (hij wacht 45 s) en rijdt mee naar een brand met vier vuurtjes. Kijk naar het vuur om te spuiten; de slang komt tot 35 m van de wagen. Loon € 7.500, plus € 2.500 als je binnen 25 s in de wagen zit. Daarna rijd je mee terug, of je loopt weg.
    - Getest: 14 diensten met elke keer een andere brand; de rit duurt 21 tot 48 s. Niet tijdens een missie of met sterren.
    - Gemeten: 79 / 64 / 32, 2D 78 FPS, 200-213 MB.
50. (klaar) Ambulancedienst: ga het ziekenhuis in (Z op de kaart) en druk op E bij Dokter Prik. Rijd zelf met sirene naar een patiënt, stop ernaast en breng hem heel terug. Daarna komt de volgende, steeds ergens anders en met iets minder tijd. Tien grappige patiënten; hoe breekbaarder, hoe minder vaak je mag botsen. De eerste rit levert € 3.000 op, elke rit € 1.000 meer (tot € 12.000), plus fooi voor de tijd die over is. Drie missers = dienst voorbij. Het record wordt bewaard.
    - Gemeten: 77 / 63 / 32, 2D 77 FPS, 200-214 MB.
51. (klaar) Politiedienst: ga het politiebureau in en druk op E bij Inspecteur Snor. Vang boeven in de politieauto: een dief te voet (stap uit en ren erachteraan; na een tijdje wordt hij moe), een vluchtauto (drie keer rammen, dan rent de boef weg) of een hardrijder (tien seconden vlak achter hem blijven = bon). Gepakte boeven breng je naar het bureau. Geen sterren tijdens je dienst, maar brokken maken kost € 500. Drie missers = dienst voorbij; het record wordt bewaard.
    - Gemeten: 79 / 63 / 31, 2D 78 FPS, 202-215 MB.
52. (klaar) Vuilnisdienst: Fred Stank staat naast zijn vuilniswagen (F op de kaart); praat met hem met E. Stop naast de zakken, Fred gooit ze erin, en breng alles naar de stort zonder te veel te botsen (anders vliegt de klep open). Elke twee rondes een plek meer (3 tot 6) en iets minder tijd. Soms vindt Fred iets dat geld waard is. Drie missers = dienst voorbij; het record wordt bewaard.
    - Gemeten: 78 / 63 / 31, 2D 76 FPS, 202-216 MB. Ambulancedienst: ruimere tijden.
53. (klaar) Taxidienst: Taxi Toon staat bij zijn taxi (X op de kaart); praat met hem met E. Stop naast de zwaaiende passagier, dan stapt hij in. Tien gekke passagiers met vijf soorten wensen: haast, niet schudden (taart), 100 km/u rijden, "volg die auto!" en langs bekende gebouwen. Aan het eind krijg je een cijfer: elke harde klap kost een punt, een hoog cijfer geeft fooi. Drie missers = dienst voorbij; het record wordt bewaard.
    - Alleen op een drukke laptop gemeten (zie stap 54).
54. (klaar) Mooiere poppetjes: schouders, een nek, en ellebogen en knieën die echt buigen, bij de speler, het team en alle mensen op straat. Ze trappen op de fiets, houden het stuur vast en trekken een knie op als ze springen. Na een opmerking van de speler heeft iedereen rechte mouwen, bredere schouders en een rechte broek gekregen (Turbo Tim leek op een meisje). Het reservewiel achterop de SUV draait niet meer mee.
    - Gemeten met Firefox open (drukke laptop): 44 / 34 / 16, 2D 50 FPS, 203-216 MB; de vorige versie vlak ervoor 43 / 37 / 14, 2D 48. Met een rustige laptop nog een keer meten.
    - Verbeterd op verzoek: de schouders lopen nu recht door tot de bovenkant van het lichaam en de mouwen zitten er echt aan vast (bij alle poppetjes, want ze delen dezelfde vorm).
    - Gemeten met Firefox open: 50 / 40 / 25, 2D 53 FPS, 203-217 MB.
55. (klaar) Ontploffende auto's: is je auto kapot, dan staat hij in brand en ontploft hij na 15 seconden. Zit je erin, dan word je zo'n 10 meter omhoog gelanceerd (sturen kan, E = parachute). Sta je dichtbij, dan vlieg je achteruit weg. Blussen of de Wegenwacht bellen stopt de brand. Mensen en dieren rollen om en staan weer op. Er blijft een zwart wrak over dat je gewoon kunt laten maken. Van de knal alleen ga je nooit knock-out. Fietsen en boten ontploffen niet.
    - Gemeten (rustige laptop): 81 / 65 / 32, 2D 77 FPS, 204-217 MB.
56. (klaar) Scorebord in de telefoon: je record van de ambulance-, politie-, vuilnis- en taxidienst en het aantal gebluste branden, met brons (3), zilver (6) en goud (10) en een titel van Groentje tot held van Turbo Stad.
57. (klaar) Superhete peper (€ 3, bij Gekke Gerrit): eet hem op met G en er komt 5 seconden vuur uit je mond. Je rent er ook harder van. Mensen en dieren rennen weg, en blaas je een seconde op een geparkeerde auto, dan vliegt die in brand en ontploft hij (ziet iemand het, dan kan dat een ster kosten).
58. (klaar) Magneet onder de helikopter: G = magneet omlaag, hang hem op een container en hij zit vast, G = loslaten. Alle containers in de haven, op het schip en op de containerterreinen kun je optillen, stapelen en overal neerzetten; ze blijven daar staan (ook in de opslag) en het verkeer rijdt eromheen. In zee gevallen containers komen terug in de haven. Een container op een auto geeft een flinke deuk.
    - Gemeten: 79 / 64 / 32, 2D 77 FPS, 206-220 MB; haveneiland 89 / 72 / 36, 2D 100.
59. (klaar) Containers botsen: een container aan de magneet kan niet meer door huizen en muren (de helikopter wordt dan ook tegengehouden) en rust op daken. Valt hij op iemand, dan ligt die 6 seconden als een pannenkoek op de grond, staat weer op of wordt door de ambulance opgepompt. Het kost een ster als iemand het ziet.
60. (klaar) Havendienst: Havenmeester Hijs staat op de kade naast zijn blauwe helikopter (M op de kaart); praat met hem met E. Pak de container bij de lichtzuil met de magneet en zet hem in het gele vak: op de kade, op het schip, naast een fabriek of op een fabrieksdak. Precies in het vak geeft een bonus. Elke klus iets minder tijd. In zee gevallen of te laat = misser, drie missers = dienst voorbij. Mensen of auto's pletten kost € 500 in plaats van een ster. Het record staat op het scorebord.
    - Gemeten met de Godot-editor open: 73 / 58 / 28, 2D 70 FPS, 207-221 MB. De versie van stap 58 onder dezelfde omstandigheden: 73 / 58 / 28, 2D 71.
61. (klaar) Uit een rijdende auto springen: druk onder het rijden op E (controller B) en je koprolt over de straat. Hoe harder je reed, hoe meer leven het kost (50 km/u ongeveer 14, 180 km/u ongeveer 60). De auto rijdt zonder jou door en kan nog ergens tegenaan botsen. Werkt ook met fietsen, een springende auto en een boot (dan plons je in het water).
    - Gemeten (rustige laptop): 80 / 63 / 32, 2D 78 FPS, 208-221 MB.
62. (klaar) De magneet tilt ook auto's op: geparkeerde auto's, rijdende auto's (de bestuurder stapt boos uit) en zelfs politieauto's (de agent blijft achter). Van hoog laten vallen geeft deuken; vanaf ongeveer 35 m vliegt hij in brand en ontploft hij. In zee is hij weg, maar je eigen auto komt terug. Bus, brandweer en vuilniswagen zijn te zwaar; boten en wagens met haast (sirene, doelwit van een missie) gaan niet mee.
    - Gemeten (rustige laptop): 79 / 64 / 32, 2D 76 FPS, 208-222 MB.
63. (klaar) De magneet tilt nu ook de brandweerauto op (de bus en de vuilniswagen blijven te zwaar). Een wagen die binnen in de kazerne staat kan niet: het dak zit ertussen.
64. (klaar) Inbreken: tien huizen met een I op de kaart. E bij de voordeur = slot openwrikken (4 s stilstaan; kijkt er iemand, loop dan weg, anders een ster). Overdag is er niemand thuis, maar na 30 s gaat het alarm. 's Nachts (22:00 tot 6:30) slaapt de bewoner: rennen, springen en krakende planken maken herrie. Wordt hij wakker, dan komt hij met een pantoffel achter je aan. Na het alarm heb je twee sterren en 12 s om weg te komen, anders ben je gepakt en de buit kwijt. Vier spullen en een kluis per huis; de buit is pas van jou als je buiten staat. Na 15 minuten spelen valt er weer iets te halen. Sanne wrikt twee keer zo snel en maakt half zoveel herrie.
    - Gemeten (stap 63 en 64 samen, vlak na de tests): 77 / 63 / 31, 2D 75 FPS, 210-223 MB.
65. (klaar) Zelf de camera draaien in 3D: klik met de muis in het spel en beweeg (Esc of een menu = muis weer los), of gebruik de rechterknuppel van de controller. Werkt te voet, in voertuigen en binnen. Loop je, dan loopt het poppetje de kant op die je kijkt; in een rijdende auto draait de camera na 1,5 s vanzelf terug. Schuifje "Kijken" bij Instellingen = hoe snel. In 2D draait de camera niet.
    - Gemeten met de Godot-editor open: 70 / 56 / 27, 2D 65 FPS, 210-223 MB. De versie van stap 64 onder dezelfde omstandigheden: 69 / 56 / 27, 2D 65.
66. (klaar) Shitea, de blauwe meubelwinkel (Å op de kaart): zestien gekke meubels om door te lopen en te kopen (KRAKK, PLÖF, KWÅK, de gouden wc STÖNK, vorige klant BÖTJE...), en balletjes voor 30 leven. Thuis staat de doos bij de deur: E = uitpakken, dan draag je het meubel, E = neerzetten, G = draaien. Neergezette meubels kun je optillen (E) en gebruiken (G). Alles wordt bewaard; verkoop je je huis, dan gaan de meubels weer in dozen mee.
67. (klaar) Hete peper op mensen: blaas je op iemand, dan vliegt zijn broek in brand. Hij rent schreeuwend rond, rolt zich uit en staat zwart van het roet mopperend weer op (niemand raakt echt gewond). Het vuur kan overspringen op wie te dichtbij komt. Een brandende agent kan je even niet pakken, maar het kost wel een ster. Hulpverleners en mensen van een missie branden niet.
68. (klaar) Gepakt door de politie: handboeien om (handen op je rug), en dan rijd je mee in een blauw politiebusje met sirene naar het bureau, of met vijf sterren naar de gevangenis. De rit duurt ongeveer een halve minuut, met gekke praatjes; E = doorspoelen. In het water of op een boot ga je meteen naar de cel.
    - Gemeten met de Godot-editor open (stap 66, 67 en 68 samen): 70 / 54 / 26, 2D 64 FPS, 213-239 MB. Stap 65 onder dezelfde omstandigheden: 70 / 56 / 27, 2D 65, 210-223 MB.
69. (klaar) De magneet tilt ook de trein op: hang de magneet op een wagon en de hele trein gaat mee, de andere wagons bungelen eraan. Hij botst tegen huizen en je vliegt er langzamer mee. Laat je hem boven het spoor los (G), dan springt hij weer op de rails en krijg je € 500. Laat je hem ergens anders vallen, dan stappen er boze reizigers uit en blijft hij liggen tot je ver weg bent. Uit zee wordt hij opgevist.
70. (klaar) Missies leuker, meer zoals GTA maar kindvriendelijk en met wat duistere humor.
    - Nieuw verhaal "Gouda Nostra" (vijf missies): met Don Frikandello tegen de kaasmaffia van de Peetkaas. Kaasbusjes in brand steken, Kasper de Rat vangen, een minuut lang vier sterren volhouden, de gouden auto van de Peetkaas optillen en een hele trein vol kaas stelen. Er zijn nu 52 missies.
    - Acht oude missies kregen een nieuw verhaal: pizza, taxi (nu een vluchttaxi), honden, schapen, koeien, krant, taart en "Kabouter Kwijt" (nu "De Kabouters Weten Te Veel": ram de ontvoerders en ren achter ze aan). Het koffertje van de professor tikt nu.
    - In 36 missies wordt er onderweg gepraat. Grote letters in beeld bij het begin, MISSIE GESLAAGD! en MISSIE MISLUKT.
    - De missies zijn getest met een script dat van plek naar plek springt, nog niet echt helemaal gereden.
    - Gemeten met de Godot-editor open (stap 69 en 70 samen): 69 / 56 / 28, 2D 66 FPS, 215-228 MB.
71. (klaar) Ook de andere oude missies leuker: alle overige missies hebben nieuwe, grappigere teksten en er wordt onderweg meer gepraat.
    - Extra actie in 13 missies: Snelle Jelle, de Baron, Rally Rita en een ringdief moet je rammen, je rent achter Kevin, Klaas, de "pinguïnprofessor", een mummie en een vuurtjesstoker aan, en je moet vaker de politie afschudden. "Pinguïns Tellen" is nu "De Zaak van de Tiende Pinguïn". De Vulkaankraak kreeg alleen nieuwe grapjes.
    - Lange meldingen lopen niet meer uit beeld (over meer regels) en blijven langer staan. Een auto die je moet rammen, rijdt bij het begin van je weg in plaats van op je af.
    - Getest met scripts die van plek naar plek springen: elke stap met een boef of een te rammen auto is nagespeeld. Nog niet echt gereden.
    - FPS nog opnieuw meten: Firefox gebruikte meer dan een processorkern. Stap 70 en 71 direct na elkaar gemeten gaven allebei wisselende, lage waarden (Laag 23-37 FPS). Geheugen gelijk: 215-229 MB.
72. (klaar) Passagiersvliegtuigen: drie grote toestellen (26 m lang) op het vliegveld van Havermouthaven die je kunt stelen, met een omroep en pratende passagiers. De hangars zijn nu echt open: in de ene staan twee sportvliegtuigjes, in de grote een passagiersvliegtuig. Met een groot toestel heb je meer vaart nodig op de baan (ruim 120 km/u), en in de lucht gaat het tot 290 km/u.
73. (klaar) Vliegverkeer: er vliegen andere vliegtuigen over de stad (ook op de minikaart). Vlieg je ertegenaan, dan ontploffen ze allebei, storten ze brandend neer en val je naar beneden (E = parachute, als je er een hebt). Alle passagiers springen er op tijd uit met een parachute. Tijdens een missie kun je er niet tegenaan botsen.
    - Gemeten (stap 72 en 73 samen, rustige laptop): 86 / 68 / 34, 2D 83 FPS, 216-230 MB; haveneiland 99 / 78 / 39, 2D 91. Dit is ook de nieuwe meting voor stap 71.
74. (klaar) Acht politiebureaus (B op de kaart), van buiten en van binnen allemaal anders: het hoofdbureau van Inspecteur Snor in Hoogbouwhausen, Rijtjesdorp (reuzenpet op het dak), Villa Vervelingen (roze, met gouden tralies), Containerdam (vuurtoren), Niksveld (western), Palmpje (strandhuisje), Iglodorp (sneeuw) en Schepdorp (woestijnkasteel). Elk bureau heeft een eigen baas met eigen grapjes. Word je gepakt, dan ga je naar het dichtstbijzijnde bureau in dat land; dat wordt ook bewaard. Met vijf sterren ga je nog steeds naar de gevangenis. De politiedienst begin je alleen bij Snor. Op Palmpje zijn geen wegen, dus daar is er geen rit met het busje en staat er geen politieauto.
    - Gemeten (rustige laptop): 83 / 69 / 34, 2D 82 FPS, 220-233 MB.
75. (klaar) Shitea is nu een grote blauw-gele meubelhal, zoals een IKEA, langs de weg bij Rijtjesdorp (Å op de kaart; niet meer in de stad): vlaggen, reclamezuil, parkeerplaats met auto's. Binnen drie zalen: de hal (roltrap, lift, ballenbak, kassa's, hotdog en softijs voor € 1), de showroom met een looproute met pijlen langs alle 16 meubels (en een "kortere weg"), en het restaurant met vijf gerechten. Eten halen bij de balie, aan een tafel gaan zitten en opeten geeft leven.
    - Gemeten (rustige laptop): 83 / 69 / 34, 2D 82 FPS, 224-239 MB. Dat is de vaste meetronde; bij Shitea zelf is de FPS nog niet apart gemeten.
76. (klaar) Shitea lijkt nu meer op IKEA Utrecht: ernaast staat een parkeergarage met drie parkeerlagen waar je helemaal doorheen kunt rijden, en op het dak liggen twee voetbalvelden met een kantine. Tegen de bal lopen (of rijden) = schieten; in het doel = GOAL.
    - Bekend over het echte gebouw: drie parkeerlagen, twee kunstgrasvelden, kleedkamers en een sportkantine. Kleuren en vormen van de garage zijn zelf bedacht.
    - Daarna aangepast met een echte foto van het voetbalveld (duic.nl): donkerblauwe gevel van golfplaat, blauwe wand met witte deur en spandoek "Samen op hoog niveau" achter het doel, hoge netten en een reclamemast van stalen buizen.
77. (klaar) Shitea nagemaakt van Street View-foto's van IKEA Utrecht (gemaakt door de gebruiker, in `afbeeldingen/`, niet op GitHub): goudgele ingang met blauw glas, rode letters "Ingang" en een draaideur, donkere roosters met posters, betonnen rand, stroken ramen, blauwe golfplaat met grote gele letters, bomen en heggen. De garage is nu van beton met witte schuine balken, lange lampen aan het plafond en gele huurbusjes. De loopgang is weg: die heeft het echte gebouw niet op de foto's.
    - FPS: zie stap 78.
78. (klaar) Weg onder Shitea door en vier verdiepingen. Rechts staat de winkel op palen: je rijdt van de straat onder de winkel door (met parkeerplekken), achterlangs en tussen winkel en garage terug. Van parkeerlaag 2 loopt een glazen loopbrug naar verdieping 2 (het restaurant). Binnen: tussenmuren tot het plafond, een plafond, rolpoorten voor elke trap en lift (erdoor lopen of E), en een nieuwe verdieping 3: het magazijn met koopjeshoek en glijbaan. Ga je naar buiten, dan kom je uit bij de deur van die verdieping.
    - Getest: Shitea 253 controles goed (alle poorten, de brug, opslaan), de rit eronderdoor met auto en bus, garage 41, missies 1559. De rest van de wereld staat nog op dezelfde plek.
    - FPS (Laag/Middel/Hoog, 2D): 77/63/24, 73. Daarna stap 75 en 78 direct na elkaar: 54/38/24, 72 en 57/40/25, 71, dus geen verschil; de laptop zelf wisselt. Bij Shitea 63-72 (Middel). Geheugen 227-243 MB.
79. (klaar) Bezorgdienst van Shitea: Jan Doos staat naast zijn gele busje op de parkeerplaats (J op de kaart); praat met hem met E. Rijd naar de klant, stap uit, pak de doos achter uit het busje (E), draag hem naar de voordeur en bel aan (E). Twaalf gekke klanten met vijf soorten wensen: haast, breekbaar (niet botsen en niet springen), loodzwaar (je kunt niet rennen), "ben bij de buren" en in elkaar zetten (tien keer schroeven, het meubel groeit per schroef). Na drie dozen laad je bij onder de winkel. Harde klappen kosten punten, een hoog cijfer geeft fooi. Drie missers = dienst voorbij; het record staat op het scorebord.
    - Getest met scripts die van plek naar plek springen: 14 ritten achter elkaar, alle wensen, kapot busje, te laat, opslaan (222 controles goed). Bij 25 voordeuren echt gelopen: 23 recht vanaf de straat, 2 met een omweg. De ritten zelf zijn nog niet echt gereden, dus de tijden kunnen te krap of te ruim zijn.
    - FPS (Laag/Middel/Hoog, 2D), oud en nieuw om en om gemeten: stap 78 67/56/27, 67 en 68/55/27, 67; stap 79 65/57/28, 67 en 67/56/27, 67. Geen verschil. Geheugen 229-244 MB.
80. (klaar) Echte credits in het Engels na de eindmissie, tussen de gekke aftiteling en de cijfers: "Created by Claude", "Original idea: Benjamin" (op verzoek aangepast), al het andere door Claude, met dank aan Kenney (automodellen) en Godot. Enter of A = verder, Esc of B = overslaan.
    - Getest: het hele eindscherm van begin tot eind, met foto's. De credits draaien op 60 FPS (3D staat dan uit); aan het rijden zelf is niets veranderd.
81. (klaar) Knop "Credits" in het hoofdmenu: laat alleen de echte credits zien, daarna ben je terug in het menu. Getest met Enter, Esc, vanzelf aflopen en het gewone eindscherm.
82. (klaar) Busdienst: Buschauffeur Bertus staat bij zijn bus (1 op de kaart); E = zelf lijn 1 rijden. Stop bij de halte, wacht tot iedereen binnen is en rijd door naar de volgende. Bij elke halte stapt ook een gekke gast in (twaalf), met vijf soorten wensen: niet botsen, haast, er onderweg uit willen, wakker geremd worden, of een zwartrijder die wegrent en die je te voet moet pakken. Precies bij de halte stoppen geeft extra geld. Drie missers = einde; record op het scorebord.
    - Getest: 16 haltes met een script dat van plek naar plek springt (90 controles goed), en de taxidienst opnieuw. Een automatische bestuurder heeft ook echt gereden: in de ene rit 8 haltes met 1 misser, met meestal de helft van de tijd over; in de andere 3 haltes met 2 missers, omdat hij de slapende gast niet wakker kreeg en daarna vastreed. De zwartrijder is niet echt te voet achtervolgd.
    - FPS (Laag/Middel/Hoog, 2D), direct na elkaar: stap 81 72/61/30, 73; stap 82 71/60/31, 70. Geen duidelijk verschil. Geheugen 230-245 MB.
83. (klaar) Kermis bij Niksveld, langs de weg tussen de stad en de haven (R op de kaart). Reuzenrad (€ 5, 29 m hoog, twee rondjes; uitstappen kan alleen beneden), botsauto's (€ 5, 60 seconden, € 20 per rake klap, zes tegenstanders), eendjes schieten (€ 10, 12 kurken; vanaf 8 eenden een van de zes knuffels; record op het scorebord) en suikerspin (€ 3, 40 leven erbij). Met lampjes, een draaiorgel, vier bazen en bezoekers. Werkt in 2D en 3D.
    - Getest met een script: 32 controles goed (door de poort lopen, alle attracties, opslaan, geen geld). De rest van de wereld is precies gelijk gebleven. De schiettent is nog niet met een echte muis of controller gespeeld, dus hij kan te makkelijk of te moeilijk zijn.
    - FPS (Laag/Middel/Hoog, 2D), direct na elkaar: stap 82 70/59/31, 71; stap 83 69/58/30, 68. Op de kermis zelf 82/75/36 (zonder kermis op die plek 97/82/38). Geheugen 234-250 MB (4-5 MB meer).
84. (klaar) Show Time op de kermis, naast het reuzenrad (€ 8): een slinger van zo'n 25 meter met onderaan een draaiende schijf, 24 stoelen, knipperende lampjes en Showmaster Sjors. Een rit duurt 54 seconden en slingert tot voorbij recht opzij. Daarna loop je even duizelig. Hij draait ook zonder jou, maar wacht als je bij de ingang staat. Hoogte, aantal stoelen en soort (KMG Frisbee) zijn opgezocht; de kleuren en de versiering zijn zelf bedacht.
    - Getest: 14 controles goed (hoogte 24 m, netjes landen, laden en opslaan tijdens de rit), de kermis opnieuw 32 goed; de rest van de wereld is gelijk gebleven.
    - FPS (Laag/Middel/Hoog, 2D), direct na elkaar: stap 83 69/59/30, 70; stap 84 70/58/30, 70. Bij Show Time 85/73/36, met en zonder. Geen verschil.
85. (klaar) Treindienst: Machinist Truus staat onder station Hoogbouwhausen Oost (N op de kaart); E = zelf de trein rijden. Gas en rem, bij het perron stoppen (binnen 5 m; precies geeft extra geld), wachten tot iedereen binnen is en door naar het volgende station. Twaalf gekke reizigers met zes soorten wensen: niets, haast, soep (niet harder dan 70), juist hard, drie keer toeteren, en een schaap op het spoor. Seinen en een noodrem houden je weg bij de andere trein. Drie missers = einde; record op het scorebord.
    - Getest: een automatische machinist reed 13 stations zonder misser, met tijd over (6 tot 42 seconden). Ook getest: voorbijrijden, te laat, schaap geraakt, achteruit terug, stootblok, laden en opslaan. Een roekeloze machinist (altijd vol gas) botste niet op de andere trein. Nog niet door een mens gereden, dus het remmen kan te moeilijk of te makkelijk voelen.
    - FPS (Laag/Middel/Hoog, 2D), direct na elkaar: stap 84 69/57/30, 70; stap 85 69/57/30, 69. Geheugen 236-252 MB.
86. (klaar) Dierentuin De Beestenboel in Verstopwoud, langs de kustweg (O op de kaart). Vijf verblijven met nieuwe olifanten, giraffen, leeuwen en apen, en pinguïns met een zwembad. Op een geel vak: E = voeren (€ 2), dan komen ze naar het hek. Oppasser Zoë bij de poort (E) is altijd dieren kwijt: de dierendienst. Tien ontsnapte dieren met vier soorten gedrag: pinguïns glippen twee keer uit je handen, apen (en schaap Sjonnie) rennen hard maar worden moe, olifantjes lopen achter je aan, en leeuwen rennen achter jou aan om je te likken. Een gevangen pinguïn of aap gaat in je armen of op het dak van de auto. Drie missers = klaar; record op het scorebord. Drie nieuwe geluiden.
    - Getest: dierentuin 22 controles goed, dienst 8 goed (te laat, auto, laden, oud opslagvak). Een automatische vanger ving op de echte ren- en loopsnelheid tien dieren in twee diensten; hij werd steeds vlak bij het dier neergezet en met een draagbaar dier ook terug bij de poort, dus de autoritten zijn niet echt gereden. Door een te krappe tijd bij de olifantjes is die daarna ruimer gemaakt. De rest van de wereld is precies gelijk gebleven. Nog niet door een mens gespeeld.
    - FPS (Laag/Middel/Hoog, 2D), met Firefox open, dus wisselend: stap 85 48/63/38, 72; stap 86 direct daarna 78/65/40, 73 (een eerdere meting van stap 86 gaf 52/38/27, 61). In de dierentuin 95/87/36. Geheugen 241-256 MB.
87. (klaar) Circuit Bochtvoort bij Niksveld (Q op de kaart), met een eigen weg ernaartoe: een racebaan van 516 meter met rood-witte bochten, pitstraat, tribune met publiek, startlichten, bandenstapels en een podium. Racebaas Vera (E) start de race tegen vijf gekke tegenstanders, in een nieuwe raceauto. Bronzen Beker (4 rondes), Zilveren Beker (6), Gouden Beker (8) en daarna de Legenderace, die elke keer sneller wordt. Banden slijten: je glijdt meer, en vanaf zilver is een pitstop verplicht (stilstaan in het gele vak, 3 seconden). Na de race een podium met confetti; elke gewonnen beker staat als doos in je huis. Oefenen kan ook: twee leenauto's, en de rondetijd loopt vanzelf (ook in je eigen auto). Afsnijden telt niet. Gewonnen races en snelste ronde op het scorebord.
    - Getest: een robot reed hele races met de echte toetsen: brons gewonnen, zilver en goud tweede (met 22 tot 45 meter verschil), rustig rijden gaf een derde plek. Ook goed: weg ernaartoe, oefenronde, afsnijden, stoppen, weglopen, botsen, laden en een oud opslagvak. Nog niet door een mens gereden, dus de tegenstanders kunnen te snel of te langzaam zijn.
    - De wereld is gelijk gebleven, op een ding na: het veld in de laatste missie van Gouda Nostra lag tegen het circuit en is ruim 50 meter opgeschoven.
    - FPS (Laag/Middel/Hoog, 2D), direct na elkaar: stap 86 82/66/41, 75; stap 87 78/65/40, 74. Tijdens een race 101/83/55. Geheugen 245-261 MB (4-5 MB meer).
88. (klaar) Zwembad Lekker Nat op het haveneiland (L op de kaart), met zes baden die echt diep zijn: een groot bad (ondiep en diep), duikbad, pierenbad en uitglijbakken. Drie glijbanen: De Kronkeldarm (120 m wildwaterbaan op een zwemband, met 12 badeendjes om te pakken), De Broekverliezer (steil, topsnelheid telt) en De Snotterslurf (uit een olifant). Twee duikplanken: 3 meter (veert: spring door voor meer hoogte) en 10 meter, met salto's, schroeven, bommetjes, buiklandingen en een jury. Badmeester Bob Baksteen fluit als je rent; de vierde keer moet je op het strafbankje. Kleedhokjes met een streepjesbadpak, een patatkraam, ligbedden en badgasten. Records van eendjes en duiken op het scorebord.
    - Getest met een robot: in en uit alle baden, trap, ladders, de drie glijbanen (sturend pakte hij alle 12 eendjes), twintig verschillende duiken, strafbankje, opslaan tijdens zwemmen en glijden, een oud opslagvak, een auto in het water en zwemmen in zee. De rest van de wereld is precies gelijk gebleven. Nog niet door een mens gespeeld.
    - FPS: de laptop was druk (browser en editor open), dus alleen de vergelijking telt. Om en om gemeten (Laag/Middel): stap 87 29/11 en 43/33; stap 88 32/13 en 42/31. Hoog alleen in de eerste ronde: 10 en 12. In het zwembad zelf 53-63 op Laag en Middel; op Hoog 15 tot 52, heel wisselend. 2D is niet gemeten. Geheugen 246-265 MB. Later opnieuw gemeten (bij stap 89): 80/66/41, 2D 73.
89. (klaar) Achtbaan De Maagomkeerder tegen de Mount Puf (U op de kaart, station langs de kustweg): 817 meter baan, aan de ketting de berg op tot 113 meter, van de rotswand af (142 km/u), over de kop boven zee en terug over de weg. Een rit duurt een minuut en kost € 12; Looping Loes drukt op de rode knop. In de grote val flitst een camera: de richting die je dan indrukt, bepaalt je gekke gezicht (omhoog = gillen, omlaag = bang, links = tong, rechts = scheel, niets = stoer). De foto komt na de rit in beeld en is voor € 10 te koop bij het fotohokje; de laatste drie hangen ingelijst in je huis. De trein rijdt ook zonder jou, met gillende passagiers. Ritten op het scorebord. Drie nieuwe geluiden.
    - Getest met een script: 16 controles goed (het perron op lopen, hele rit, foto kopen, opslaan tijdens de rit, oud opslagvak, weggehaald worden tijdens de rit). Overal genoeg ruimte boven grond en weg. De rest van de wereld is gelijk gebleven; alleen onder de baan staan geen bomen meer. Nog niet door een mens gespeeld.
    - FPS (Laag/Middel/Hoog, 2D), direct na elkaar (Firefox stond open): stap 88 80/66/41, 73; stap 89 81/64/40, 75. In de achtbaan 128-133 / 106-110 / 47-53. Geheugen 250-268 MB (2-3 MB meer).
90. (klaar) Spookhuis op de kermis (€ 6, bij de poort rechts) en snel naar huis reizen.
    - Spookhuis: van binnen veel groter dan van buiten. Je rijdt in een karretje door een gang van 120 meter: een oud huis, een kelder (met een duik naar beneden) en een kerkhof. Acht grappige spoken springen tevoorschijn; druk op tijd op E en je roept BOE terug, dan schrikken zij van jou (€ 25, heel snel € 40). Onderweg ligt het hoofd van het skelet op een van drie planken: pak het met E en breng het terug (€ 100). Griezel Gerda staat bij de deur. Record op het scorebord. Drie nieuwe geluiden (spook, boe roepen, orgelmuziek). Werkt in 3D en 2D.
    - Snel naar huis: knop op de telefoon. Je staat meteen in het huis van het poppetje waarmee je speelt; reed je in een auto, dan staat die voor de deur (niet bij de strandhut: daar zijn geen wegen). Kost een half uur op de klok. Kan niet tijdens een missie of dienst, met politie achter je aan, in de lucht of als je vastzit. Rugzak en Scorebord staan nu naast elkaar, want anders paste de telefoon niet op het scherm.
    - Getest met een script: spookhuis en naar huis 148 controles goed (hele ritten, opslaan tijdens de rit, oud opslagvak, alle zes de huizen), de andere attracties 16 goed. De rest van de wereld is gelijk gebleven. Nog niet door een mens gespeeld, dus de tijd om BOE te roepen kan te kort of te lang zijn.
    - FPS (Laag/Middel/Hoog, 2D), direct na elkaar: stap 89 81/64/40, 75; stap 90 76/65/39, 73. In het spookhuis 168/183/159, 2D 112; op de kermis 92/81/54. Geheugen 252-269 MB (1-2 MB meer).
91. (klaar) Huisdieren uit Asiel Poot Erop (het ♥ op de kaart, in Hoogbouwhausen).
    - Acht dieren met een eigen karakter: vier honden, drie katten en een pinguïn die denkt dat hij een hond is (€ 13 tot € 150). Eerst lees je het bordje, nog een keer E = adopteren. Daarna kies je op de telefoon een naam (typen of "Verzin een andere naam").
    - Hij loopt mee in jouw voetsporen, ook door winkels en huizen, en rijdt mee: in een auto steekt zijn kop uit het raam, op de fiets, scooter, buggy, tractor en boot zie je hem helemaal. Ben je te ver weg of zit hij klem, dan springt hij vanzelf weer naast je.
    - Aaien (E) maakt jullie betere vrienden: hij leert zitten, pootje geven, omrollen, dansen en een salto. Tijdens het lopen graaft hij soms iets op (€ 15 tot € 80, heel soms € 500).
    - Je mag ze allemaal hebben; er loopt er een mee, de andere (hoogstens drie in beeld) liggen thuis bij de mand. Telefoon: bladzijde Huisdier (naam, hartjes, kunstjes, thuis laten of meenemen).
    - Getest met een script: 86 controles goed (alle voertuigen, alle huizen en winkels, opslaan, oud opslagvak, reizen, omver gereden), dierentuin 8, kermis 16. Op straat is alleen de geparkeerde auto voor de deur van het asiel weg.
    - FPS (Laag/Middel/Hoog, 2D), direct na elkaar: stap 90 79/65/40, 73; stap 91 79/64/40, 74 (zonder huisdier erbij gemeten). Geheugen 254-272 MB (2 MB meer).
92. (klaar) Hondenshow De Gouden Bot in het park van Rijtjesdorp (Y op de kaart), met je eigen huisdier (€ 10).
    - Omroeper Kees staat bij de poort (E). Eerst het parcours: je dier rent zelf, jij rent mee en drukt op E als de ring op het gras groen wordt. Horde, hoepel, wip, tunnel (blijven roepen), tafel (juist NIET drukken), een worst op de grond, slalom, vuurhoepel en hoge horde. Gaat het mis, dan valt de lat, loopt hij om de hoepel heen of wordt hij van de wip gelanceerd.
    - Daarna drie kunstjes op het podium (moeilijke en verschillende kunstjes geven meer punten, dus vaak aaien helpt) en cijfers van drie juryleden: netjes, tijd en kunstjes. Tegenstanders: Brutus, Kater Karel en Prinses Fifi.
    - Drie klassen, steeds sneller en strenger: € 3.000, € 6.000 en € 12.000 voor de winnaar, met een bronzen, zilveren en gouden bot voor in je huis. Gewonnen shows op het scorebord. Nieuw geluid: tromgeroffel. Werkt in 3D en 2D.
    - Getest met een script dat meeloopt en op E drukt: 41 controles goed (alle klassen, alles fout doen, alle acht de dieren, opgeven in elke fase, opslaan, oud opslagvak), huisdier 86, dierentuin 8, kermis 16, spookhuis 148. De rest van de wereld is precies gelijk gebleven. Nog niet door een mens gespeeld, dus het drukken kan te makkelijk of te moeilijk zijn (`RAAK` in `optreden.gd`).
    - FPS (Laag/Middel/Hoog, 2D), direct na elkaar: stap 91 79/64/39, 74; stap 92 76/64/40, 72. Op het showveld tijdens het parcours 88/64/45, 2D 90 (zonder show op die plek 95/68/47, 2D 123). Geheugen 257-275 MB (3-4 MB meer).
93. (klaar) Camping De Natte Slaapzak aan het Meer van Minder (Δ op de kaart), met een eigen pad door de heuvels.
    - Tent: kies een van de drie plekken (€ 20) en sla met E acht haringen in de grond. Staat hij, dan kun je erin slapen tot de ochtend (gratis, je leven is weer vol). Verhuizen mag.
    - Kampvuur: een marshmallow bakken (€ 2). Goudbruin geeft veel leven, te lang en hij vliegt in brand. 's Nachts geeft het vuur licht en er klinkt een gitaar (nieuw geluid).
    - Vissen vanaf de steiger: wacht tot de dobber onder gaat, druk op tijd en draai met E, maar niet als hij trekt. Vijftien vangsten: vissen, een schoen (en later de andere schoen), een wc-bril, een schatkist. Paling bijt vooral 's nachts. Heb je zes soorten, dan kun je het monster van het meer tegenkomen (zie stap 95). Visbord met je zwaarste vangst en een regel op het scorebord. Je pinguïn wijst vissen aan, je kat eet ze soms op.
    - Verder een receptie met Campingbaas Harm, gasten, caravan, wc, waslijn en een roeibootje. Werkt in 3D en 2D.
    - Getest met een script: 90 controles goed (alle vangsten, tent, slapen, opslaan tijdens het slapen, oud opslagvak, van de weg naar de steiger lopen, terugzwemmen), hondenshow 41, huisdier 86, kermis 16, drie vaste controles. De rest van de wereld is precies gelijk gebleven. Nog niet door een mens gespeeld, dus het vissen kan te makkelijk of te moeilijk zijn (`BEET_TIJD` in `kamperen.gd`).
    - FPS (Laag/Middel/Hoog, 2D), direct na elkaar: stap 92 79/64/38, 72; stap 93 81/63/40, 74. Op de camping 106/94/58, 2D 113 (dezelfde plek zonder camping 119/98/60, 2D 142). Geheugen 258-277 MB (2-4 MB meer).
94. (klaar) Elk diersoort een eigen kracht tegen de politie. Het gaat vanzelf als je te voet bent, sterren hebt en er een agent dichtbij komt.
    - Hond: bijt een agent in zijn broek. Die rent rondjes, de broek scheurt en hij vlucht in zijn rode onderbroek. De hond komt trots terug met een stuk broek.
    - Kat: gaat op haar rug liggen en twee tot vier agenten moeten haar aaien ("Boef? Welke boef?"). Jij kunt intussen wegrennen.
    - Pinguïn: glijdt op zijn buik langs de agenten en laat een ijsbaan achter waarop iedereen uitglijdt.
    - Daarna moet het dier even uitrusten (een halve minuut of iets langer). Meer hartjes = langer bezig, korter rusten, meer agenten bij de kat. Uitleg op de telefoon bij Huisdier, beetgenomen agenten op het scorebord. Het scorebord paste niet meer op het scherm en heeft nu bladzijden.
    - Getest met een script: 51 controles, twee keer met ander toeval (bijten, aaien, ijs, instappen, thuis laten, opslaan, geen sterren meer, oud opslagvak, zonder dier word je nog gewoon gepakt), huisdier 86, camping 90, dierentuin 8, hondenshow 16. De rest van de wereld is gelijk gebleven. Nog niet door een mens gespeeld, dus de politie kan nu te makkelijk zijn (`RUST` in `dierkracht.gd`).
    - FPS (Laag/Middel/Hoog, 2D), direct na elkaar: stap 93 78/64/39, 72; stap 94 76/63/39, 75. Geheugen 261-278 MB (1 MB meer).
95. (klaar) Het Monster van Vlog Ness (idee van de gebruiker), in plaats van Minnie. Heb je zes soorten vis, dan komt hij soms boven als je beet hebt. Hij staat met zijn rug naar je toe te filmen met een selfiestick; op zijn telefoon zie je hem zelf, met jou erachter. "Jongens, kijk eens wat ik heb gevonden: een hoopje mensen!" Daarna draait hij zich om, maakt een foto en duikt weg, en de golf neemt jou mee. De eerste keer € 5.000, later € 250 met andere teksten.
    - Getest met een script: camping 91 controles goed. Foto's bekeken in 3D en 2D (na de laatste aanpassing van het model alleen 3D).
96. (klaar) Skipiste De Blauwe Bil in Brrrland, met skilift en sneeuwballengevecht (S op de kaart van Brrrland, net boven Iglodorp).
    - Skilift: met E instappen, je stoeltje brengt je in ongeveer 40 seconden naar de top.
    - Skiën: een race van ruim 270 m tegen Oma Rollator. Links/rechts sturen, vooruit = hurken (harder), achteruit = remmen. Elf poortjes (gemist = 2 seconden straf), twee schansen waar je met E een rondje draait. Val je, dan rol je als sneeuwbal verder naar beneden. Groen, rood en zwart: € 750, € 2.000 en € 5.000.
    - Sneeuwballengevecht bij Bibber-Bas: drie rondes tegen de IJsbende, achter muurtjes van sneeuw. Raak = zij worden een sneeuwpop; jij hebt vijf warme wanten. € 250, € 750 en € 2.000.
    - Warme chocolademelk, twee regels op het scorebord, vier nieuwe geluiden. Werkt in 3D en 2D.
    - Verholpen: in 2D werd een helemaal vlakke grond op precies 5, 10, 15... meter hoogte donker (hoogtelijn).
    - Getest met een script: skiën en lift 17 controles, gevecht 14, huisdier 86, camping 91, hondenshow 16, dierentuin 8 en 3 vaste controles. Thuis is de wereld precies gelijk gebleven. Nog niet door een mens gespeeld: de tijden van Oma komen van een testrobot (`KLASSEN` in `skien.gd`).
    - FPS (Laag/Middel/Hoog, 2D): gewoon rondje 80/69/41, 82 (stap 94: 76/63/39, 75). Beneden bij de piste 121/102/65, 2D 109 (dezelfde plek zonder piste 133/111/71, 2D 159). Geheugen 264-282 MB (3-4 MB meer op die plek).
97. (klaar) De hondenslee van Slee-Sjaan op het Glibbermeer in Brrrland (G op de kaart daar).
    - Je eigen huisdier trekt de slee: een hond is een goede trekker, een kat is sneller maar stopt soms om een poot te likken, een pinguïn glijdt op zijn buik en heeft de meeste grip. Geen dier bij je? Dan leen je Snorrie.
    - Los sleeën door heel Brrrland: overal af- en opstappen, achteruit als je klem staat. Laat je de slee ver weg achter, dan haalt Sjaan hem op.
    - Glibberrace: drie ronden tegen Boer Bevroren (koe), Wollige Wim (schaap) en Sjeik Sjaal (kameel). Sprinten kost puf; koekjes op de baan en twee koekjes in je zak (E) geven puf terug. Kijk uit voor sneeuwhopen en wakken. Bekers: € 750, € 2.000 en € 5.000. Regel op het scorebord. Werkt in 3D en 2D.
    - Getest met een script: race 19 controles, los rijden en opslaan 13, huisdier 86, skiën 17, sneeuwballen 14, hondenshow 16, 3 vaste controles. De rest van de wereld is gelijk gebleven. Een robot die goed stuurt wint alle bekers, een robot die niet sprint wordt vierde. Nog niet door een mens gespeeld (`KLASSEN` in `slee.gd`).
    - FPS (Laag/Middel/Hoog, 2D): gewoon rondje 82/68/42, 78 (stap 96: 80/69/41, 82). Tijdens de race 113/101/70, 2D 97 (dezelfde plek zonder race en baan 134/114/65, 2D 154). Geheugen 267-285 MB (3 MB meer).
98. (klaar) De kamelenrace en de piramide met de schat, in Zandbak.
    - Kamelen-Kamiel (K op de kaart daar) staat bij de piramides. Los rijden op kameel Gerard door de hele woestijn, springen met E. Laat je hem ver weg achter, dan staat hij later weer bij Kamiel.
    - Kamelenrace: twee ronden om de piramides tegen Sjeik Sjaal, Oma Rollator en Mummie Moes. Galop kost water, plassen vullen het weer aan. Spring over muurtjes en drijfzand. Kamelen spugen vanzelf naar wie vlak voor ze rijdt. Bekers: € 750, € 2.000 en € 5.000.
    - De piramide van Toetanjaap (P): vijf zalen: een raadsel met vier knoppen, tegels onthouden, een doolhof met een mummie, de schatkamer, en een gang waarin een rots achter je aan rolt. De eerste keer hoogstens € 19.000 en het gouden masker voor in je huis. Daarna is er minder te halen, en de meeste schatten liggen er pas na 20 minuten spelen weer. Het raadsel, de tegels en het doolhof zijn elke keer anders.
    - Twee regels op het scorebord, werkt in 3D en 2D, wordt bewaard.
    - Getest met een script: race 15 controles, los rijden en opslaan 18, piramide 118, slee 19 + 13, huisdier 87, skiën 17, sneeuwballen 14, hondenshow 16, dierentuin 8, 3 vaste controles. De rest van de wereld is gelijk gebleven. Een robot die goed stuurt en springt wint alle bekers en ligt steeds voorop, een robot die niets doet wordt vierde. Nog niet door een mens gespeeld.
    - FPS (Laag/Middel/Hoog, 2D): gewoon rondje 81/69/42, 79 (stap 97: 82/68/42, 78). Tijdens de race 127/105/71, 2D 122 (dezelfde plek zonder race en baan 142/119/76, 2D 178). Geheugen 272-289 MB (4-5 MB meer).
99. (klaar) Oud en nieuw op het Knalplein (★ op de kaart, in Rijtjesdorp).
    - Karel Knal begint het feest: de klok springt naar één minuut voor middernacht en de grote klok telt af. Op de echte 31 december en 1 januari is het in het spel elke nacht vanzelf feest.
    - Sluit in die minuut acht lonten aan (E). Soms schiet er een los. Hoe meer lonten, hoe groter de show. € 100 per lont, en € 1.500 extra voor alle acht.
    - Om twaalf uur: twaalf klokslagen, springende mensen, het nieuwe jaartal in de lucht, bollen, ringen, gouden wilgen, harten en lachende gezichten. Het vuurwerk kleurt de straat, en ook in de rest van de stad zie je pijlen.
    - Oliebollen bij Ollie (€ 3): meestal lekker, soms met te veel gist (BOING) of peper (vuur). Eetwedstrijd tegen Bolle Bart en Oma Rollator, drie klassen: € 250, € 750 en € 2.000.
    - Vuurpijlen als gadget (€ 10 bij Gekke Gerrit; de eerste drie krijg je van Karel). Twee regels op het scorebord, vijf nieuwe geluiden, wordt bewaard.
    - Getest met een script: oud en nieuw 130 controles, huisdier 87, piramide 118, kamelen los 18, slee los 13, hondenshow 16, dierentuin 8, 3 vaste controles. Verder dan 85 m van het plein is de wereld gelijk gebleven. Nog niet door een mens gespeeld; de geluiden zijn niet beluisterd.
    - FPS (Laag/Middel/Hoog, 2D): gewoon rondje 85/67/42, 76 (stap 98: 81/69/42, 79). Tijdens het vuurwerk 89/77/53, 2D 67 (dezelfde plek zonder plein en feest 103/85/58, 2D 113). Geheugen 274-296 MB (2-7 MB meer).
100. (klaar) De grote optocht: een rondje van 487 m door de stad met alle gekke figuren. Begint bij burgemeester Bitterbal op het Knalplein (★).
    - De stoet: burgemeester, taartwagen met badeend, fanfare De Valse Noot, Karel met een confettikanon, Oma Rollator met raketmotor, de mummie met wc-papier, de reuzenkaas van de Gouda Nostra, kameel Gerard met drie pinguïns, het Monster van Vlog Ness in bad, de wagen van het Turbo Team en een straatveger.
    - Jij staat op de taartwagen en gooit snoep (links/rechts) naar mensen met een ballon. Vier keer per optocht gaat er iets mis (zes soorten pech): eraf springen, erheen rennen en oplossen met E. Doe je niets, dan lost de burgemeester het na 40 seconden zelf op.
    - Het begint om 17:00 en eindigt in het donker: de wagens geven licht, en er is vuurwerk met een grote 100.
    - Vanaf 15, 32 en 48 blije mensen: € 1.000, € 3.000 en € 7.500 (later een kwart). De eerste keer goud: een GOUDEN TAART voor in huis. Regel op het scorebord, eigen muziek, werkt in 3D en 2D, wordt bewaard.
    - Mensen in 2D worden nu met één gedeeld plaatje getekend (`Voetgangers2D.rondje()`): veel minder tekenopdrachten.
    - Getest met een script: optocht 1.614 controles (waarvan 1.461 keer "is de weg hier vrij"), oud en nieuw 130, huisdier 87, piramide 118, kamelen 15 + 18, slee 19 + 13, skiën 17, hondenshow 16, kermis 16, 3 vaste controles. De wereld is precies gelijk gebleven. Een robot die goed gooit haalt 68 tot 74 blije mensen. Nog niet door een mens gespeeld; de muziek is niet beluisterd.
    - Vier testscripts (sneeuwballen, camping, dierentuin, dierkracht) moesten uit het logboek worden teruggehaald en zijn verouderd: ze geven op de vorige versie precies dezelfde fouten (sneeuwballen 13 goed 1 fout, camping 90/1, dierentuin 5/3, dierkracht breekt af na 13).
    - FPS (Laag/Middel/Hoog, 2D), direct na elkaar: gewoon rondje 76/64/39, 81 (stap 99: 78/65/40, 72). Tijdens de optocht 77/62/48, 2D 76 (dezelfde plek zonder optocht 89/69/48, 85). Geheugen 280-300 MB (6-10 MB meer).
101. (klaar) De Hobbelslak: een pretparktreintje tussen de kermis en de dierentuin (S op de kaart), met een slakkenkop, drie open wagons en twee haltes.
    - Meerijden (€ 5): onderweg houdt Conducteur Knip een quiz over Turbo Stad met zes vragen (links of rechts), € 250 per goed antwoord.
    - Zelf rijden (E bij de locomotief): elf passagiers naar de andere halte, stoppen in het gele vak. Bij een botsing springt er iemand af. € 150 per passagier, op tijd anderhalf keer. De eerste keer iedereen heel en op tijd: een GOUDEN SLAK voor in huis. G = stoomfluit.
    - Sta je bij een halte, dan is de trein er binnen ongeveer 20 seconden. Hij stopt voor stoplichten en mensen, en wacht op het station tijdens de grote optocht. De halte van de dierentuin ligt aan de overkant van de weg, zo zijn beide ritten ongeveer even lang (rond 3 minuten).
    - Werkt in 3D en 2D, wordt bewaard, regel op het scorebord, eigen geluid (tjoek en stoomfluit).
    - Getest met een script: treintje 37 controles (meerijden, quiz, zelf rijden door een robot, botsen, achteruit, opslaan, rondjes rijden), optocht 21 + 1.586, oud en nieuw 130, huisdier 89, hondenshow 16, kamelen 18. Camping 90 goed en dezelfde fout als voor deze stap. Wegen, gebouwen en natuur zijn gelijk gebleven. Nog niet door een mens gespeeld; de geluiden zijn niet beluisterd.
    - FPS (Laag/Middel/Hoog, 2D), direct na elkaar: gewoon rondje 76/62/39, 79 (stap 100: 76/63/39, 80). Bij de halte met de trein ervoor 93/81/56, 2D 85 (zonder trein 98/86/57, 94). Geheugen 2-5 MB meer.
102. (klaar) De treinroof: de Klunsbende overvalt de Hobbelslak en jij rent over de daken. Begint bij Machinist Stoom op de halte bij de kermis (S op de kaart).
    - Op elk dak staat er een: Klaas Kluns, Loes Losvast en Baas Bonk. Laat hun duw mislukken (achteruit of springen), dan zijn ze duizelig en duw je ze van de trein (E). Ze gooien ook taarten: bukken, springen of opzij.
    - Onderweg hangt er een lage balk (MAX 3 METER): bukken. De boeven vergeten dat vaak zelf. Tussen de wagons moet je springen.
    - Vijf harten (balk "Moed"). Na 120 seconden is de vluchtauto van de bende er; elke keer dat je wint gaat daar 10 seconden af (minstens 80) en worden ze sneller.
    - € 5.000 de eerste keer (later 2.000) en een GOUDKIST voor in huis. Regel op het scorebord, eigen muziek, werkt in 3D en 2D, wordt bewaard.
    - Getest met een script: treinroof 46 controles (een robot wint twee keer in 19 seconden), treintje 36, optocht 21 + 1.586, oud en nieuw 130, huisdier 89, hondenshow 16, kamelen 18 + 15, slee 19. De wereldcontrole is gelijk aan stap 101. Nog niet door een mens gespeeld; de muziek is niet beluisterd.
    - FPS (Laag/Middel/Hoog, 2D), direct na elkaar: gewoon rondje 76/62/38, 77 (stap 101: 76/61/38, 79). Op het dak 82/70/46, 2D 79 (gewoon meerijden 87/70/42, 85). Geheugen 284-302 MB (2 MB meer).
103. (klaar) De ontsnapping: de Klunsbende breekt uit De Kromme Tralie en jij zoekt ze 's nachts met de politieheli. Begint bij Cipier Sloot op de H bij de gevangenispoort (C op de kaart).
    - De drie boeven lopen vermomd door de havenstad: als doos, struik of kliko met voeten. Er staan ook echte dozen, struiken en kliko's. Op de kaart zie je in welke cirkel je moet zoeken.
    - Het zoeklicht schijnt waar je kijkt. Hou het ruim twee seconden op een vermomming, dan vliegt die eraf en rent de boef weg in zijn gestreepte boevenpak. Twaalf seconden uit het licht: hij vermomt zich opnieuw.
    - G = de hond springt met een parachute uit de heli en rent naar je lichtvlek. Ziet hij een boef, dan bijt hij in zijn broek. Loopt je eigen hond met je mee, dan springt die; anders politiehond Snuf. Landen en zelf een boef pakken kan ook.
    - 4 minuten (elke keer dat je wint 20 seconden minder, minstens 2:40). De eerste keer € 7.500 en een PLUCHEN SNUF voor in huis, daarna € 3.000. Regel op het scorebord, eigen muziek, werkt in 3D en 2D, wordt bewaard.
    - Getest met een script: ontsnapping 46 controles (een robotpiloot wint drie van de drie keer, in 57 tot 80 seconden), treinroof 44, treintje 30, huisdier 89, optocht 21. Oude tests voor magneet, bureau, cel en arrestatie: geen verschil door deze stap. De wereld is gelijk gebleven, met een voertuig erbij (de heli). Nog niet door een mens gespeeld; de muziek is niet beluisterd.
    - FPS (Laag/Middel/Hoog, 2D), direct na elkaar: gewoon rondje 75/61/37, 76 (stap 102: 77/61/39, 80). Tijdens het zoeken met het licht aan 92/83/53, 2D 87. Geheugen 287-305 MB (3 MB meer).

104. (klaar) Hondenschool De Slimme Snuit in Rijtjesdorp (D op de kaart), bij Juf Kluif. Je zet de Woef-o-matic op en dan ben JIJ je huisdier. Zonder huisdier leen je Snuf; katten en pinguins mogen ook.
    - Speuren: volg de paarse geurwolkjes door de wei. Soms is het spoor even weg: E = snuffelen, dan zie je het van ver. De oranje wolkjes ruiken naar worst en brengen je nergens. Aan het eind ligt de sok van de juf, een broodje of zit Oefenboef Olaf in een struik. Elke keer een ander spoor.
    - Hindernisbaan: latten, modder, slalom, sloot en tunnel. F = springen. Een fout kost 1 of 2 seconden.
    - Parachute: spring op 165 m uit de luchtballon, stuur door zes ringen, open onder de 75 m je parachute (E) en land op het rode midden. Er staat wind.
    - Per les 0 tot 3 botjes per dier, 400 euro per nieuw botje. Alle drie de lessen gehaald: 2.500 euro en een HONDENDIPLOMA voor in huis. Negen botjes: je dier draagt een supercape.
    - Het helpt echt: bij de ontsnapping zijn de zoekcirkels kleiner, ruikt de hond boeven zelf, rent hij harder en landt hij sneller. Ook bij de politie rust je dier korter en rent het harder.
    - Getest met een script: lessen 26 (Snuf) + 26 (kat), eerder ook met hond en pinguin; randgevallen 35; ontsnapping 14 + 30, huisdier 89, hondenshow 16. In de wereld is alleen de grond bij de school veranderd. Nog niet door een mens gespeeld.
    - FPS (Laag/Middel/Hoog, 2D), direct na elkaar: gewoon rondje 76/60/38, 77 (stap 103: 73/61/38, 78). Op school 103/86/60, 107; speuren 105/94/69, 121; in de lucht 94/77/46, 110. Geheugen 294-315 MB (7 MB meer). De school wordt tot 170 m getekend en de lesspullen worden pas gemaakt bij de eerste les: dat scheelde op Laag 7 FPS.
105. (klaar) De Frikandellenroof: driehonderd frikandellen van Frituur-Frans zijn gestolen en jij zoekt ze als politiehond. Begint bij Frans voor de ingang van City Platzak (E op de kaart).
    - Woef-o-matic op, dan drie keer: volg de oranje frikandellenlucht over de stoep (elke keer een ander spoor), besnuffel de verdachten (E) en grijp wie naar saus ruikt: Mayo Mees, Curry Cor en Uien Ursula. Onderweg morsen ze saus waar je over uitglijdt.
    - Ondertussen koelen de frikandellen af (balk "Warm", 210 seconden, na elke overwinning korter). Ontsnapt een rover, dan begint er een nieuw spoor.
    - Botjes van de hondenschool helpen: verder ruiken en harder rennen. Eerste keer € 7.500 en een GOUDEN SPECIAAL voor in huis, daarna € 3.000. Regel op het scorebord, werkt in 3D en 2D, wordt bewaard.
    - Eerst liep de robot soms vast, en dat waren echte fouten: de Hobbelslak bleef dwars op het spoor op de hond staan wachten, en soms liep het spoor langs een auto die te strak tegen een muur stond. Nu wacht het treintje op het station, kiest het spel een spoor waar je langs kunt en lopen onschuldige verdachten door.
    - Getest met een script: daarna verloor de robot nog een keer van de ongeveer 30 tochten, zonder dat ik kon vinden waarom. Nu telt een wolkje verderop ook als je 6 seconden niet vooruitkomt; sindsdien won hij 11 van de 11 (76 tot 116 seconden). Randgevallen 23, hondenschool 26 + 35, treinroof 14, ontsnapping 14 + 30. Nog niet door een mens gespeeld.
    - FPS (Laag/Middel/Hoog, 2D): gewoon rondje 75/60/38, 75 (stap 104: 76/60/38, 77). Tijdens de roof 69/54/39, 73. Geheugen 295-318 MB.
106. (klaar) Een geheim op Palmpje, bedacht door Benjamin: een verborgen tempel met een cijferslot van vier cijfers. De code staat als graffiti op een muur in de stad. Het spel legt niets uit en hij staat op geen enkele kaart. Op het scorebord staat alleen "???".
    - Elk nieuw spel heeft een andere code. Cijfers typen, of met pijltjes, muis of controller aan de wielen draaien.
    - Wat er binnen is, staat hier expres niet (wel in `CLAUDE.md`, pas op: verklapt alles!).
    - Getest met een script: 55 controles van het strand tot het einde, ook opslaan, oude opslag en met huisdier; piramide 118. De rest van de wereld is gelijk gebleven. Nog niet door een mens gespeeld, en de test kende de code al: of de graffiti goed te vinden is, moet blijken.
    - FPS (Laag/Middel/Hoog, 2D): gewoon rondje 73/60/37, 74 (stap 105: 75/60/38, 75). Bij het geheim 135/128/76, 170. Geheugen 299-324 MB (4 MB meer).
107. (klaar) De schatkaart van Zwartneus, en een nette legenda.
    - Kapitein Houtje (? op de kaart, bij de steiger van Verstopwoud) geeft het eerste raadsel. Vier stukken kaart in flessen, op vier eilanden, elk met een raadsel voor het volgende. Twee tips per raadsel te koop.
    - Met vier stukken zie je het kruis op een stukje van de echte kaart. Zoek de plek op de grote kaart en graaf (koud, lauw, warm, HEET). Prijs: € 20.000 en papegaai Lorre. Daarna heeft Houtje steeds een nieuwe kaart (€ 4.000).
    - Legenda van de grote kaart: groepen in twee kolommen die zichzelf indelen, ook in Brrrland en Zandbak. Er kan niets meer over elkaar heen komen te staan.
    - Getest met een script: 39 controles van begin tot eind (alle vier de stukken lopend bereikt vanaf het eiland zelf; varen of vliegen ernaartoe is niet getest). Van 60 willekeurige kruisen is naar 20 gelopen, alle 20 bereikbaar. Tempel opnieuw 55. Nog niet door een mens gespeeld: of de raadsels te moeilijk zijn, moet blijken.
    - FPS gewoon rondje (Laag/Middel/Hoog, 2D): 72/58/37, 73 (stap 106: 73/60/37, 74). Geheugen 301-320 MB.
108. (vervallen) Het spookschip van Zwartneus is gebouwd en weer weggehaald: het paste niet bij het spel. Terug te vinden in commit `ce1e10c`.
109. (klaar) Je eigen boomhut in Verstopwoud, die je zelf bouwt.
    - Opa Spijker staat bij een grote boom (♣ op de kaart). Vier delen: vloer met touwladder, hut met dak, glijbaan, uitkijkpost. Per deel zoek je 4 of 5 planken in het bos (stippen op het kaartje) en timmer je ze vast: E als de balk groen is, mis = au, je duim.
    - Daarna: klimmen, slapen in de hangmat (tot de avond of de ochtend), glijden tot PLOF in de bladeren, en door de verrekijker kijken. Lampjes en een vlag als alles af is. Je huisdier komt mee naar boven. Omlaag langs de ladder gaat vanzelf rustig, zonder pijn.
    - Werkt in 3D en 2D, wordt bewaard (ook halverwege), regel op het scorebord.
    - Getest met een script: 79 controles van de eerste plank tot de glijbaan, 5 met huisdier en missie; schatkaart 39, tempel 55. De rest van de wereld is gelijk gebleven. De meeste planken zijn niet lopend opgehaald (een wel). Nog niet door een mens gespeeld.
    - FPS bij de boomhut (Laag/Middel/Hoog, 2D): 78/67/37, 94. Gewoon rondje 59/51/30 terwijl Firefox ook druk was (stap 107, rustige laptop: 72/58/37), dus niet te vergelijken (bij stap 110 opnieuw gemeten: 69/58/35, 71). Rekentijd van de boomhut van ver weg: ongeveer 0,01 ms per beeld. Geheugen 304-310 MB.
110. (klaar) De zeepkistenrace van Mount Puf.
    - Monteur Moer heeft een schuurtje onder aan de bergweg (# op de kaart). Kies een kist (badkuip, bed, winkelwagen, reuzenfrikandel), wielen en een toeter. Hij brengt je naar de top; daarna rol je 760 meter naar beneden, zonder motor.
    - Plat liggen = sneller, steppen als je stilvalt, remmen voor de bocht. Schansen, hooibalen, modder, frikandellen voor extra vaart en twee overstekende koeien (toeteren helpt). Tegen twee teamgenoten en de Klunsbende, die taarten gooit.
    - Drie bekers (Houten Hamer, Blikken Bel, Gouden Badeend) met geld en een prijs voor thuis. Record en scorebord, 3D en 2D, wordt bewaard. Geen race als er sneeuw op de berg ligt.
    - Getest met een script: 41 controles; ook alleen "vooruit" ingedrukt komt beneden (91 s). In de laatste ronde won de robot beker 1 (2 van 2) en beker 2 (1 van 1), en de Gouden Badeend 2 van de 8 keer. Gevonden en opgelost: in een scherpe bocht bleef je tegen het lint hangen. Boomhut 79, schatkaart 39; de rest van de wereld is gelijk gebleven. Nog niet door een mens gespeeld.
    - FPS (Laag/Middel/Hoog, 2D): tijdens de race 92/84/55, 115; gewoon rondje 69/58/35, 71 (stap 107: 72/58/37, 73). Geheugen 309-328 MB.
111. (klaar) De frikandellenkraam De Vette Hap, met gekke klanten.
    - Tante Bep heeft last van haar rug (Ψ op de kaart, naast City Platzak). Jij staat achter de toonbank: links en rechts = plek kiezen, E = doen. Frikandel, kroket of patat in het vet, goudbruin eruit, saus erop en geven. Te laat = zwart, nog later = verkoold.
    - Elf klanten: gewone, haastige, een hond op een krat, Professor Puzzel (raadsels), Twijfel-Toos (wil ineens iets anders), een lid van de Klunsbende (rent weg zonder te betalen), Hongerige Hans (alles erop) en de Smaakinspecteur (alleen precies goudbruin). Elke dag meer klanten, minder geduld en nieuwe types tot dag 4. Drie boze klanten = dicht, maar de kas mag je houden.
    - Vanaf dag 3 een snellere pan, na dag 5 de Gouden Frikandel voor thuis. Dag, blije klanten en beste kas worden bewaard; scorebord; 3D en 2D.
    - Getest met een script: 81 controles. Robot die vlot speelt wint dag 1 t/m 8 steeds en dag 12 meestal (laatste ronde 4 van 6); een robot met een seconde denktijd per handeling wint dag 1 t/m 4 altijd, dag 5 5 van 6, dag 8 en 12 nooit. Gevonden en opgelost: nog een keer E bij het sluiten begon meteen een nieuwe dag. Zeepkist 41, boomhut 79, schatkaart 39; start in 2D 0 fouten; de rest van de wereld is gelijk gebleven. Nog niet door een mens gespeeld.
    - FPS (Laag/Middel/Hoog, 2D): achter de toonbank 70/52/30, 69 (bij een tweede meting Middel 53-55, Hoog 27 en 37; zonder kraam in beeld 57 en 37-38). Gewoon rondje 69/57/36, 71 (stap 110: 69/58/35, 71). Geheugen 313-337 MB.
