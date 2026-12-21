# Turbo Stad 2 – Plan en voortgang

## Waar zijn we nu?
**Fase: bouwen.** Het plan is goedgekeurd (2026-12-21).
**Stap 1, 2 en 3a zijn klaar (gepusht). Volgende: stap 3b (kronkelige wegen).**
- 3a: eiland van 1536 x 1536 m met bergen tot ~106 m in het noordoosten, een meer aan de voet, een vlak stuk voor de stad (zuidwest-midden), stranden en zee. De auto rijdt over de heuvels (bergop langzamer, bergaf sneller) en stopt aan de waterkant. 2D toont schaduw en hoogtelijnen om de 5 m.
- **Springen**: de auto komt los over heuveltoppen (verticale snelheid + zwaartekracht), kantelt in de lucht mee met de vlucht, veert na bij de landing en verliest snelheid bij een harde klap (gemeten loodrecht op de grond). Landen in water = "Plons!" en terug naar de laatste plek op het land. 2D: de auto wordt groter in de lucht, de schaduw schuift weg.
- Chunks van 64 m worden in achtergrond-threads berekend. Op Middel en Laag werpt de grond geen schaduw (dat was te duur); auto's wel.
- **Prestaties nog opnieuw meten** zonder dat het spel tegelijk vanuit de editor draait: tijdens de metingen van 2026-12-21 draaide er een tweede spel mee (de laptop heeft maar 2 kernen en zat in de swap). Gemeten met die belasting: Laag ~60, Middel ~46, Hoog ~23 FPS; 2D ~117 FPS.
- Nog open sinds stap 1: het Kenney Car Kit-model.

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
3. De wereld, in deelstappen:
   - 3a. ✅ **Landschap met hoogteverschil**: eiland met heuvels, een vlak stuk voor de stad, een meer, strand en zee. Chunks (64 m) die alleen dichtbij worden geladen, met LOD. De auto rijdt de heuvels op en af. 2D: hoogte zichtbaar met schaduw en hoogtelijnen (shader).
   - 3b. **Kronkelige wegen** over het landschap (curves met breedte, kruispunten).
   - 3c. **Gebouwen** langs de wegen, ook ronde torens en andere vormen, waar je tegen botst.
   - 3d. **Parken, bomen en bosjes** (bosjes: je kunt erin om je te verstoppen).
4. Uitstappen, lopen, instappen en auto's stelen; voetgangers.
5. Verkeer: auto's, stoplichten, bussen bij haltes.
6. HUD, minikaart, grote kaart en gebiedsnamen in beeld.
7. Startmenu, 3 opslagvakken, pauzemenu, instellingen.

**Deel B – Een levende stad**
8. Politie: sterren, zichtlijn, zoeken, verstoppen in bosjes.
9. Dag en nacht + weer (regen = minder mensen, paraplu's).
10. Geluid en muziek (gratis geluiden, radio).
11. Geld + City Platzak (met het bord), kapper, kleding, sportschool.
12. Telefoon + missiesysteem + de eerste 5 missies.

**Deel C – Het hele land**
13. De kaart uitbreiden naar alle vier de gebieden (3-4x deel 1), **met heuvels** in het bos- en natuurgebied.
14. Vliegveld, vliegtuig (mooie modellen) en heli.
15. Boot, haven, eilanden dichtbij (Palmpje, Hete Hoed, geheim eiland).
16. Trein met stations, fiets en scooter.
17. Huizen, garages, auto-upgrades, eigen vliegtuig/boot/heli kopen.
18. Poppetjes vrijspelen en wisselen.
19. Verre eilanden met ticket (Brrrland, Zandbak).

**Deel D – Afmaken**
20. Dieren en details; politieheli en wegversperringen; ontsnappen door je om te kleden.
21. De rest van de 40 missies.
22. De Vulkaankraak.
23. Afwerking: balans, bugs, prestaties nalopen op de laptop.
