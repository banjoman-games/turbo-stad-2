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
- `scripts/spel.gd` (`Spel`): de spellogica in `_physics_process` (60/s). **Weergaven lezen alleen uit Spel**, ze veranderen niets.
- `scripts/auto.gd` (`Auto`): rijgedrag van een auto (arcade). Alles in **meters**. Assen: x naar rechts, y naar beneden; hoek 0 = naar +x.
- `scripts/testveld.gd` (`Testveld`): gegevens van het testveld (wordt in stap 3 vervangen door de stad).
- `scripts/wereld_2d.gd` (`Wereld2D`): 2D van bovenaf, getekend met `_draw()`, `PX` = 10 pixels per meter.
- `scripts/wereld_3d.gd` (`Wereld3D`): 3D, simulatie (x, y) = 3D (x, 0, y), modellen kijken met de neus naar +x (`rotation.y = -hoek`). Kenney-automodel op `AUTO_MODEL`, anders `_reserve_auto()`.
- `scripts/hud.gd` (`Hud`): snelheid, hint, FPS-meter (F3) en `melding(tekst)`.
- `scripts/instellingen.gd`: **autoload `Instellingen`**: kwaliteit (LAAG/MIDDEL/HOOG) met de afgeleide waarden (schaduwen, kijkafstand, resolutie_schaal, msaa, drukte). Signaal `veranderd`. Bewaard in `user://instellingen.cfg`.
- `scripts/meten.gd`: meetstand (`-- --meten [--foto]`): rijdt rondjes en meet elke stand.
- **Let op, Compatibility-eigenaardigheid:** een DirectionalLight mét schaduw is ~2,6x feller. Daarom `ZON_SCHADUW_CORRECTIE` in wereld_3d. Controleer de kleuren met `--meten --foto` (Laag zonder schaduw en Middel met schaduw moeten even fel zijn).
- Toetsen: Input Map in `project.godot` (gas, rem, links, rechts, turbo, wissel_weergave, toon_fps, wissel_kwaliteit), steeds toetsenbord + controller.

## Testen
- Testen zonder venster: `godot --headless --path . --quit-after 300` (start in 2D met `-- --start2d`)
- Dit is de laptop zelf (HD 510): meet de FPS met `godot --path . -- --meten` (met een venster). Testscripts met `-s` laden geen autoloads, dus die werken niet met `Instellingen`.
