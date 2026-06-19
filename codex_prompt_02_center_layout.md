# Codex-Prompt 02 — Center-Layout + Lesbarkeit

> So benutzen: Block unter "PROMPT" in Codex einfuegen. Danach geaenderte Dateien
> + etwaige Fehler an Claude zurueck.

---

## PROMPT

Du arbeitest am bestehenden Godot-4-Projekt (Factory x Tower Defense). Die Dateien
`scripts/Simulation.gd`, `scripts/GridView.gd`, `scripts/Main.gd` existieren bereits.
Aendere nur das Noetige. Bewahre die bestehende Architektur:

- **Simulation bleibt reines `RefCounted`, KEIN Node-Zugriff.**
- **View liest nur den Sim-Zustand und rendert.**
- Feste Ticks (10 Hz) und fixe Kamera bleiben.
- Typisiertes GDScript.
- **KEINE neuen Systeme.** Element-Set bleibt: SOURCE, BELT, TOWER, CORE, Gegner,
  3 endliche Wellen. Kein Strom, keine Tiers, kein zweiter Tower, kein Research,
  keine Hazards. Nur die zwei unten beschriebenen Aenderungen.

### Aenderung A — Center-Layout mit radialen Gegnern (Simulation)

Ziel: Der CORE steht in der **Mitte**, Gegner kommen von **mehreren Seiten** direkt
auf die Mitte zu. Das ersetzt den bisherigen einen festen L-Pfad.

- Grid auf **15 x 15** umstellen (ungerade -> echte Mittelkachel), Konstanten
  entsprechend anpassen. Kamera in `Main.gd` so nachziehen, dass das ganze
  15x15-Feld sichtbar bleibt.
- **CORE** auf die Mittelkachel (7, 7).
- **TOWER** direkt daneben, z. B. (7, 6). Tower-Reichweite so erhoehen
  (z. B. ~8.0), dass er Annaeherungen aus den meisten Richtungen treffen kann.
  (Bewusst weiterhin nur EIN Tower — Luecken sind ok und gewollt.)
- **SOURCE** an einem Rand, z. B. (7, 0), mit einer geraden BELT-Linie nach unten
  bis zum TOWER. Das ist die Versorgungslinie, die der Spieler reparieren koennen
  muss (Klick-Toggle wie bisher, `_direction_toward_tower` weiter nutzen).
- **Gegner-Spawns**: statt einem Pfad nun **mehrere Spawn-Punkte am Rand**
  (z. B. 6-8 Punkte: Ecken + Kantenmitten). Jeder gespawnte Gegner laeuft in
  **gerader Linie zur Mittelkachel (CORE)**. Beim Spawnen Spawn-Punkt
  rotierend/zufaellig aus der Liste waehlen, damit die Welle von verschiedenen
  Seiten kommt. Erreicht ein Gegner den CORE: -1 Core-HP, Gegner entfernen
  (wie bisher).
- Wellenanzahl/-staerken (5x4HP, 8x6HP, 12x9HP) erstmal beibehalten.
- Enemy-Bewegung: gerade Interpolation Spawn -> CORE-Mitte mit `speed_per_tick`.
  Der alte feste ENEMY_PATH faellt weg.

### Aenderung B — Foerderbaender lesbar machen (nur View / GridView.gd)

Ziel: Man muss auf einen Blick sehen, dass eine Kachel ein **Band mit Richtung**
ist und ob es **fliesst**. Funktionale Klarheit, nicht Huebschheit.

- Auf jeder BELT-Kachel ein sichtbarer **Richtungs-Indikator**: ein kleiner
  Pfeil/Chevron (aus Primitiven, z. B. ein schmaler, in Flussrichtung gedrehter
  Keil/BoxMesh) oben auf dem Band, der in `tile.direction` zeigt.
- **Fluss klar farbcodiert** (emissive): gruen = FLOWING, gelb = STALLED,
  rot = EMPTY — sowohl auf der Bandflaeche als auch auf dem Pfeil.
- **Items auf dem Band** deutlich sichtbar (etwas groesser, kontrastfarben).
  Optional sanfte Interpolation der Item-Position zwischen Ticks.
- **CORE** als klar erkennbares, leuchtendes Sonder-Mesh in der Mitte (z. B.
  Oktaeder/Pyramide statt schlichter Box), damit "das ist das Wertvolle" sofort liest.
- **TOWER**: kleiner gerichteter Aufsatz (Lauf), der optisch zum letzten Ziel
  zeigt (`get_last_shot_target`), damit man Feuern sieht.
- Eine schlichte **Bodenebene / Grid-Linien im Spiel** hinzufuegen, damit das Feld
  nicht im Leeren schwebt und die Kacheln als Raster lesbar sind.

KEIN Detail-Art-Pass, keine Texturen, keine externen Assets — nur Primitive +
Farbe + Form, um Richtung, Fluss und Rollen klar zu machen.

### Abnahme-Kriterien

1. Startet fehlerfrei; das ganze 15x15-Feld ist sichtbar (Kamera nachgezogen).
2. CORE leuchtet zentral in der Mitte; TOWER daneben.
3. Gegner spawnen von mehreren Raendern und laufen gerade auf die Mitte zu.
4. Baender zeigen sichtbar Richtung (Pfeil) und Fluss (gruen/gelb/rot).
5. Reparatur-Loop unveraendert testbar: Band entfernen -> rot, Tower leer,
   Gegner kommen durch -> Band neu setzen -> gruen, Tower feuert wieder.
6. Sieg nach 3 Wellen / Niederlage bei Core-HP 0 wie bisher.

### Am Ende ausgeben

- Liste der geaenderten Dateien.
- Welche Konstanten du fuer Grid/Reichweite/Kamera gesetzt hast.
- Etwaige Annahmen.
