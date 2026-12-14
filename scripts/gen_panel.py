# Erzeugt das brechbare WS2812B-Panel (98,8 x 98,8 mm, 5 x 5 LEDs, Raster 20 mm) in zwei Varianten:
#   smd: WS2812B 5050 + 100 nF 0603 (Bestueckung z. B. durch JLCPCB oder mit Heissluft)
#   tht: 5-mm-LED mit eingebautem Controller (WS2812D-F5) + 100 nF Scheibenkondensator,
#        alles mit normalem Loetkolben loetbar
#
# Aufruf mit KiCads Python (pcbnew):
#   "%LOCALAPPDATA%\Programs\KiCad\10.0\bin\python.exe" scripts/gen_panel.py smd
#   "%LOCALAPPDATA%\Programs\KiCad\10.0\bin\python.exe" scripts/gen_panel.py tht
#
# Aufbau jeder Zelle (20 x 20 mm), Koordinaten relativ zur LED-Mitte, y nach unten:
#   - Reihen mit gerader Nummer (0, 2, 4) laufen nach rechts, ungerade nach links.
#     Eine ungerade Zelle ist exakt die um 180 Grad gedrehte gerade Zelle.
#     Deshalb passt ein um 180 Grad gedrehtes Panel (oder Teilstueck) wieder ins Zickzack.
#   - Oberseite: LED, 100-nF-Kondensator, Daten (DI -> DO) und +5V.
#   - Unterseite: GND-Flaeche ueber die ganze Platine.
#   - Zwischen den Zellen: Fraesschlitze. Je Zellkante bleibt nur EIN schmaler Steg stehen,
#     gerade breit genug fuer die Leiterbahnen (Daten + 5V oben, GND unten).
#   - Loetbruecken zur Nachbarreihe: auf der DO-Seite jeder LED je eine Bruecke nach oben und nach unten
#     (zwei Pads, 0,3 mm Abstand, mit Loetzinn verbinden) mit Pfeil, oben UND unten (Pads durchkontaktiert,
#     zuzinnen von der Seite, die gerade erreichbar ist). Sie verbinden DO dieser LED mit DI
#     der LED darueber bzw. darunter (die liegt wegen des Zickzacks auf derselben Seite). So wird ein
#     zurechtgebrochenes Stueck ohne Draehte zur Schlangenlinie verbunden. Leitung nach unten auf der
#     Oberseite, nach oben auf der Unterseite -> je Steg und Lage hoechstens zwei Bahnen.
#   - Jede Zelle hat 4 Loetpunkte (DI, DO, 5V, GND) und 2 Befestigungsloecher fuer M2.
#   - Beschriftung oben und unten: Bauteile mit Wert, Loetpunkte, Pins der THT-LED, Datenrichtung.
import os, sys
import pcbnew

VARIANT = (sys.argv[1] if len(sys.argv) > 1 else 'smd').lower()
assert VARIANT in ('smd', 'tht'), 'Variante: smd oder tht'
HERE = os.path.dirname(os.path.abspath(__file__)).replace('\\', '/')
PRJ = os.path.dirname(HERE)
BASE = 'ws2812b-snap-panel'
NAME = f'{BASE}-{VARIANT}'
VERSION = 'v2.1'
KICAD = os.path.normpath(os.environ.get('KICAD_SHARE') or
                         os.path.join(os.path.dirname(sys.executable), '..', 'share', 'kicad')).replace('\\', '/')

# ---------------- Parameter ----------------
N = 5                 # Zellen pro Richtung
PITCH = 20.0          # Rastermass = Zellengroesse
HALF = PITCH / 2
SLOT = 1.2            # Breite der Fraesschlitze
W_SIG, W_TAB, W_PWR, W_LOC = 0.3, 0.5, 0.8, 0.4   # Daten, 5V ueber den Steg, 5V-Schiene, lokal
VIA_D, VIA_DRILL = 0.7, 0.35
PAD_D, PAD_DRILL = 1.8, 0.9    # Loetpunkte (Draht von unten durchstecken)
MH_D = 2.2                      # Befestigungsloch fuer M2
YT = 0.55                       # 5V auf dem senkrechten Steg (Daten bei y = 0)
W_VTAB, X_VTAB = 0.2, 8.0       # Daten am senkrechten Steg schmal (bis |x| = 8,0), damit der Steg nur 1,55 mm braucht

OX, OY = 100.0, 100.0
mm = pcbnew.FromMM
def V(x, y): return pcbnew.VECTOR2I(mm(OX + x), mm(OY + y))

# ---------------- Zellen-Vorlage (gerade Reihe, Daten nach rechts) ----------------
# Netze: DI, DO, V (+5V), G (GND).  Abschnitte, die am Aussenrand enden, werden weggelassen.
COMMON_TRACKS = [
    ('DI', W_VTAB, [(-HALF, 0), (-X_VTAB, 0)]),                # Steg links -> Loetpunkt DI
    ('DI', W_SIG, [(-X_VTAB, 0), (-6.5, 0)]),
    ('DO', W_SIG, [(6.5, 0), (X_VTAB, 0)]),                    # Loetpunkt DO -> Steg rechts
    ('DO', W_VTAB, [(X_VTAB, 0), (HALF, 0)]),
    ('V', W_TAB, [(-HALF, YT), (-8.6, YT)]),                   # 5V vom Steg links auf die Schiene
    ('V', W_TAB, [(-8.6, YT), (-5.75, 3.5)]),
    ('V', W_TAB, [(HALF, YT), (8.6, YT)]),                     # 5V vom Steg rechts
    ('V', W_TAB, [(8.6, YT), (5.75, 3.5)]),
    ('V', W_PWR, [(-3.2, 6.8), (-3.2, 3.5)]),                  # Loetpunkt 5V
    ('V', W_PWR, [(0, 3.5), (0, 7.5)]),                        # 5V zur Zelle darunter
    ('V', W_TAB, [(0, 7.5), (0, 9.3)]),                        # schmal: Datenleitungen daneben
    ('V', W_TAB, [(0, 9.3), (0, HALF)]),
    ('V', W_TAB, [(0, -HALF), (0, -9.3)]),                     # 5V von der Zelle darueber
]
if VARIANT == 'smd':
    LED = ('LED_SMD', 'LED_WS2812B_PLCC4_5.0x5.0mm_P3.2mm', (0, 0), 180, 'WS2812B',
           {'1': 'V', '2': 'DO', '3': 'G', '4': 'DI'})       # bei 180 Grad: DIN links unten
    CAP = ('Capacitor_SMD', 'C_0603_1608Metric', (0, -4.0), 0, {'1': 'G', '2': 'V'})
    TOP_TRACKS = COMMON_TRACKS + [
        ('DI', W_SIG, [(-6.5, 0), (-4.1, 0), (-2.45, 1.65)]),          # -> DIN
        ('DO', W_SIG, [(2.45, -1.65), (4.1, 0), (6.5, 0)]),            # DOUT ->
        ('V', 0.6, [(2.45, 1.65), (2.45, 3.5)]),                       # VDD
        ('V', W_TAB, [(0, -9.3), (0, -6.5)]),
        ('V', W_LOC, [(0, -6.5), (0.775, -5.725), (0.775, -4.0)]),     # -> Kondensator
        ('G', W_LOC, [(-0.775, -4.0), (-2.45, -4.0), (-2.45, -1.65)]), # Kondensator -> VSS
    ]
    BRIDGE_X, BRIDGE_Y = 0.0, -6.5
    VDD_X = 2.45
    VIAS = [('G', (-2.45, -3.0))]
    LABELS_TOP = [('D#', (3.9, -4.5)), ('C# 100nF', (-3.9, -5.4))]
    DI_UP = [(-6.5, 0), (-6.5, -2.7), (-1.6, -7.6), (-0.6, -8.6), (-0.6, -HALF)]
else:
    # 4 Pins in einer Reihe (Abstand 1,27 mm wie die Beine, LED sitzt ohne Biegen gerade): 1 DOUT, 2 VDD, 3 GND, 4 DIN (WS2812D-F5, Datenblatt Worldsemi).
    # Footprint um 180 Grad gedreht: Pin 1 (eckiges Pad, flache Seite) liegt rechts bei DO, DIN links.
    # Achtung: PL9823-F5 hat die umgekehrte Folge (DIN, VDD, GND, DOUT) und passt NICHT.
    # Pins sind auf beiden Seiten beschriftet (DI/DO aussen neben den Pads, die Pads sind nur 1,07 mm breit).
    # Bohrung 0,8 statt 0,9 mm (Beine 0,5 mm quadratisch, Diagonale 0,71 mm), damit im 1,07-mm-Pad ein
    # Restring von 0,135 mm bleibt.
    LED_DRILL = 0.8
    LED = ('LED_THT', 'LED_D5.0mm-4_RGB', (1.905, 0), 180, 'WS2812D-F5',
           {'1': 'DO', '2': 'V', '3': 'G', '4': 'DI'})
    CAP = ('Capacitor_THT', 'C_Disc_D3.0mm_W1.6mm_P2.50mm', (-3.0, -4.5), 0, {'1': 'V', '2': 'G'})
    TOP_TRACKS = COMMON_TRACKS + [
        ('DI', W_SIG, [(-6.5, 0), (-1.905, 0)]),
        ('DO', W_SIG, [(1.905, 0), (6.5, 0)]),
        ('V', 0.6, [(0.635, 0), (0.635, 3.5)]),                       # VDD
        ('V', W_TAB, [(0, -9.3), (0, -7.6)]),
        ('V', W_PWR, [(0, -7.6), (-3.27, -7.6), (-4.87, -6.0)]),
        ('V', W_LOC, [(-4.87, -6.0), (-3.0, -4.5)]),                  # -> Kondensator
    ]
    BRIDGE_X, BRIDGE_Y = -4.87, -6.0
    VDD_X = 0.635
    VIAS = []
    LABELS_TOP = [('D#', (4.1, -4.6)), ('C# 100nF', (-1.75, -6.3))]
    PIN_LABELS = [('DI', -3.3), ('G', -0.635), ('+', 0.635), ('DO', 3.3)]
    DI_UP = [(-6.5, 0), (-6.5, -7.0), (-5.1, -8.4), (-0.6, -8.4), (-0.6, -HALF)]
# 5V-Schiene (y = 3,5), an allen Abzweigen geteilt, damit Stummel am Panelrand entfernt werden koennen
_xs = sorted({-5.75, -3.2, 0.0, 5.75, BRIDGE_X, VDD_X})
TOP_TRACKS += [('V', W_PWR, [(a, 3.5), (b, 3.5)]) for a, b in zip(_xs, _xs[1:])]
# Die Datenleitung trennt die Oberseite in eine obere und eine untere Haelfte.
# 5V wird deshalb mit einer kurzen Bruecke auf der Unterseite durchgereicht.
BOTTOM_TRACKS = [('V', W_PWR, [(BRIDGE_X, BRIDGE_Y), (BRIDGE_X, 3.5)])]
VIAS += [('V', (BRIDGE_X, BRIDGE_Y)), ('V', (BRIDGE_X, 3.5))]
PADS = [('DI', 'DI', (-6.5, 0)), ('DO', 'DO', (6.5, 0)), ('5V', 'V', (-3.2, 6.8)), ('GND', 'G', (3.2, 6.8))]
PAD_LABELS = [('DI', (-8.3, -1.3)), ('DO', (8.3, -1.3)), ('5V', (-3.2, 8.6)), ('GND', (3.2, 8.6))]

# ---------------- Loetbruecken zur Nachbarreihe ----------------
# Je LED auf der DO-Seite eine Bruecke zur Zellkante oben und eine zur Zellkante unten (Vorlage; in ungeraden,
# gedrehten Reihen ist 'up' physisch unten).
# Ueber jeden waagerechten Steg laufen zwei Datenleitungen, je Lage hoechstens zwei Bahnen:
#   Oberseite:  5V (Mitte) + Leitung nach UNTEN (DO der oberen LED -> DI der unteren), 0,6 mm daneben
#   Unterseite: Leitung nach OBEN (DO der unteren LED -> DI der oberen) unter 5V, GND unter der oberen Leitung
# Unter geraden Reihen liegt die obere Leitung rechts der Mitte, unter ungeraden links, jeweils auf der Seite,
# wo DO und DI der beiden Zellen liegen. Die untere Leitung kommt von der anderen Seite und laeuft mit einer
# 45-Grad-Schraege direkt auf den Steg.
LX = 0.6
JP_UP = [(6.5, -2.2), (6.5, -3.5)]          # Pad 1 (DO), Pad 2 (zur Zelle an der Vorlagen-Oberkante)
JP_DN = [(6.5, 5.3), (6.5, 6.6)]            # Pad 1 (DO), Pad 2 (zur Zelle an der Vorlagen-Unterkante)
JP_PAD = (1.5, 1.0)                         # Pad Breite x Hoehe, Abstand 0,3 mm
JP_DRILL = 0.3                              # Durchkontaktierung im Pad: Bruecke auf beiden Seiten
VY = 4.25                                   # Durchkontaktierung unter der 5V-Schiene hindurch
W_LTAB = 0.2                                # Datenleitung ueber den waagerechten Steg
BX = 0.15                                   # Unterseiten-Leitung auf dem Steg: unter 5V, auf ihrer Anlaufseite
F, B = 'F', 'B'
# (Netz, Richtung, Lage, Breite, Punkte); Netz LU/LD = DI der Nachbarzelle oben/unten
LINKS = {
    0: [   # gerade Reihe (laeuft nach rechts)
        # oben: DI-Abzweig oben (Leitung nach unten aus der Reihe darueber), DO -> Bruecke -> Unterseite
        ('DO', 'up', F, W_SIG, [(6.5, 0), JP_UP[0]]),
        ('LU', 'up', F, W_SIG, [JP_UP[1], (4.6, -5.4)]),
        ('LU', 'up', B, W_SIG, [(4.6, -5.4), (4.6, -6.8), (3.3, -8.1), (BX + 0.8, -8.1), (BX, -8.9)]),
        ('LU', 'up', B, W_LTAB, [(BX, -8.9), (BX, -HALF)]),
        ('DI', 'up', F, W_SIG, DI_UP[:-1]),
        ('DI', 'up', F, W_LTAB, DI_UP[-2:]),
        # unten: DO -> Bruecke -> Oberseite (nach unten), DI-Abzweig auf der Unterseite
        ('DO', 'dn', B, W_SIG, [(6.5, 0), (6.5, VY)]),
        ('DO', 'dn', F, W_SIG, [(6.5, VY), JP_DN[0]]),
        ('LD', 'dn', F, W_SIG, [JP_DN[1], (6.5, 7.6), (5.3, 8.8), (LX, 8.8)]),
        ('LD', 'dn', F, W_LTAB, [(LX, 8.8), (LX, HALF)]),
        ('DI', 'dn', B, W_SIG, [(-6.5, 0), (-6.5, 3.6), (-5.1, 5.0), (-BX - 0.85, 5.0), (-BX - 0.85, 8.2), (-BX, 9.05)]),
        ('DI', 'dn', B, W_LTAB, [(-BX, 9.05), (-BX, HALF)]),
    ],
    1: [   # ungerade Reihe (gedreht, laeuft nach links); Vorlage 'dn' = physisch oben
        # Vorlagen-Unterkante: DI-Abzweig oben (Leitung nach unten), DO -> Bruecke -> Unterseite (nach oben)
        ('DI', 'dn', B, W_SIG, [(-6.5, 0), (-6.5, VY)]),
        ('DI', 'dn', F, W_SIG, [(-6.5, VY), (-4.75, 6.0), (-4.75, 8.8), (-LX, 8.8)]),
        ('DI', 'dn', F, W_LTAB, [(-LX, 8.8), (-LX, HALF)]),
        ('DO', 'dn', B, W_SIG, [(6.5, 0), (6.5, VY)]),
        ('DO', 'dn', F, W_SIG, [(6.5, VY), JP_DN[0]]),
        ('LD', 'dn', F, W_SIG, [JP_DN[1], (5.2, 7.2)]),
        ('LD', 'dn', B, W_SIG, [(5.2, 7.2), (5.2, 8.2), (BX + 0.8, 8.2), (BX, 9.0)]),
        ('LD', 'dn', B, W_LTAB, [(BX, 9.0), (BX, HALF)]),
        # Vorlagen-Oberkante (physisch unten): DO -> Bruecke -> Oberseite, DI-Abzweig auf der Unterseite
        ('DO', 'up', F, W_SIG, [(6.5, 0), JP_UP[0]]),
        ('LU', 'up', F, W_SIG, [JP_UP[1], (4.6, -5.4), (4.6, -6.8), (LX, -8.8)]),
        ('LU', 'up', F, W_LTAB, [(LX, -8.8), (LX, -HALF)]),
        ('DI', 'up', B, W_SIG, [(-6.5, 0), (-6.5, -6.6), (-5.5, -7.6), (-BX - 0.8, -7.6), (-BX, -8.4)]),
        ('DI', 'up', B, W_LTAB, [(-BX, -8.4), (-BX, -HALF)]),
    ],
}
LINK_VIAS = {
    0: [('LU', 'up', (4.6, -5.4)), ('DO', 'dn', (6.5, VY))],
    1: [('DI', 'dn', (-6.5, VY)), ('DO', 'dn', (6.5, VY)), ('LD', 'dn', (5.2, 7.2))],
}

HOLES = [(6.5, -6.5), (-6.5, 6.5)]   # bei 180 Grad Drehung auf sich selbst abgebildet

# Stege (Start, Ende) entlang der Zellkante: so schmal wie moeglich, nur fuer die Leiterbahnen.
#   senkrechte Kanten: Daten (y = 0, 0,2 mm) + 5V (y = 0,55, 0,5 mm), GND unten -> 1,55 mm
#   waagerechte Kanten: oben 5V (x = 0, 0,5 mm) + Daten (0,2 mm, x = +/-0,6), unten Daten (unter 5V) + GND
#   (unter der oberen Datenleitung) -> 1,55 mm. Unter geraden Reihen liegt der Steg rechts der Mitte.
TABS_V = [(-0.45, 1.1)]
TABS_H = {0: [(-0.55, 1.0)], 1: [(-1.0, 0.55)]}   # nach Paritaet der Reihe ueber dem Steg

# ---------------- Board ----------------
board = pcbnew.BOARD()
nets = {}
def net(name):
    if name not in nets:
        n = pcbnew.NETINFO_ITEM(board, name)
        board.Add(n)
        nets[name] = n
    return nets[name]

def cell_nets(r, c):
    """Netznamen einer Zelle. Senkrechte Kanten einer Reihe: 0 (links) .. N (rechts)."""
    left, right = f'D{r}_{c}', f'D{r}_{c + 1}'
    di, do = (left, right) if r % 2 == 0 else (right, left)
    return {'DI': di, 'DO': do, 'V': '+5V', 'G': 'GND'}

def tf(r, c):
    """Zellkoordinate -> Platinenkoordinate (ungerade Reihen um 180 Grad gedreht)."""
    cx, cy = HALF + c * PITCH, HALF + r * PITCH
    s = 1 if r % 2 == 0 else -1
    return lambda p: (cx + s * p[0], cy + s * p[1])

def tc(r, c):
    """Textposition: gedrehte Zellen spiegeln nur die Lage, der Text bleibt lesbar."""
    return tf(r, c)

SIZE = N * PITCH
def on_edge(pts):
    """True, wenn ein Abschnitt am Aussenrand des Panels endet (dort gibt es keine Nachbarzelle)."""
    return any(min(abs(x), abs(y), abs(x - SIZE), abs(y - SIZE)) < 1e-6 for x, y in pts)

def add_track(netname, width, pts, layer):
    for a, b in zip(pts, pts[1:]):
        if a == b:
            continue
        t = pcbnew.PCB_TRACK(board)
        t.SetStart(V(*a)); t.SetEnd(V(*b))
        t.SetWidth(mm(width)); t.SetLayer(layer)
        t.SetNet(net(netname))
        board.Add(t)

def add_via(netname, p):
    v = pcbnew.PCB_VIA(board)
    board.Add(v)
    v.SetPosition(V(*p))
    v.SetWidth(mm(VIA_D))
    v.SetDrill(mm(VIA_DRILL))
    v.SetNet(net(netname))

def lib_fp(lib, name):
    """Footprint aus der KiCad-Bibliothek; Umriss bleibt im Druck, Referenz/Wert schreiben wir selbst."""
    fp = pcbnew.FootprintLoad(f'{KICAD}/footprints/{lib}.pretty', name)
    fp.SetFPID(pcbnew.LIB_ID(lib, name))
    for t in (fp.Reference(), fp.Value()):
        t.SetLayer(pcbnew.F_Fab)
    for g in list(fp.GraphicalItems()):   # Pin-Nummern-Texte der Bibliothek ("1") nicht drucken
        if isinstance(g, pcbnew.PCB_TEXT) and g.GetLayer() == pcbnew.F_SilkS:
            g.SetLayer(pcbnew.F_Fab)
    return fp

def make_pad(fp, num, pos, kind):
    p = pcbnew.PAD(fp)
    p.SetNumber(num)
    p.SetShape(pcbnew.PAD_SHAPE_CIRCLE)
    if kind == 'pth':
        p.SetAttribute(pcbnew.PAD_ATTRIB_PTH)
        p.SetSize(pcbnew.VECTOR2I(mm(PAD_D), mm(PAD_D)))
        p.SetDrillSize(pcbnew.VECTOR2I(mm(PAD_DRILL), mm(PAD_DRILL)))
        p.SetLayerSet(pcbnew.PAD.PTHMask())
    else:
        d = kind
        p.SetAttribute(pcbnew.PAD_ATTRIB_NPTH)
        p.SetSize(pcbnew.VECTOR2I(mm(d), mm(d)))
        p.SetDrillSize(pcbnew.VECTOR2I(mm(d), mm(d)))
        p.SetLayerSet(pcbnew.PAD.UnplatedHoleMask())
    fp.Add(p)
    p.SetPosition(V(*pos))
    return p

def jp_pad(fp, num, pos, size):
    """Loetbrueckenpad auf Ober- und Unterseite, mit kleiner Durchkontaktierung verbunden."""
    p = pcbnew.PAD(fp)
    p.SetNumber(num)
    p.SetAttribute(pcbnew.PAD_ATTRIB_PTH)
    p.SetShape(pcbnew.PAD_SHAPE_ROUNDRECT)
    p.SetRoundRectRadiusRatio(0.25)
    p.SetSize(pcbnew.VECTOR2I(mm(size[0]), mm(size[1])))
    p.SetDrillSize(pcbnew.VECTOR2I(mm(JP_DRILL), mm(JP_DRILL)))
    ls = pcbnew.LSET()
    for l in (pcbnew.F_Cu, pcbnew.B_Cu, pcbnew.F_Mask, pcbnew.B_Mask):   # ohne Lotpaste: von Hand zuzinnen
        ls.AddLayer(l)
    p.SetLayerSet(ls)
    fp.Add(p)
    p.SetPosition(V(*pos))
    return p

def board_only(fp):
    fp.SetAttributes(fp.GetAttributes() | pcbnew.FP_BOARD_ONLY | pcbnew.FP_EXCLUDE_FROM_BOM
                     | pcbnew.FP_EXCLUDE_FROM_POS_FILES)
    fp.Reference().SetVisible(False)
    fp.Value().SetVisible(False)
    return fp

def text(s, pos, size=0.8, layer=pcbnew.B_SilkS, angle=0):
    t = pcbnew.PCB_TEXT(board)
    t.SetText(s); t.SetPosition(V(*pos)); t.SetLayer(layer)
    t.SetTextSize(pcbnew.VECTOR2I(mm(size), mm(size)))
    t.SetTextThickness(mm(0.15))
    t.SetTextAngleDegrees(angle)
    if layer in (pcbnew.B_SilkS, pcbnew.B_Cu):
        t.SetMirrored(True)
    board.Add(t)

def silk_line(a, b, layer=pcbnew.B_SilkS, w=0.15):
    s = pcbnew.PCB_SHAPE(board)
    s.SetShape(pcbnew.SHAPE_T_SEGMENT)
    s.SetStart(V(*a)); s.SetEnd(V(*b)); s.SetLayer(layer); s.SetWidth(mm(w))
    board.Add(s)

def arrow(T, odd, layer):
    y = -2.0 if layer == pcbnew.B_SilkS else -8.6     # oben ueber den Bauteilen
    a, b = T((-4.5, y)), T((4.5, y))
    silk_line(a, b, layer)
    s = 1 if not odd else -1
    silk_line(b, (b[0] - s * 0.8, b[1] - 0.6), layer)
    silk_line(b, (b[0] - s * 0.8, b[1] + 0.6), layer)

def jp_arrow(T, y0, y1):
    """Pfeil neben einer Loetbruecke (Vorlagenkoordinaten, Spitze bei y1), wird mit der Zelle gedreht.
    Oben und unten an derselben Stelle: der Pfeil zeigt auf beiden Seiten zur selben Nachbarreihe."""
    x = 8.2
    d = 1 if y1 > y0 else -1
    for layer in (pcbnew.F_SilkS, pcbnew.B_SilkS):
        silk_line(T((x, y0)), T((x, y1)), layer)
        silk_line(T((x, y1)), T((x - 0.55, y1 - d * 0.7)), layer)
        silk_line(T((x, y1)), T((x + 0.55, y1 - d * 0.7)), layer)

n = 0
for r in range(N):
    for c in range(N):
        n += 1
        T = tf(r, c)
        nm = cell_nets(r, c)
        odd = r % 2
        # Nachbar an der Vorlagen-Oberkante / -Unterkante (ungerade Reihen sind gedreht)
        rt, rb = (r - 1, r + 1) if not odd else (r + 1, r - 1)
        has = {'up': 0 <= rt < N, 'dn': 0 <= rb < N}
        if has['up']:
            nm['LU'] = cell_nets(rt, c)['DI']
        if has['dn']:
            nm['LD'] = cell_nets(rb, c)['DI']
        # Loetbruecken
        for d, pads in (('up', JP_UP), ('dn', JP_DN)):
            if not has[d]:
                continue
            jp = pcbnew.FOOTPRINT(board)
            jp.SetReference(f'JP{n}{"o" if (d == "up") != bool(odd) else "u"}'); jp.SetValue('Bruecke')
            jp.SetFPID(pcbnew.LIB_ID(BASE, 'Loetbruecke'))
            board.Add(jp)
            jp.SetPosition(V(*T(((pads[0][0] + pads[1][0]) / 2, (pads[0][1] + pads[1][1]) / 2))))
            jp_pad(jp, '1', T(pads[0]), JP_PAD).SetNet(net(nm['DO']))
            jp_pad(jp, '2', T(pads[1]), JP_PAD).SetNet(net(nm['LU' if d == 'up' else 'LD']))
            board_only(jp)
            y0, y1 = (pads[0][1] + 0.2, pads[1][1] - 0.9) if d == 'up' else (pads[0][1] - 0.5, pads[1][1] + 0.6)
            jp_arrow(T, y0, y1)
        # LED
        lib, fpn, pos, rot, val, pins = LED
        led = lib_fp(lib, fpn)
        led.SetReference(f'D{n}'); led.SetValue(val)
        board.Add(led)
        led.SetOrientationDegrees((rot + 180 * odd) % 360)
        led.SetPosition(V(*T(pos)))
        for p in led.Pads():
            p.SetNet(net(nm[pins[p.GetNumber()]]))
            if VARIANT == 'tht':
                p.SetDrillSize(pcbnew.VECTOR2I(mm(LED_DRILL), mm(LED_DRILL)))
        # Kondensator
        lib, fpn, pos, rot, pins = CAP
        cap = lib_fp(lib, fpn)
        cap.SetReference(f'C{n}'); cap.SetValue('100nF')
        board.Add(cap)
        cap.SetOrientationDegrees((rot + 180 * odd) % 360)
        cap.SetPosition(V(*T(pos)))
        for p in cap.Pads():
            p.SetNet(net(nm[pins[p.GetNumber()]]))
        # Loetpunkte + Befestigungsloecher
        z = pcbnew.FOOTPRINT(board)
        z.SetReference(f'Z{n}'); z.SetValue('Zelle')
        z.SetFPID(pcbnew.LIB_ID(BASE, 'Zelle_Loetpunkte'))
        board.Add(z)
        z.SetPosition(V(*T((0, 0))))
        for num, key, pos in PADS:
            make_pad(z, num, T(pos), 'pth').SetNet(net(nm[key]))
        for pos in HOLES:
            make_pad(z, '', T(pos), MH_D)
        board_only(z)
        # Leiterbahnen + Durchkontaktierungen
        anchors = {p for _, _, p in PADS} | {p for _, p in VIAS} | set(JP_UP) | set(JP_DN) | \
                  {p for _, d, p in LINK_VIAS[odd] if has[d]}
        sg_ = 1 if not odd else -1
        cx_, cy_ = HALF + c * PITCH, HALF + r * PITCH
        for pd in list(led.Pads()) + list(cap.Pads()):   # Pad-Mitten in Zellkoordinaten
            q = pd.GetPosition()
            anchors.add((round(sg_ * (pcbnew.ToMM(q.x) - OX - cx_), 4), round(sg_ * (pcbnew.ToMM(q.y) - OY - cy_), 4)))
        anchors = {(round(x, 4), round(y, 4)) for x, y in anchors}
        segs = [(key, w, pts) for key, w, pts in TOP_TRACKS if not on_edge([T(p) for p in pts])]
        segs += [(key, w, pts) for key, d, lay, w, pts in LINKS[odd] if has[d] and lay == F]
        while True:   # Abschnitte mit offenem Ende entfernen (am Panelrand abgeschnittene Zweige)
            ends = {}
            for _, _, pts in segs:
                for p in (pts[0], pts[-1]):
                    ends[p] = ends.get(p, 0) + 1
            def open_end(p):
                if ends[p] > 1 or (round(p[0], 4), round(p[1], 4)) in anchors or HALF in (abs(p[0]), abs(p[1])):
                    return False
                # Ende liegt auf einer anderen Bahn (T-Abzweig)?
                return not any(min(a[0], b[0]) - 1e-6 <= p[0] <= max(a[0], b[0]) + 1e-6 and
                               min(a[1], b[1]) - 1e-6 <= p[1] <= max(a[1], b[1]) + 1e-6 and
                               abs((b[0] - a[0]) * (p[1] - a[1]) - (b[1] - a[1]) * (p[0] - a[0])) < 1e-6 and p not in (a, b)
                               for _, _, q in segs for a, b in zip(q, q[1:]))
            keep = [sg for sg in segs if not (open_end(sg[2][0]) or open_end(sg[2][-1]))]
            if len(keep) == len(segs):
                break
            segs = keep
        for key, w, pts in segs:
            add_track(nm[key], w, [T(p) for p in pts], pcbnew.F_Cu)
        for key, w, pts in BOTTOM_TRACKS:
            add_track(nm[key], w, [T(p) for p in pts], pcbnew.B_Cu)
        for key, d, lay, w, pts in LINKS[odd]:
            if has[d] and lay == B:
                add_track(nm[key], w, [T(p) for p in pts], pcbnew.B_Cu)
        for key, pos in VIAS:
            add_via(nm[key], T(pos))
        for key, d, pos in LINK_VIAS[odd]:
            if has[d]:
                add_via(nm[key], T(pos))
        # Beschriftung: Loetpunkte und Datenrichtung auf beiden Seiten, Bauteile oben
        for layer in (pcbnew.F_SilkS, pcbnew.B_SilkS):
            for s, pos in PAD_LABELS:
                text(s, T(pos), layer=layer)
            arrow(T, odd, layer)
        for s, pos in LABELS_TOP:
            text(s.replace('#', str(n)), T(pos), layer=pcbnew.F_SilkS)
        if VARIANT == 'tht':
            # Pinbelegung der LED oben (vor dem Bestuecken) und unten (beim Loeten)
            for s, x in PIN_LABELS:
                for layer in (pcbnew.F_SilkS, pcbnew.B_SilkS):
                    text(s, T((x, 1.9 if layer == pcbnew.B_SilkS else 3.75)), size=0.8, layer=layer)
            text('+', T((-3.0, -6.3)), layer=pcbnew.B_SilkS)     # Kondensator unten: + = 5V-Pad

# ---------------- Umriss mit Fraesschlitzen ----------------
def rect_poly(x0, y0, x1, y1):
    p = pcbnew.SHAPE_POLY_SET()
    p.NewOutline()
    for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1)):
        p.Append(mm(OX + x), mm(OY + y))
    return p

def cut_intervals(tabs):
    """Schlitz-Abschnitte einer Zellkante [-HALF, HALF] = Kante ohne Stege."""
    out, pos = [], -HALF
    for a, b in sorted(tabs):
        if a > pos:
            out.append((pos, a))
        pos = b
    if pos < HALF:
        out.append((pos, HALF))
    return out

def rot_tabs(tabs):
    return [(-b, -a) for a, b in tabs]

cuts = pcbnew.SHAPE_POLY_SET()
ext = lambda v: SLOT / 2 if abs(abs(v) - HALF) < 1e-9 else 0   # an den Ecken ueberlappen -> Kreuz
for r in range(N):
    tabs = TABS_V if r % 2 == 0 else rot_tabs(TABS_V)
    cy = HALF + r * PITCH
    for k in range(1, N):
        x = k * PITCH
        for a, b in cut_intervals(tabs):
            cuts.BooleanAdd(rect_poly(x - SLOT / 2, cy + a - ext(a), x + SLOT / 2, cy + b + ext(b)))
for k in range(1, N):
    y = k * PITCH
    for c in range(N):
        cx = HALF + c * PITCH
        for a, b in cut_intervals(TABS_H[(k - 1) % 2]):
            cuts.BooleanAdd(rect_poly(cx + a - ext(a), y - SLOT / 2, cx + b + ext(b), y + SLOT / 2))

# Aussenrand: halber Schlitz (SLOT/2 eingerueckt, 98,8 x 98,8 mm). Damit hat jede Zelle dasselbe Mass
# (18,8 mm), egal ob sie vom Rand oder aus der Mitte stammt, und die Kammerwaende des Gehaeuses
# greifen auch zwischen zwei Platinenstuecken in einen 1,2-mm-Spalt.
E = SLOT / 2
outline = rect_poly(E, E, SIZE - E, SIZE - E)
outline.BooleanSubtract(cuts)
outline.Simplify()
def poly_shape(chain):
    s = pcbnew.PCB_SHAPE(board)
    s.SetShape(pcbnew.SHAPE_T_POLY)
    s.SetFilled(False)
    s.SetLayer(pcbnew.Edge_Cuts)
    s.SetWidth(mm(0.05))
    s.SetPolyPoints([chain.CPoint(i) for i in range(chain.PointCount())])
    board.Add(s)
for i in range(outline.OutlineCount()):
    poly_shape(outline.Outline(i))
    for h in range(outline.HoleCount(i)):
        poly_shape(outline.Hole(i, h))
print('Umriss:', outline.OutlineCount(), 'Teil(e),', sum(outline.HoleCount(i) for i in range(outline.OutlineCount())), 'Schlitze')

# ---------------- GND-Flaeche unten ----------------
zone = pcbnew.ZONE(board)
zone.SetLayer(pcbnew.B_Cu)
zone.SetNet(net('GND'))
zone.SetLocalClearance(mm(0.25))
zone.SetMinThickness(mm(0.25))
zone.SetPadConnection(pcbnew.ZONE_CONNECTION_FULL)
zone.SetIsFilled(False)
zo = zone.Outline()
zo.NewOutline()
for x, y in ((E, E), (SIZE - E, E), (SIZE - E, SIZE - E), (E, SIZE - E)):
    zo.Append(mm(OX + x), mm(OY + y))
board.Add(zone)

text(f'Snap-Panel {VARIANT.upper()} {VERSION}', (7.5, 2.2), size=0.8)

# ---------------- Designregeln (JLCPCB) ----------------
ds = board.GetDesignSettings()
ds.SetCopperLayerCount(2)
ds.m_TrackMinWidth = mm(0.2)
ds.m_MinClearance = mm(0.2)
ds.m_HoleClearance = mm(0.25)
ds.m_HoleToHoleMin = mm(0.25)
ds.m_CopperEdgeClearance = mm(0.3)
ds.m_ViasMinSize = mm(0.6)
ds.m_MinThroughDrill = mm(0.3)

board.BuildConnectivity()
pcbnew.ZONE_FILLER(board).Fill(board.Zones())
board.BuildConnectivity()

os.makedirs(f'{PRJ}/kicad', exist_ok=True)
out = f'{PRJ}/kicad/{NAME}.kicad_pcb'
board.SetFileName(out)
pcbnew.SaveBoard(out, board)
pro = out.replace('.kicad_pcb', '.kicad_pro')
if os.path.exists(pro):
    txt = open(pro, encoding='utf-8').read()
    # Footprints sind absichtlich im Skript erzeugt bzw. veraendert
    txt = txt.replace('"lib_footprint_mismatch": "warning"', '"lib_footprint_mismatch": "ignore"')
    txt = txt.replace('"lib_footprint_issues": "warning"', '"lib_footprint_issues": "ignore"')
    open(pro, 'w', encoding='utf-8', newline='\n').write(txt)
print('Platine geschrieben:', out)
