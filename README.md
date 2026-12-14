# ws2812b-snap-panel

Brechbares LED-Panel: **98,8 × 98,8 mm, 5 × 5 adressierbare LEDs im 20-mm-Raster**. Jede LED sitzt auf einer
eigenen 20 × 20-mm-Zelle. Das Panel kann an jeder Zellgrenze auseinandergebrochen werden, z. B. in
4 × 4, 3 × 5, Streifen oder einzelne Zellen. Jedes Stück funktioniert für sich oder zusammen mit anderen.
Gedacht für Wortuhren, Wort-Thermometer und andere Anzeigen mit Lichtkammern.

| SMD (WS2812B 5050) | THT (WS2812D-F5, 5 mm) |
|---|---|
| ![SMD-Variante von oben](bilder/smd-oben.png) | ![THT-Variante von oben](bilder/tht-oben.png) |

## Zwei Varianten

| Variante | LED | Kondensator | Löten |
|---|---|---|---|
| `smd` | WS2812B (5050) | 100 nF, 0603 | Bestückung durch JLCPCB (BOM/CPL aus `pft.py export`) oder Heißluft |
| `tht` | 5-mm-LED mit Controller, 4 Beine: **WS2812D-F5** | 100 nF Scheibenkondensator, RM 2,5 mm | normaler Lötkolben |

**THT-Pinbelegung:** von links `DI G + DO` (1 DOUT, 2 VDD, 3 GND, 4 DIN wie beim WS2812D-F5), eckiges Pad und
flache Seite der LED = **DO**, das längste Bein ist `+`. Der **PL9823-F5** hat die umgekehrte Folge (DIN, VDD,
GND, DOUT) und passt nicht: Mit DIN auf `DI` wären + und GND vertauscht.
Die Belegung steht neben jedem Pin auf beiden Seiten der Platine. Je nach Hersteller kann sie abweichen,
also vor dem Bestellen mit dem Datenblatt vergleichen. Die Pads haben 1,27 mm Abstand wie die Beine, die LED
sitzt ohne Biegen gerade. Zwischen den Pads sind nur 0,2 mm: mit dünner Spitze und wenig Zinn löten.

## Aufbau einer Zelle

- **Oberseite:** LED, 100 nF, Daten `DI → DO` und +5 V
- **Unterseite:** durchgehende GND-Fläche
- **Lötpunkte** je Zelle (durchkontaktiert, Ø 0,9 mm, Draht von unten durchstecken): `DI`, `DO`, `5V`, `GND`
- **2 Lötbrücken** je Zelle neben `DO`, auf **Ober- und Unterseite** (Pads durchkontaktiert, von der Seite
  zuzinnen, die gerade erreichbar ist): eine mit Pfeil **nach oben**, eine mit Pfeil **nach unten** (zwei Pads
  mit 0,3 mm Abstand, ohne Lotpaste)
- **2 Befestigungslöcher** für M2-Kunststoffschrauben (2,2 × 6,5), in jeder Zelle oben rechts und unten links.
  Bei einer gedrehten Zelle liegen sie wieder an denselben Stellen.
- Alle Bauteile (`D7`, `C7 100nF`), Lötpunkte und die Datenrichtung (Pfeil) sind oben **und** unten beschriftet.
  Man kann also ohne Schaltplan bestücken und anschließen.

### Zickzack

Reihe 1, 3, 5 laufen nach **rechts**, Reihe 2 und 4 nach **links**. Eine Zelle einer Linksreihe ist genau die um
180° gedrehte Zelle einer Rechtsreihe. Daraus folgt:

- **Innerhalb einer Reihe** sind die Daten über die Stege verbunden.
- **Zwischen den Reihen** sind die Daten zunächst **offen**, denn wo das Panel gebrochen wird, ist vorher nicht
  bekannt. Am Reihenende schließt man die **Lötbrücke** mit einem Tropfen Lötzinn, der Pfeil zeigt zur
  nächsten Reihe. Die Brücke verbindet `DO` dieser LED mit `DI` der LED darüber bzw. darunter (die liegt wegen
  des Zickzacks auf derselben Seite). So wird ein zurechtgebrochenes Stück **ohne Drähte** zur Schlangenlinie.
  Nur die Brücke am Reihenende schließen. In der Mitte einer Reihe würde sie zwei Ausgänge auf einen
  Eingang legen.
- Drähte braucht man nur noch zwischen getrennten Stücken (z. B. von Panel zu Panel).
- **5 V und GND** sind auch zwischen den Reihen verbunden. Ein ganzes Panel braucht nur eine Einspeisung.
- Wird ein Panel (oder ein Stück) **um 180° gedreht** eingebaut, passt es wieder ins Zickzack. So lassen sich
  Anzeigen mit ungerader Reihenzahl aus mehreren Panels zusammensetzen.
- Einzelne Zellen kann man beliebig drehen, sie passen in jede Reihe.

## Brechen

Zwischen den Zellen liegen 1,2 mm breite Frässchlitze. Pro Zellkante bleibt nur **ein schmaler Steg** stehen,
gerade breit genug für die Leiterbahnen:

- senkrechte Kanten: **1,55 mm** (Daten 0,2 mm + 5 V oben, GND unten)
- waagerechte Kanten: **1,55 mm**: oben 5 V + Leitung nach unten, unten GND + Leitung nach oben.
  Die beiden Brücken-Leitungen liegen übereinander, so sind es je Lage nur zwei Bahnen.

Zum Brechen das Panel an der Linie über eine Tischkante legen und abknicken, oder die Stege mit einem
Seitenschneider durchtrennen. Danach ggf. den Grat mit einer Feile glätten. **Erst brechen, dann bestücken**
(THT) bzw. vorsichtig brechen (SMD), damit keine Lötstellen reißen.

## Bestellen (JLCPCB)

Die Fertigungsdaten liegen nicht im Repo, sondern werden erzeugt (siehe [Neu erzeugen](#neu-erzeugen)):

| Datei (`build/<variante>/`) | Inhalt |
|---|---|
| `ws2812b-snap-panel-<variante>-gerber.zip` | Gerber + Bohrdaten |
| `…-bom.csv`, `…-cpl.csv` | JLCPCB-Stückliste und Bestückungsliste für Teile mit LCSC-Nummer (`[lcsc]` in `platinen.toml`) |
| `…-handbestueckung.csv` | alle übrigen Teile |
| `….step`, `…-oben.png`, `…-unten.png` | 3D-Modell und Ansichten |

Einstellungen: 2 Lagen, FR-4, 1,6 mm, 98,8 × 98,8 mm. Die Schlitze sind normale Innenfräsungen. JLCPCB verlangt dafür keinen Aufpreis
(keine „Panelisierung durch JLCPCB“ wählen, das Panel ist schon fertig). Bei SMD-Bestückung die Drehung der
LEDs in der Vorschau prüfen.

## Stromversorgung

Pro LED bis 60 mA (weiß, volle Helligkeit). 5 V-Netzteil passend dimensionieren und die Helligkeit in der
Firmware begrenzen. Bei mehreren Panels jedes Panel bzw. jedes Stück an `5V`/`GND` einspeisen.

## Gehäuse-Baukasten (OpenSCAD)

`mechanik/snap_panel.scad` enthält Module für Wort-Anzeigen mit diesem Panel:
Front mit Buchstaben und Lichtkammern (20-mm-Raster), Schraubdome für die Zellen, Rückdeckel zum
Einklipsen, Halter für Arduino Nano (ohne Stiftleisten), kleine Platinen, Ferritantennen und eine
USB-C-Buchsenplatine.

- **Flach:** Lichtkammern 12 mm, Elektronikraum frei wählbar (`cav`, Standard 11 mm). Mit Nano ohne
  Stiftleisten reichen 8–9 mm, eine Ferritantenne liegt in einer Mulde im Deckel. Gesamttiefe ca. 27–30 mm.
- **Clips:** waagerechte Federzungen im Deckelrand (federn in der Deckelebene), Haken mit flacher
  Schräge: halten sicher und lassen sich unten mittig mit einem Schraubendreher abhebeln.
- **Aufhängung wie beim Bilderrahmen:** drei Öffnungen in Butternut-Form im Deckel (links, Mitte,
  rechts). Unten rund für den Kopf, darüber ein langer Hals. An einem Nagel/einer Schraube in der Mitte oder
  an zwei links/rechts aufhängen. Kopf ≤ 9 mm, Schraube/Nagel ca. 4–5 mm aus der Wand stehen lassen.

```openscad
use <ws2812b-snap-panel/mechanik/snap_panel.scad>
letters = ["ESxIST", ...];
sp_front(letters, rows = 11, cols = 11);          // schwarz
sp_front_clear(letters, rows = 11, cols = 11);    // transparent, Buchstaben 3 Layer
```

Benutzt z. B. von der Wortuhr und dem Wort-Thermometer (als Git-Submodul eingebunden).

## Neu erzeugen

Die Platinen werden vollständig von `scripts/gen_panel.py` erzeugt (KiCad 10), die `.kicad_pcb` liegt deshalb
nicht im Repo. Prüfung und Fertigungsdaten übernimmt [pcb-fab-tools](https://github.com/veitforabetterworld/pcb-fab-tools)
(Submodul `tools/kicad`, Konfiguration in `platinen.toml`):

```sh
git submodule update --init
python tools/kicad/pft.py gen            # kicad/ws2812b-snap-panel-{smd,tht}.kicad_pcb erzeugen (zum Öffnen in KiCad)
python tools/kicad/pft.py export         # erzeugt neu, DRC, Fertigungsdaten nach build/smd und build/tht
python tools/kicad/pft.py export smd     # nur eine Variante
python tools/kicad/pft.py render         # README-Bilder bilder/smd-oben.png, bilder/tht-oben.png
```

## Lizenz

[PolyForm Noncommercial 1.0.0](LICENSE): frei nutzbar, veränderbar und weitergebbar, aber nur nicht kommerziell.
Keine Gewährleistung, keine Haftung.

Required Notice: Copyright Veit Götz (https://github.com/veitforabetterworld/ws2812b-snap-panel)
