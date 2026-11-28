# ws2812b-snap-panel

Brechbares LED-Panel: **100 × 100 mm, 5 × 5 adressierbare LEDs im 20-mm-Raster**. Jede LED sitzt auf einer
eigenen 20 × 20-mm-Zelle. Das Panel kann an jeder Zellgrenze auseinandergebrochen werden, z. B. in
4 × 4, 3 × 5, Streifen oder einzelne Zellen. Jedes Stück funktioniert für sich oder zusammen mit anderen.
Gedacht für Wortuhren, Wort-Thermometer und andere Anzeigen mit Lichtkammern.

| Oberseite SMD | Oberseite THT | Unterseite |
|---|---|---|
| ![SMD oben](bilder/smd-oben.png) | ![THT oben](bilder/tht-oben.png) | ![unten](bilder/tht-unten.png) |

## Zwei Varianten

| Variante | LED | Kondensator | Löten |
|---|---|---|---|
| `smd` | WS2812B (5050) | 100 nF, 0603 | Bestückung durch JLCPCB (BOM/CPL liegen bei) oder Heißluft |
| `tht` | 5-mm-LED mit Controller, 4 Beine: **PL9823-F5** oder **WS2812D-F5** | 100 nF Scheibenkondensator, RM 2,5 mm | normaler Lötkolben |

**THT-Pinbelegung:** `DI + G DO` (1 DIN, 2 VDD, 3 GND, 4 DOUT), eckiges Pad und flache Seite der LED = **DI**.
Die Belegung steht neben jedem Pin auf beiden Seiten der Platine. Je nach Hersteller kann sie abweichen,
also vor dem Bestellen mit dem Datenblatt vergleichen. Die Beine dürfen leicht gespreizt werden: Die Pads haben
2,16 mm Abstand statt 1,27 mm, damit sie sich gut von Hand löten lassen.

## Aufbau einer Zelle

- **Oberseite:** LED, 100 nF, Daten `DI → DO` und +5 V
- **Unterseite:** durchgehende GND-Fläche
- **Lötpunkte** je Zelle (durchkontaktiert, Ø 0,9 mm, Draht von unten durchstecken): `DI`, `DO`, `5V`, `GND`
- **2 Lötbrücken** je Zelle auf der Oberseite, neben `DO`: eine mit Pfeil **nach oben**, eine mit Pfeil
  **nach unten** (zwei Pads mit 0,3 mm Abstand, ohne Lotpaste)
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

- senkrechte Kanten: **1,85 mm** (Daten + 5 V oben, GND unten)
- waagerechte Kanten: **1,55 mm**: oben 5 V + Leitung nach unten, unten GND + Leitung nach oben.
  Die beiden Brücken-Leitungen liegen übereinander, so sind es je Lage nur zwei Bahnen.

Zum Brechen das Panel an der Linie über eine Tischkante legen und abknicken, oder die Stege mit einem
Seitenschneider durchtrennen. Danach ggf. den Grat mit einer Feile glätten. **Erst brechen, dann bestücken**
(THT) bzw. vorsichtig brechen (SMD), damit keine Lötstellen reißen.

## Bestellen (JLCPCB)

| Datei | Inhalt |
|---|---|
| `fertigung/<variante>/ws2812b-snap-panel-<variante>_JLCPCB_Gerber.zip` | Gerber + Bohrdaten |
| `fertigung/<variante>/BOM_JLCPCB.csv`, `CPL_JLCPCB.csv` | Stückliste und Bestückungsliste (SMD-Bestückung; LCSC-Nummern im Katalog wählen) |
| `fertigung/<variante>/*.step` | 3D-Modell |

Einstellungen: 2 Lagen, FR-4, 1,6 mm, 100 × 100 mm. Die Schlitze sind normale Innenfräsungen. JLCPCB verlangt dafür keinen Aufpreis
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

Die Platinen werden vollständig von Skripten erzeugt (KiCad 10):

```powershell
& "$env:LOCALAPPDATA\Programs\KiCad\10.0\bin\python.exe" scripts\gen_panel.py smd
python scripts\export_jlcpcb.py          # erzeugt beide Varianten neu + Fertigungsdaten + DRC + Bilder
```

## Lizenz

[PolyForm Noncommercial 1.0.0](LICENSE): frei nutzbar, veränderbar und weitergebbar, aber nur nicht kommerziell.
Keine Gewährleistung, keine Haftung.

Required Notice: Copyright Veit Götz (https://github.com/veitforabetterworld/ws2812b-snap-panel)
