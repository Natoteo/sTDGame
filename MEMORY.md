# Factory-TD — Memory

Stand: 2026-06-19 (Session 1 — Scaffold gebaut; Iteration: Center-Layout + Lesbarkeit beauftragt)

Dieses File fasst Vision, Designentscheidungen, Scope und Fortschritt zusammen.
Es ist als Wiedereinstieg fuer spaetere Sessions gedacht. Bei neuer Session:
dieses File + die aktuellen Projektdateien an Claude schicken.

## Projektkontext

- Neues Projekt, **getrennt** vom alten `DungeonCrawler` / `Dungeon-Run`.
  Nichts aus dem Dungeon-Crawler wird wiederverwendet.
- Genre: **Factory x Tower Defense** ("deine Fabrik IST deine Verteidigung").
- Engine: **Godot 4.x**, Sprache **GDScript**.
- Arbeitsweise: Der Nutzer arbeitet **ausschliesslich ueber Codex** (Coding-Agent).
  Claude schreibt die Prompts, fuehrt dieses Memory + Changelog. Der Nutzer
  fuehrt die Prompts in Codex aus und schickt Dateien/Fehler zurueck.
- Arbeitstitel: noch offen (Platzhalter: `Factory-TD`).

## Vision / Pitch

- Kern-Suchthaken: **eine Versorgungslinie unter Wellendruck am Leben halten.**
  Bricht ein Band/Strang, bekommt der Tower keine Munition, die naechste Welle
  bricht tiefer durch -> **Kaskaden-Versagen**. Genau dieser Moment ist das Spiel.
- Spannung: **Wachstum vs. Sicherheit.** Jede Ressource in die Expansion gesteckt
  fehlt an der Front, und umgekehrt.
- Vibe-Referenzen: **Mindustry** (naechster Verwandter: top-down Fabrik+TD),
  **They Are Billions** (Gefuehl: verletzliche Basis unter Hordendruck).
  WICHTIG: nur das *Gefuehl* von TAB uebernehmen, NICHT die RTS-Schicht.

## Harte Designentscheidungen (gelockt in Session 1)

- **3D ab Tag eins**, aber mit **Godot-Primitiven** (BoxMesh, CylinderMesh, etc.)
  als Start. Detaillierte Modelle kommen spaeter als In-Place-Austausch am
  selben Node (gleiche Position, gleiches Raster, gleiche Logik).
- **Fixe 2.5D-Kamera** (leicht gekippt, ~50-60 Grad, KEINE freie Rotation).
  Grund: loest Verdeckung, behaelt Lesbarkeit wie top-down.
- **Alles snappt aufs Raster.** Gebaeude sind Meshes auf Kachel-Koordinaten.
- **Simulation strikt von Darstellung getrennt.** Die Sim kennt nur Kacheln,
  Zustaende, Fluesse — KEINE Meshes/Sprites. Die Grafik ist nur eine Ansicht.
  Folge: Ein Rueckfall auf flache Ansicht waere gratis; Art-Upgrade ist ein
  reiner View-Tausch, kein Rewrite.
- **Feste Ticks** (Vorschlag 10 Ticks/Sekunde) fuer die gesamte Fabriklogik.
  Macht Logik und Balancing planbar/deterministisch.
- **Fluss ueber Farbe.** Foerderband-Linien leuchten (emissive):
  gruen = fliesst, gelb = stockt, rot = leer/keine Versorgung.
- **Stylisiertes Low-Poly als ZIELSTIL**, nicht als "haesslicher Platzhalter".
  Flat-shaded, klare Palette = ein abgeschlossener Look.
- **KEINE frei laufenden NPCs / Einheiten.** Kein Pathfinding-/Einheiten-KI-/
  RTS-Layer. Das ist die "zweites Spiel"-Falle und bleibt draussen.

## Scope-Disziplin (wichtigstes Risiko des Projekts)

Groesste Gefahr ist Scope-Creep: eine neue Idee killt den Scope der vorigen.
Regeln:
- Schicht 2 wird NIE gebaut, bevor Schicht 1 nachweislich Spass macht.
- Neue Ideen werden hier geparkt, nicht sofort gebaut.

### Schicht 1 — MVP (das bauen wir JETZT)

> eine Ressource -> ein Foerderband -> ein Tower (frisst Munition) -> drei
> endliche Wellen. Feste Ticks. 3D-Primitive. Fluss-Linien in gruen/gelb/rot.

Test-Frage, die der MVP beantworten muss:
**"Macht es Spass, unter Wellendruck eine gerissene Versorgungslinie zu reparieren?"**

### Schicht 2 — geparkt (erst nach bewiesenem Spass)

- Verletzliche Bau-Kacheln (Gebaeude im Bau = niedrige HP, kein Output, kann
  von Wellen zerstoert werden). -> liefert das "Verletzliches schuetzen"-Gefuehl
  OHNE laufende NPCs.
- Umwelt-Hazard-Zonen (heiss/gefaehrlich).
- **Schutzanzug-Produktion als Expansions-Gate** (beste Mechanik-Idee bisher:
  diegetisches Gating — du kommst erst in die heisse Zone, wenn deine Fabrik
  Anzuege produziert; Gate als Ziel statt als kuenstliche Mauer).
- Strom/Energie als eigene Versorgungs-Schicht.
- Gebaeude-Tiers + Upgrades pro Gebaeude.
- Research-Baum (RimWorld-artig).
- Tech-Eras: Mittelalter -> Modern.
- Magie-Strang parallel zu Tech (Solar -> Verdichter -> Tesla; HV-Solar ->
  Ultra-Verdichter -> Beam Tower).
- Endlose statt endliche Wellen.

## Architektur-Notizen

- Sim-Schicht: reine Daten/Logik, kein Node-Zugriff. Grid als 2D-Array von
  Tiles; jede Tile kennt Typ (leer/source/belt/tower/core), Richtung, Inhalt.
- View-Schicht: liest Sim-Zustand pro Frame und stellt Meshes/Farben dar.
- Tick-Loop: Akkumulator ueber `_process(delta)`, fixer Schritt; Sim rueckt pro
  Tick alles ein Feld weiter. Rendering interpoliert optional, muss aber nicht.
- Entity-Rendering: ein Node/Mesh pro Tile-Inhalt; Art-Upgrade = Mesh tauschen.

## Workflow Claude <-> Codex <-> Nutzer

1. Claude liefert einen praezisen Codex-Prompt (eigenes File pro Schritt).
2. Nutzer fuehrt ihn in Codex aus.
3. Nutzer schickt Claude die geaenderten/neuen Files + etwaige Fehler zurueck.
4. Claude aktualisiert dieses MEMORY (Changelog!) und liefert den naechsten Prompt.
- Bei jeder Session zuerst dieses File lesen, dann Code lesen, dann handeln.

## Changelog

- **2026-06-19 / Session 1:** Richtung, Optik (3D-Primitive, fixe 2.5D-Kamera,
  raster-gesnappt, getrennte Sim, feste Ticks, Farb-Fluss), Scope (Schicht 1
  vs. Schicht 2) festgelegt. Erster Codex-Prompt fuer Schicht 1 erstellt
  (`codex_prompt_01_scaffold.md`). Noch kein Code vorhanden.
- **2026-06-19 / Session 1 (Forts.):** Codex hat Scaffold gebaut. Claude hat den
  Code gelesen: Architektur sauber, Sim/View getrennt, alle 6 Abnahme-Kriterien
  erfuellt, startet fehlerfrei (Godot 4.6.3). Naechster Schritt ist der PLAYTEST
  (Hook-Test), KEIN neuer Code davor. Balance-Beobachtung dokumentiert (s. o.).
- **2026-06-19 / Session 1 (Iteration):** Nutzer-Feedback: sieht zu simpel aus,
  Baender nicht als Bahnen lesbar; Wunsch nach Center-Core + Gegner von aussen.
  Bewertung: KEIN Scope-Creep (gleiche Bausteine, kein neues System) -> ok.
  Prompt 02 erstellt (`codex_prompt_02_center_layout.md`): (A) Layout auf 15x15,
  CORE Mitte (7,7), EIN Tower (7,6) mit groesserer Reichweite, SOURCE+Band von
  oben, Gegner aus mehreren Rand-Spawns gerade zur Mitte; (B) View-Lesbarkeit
  (Band-Richtungspfeile, Fluss-Farbe, sichtbare Items, leuchtender Core,
  gerichteter Tower-Lauf, Bodengrid). Weiter nur Primitive, kein Art-Pass.
  GEPARKT: "Center + Gegner von allen Seiten" will natuerlich MEHRERE Tower +
  mehrere Versorgungslinien -> erst NACH bestaetigtem Hook (waere Prompt 03).

## Offene Punkte / Naechste Schritte

- [x] Codex-Prompt 01 ausfuehren (Projekt-Scaffold + Schicht-1-Loop). -> ERLEDIGT.
- [x] Ergebnis-Files an Claude. Code von Claude gelesen & gegen Architektur geprueft.
- [ ] **PLAYTEST (naechster Schritt, KEIN neuer Code davor):** Beantwortet der MVP
      die Kernfrage "Macht Reparieren unter Druck Spass?" Feel berichten, nicht
      "funktioniert ja/nein".
- [ ] Danach: je nach Feel entweder Mini-Tuning-Prompt (nur Zahlen) ODER Prompt 02.
- [ ] Arbeitstitel festlegen.

## Architektur-Review (Claude, 2026-06-19)

Scaffold ist sauber und erfuellt alle 6 Abnahme-Kriterien:
- `Simulation.gd`: reines `RefCounted`, KEIN Node-Zugriff. Trennung eingehalten.
- `Main.gd`: Tick-Akkumulator bei FIXED_STEP 0.1 (= 10 Hz). Fixe orthografische
  Kamera -55 Grad. Klick -> Ray -> Kachel -> `toggle_belt_at` (Reparatur-Input).
- `GridView.gd`: liest Sim, rendert Primitive. View-only.
- Layout: SOURCE(1,6) -> Band -> TOWER(9,6); CORE(13,6); fester Gegnerpfad
  (15,2)->(15,9)->(13,9)->(13,6). Tower-Range 6.25 deckt die Annaeherung ab.

### Balance-Beobachtung fuers Tuning (gefunden, noch nicht geaendert)

- Quelle: 1 Item / 6 Ticks (0.6 s). Tower feuert: 1 Schuss / 4 Ticks (0.4 s).
  -> Tower kann **auch bei heilem Band leer laufen** (Verbrauch > Nachschub).
  Fuer spaeteren Fabrik-Durchsatz gut, fuer den MVP-Hooktest evtl. verwirrend.
  Falls Tower bei intaktem gruenem Band staendig verhungert: SOURCE_INTERVAL_TICKS
  senken, damit "heile Linie = genug" gilt und erst das Zerreissen Druck macht.
- Wellen: W1 5x4HP, W2 8x6HP, W3 12x9HP. Tower 2 dmg/Schuss. Core 10 HP,
  Leak = -1 HP. W1 sollte Lernwelle sein, W3 knapp. Beim Playtest verifizieren.

## Codex Execution Notes

## Codex Execution Notes

- 2026-06-19: Workspace bereinigt und Codex-Prompt 01 ausgefuehrt.
- Angelegt: project.godot, scenes/Main.tscn, scripts/Main.gd, scripts/Simulation.gd, scripts/GridView.gd.
- Hinterlegt: MEMORY.md und codex_prompt_01_scaffold.md.
- Godot 4.6.3 headless startet ohne Fehler.
- Naechster Schritt: erster Playtest, Reparatur-Loop fuehlen, Tickrate/Wellenwerte justieren.

## Codex Execution Notes

- 2026-06-19: `codex_prompt_02_center_layout.md` im Projekt hinterlegt und umgesetzt.
- Geaendert: `Simulation.gd`, `GridView.gd`, `Main.gd`, `MEMORY.md`, `codex_prompt_02_center_layout.md`.
- Layout: 15x15, CORE (7,7), TOWER (7,6), SOURCE (7,0), Bandlinie nach unten.
- Gegner: rotierende Rand-Spawns laufen gerade zur Mitte.
- View: Band-Pfeile, Flow-Farben auf Band und Pfeil, groessere Items, leuchtender Core, gerichteter Tower-Lauf.
- Bugfix: Schussstrahl nutzt jetzt einen CylinderMesh-Beam mit Y-Achse zwischen Tower und Ziel statt eines falsch wirkenden Box-Beams.
- Hinweis: Godot-Headless-Start wurde in dieser Runde vom Approval-Dialog abgelehnt; bitte beim naechsten Run validieren.
