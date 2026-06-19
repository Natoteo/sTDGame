# Codex-Prompt 01 — Schicht 1 Scaffold

So benutzen: Den gesamten Block unter "PROMPT" in Codex einfuegen. Danach die
erzeugten/geaenderten Dateien + etwaige Fehlermeldungen an Claude zurueckschicken.

## PROMPT

Du baust den ersten spielbaren Prototyp eines Factory x Tower Defense-Spiels
in Godot 4.x mit GDScript. Es ist ein neues, leeres Projekt. Halte dich
exakt an die folgenden Vorgaben. Erfinde keine zusaetzlichen Features.

Oberste Architektur-Regel (nicht verletzen)

Trenne Simulation strikt von Darstellung:

Die Simulation ist reine Logik/Daten und kennt KEINE Nodes, Meshes oder Sprites.
Die Darstellung liest den Simulationszustand und rendert ihn.
Begruendung: spaeterer Art-Upgrade darf ein reiner View-Tausch sein, kein Rewrite.

Technische Rahmenbedingungen

3D-Szene, aber ausschliesslich Godot-Primitive als Platzhalter
(BoxMesh, CylinderMesh, SphereMesh, CapsuleMesh). Keine externen Assets.
Fixe Kamera: leicht gekippt (~55 Grad von oben), KEINE Rotation durch den
Spieler. Die ganze Spielflaeche soll sichtbar sein. Perspektivisch oder
orthographisch ist ok — waehle, was die beste Lesbarkeit gibt.
Raster: quadratisches Grid, z. B. 16 x 12 Kacheln, Kachelgroesse als
Konstante (z. B. 1.0 Welt-Einheit). Alles snappt auf Kachel-Koordinaten.
Feste Ticks: Simulation laeuft mit fixem Schritt, 10 Ticks/Sekunde,
ueber einen Akkumulator in _process(delta). Rendering darf jeden Frame laufen.
Nutze typisiertes GDScript (explizite Typen bei Variablen, Funktions-
rueckgaben und Dictionary-Zugriffen), um Variant-Warnungen zu vermeiden.

Dateistruktur (anlegen)

project.godot
scenes/Main.tscn          # Hauptszene, laedt scripts/Main.gd
scripts/Main.gd           # Einstieg: verbindet Sim + View + Input + Kamera
scripts/Simulation.gd     # reine Logik/Daten (RefCounted, KEINE Nodes)
scripts/GridView.gd       # rendert den Sim-Zustand mit Primitiven

(Falls eine andere, saubere Struktur sinnvoller ist, ist das ok — aber die
Sim/View-Trennung MUSS erhalten bleiben.)

Simulation (scripts/Simulation.gd)

Grid aus Kacheln. Jede Kachel hat einen Typ:

EMPTY
SOURCE — erzeugt alle N Ticks ein Item.
BELT — hat eine Richtung; bewegt ein Item pro Tick eine Kachel weiter.
TOWER — frisst ankommende Items als Munition (Munitionszaehler). Feuert,
wenn Munition > 0 und ein Gegner in Reichweite ist; verbraucht dabei Munition
und fuegt dem Gegner Schaden zu. Ohne Munition feuert er nicht.
CORE — die zu verteidigende Basis. Hat HP.

Fester Startaufbau fuer den MVP (hartkodiert ist ok):

1x SOURCE links, eine gerade BELT-Linie nach rechts, 1x TOWER am Ende,
1x CORE als Verteidigungsziel.
Gegner spawnen am rechten/oberen Rand und laufen entlang eines festen Pfades
Richtung CORE. Erreicht ein Gegner den CORE, verliert dieser HP.

Wellen: genau 3 endliche Wellen, jede etwas staerker (mehr Gegner und/
oder mehr HP) als die vorige. Kurze Pause zwischen den Wellen.

Fluss-Zustand pro BELT-Kachel (fuer die Farbdarstellung):

FLOWING (gruen): in den letzten X Ticks lief ein Item durch.
STALLED (gelb): Item liegt, kann aber nicht weiter (z. B. blockiert).
EMPTY (rot): kein Nachschub.

Die Sim stellt klare Lese-Methoden bereit (z. B. get_tile(x, y),
get_belt_flow(x, y), tower_ammo(), core_hp(), current_wave(),
is_won(), is_lost()) und eine tick()-Methode.

Darstellung (scripts/GridView.gd)

Pro Kachel ein Mesh passend zum Typ (z. B. Source = Box, Belt = flacher
Quader, Tower = Zylinder, Core = groessere Box, Gegner = Kapsel).
Foerderband-Fluss ueber emissive Farbe: gruen/gelb/rot je nach Flusszustand.
Tower zeigt sichtbar an, ob er Munition hat (z. B. Farbe oder kleines Mesh).
Items auf dem Band sichtbar als kleine Meshes (optional interpoliert).
Gegner als bewegte Kapseln entlang ihres Pfads.

Interaktion (minimal, aber sie ist der Kern-Test)

Der Spieler muss eine gerissene Versorgungslinie reparieren koennen:

Klick auf eine leere Kachel -> BELT setzen (mit sinnvoller Richtung Richtung Tower).
Klick auf eine BELT-Kachel -> BELT entfernen.
SOURCE, TOWER und CORE sind nicht veraenderbar.
Mehr Input gibt es im MVP nicht.

HUD (sehr schlicht)

Text-Label mit: aktuelle Welle (z. B. "Welle 2/3"), Tower-Munition, Core-HP,
und Sieg-/Niederlage-Text.

Abnahme-Kriterien (muss erfuellt sein)

Spiel startet ohne Fehler; gesamte Flaeche ist bei fixer Kamera sichtbar.
Items wandern sichtbar von der SOURCE ueber das Band zum TOWER.
Der TOWER feuert auf Gegner, solange er Munition hat, und stoppt, wenn leer.
Drei Wellen spawnen nacheinander und werden staerker.
Entfernt der Spieler ein Band-Stueck, faerbt sich die Linie rot, der TOWER
laeuft leer, und Gegner kommen durch — setzt der Spieler das Band neu, fliesst
es wieder gruen und der TOWER feuert wieder. (Das ist der Reparatur-Loop.)
Sieg, wenn 3 Wellen ueberlebt; Niederlage, wenn Core-HP auf 0.

Was NICHT bauen

Kein Strom, keine Tiers, kein Research, keine Magie, keine Hazard-Zonen, keine
Schutzanzuege, keine frei laufenden NPCs/Einheiten, kein Pathfinding ausser dem
einen festen Gegnerpfad. Nur der oben beschriebene Loop.

Am Ende ausgeben

Liste aller erstellten/geaenderten Dateien.
Kurz: wie man das Spiel in Godot startet.
Etwaige Annahmen, die du treffen musstest.
