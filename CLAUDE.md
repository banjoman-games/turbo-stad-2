# Turbo Stad 2 – Godot project

## Taal
- Spreek altijd in het Nederlands.

## Werkwijze
- Eerst maken we samen een **compleet plan** (hoe het spel eruitziet en waar het aan moet voldoen). Pas als het plan af is, mag Claude *voorstellen* om te beginnen met bouwen.
- Bouw het spel **nooit in één keer**. Werk in kleine stappen. Stop na elke stap, zodat de gebruiker kan testen en goedkeuren.
- Houd in `PLAN.md` bij waar we zijn en wat er nog moet gebeuren. Werk het bij na elke stap.
- Commit en push alleen als de gebruiker dat vraagt of goedkeurt.
- Ben je lang bezig, vertel dan af en toe tussendoor een mop.

## Over de gebruiker
- Leert Godot stap voor stap. Geef af en toe tips om dingen zelf uit te proberen, zowel in code als in de Godot-editor.

## Project
- Godot 4.8, Compatibility-renderer: bewust gekozen, niet veranderen.
- **Prestaties zijn een harde eis.** Het spel moet draaien op een oude laptop (Intel HD Graphics 510, Xeon E3-1200 v5, 3,7 GB RAM). Er komt een kwaliteitsinstelling in het spel. Gebruik chunks voor de grote kaart en low-poly modellen. Meet de FPS en het geheugengebruik na elke grote wijziging.
- GitHub: `banjoman-games/turbo-stad-2` (branch `main`).
- Voorganger: `../turbo-stad` (Turbo Stad 1). Gebruik dat alleen als inspiratie: Turbo Stad 2 krijgt nieuwe code.

## Opbouw van de code
- `scenes/main.tscn` + `scripts/main.gd`: verbindt alles en wisselt met de actie `wissel_weergave` tussen 2D en 3D (de verborgen weergave krijgt `PROCESS_MODE_DISABLED`).
- `scripts/spel.gd` (`Spel`): de spellogica in `_physics_process` (60/s). **Weergaven lezen alleen uit Spel**, ze veranderen niets. `grond(p)` = landschap of plat dak onder de auto; `_bots()` (gebouwen en bomen; twee cirkels, stuiteren); `botsen = false` in de meetstand.
- `scripts/auto.gd` (`Auto`): rijgedrag van een auto (arcade). `tik()` op de grond, `tik_lucht()` in de lucht; `hoogte`, `vz`, `in_lucht`, `klap`/`klap_teller` (landing). Het verticale deel (loskomen/landen/plons) zit in `Spel._verticaal()`. Alles in **meters**. Assen: x naar rechts, y naar beneden; hoek 0 = naar +x.
  Soorten (`Auto.Soort`: GEWOON/SPORT/BESTEL/TAXI/BUS/POLITIE) met eigen `lengte`, `breedte`, `massa` en rij-eigenschappen in `_init`. `glij`/`glij_draai` = wegglijden na een aanrijding.
- `scripts/wagenpark.gd` (`Wagenpark`): alle auto's (vaste seed) + rooster van 16 m (`rond(p, r)`; na verplaatsen `verplaatst(a)`). Geparkeerde auto's hebben `hoogte = NAN` tot `Spel.zoek_zichtbare()` ze op de grond zet. `Spel.auto` = auto van de speler (zit ook in het wagenpark), `Spel.zichtbaar` = auto's in de buurt (voor de weergaven), `_bots_autos()` verdeelt de klap naar massa, `_tik_glijders()`.
- `scripts/rijbanen.gd` (`Rijbanen`): elke straat = twee rijstroken (`Pad`: punten, `meters`, `vmax` per punt met bochten en remweg), `uit[kruispunt]`, `kruising(van, naar)` = bocht over het kruispunt.
- `scripts/verkeer.gd` (`Verkeer`): `Bestuurder`s rijden auto's uit het wagenpark over de paden (`paden[0]` + `s`). `_kijk()` (om de 4 tikken) = vrije ruimte voor de bumper, `mag_erop()` = kruispunt claimen, `afwijking`/`uitwijken` = naast het pad, `stap_uit()` bij stelen. Alleen in de buurt van de speler.
- `scripts/stoplichten.gd` (`Stoplichten`): kruispunten in de stad met een hoofdweg; twee groepen armen om de beurt groen, alles volgt uit `tijd`. `kleur(pad)`, `mag_lopen(k, richting)`, `stand()` (verandert als er iets verspringt). Weergaven: `stoplichten_3d.gd` (3 MultiMeshes), `stoplichten_2d.gd`.
- `scripts/buslijn.gd` (`Buslijn`): `route` (rijstroken in een ronde), `haltes`, 3 bussen. Ver weg alleen `afstand` langs de route, dichtbij een `Bestuurder` met `lijn`. `stopt()` = in- en uitstappen (`Voetganger.Staat.WACHT/INSTAP`). Weergaven: `haltes_3d.gd`, `haltes_2d.gd`.
- `scripts/autos_3d.gd` / `autos_2d.gd`: één node per zichtbare auto, modellen in code (of `res://assets/autos/<naam>.glb`). De auto van de speler wordt door Wereld3D/Wereld2D neergezet.
- `scripts/poppetje.gd` (`Poppetje`): lopen/rennen (`tik_draaien()` voor 3D, `tik_richting()` voor 2D), uiterlijk. `Spel.te_voet`, `Spel.speler`, `speler_pos()` (poppetje of auto: gebruik dit voor camera's en politie), `wissel_in_uit()`, `_duw_speler()` (botsen). `Spel.van_boven` wordt door Main gezet (2D-besturing).
- `scripts/poppetje_3d.gd` (`Poppetje3D`): blokkenpoppetje met zwaaiende armen en benen.
- `scripts/voetgangers.gd` (`Voetgangers`) + `voetganger.gd` (`Voetganger`, een `Poppetje` met `Staat` LOOPT/VLUCHT/LIGT/BOOS): bestaan alleen binnen `afstand` van de speler, lopen langs de weg-punten op 3,2 m van de rand (tussen geparkeerde auto's en gevels). Botsen en grondhoogte om de beurt (elke 6e tik). `_auto_gevaar()` = wegspringen of omvallen.
- `scripts/voetgangers_3d.gd`: iedereen in één MultiMesh, de shader zwaait armen/benen (UV = kleurnummer, UV2 = scharnier, `INSTANCE_CUSTOM` = pas/uitslag/kleurnummers). `voetgangers_2d.gd`: `teken()` tekent ook de speler in 2D.
- `scripts/terrein.gd` (`Terrein`): het landschap. `ruw(p)` = formule zonder wegen (ruis + eiland + bergen met gladde topkegel + vlakke stad + meer), `bereken(x, y)` = ruw + `wegen.pas_aan`, `chunk_hoogtes(c)` = 65x65 hoogtes per chunk van 64 m (cache, met Mutex: wordt ook vanuit threads gebruikt), `hoogte(p)` en `normaal(p)` voor de rest van het spel, `kleur(h, steilheid)` voor 3D. Water = onder 0.
- `scripts/wegen.gd` (`Wegen`): het wegennet (vaste seed). Een `Weg` = punten om de 2 m + gladgestreken hoogtes (max. helling per soort); `Kruispunt` = rond plein. Gebouwd in `_init`: stad (verschoven raster), kustweg, verbindingen (AStarGrid2D met hellingskosten over `Terrein.ruw`), bergweg (haarspeldbochten). Opzoeken via een rooster van 16 m met compacte zoek-lijsten (`_za/_zb/_zh/_zw/_zt`, stukjes van 4 m; kruispunt = stukje van lengte 0). `pas_aan(x, y, h)` = landschap onder/naast wegen: gewogen menging over aaneengesloten weg-stukken (f^8), dynamische talud. `afstand_tot_weg(p)` voor op/naast de weg.
- `scripts/wegen_3d.gd` (`Wegen3D`): wegen als stroken van ~64 m (één shader voor asfalt + strepen via UV/UV2, `cull_back`), kruispunten als schijven; `visibility_range_end` = 0,9 x kijkafstand.
- `scripts/gebouwen.gd` (`Gebouwen`): alle gebouwen (vaste seed), langs de wegen met de voorkant naar de straat. Zones op afstand tot het stadsmidden: hoogbouw (< 130 m, blok/rond/getrapt), flats (< 190 m), huizen met puntdak (stad), af en toe huisje/boerderij buiten. City Platzak (`winkelcentrum`, `bord_pos`/`bord_richting`). Een `Gebouw` = één of meer `Laag`'s (blok of cilinder, bodem..top). Plaatsen via een bezet-rooster van 2 m (wegen + stoep gemarkeerd), parken = ruis. `botsing(p, straal, h)` geeft de duw-vector, `dak(p, max_h)` het platte dak onder p, `in_chunk(c)` voor de weergaven.
- `scripts/gebouwen_3d.gd` (`Gebouwen3D`): per chunk één mesh (vertex-kleur), ramen via de shader (UV = meters langs de muur/omhoog, UV2.x = soort ramen). Muren/daken: zelfde draairichting als de cilinder, anders onzichtbaar (`cull_back`). Bord City Platzak = BoxMesh + Label3D. Schaduw alleen als schaduwen aan staan.
- `scripts/natuur.gd` (`Natuur`): bomen, bosjes, bloemen, bankjes (vaste seed), per chunk uitgerekend op aanvraag (`stuk(c)`, cache met Mutex, ook vanuit threads). `gebied(p)` = veld/bos/park/tuin. Hoogstens één boom per vakje van 6,4 m, dus `botsing()` kijkt in 9 vakjes. `in_bosje(p)` = verstopplek; `Spel.in_bosje` voor de auto.
- `scripts/natuur_3d.gd` / `natuur_2d.gd`: per chunk en per soort één MultiMesh, modellen in code. Tint via `INSTANCE_CUSTOM` (vertex-alpha 1 = blad). **In 3D moet `use_colors` ook aan staan (wit), anders zijn de tinten verkeerd in Compatibility.** 3D: mooi model tot 70 m, daarna simpel; krimpt weg bij `Instellingen.boom_afstand`. 2D: schaduwen in `schaduw_laag` onder de auto, kruinen erboven.
- `scripts/chunk_lader.gd` (`ChunkLader`): rekent chunks uit in achtergrond-threads (gebruikt door Natuur2D/3D).
- `scripts/grond_3d.gd` (`Grond3D`): 3D-grond in chunks rond `focus`, LOD 2/4/8 m met marge, rokken tegen kieren. Rekenwerk in `WorkerThreadPool` (`_bouw_arrays` mag geen nodes aanraken), mesh maken op de hoofdthread. Grond werpt alleen op Hoog schaduw. Chunks met een weg nooit grover dan 4 m. Chunks alleen tot `Instellingen.detail_afstand`; daarbuiten (en waar nog niets geladen is) de **verre grond** (één grof mesh, shader met `discard` binnen `_geladen_straal`). Plus één watervlak.
- `scripts/grond_2d.gd` (`Grond2D`): 2D-grond: per chunk een RF-textuur van 67x67 hoogtes (met 1 m rand) en een canvas-shader (kleur, heuvelschaduw, hoogtelijnen). **De kleuren in de shader moeten gelijk blijven aan `Terrein.kleur()`.** Tekenen met `clip_uv = false`, anders ontstaan er naden. Hoogtes én weg-meshes worden in de achtergrond berekend. Lagen: grond, wegen (één mesh per chunk), kruispunten, gebouwschaduwen, daken.
- `scripts/wereld_2d.gd` (`Wereld2D`): 2D van bovenaf, getekend met `_draw()`, `PX` = 10 pixels per meter.
- `scripts/wereld_3d.gd` (`Wereld3D`): 3D, simulatie (x, y) = 3D (x, 0, y), modellen kijken met de neus naar +x (`rotation.y = -hoek`).
- `scripts/hud.gd` (`Hud`): snelheid, hint, FPS-meter (F3) en `melding(tekst)`.
- `scripts/politie.gd` (`Politie`): `misdaad(ernst, altijd_gezien)` (1 = een ster, alleen met getuige), `hitte`/`sterren()`, `gezien`, `laatst_gezien`, `kwijt` tegen `zoek_tijd()`. `Wagen` = politieauto: ver weg een route via `Rijbanen.zoek(..., keren)`, dichtbij recht op je af, met `Auto.tik()`. `vrij_zicht(a, b)` = geen gebouw of heuvel ertussen. Te voet: `Voetgangers.agent()` (`Staat.AGENT`). `gepakt` -> `Spel._gepakt()` -> `_naar_bureau()`. `Spel.mag_sturen()` = doet de invoer mee. Weergave: `sterren.gd`, `Autos3D._zwaai()`.
- `scripts/klimaat.gd` (`Klimaat`, `Spel.klimaat`): klok (`uur`, `dag`; 1 minuut = 1 seconde), `zon()`, `nacht()`, `schemer()` (0..1), `mensen_factor()`, `verkeer_factor()`. `Wereld3D._werk_licht_bij()` (2x per seconde) zet zon/maan, lucht, mist en ramen.
- Weer (ook in `Klimaat`): `weer` + vloeiende `bewolking/regen/mist/sneeuw/nat/sneeuw_dek` (0..1), `zet_weer()`, `grip()` (-> `Auto.weg_grip`), `rij_factor()`, `zicht_factor()`. Shaders lezen `sneeuw_dek` en `nat` als **global uniform** (`[shader_globals]` in project.godot, gezet door Main). `neerslag_3d.gd` = één mesh rond de camera (shader laat hem vallen), `neerslag_2d.gd` = vlak over het beeld. Testen: `-- --meten --weer=0..4`.
- `scripts/lantaarns.gd` (`Lantaarns`): plekken van de palen. `lichten_3d.gd` / `lichten_2d.gd`: lantaarns en koplampen als optellende lichtvlekken (geen echte lampen: te zwaar); 2D-donker = `CanvasModulate`. Foto/meting op een tijd: `-- --meten --uur=23`.
- `scripts/kaart.gd` (`Kaart`): SubViewport die het eiland één keer tekent (1 px = 1 m; hoogtes in de achtergrond). Gebruikt door `minikaart.gd` (shader, draait mee in 3D) en `grote_kaart.gd` (toets M, pauzeert). `gebieden.gd` (`Gebieden.naam(p)`) = namen van de gebieden.
- `scenes/start.tscn` + `scripts/start.gd`: hoofdscène; laadscherm, maakt dan `main.tscn` en opent het menu (niet bij `--meten`/`--start2d`).
- `scripts/menu.gd` (`Menu`): start- en pauzemenu, vakken, instellingen, toetsen (bladzijden in code, `_nieuw_blad()` + `_knop()`). `Spel.bediening = false` in het startmenu.
- `scripts/opslag.gd` (`Opslag`): `user://vak_1..3.json`. Inhoud = `Spel.bewaar()`; laden/nieuw = `Main.begin(gegevens)` -> `Spel.begin()`. **Nieuwe dingen die bewaard moeten blijven: toevoegen in bewaar() én begin()**, met een standaardwaarde voor oude vakken.
- `scripts/instellingen.gd`: **autoload `Instellingen`**: kwaliteit (LAAG/MIDDEL/HOOG) met de afgeleide waarden (schaduwen, kijkafstand, boom_afstand, auto_afstand, mensen_afstand, resolutie_schaal, msaa, drukte). Signaal `veranderd`. Bewaard in `user://instellingen.cfg`.
- `scripts/meten.gd`: meetstand (`-- --meten [--foto]`): rijdt een rondje en meet elke stand (FPS, driehoeken, tekenopdrachten, tijd CPU/videokaart). `-- --meten --pos=x,y[,hoek] [--cam=x,y,hoogte] [--lopen]` (of `--pos=start`) maakt alleen een 3D- en 2D-foto op die plek (`user://foto_3d.png`, `foto_2d.png`).
- **Let op, Compatibility-eigenaardigheid:** een DirectionalLight mét schaduw is ~2,6x feller. Daarom `ZON_SCHADUW_CORRECTIE` in wereld_3d. Controleer de kleuren met `--meten --foto` (Laag zonder schaduw en Middel met schaduw moeten even fel zijn).
- Toetsen: Input Map in `project.godot` (gas, rem, links, rechts, turbo, loop_vooruit, loop_achteruit, in_uitstappen, kaart, pauze, wissel_weergave, toon_fps, wissel_kwaliteit), steeds toetsenbord + controller.

## Testen
- Testen zonder venster: `godot --headless --path . --quit-after 300` (start in 2D met `-- --start2d`)
- **Let op:** de laptop heeft maar 2 kernen. Draait het spel ook vanuit de editor, dan kloppen de metingen niet: vraag de gebruiker dat eerst te sluiten.
- Dit is de laptop zelf (HD 510): meet de FPS met `godot --path . -- --meten` (met een venster). Testscripts met `-s` laden geen autoloads, dus die werken niet met `Instellingen`.
