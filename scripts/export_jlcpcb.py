# Fertigungsdaten fuer JLCPCB je Variante (smd, tht): Gerber + Bohrdaten (ZIP), Stueckliste,
# Bestueckungsliste, STEP, Bilder, DRC. Erzeugt die Platine vorher neu (gen_panel.py).
# Aufruf (beliebiges Python 3):  python scripts/export_jlcpcb.py [smd|tht]   (ohne Angabe: beide)
import csv, os, shutil, subprocess, sys, zipfile

PRJ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KC = os.environ.get('KICAD_CLI') or os.path.expandvars(r'%LOCALAPPDATA%\Programs\KiCad\10.0\bin\kicad-cli.exe')
PY = os.path.join(os.path.dirname(KC), 'python.exe')   # KiCads Python mit pcbnew

def run(*args):
    print('>', ' '.join(args[:3]), '...')
    subprocess.run([KC, *args], check=True, stdout=subprocess.DEVNULL)

def export(VAR):
    NAME = 'ws2812b-snap-panel-' + VAR
    subprocess.run([PY, os.path.join(PRJ, 'scripts', 'gen_panel.py'), VAR], check=True)
    PCB = os.path.join(PRJ, 'kicad', NAME + '.kicad_pcb')
    OUT = os.path.join(PRJ, 'fertigung', VAR)

    gerb = os.path.join(OUT, 'gerber')
    shutil.rmtree(gerb, ignore_errors=True)
    os.makedirs(gerb)
    run('pcb', 'export', 'gerbers', '--layers',
        'F.Cu,B.Cu,F.Paste,B.Paste,F.Silkscreen,B.Silkscreen,F.Mask,B.Mask,Edge.Cuts',
        '--subtract-soldermask', '--no-x2', '--use-drill-file-origin', '-o', gerb + os.sep, PCB)
    run('pcb', 'export', 'drill', '--format', 'excellon', '--excellon-separate-th', '--generate-map',
        '--map-format', 'gerberx2', '--drill-origin', 'absolute', '-o', gerb + os.sep, PCB)
    with zipfile.ZipFile(os.path.join(OUT, NAME + '_JLCPCB_Gerber.zip'), 'w', zipfile.ZIP_DEFLATED) as z:
        for f in sorted(os.listdir(gerb)):
            z.write(os.path.join(gerb, f), f)

    # Bestueckungsliste (CPL) im JLCPCB-Format
    pos = os.path.join(OUT, 'pos_kicad.csv')
    run('pcb', 'export', 'pos', '--format', 'csv', '--units', 'mm', '--side', 'front',
        '--exclude-dnp', '-o', pos, PCB)
    rows = list(csv.DictReader(open(pos, encoding='utf-8')))
    os.remove(pos)
    with open(os.path.join(OUT, 'CPL_JLCPCB.csv'), 'w', newline='', encoding='utf-8') as f:
        w = csv.writer(f)
        w.writerow(['Designator', 'Mid X', 'Mid Y', 'Layer', 'Rotation'])
        for r in rows:
            w.writerow([r['Ref'], r['PosX'] + 'mm', r['PosY'] + 'mm', 'Top', r['Rot']])

    # Stueckliste (BOM) im JLCPCB-Format. LCSC-Nummern bitte beim Bestellen im JLCPCB-Katalog waehlen.
    groups = {}
    for r in rows:
        groups.setdefault((r['Val'], r['Package']), []).append(r['Ref'])
    with open(os.path.join(OUT, 'BOM_JLCPCB.csv'), 'w', newline='', encoding='utf-8') as f:
        w = csv.writer(f)
        w.writerow(['Comment', 'Designator', 'Footprint', 'LCSC Part #'])
        for (val, pkg), refs in sorted(groups.items()):
            refs.sort(key=lambda s: (s[0], int(s[1:])))
            w.writerow([val, ','.join(refs), pkg, ''])

    # DRC und Bilder
    run('pcb', 'drc', '--severity-error', '--severity-warning', '--exit-code-violations',
        '-o', os.path.join(OUT, 'DRC.rpt'), PCB)
    bilder = os.path.join(PRJ, 'bilder')
    os.makedirs(bilder, exist_ok=True)
    for side, fn in (('top', VAR + '-oben.png'), ('bottom', VAR + '-unten.png')):
        run('pcb', 'render', '--side', side, '--width', '1600', '--height', '1600',
            '-o', os.path.join(bilder, fn), PCB)
    run('pcb', 'export', 'step', '--subst-models', '-f', '-o', os.path.join(OUT, NAME + '.step'), PCB)
    print('Fertig:', OUT)

for v in (sys.argv[1:] or ['smd', 'tht']):
    export(v)
