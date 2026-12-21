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
- Testen zonder venster: `godot --headless --path . --quit-after 300`
