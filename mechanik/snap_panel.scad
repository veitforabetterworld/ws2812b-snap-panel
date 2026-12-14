// ws2812b-snap-panel – Gehaeuse-Baukasten fuer Wort-Anzeigen (OpenSCAD)
//
// Einbinden:  use <.../ws2812b-snap-panel/mechanik/snap_panel.scad>
//
// Koordinaten (zusammengebaut): Mitte der Anzeige bei x = y = 0, y nach oben (wie man draufschaut),
// z = 0 ist die Aussenseite des Rueckdeckels, die Front liegt bei z = sp_height(...).
// Raster: 20 mm, Zelle (Reihe r, Spalte c) von oben links gezaehlt.
//
// Teile:
//   sp_front(...)        Rahmen + Front mit Buchstaben + Lichtkammern + Schraubdome fuer die Platinen
//   sp_front_clear(...)  transparenter Teil: Buchstabenflaechen, 3 Layer dick, vorne in der Front
//   sp_cover(...)        Rueckdeckel zum Einklipsen, Aufhaengungen, USB-C, children() = Halter innen
//   sp_nano_holder()     Halter Arduino Nano ohne Stiftleisten (Clip)
//   sp_pcb_clip(l, w, t) Halter fuer kleine Platinen (Clip an den Laengsseiten)
//   sp_rod_clip(d, l)    Halter fuer Ferritantennen (mit sp_rod_cut: Mulde im Deckel)
//
// Druck: Front mit der Sichtseite nach unten, zweifarbig in einem Stueck (z. B. Bambu Lab mit AMS):
//   sp_front schwarz, sp_front_clear transparent. Beide STLs zusammen laden ("als ein Objekt mit
//   mehreren Teilen"). Die transparente Schicht entsteht in den ersten Layern (sp_skin_t = 3 x 0,2 mm).
//   Alle Ueberhaenge sind auf 45 Grad angeschraegt.

// ---------------- feste Masse der Platine ----------------
function sp_pitch() = 20;
function sp_pcb_t() = 1.6;
// Befestigungsloecher je Zelle (relativ zur LED, y nach oben). Beide Loecher gibt es in jeder Zelle,
// auch in gedrehten Reihen/Panels.
function sp_holes() = [[6.5, 6.5], [-6.5, -6.5]];

// ---------------- Standardwerte ----------------
function sp_wall() = 4;          // Aussenwand
function sp_fit() = 0.5;         // Luft zwischen Platinen und Rahmen (je Seite)
function sp_front_t() = 2.0;     // schwarze Frontplatte, Buchstaben ganz durchgeschnitten
function sp_skin_t() = 0.6;      // transparente Buchstabenschicht vorne (3 Layer a 0,2 mm; 0,4 = 2 Layer)
function sp_weight() = 0.35;     // Schrift je Seite aufdicken (mm), dickere Striche als Liberation Sans Bold
function sp_cover_t() = 3;       // Rueckdeckel
function sp_cavity() = 11;       // Raum fuer Elektronik zwischen Deckel und LED-Platine (Nano ohne Stiftleisten)
function sp_chamber() = 12;      // Tiefe der Lichtkammern (LED bis Front; THT-LED 5 mm ist ca. 9 mm hoch)
function sp_grid_t() = 1.2;      // Kammerwaende

function sp_inner(rows, cols) = [cols * sp_pitch() + 2 * sp_fit(), rows * sp_pitch() + 2 * sp_fit()];
function sp_outer(rows, cols) = sp_inner(rows, cols) + [2, 2] * sp_wall();
function sp_z_pcb(cav = sp_cavity()) = sp_cover_t() + cav;                 // Unterseite LED-Platine
function sp_z_pcb_top(cav = sp_cavity()) = sp_z_pcb(cav) + sp_pcb_t();
function sp_height(cav = sp_cavity(), ch = sp_chamber()) = sp_z_pcb_top(cav) + ch + sp_front_t();
function sp_cell(r, c, rows, cols) = [(c + 0.5 - cols / 2) * sp_pitch(), (rows / 2 - r - 0.5) * sp_pitch()];

// Clips: waagerechte Federzunge im Deckelrand (federt in der Deckelebene, darum auch bei flachem Gehaeuse
// lang genug), Haken am freien Ende greift in eine Nut der Rahmenwand.
function sp_clip_z() = sp_cover_t() + 4;    // Unterkante der Nut
CLIP_L = 20;        // freie Laenge der Zunge
CLIP_T = 1.5;       // Dicke der Zunge
CLIP_HOOK = 0.7;    // Hakentiefe in der Nut
CLIP_GAP = 0.3;     // Luft Deckel - Rahmen
CLIP_SLOT = 1.2;    // Freischnitt hinter der Zunge (Federweg)
// USB-C-Buchsenplatine (5V-Einspeisung, mit 5,1-kOhm-CC-Widerstaenden), BITTE NACHMESSEN:
// Platine [Breite x, Tiefe y, Dicke], Buchse ragt USBC_OVER ueber die Platinenkante
USBC_PCB = [12.0, 10.0, 1.0]; USBC_OVER = 0.8; USBC_RIB = 1.5;
function sp_usbc_z() = sp_cover_t() + USBC_RIB + USBC_PCB[2] + 1.65;   // Mitte der Buchse
function sp_clip_pos(rows, cols) = let(i = sp_inner(rows, cols)) concat(
    [for (x = [-i[0] / 4, i[0] / 4]) [x, i[1] / 2, 0]],
    [for (x = [-i[0] / 4, i[0] / 4]) [x, -i[1] / 2, 180]],
    [for (y = (i[1] > 150 ? [-i[1] / 4, i[1] / 4] : [0])) [i[0] / 2, y, -90]],
    [for (y = (i[1] > 150 ? [-i[1] / 4, i[1] / 4] : [0])) [-i[0] / 2, y, 90]]);

module sp_rrect(size, r, h) {
    linear_extrude(h) offset(r) offset(-r) square(size, center = true);
}

// ---------------- Buchstaben ----------------
// letters: Liste von Strings, eine Zeile je Reihe. " " = leer, "*" = kleiner Punkt (Statusanzeige).
module sp_letters_2d(letters, rows, cols, size = 12, font = "Liberation Sans:style=Bold", weight = sp_weight()) {
    for (r = [0:rows - 1], c = [0:cols - 1]) {
        ch = letters[r][c];
        if (ch != undef && ch != " ")
            translate(sp_cell(r, c, rows, cols))
                if (ch == "*") circle(d = 3, $fn = 32);
                else offset(r = weight, $fn = 16)
                    text(ch, size = (ch == "W" || ch == "M") ? size * 0.85 : size, font = font,
                         halign = "center", valign = "center", $fn = 24);
    }
}

// ---------------- Front ----------------
// fins:  true = Kammerwaende greifen an jeder Zellkante in den Fraesschlitz (sp_fins).
// piece: optional Funktion (r, c) -> Kennung des Platinenstuecks; dann nur Rippen zwischen Zellen desselben
//        Stuecks. undef = ueberall einheitlich.
module sp_front(letters, rows, cols, size = 12, cav = sp_cavity(), ch = sp_chamber(),
                posts = "eins", ldr = [0, 0], usbc_x = undef, fins = false, piece = undef) {
    i = sp_inner(rows, cols); o = sp_outer(rows, cols);
    H = sp_height(cav, ch);
    zp = sp_z_pcb_top(cav);
    zf = H - sp_front_t();                 // Rueckseite der Front
    difference() {
        union() {
            difference() {
                sp_rrect(o, 3, H);
                translate([0, 0, -1]) linear_extrude(zf + 1) square(i, center = true);
            }
            sp_grid(rows, cols, zp, zf);
            if (fins) sp_fins(rows, cols, zp, piece);
            sp_posts(rows, cols, zp, posts, ch = zf - zp);
        }
        // Buchstaben ganz durch die Front (auch Innenflaechen wie bei O/A frei, ohne Stege)
        translate([0, 0, zf - 0.01]) linear_extrude(sp_front_t() + 0.02) sp_letters_2d(letters, rows, cols, size);
        // Clip-Nuten in der Rahmenwand
        for (p = sp_clip_pos(rows, cols))
            translate([p[0], p[1], sp_clip_z()]) rotate(p[2])
                translate([CLIP_L / 2 - 7.5, -0.01, 0]) cube([7, CLIP_HOOK + 0.5, 2]);
        // USB-C-Buchse in der Unterseite (Fenster fuer den Stecker, 13 x 7 mm)
        if (usbc_x != undef)
            translate([usbc_x, -i[1] / 2 + 1, sp_usbc_z()]) rotate([90, 0, 0])
                hull() for (x = [-3.25, 3.25]) translate([x, 0, 0]) cylinder(d = 7, h = sp_wall() + 2, $fn = 32);
        // Falze fuer die Eckenlaschen des Deckels (Anschlag)
        sp_cover_stop_cuts(i);
        // Hebelschlitz zum Abnehmen des Deckels (unten Mitte)
        translate([-6, -o[1] / 2 - 1, -1]) cube([12, sp_wall() + 1.01, 2.5]);   // bis zur Deckelkante
        // LDR (Helligkeitssensor) in der Unterseite, im Elektronikraum
        if (ldr != [0, 0])
            translate([ldr[0], -i[1] / 2 + 1, sp_cover_t() + ldr[1]]) rotate([90, 0, 0]) cylinder(d = 5.2, h = sp_wall() + 2, $fn = 32);
    }
}

// transparenter Teil: nur die Buchstabenflaechen, sp_skin_t() dick, vorne buendig mit der Sichtseite.
// Dahinter ist der Buchstabe offen bis zur LED. Innenflaechen (z. B. im O) sind seitlich mit dieser
// Schicht verschmolzen und brauchen deshalb keine Stege.
module sp_front_clear(letters, rows, cols, size = 12, cav = sp_cavity(), ch = sp_chamber()) {
    translate([0, 0, sp_height(cav, ch) - sp_skin_t()]) linear_extrude(sp_skin_t())
        sp_letters_2d(letters, rows, cols, size);
}

// Kammerwaende auf den Zellgrenzen
module sp_grid(rows, cols, zp, zf) {
    p = sp_pitch(); t = sp_grid_t();
    i = sp_inner(rows, cols);
    for (c = [1:cols - 1]) translate([(c - cols / 2) * p - t / 2, -i[1] / 2, zp]) cube([t, i[1], zf - zp]);
    for (r = [1:rows - 1]) translate([-i[0] / 2, (rows / 2 - r) * p - t / 2, zp]) cube([i[0], t, zf - zp]);
}

// Kammerwaende reichen in die Fraesschlitze der Platine (Schlitz 1,2 mm, Kreuz an den Ecken), damit kein
// Licht unter der Wand in die Nachbarkammer faellt. Frei bleibt nur die Mitte jeder Zellkante: dort
// steht der Steg mit den Leiterbahnen (je nach Reihe/Drehung hoechstens +-1,1 mm um die Kantenmitte).
// Die Rippe endet FIN_GAP vor der Platinenunterseite (Draehte und Loetstellen auf der Rueckseite).
// Wo zwei Platinenstuecke aneinanderstossen, sitzt ebenfalls eine Rippe: Jede Kante liegt SLOT/2 = 0,6 mm
// hinter der Zellgrenze, gebrochene Kanten wie der Aussenrand (Panel ab v2.1: 98,8 mm, halber Schlitz am Rand).
// Aeltere Panels (100 mm) sind am Rand buendig: dort, wo sie an ein anderes Stueck stossen, 0,6 mm abschleifen.
// outer = true: auch an den Aussenkanten des Rasters (fuer Einzelzellen ohne Rahmen, z. B. Testdruck).
FIN_T = 0.8;        // Rippendicke im 1,2-mm-Schlitz: 0,2 mm Luft je Seite (Druck- und Schrumpftoleranz)
FIN_CH = 0.2;       // Einfuehrschraege an der Rippenspitze: je Seite 0,2 mm schmaler ...
FIN_CH_H = 0.5;     // ... ueber 0,5 mm Hoehe (Spitze 0,4 mm breit)
FIN_FREE = 1.85;    // halbe Aussparung fuer den Steg (Steg hoechstens 1,1 mm + Luft)
FIN_GAP = 0.2;
// Eine Rippe in y-Richtung (Laenge l), Spitze unten bei z = 0, Breite mittig um x = 0
module sp_fin(l, h) hull() {
    translate([-FIN_T / 2, 0, FIN_CH_H]) cube([FIN_T, l, h - FIN_CH_H]);
    translate([-FIN_T / 2 + FIN_CH, 0, 0]) cube([FIN_T - 2 * FIN_CH, l, 0.01]);
}
module sp_fins(rows, cols, zp, piece = undef, outer = false) {
    p = sp_pitch(); h = sp_pcb_t() - FIN_GAP; l = p / 2 - FIN_FREE;
    same = function(a, b) piece == undef || piece(a[0], a[1]) == piece(b[0], b[1]);
    inside = function(k, n) k > 0 && k < n;
    e0 = outer ? 0 : 1; ec = outer ? cols : cols - 1; er = outer ? rows : rows - 1;
    // senkrechte Zellkanten (zwischen Spalte c - 1 und c)
    for (r = [0:rows - 1], c = [e0:ec])
        if (!inside(c, cols) || same([r, c - 1], [r, c])) {
        x = (c - cols / 2) * p; y = (rows / 2 - r - 0.5) * p;
        for (y0 = [y - p / 2, y + FIN_FREE]) translate([x, y0, zp - h]) sp_fin(l, h + 0.01);
    }
    // waagerechte Zellkanten (zwischen Reihe r - 1 und r)
    for (r = [e0:er], c = [0:cols - 1])
        if (!inside(r, rows) || same([r - 1, c], [r, c])) {
        x = (c + 0.5 - cols / 2) * p; y = (rows / 2 - r) * p;
        for (x0 = [x - p / 2, x + FIN_FREE]) translate([x0 + l, y, zp - h]) rotate([0, 0, 90]) sp_fin(l, h + 0.01);
    }
}

// Schraubdome fuer M2-Kunststoffschrauben (2,2 x 6,5) in den Kammerecken, 6 mm hoch.
// posts = "eins": ein Dom je Zelle (oben rechts), "beide": beide Loecher, "keine"
module sp_posts(rows, cols, zp, posts = "eins", len = 6, ch = sp_chamber()) {
    p = sp_pitch(); t = sp_grid_t();
    hs = posts == "beide" ? sp_holes() : posts == "eins" ? [sp_holes()[0]] : [];
    for (r = [0:rows - 1], c = [0:cols - 1], h = hs) {
        cc = sp_cell(r, c, rows, cols);
        s = [sign(h[0]), sign(h[1])];
        corner = cc + s * (p / 2 - t / 2 - 0.1);
        difference() {
            hull() {
                translate([cc[0] + h[0], cc[1] + h[1], zp]) cylinder(d = 5, h = len, $fn = 32);
                // Schraege 45 Grad zur Ecke hin (Ueberhang beim Druck mit der Front nach unten)
                translate([corner[0] - 0.05, corner[1] - 0.05, zp]) cube([0.1, 0.1, min(len + 9, ch)]);
            }
            translate([cc[0] + h[0], cc[1] + h[1], zp - 0.01]) cylinder(d = 1.8, h = len - 0.5, $fn = 16);
            // Auflage nur Ø 4: die Loetpunkte 5V/GND liegen 2,4 mm neben der Lochmitte (Platz fuer Loetstelle)
            translate([cc[0] + h[0], cc[1] + h[1], zp - 0.01]) difference() {
                cylinder(d = 30, h = 1.5, $fn = 32);
                translate([0, 0, -0.01]) cylinder(d = 4, h = 1.6, $fn = 32);
            }
        }
    }
}

// Anschlag fuer den Deckel: Eckenlaschen am Deckel (aussen buendig, STOP_T dick, ragen STOP_W ueber den
// Deckelrand) liegen in Falzen an der Hinterkante der Rahmenwand. So bleibt die Platinenflaeche frei
// (frueher Platten in den Innenecken der Front: Platinen liessen sich nicht einsetzen, und beim Druck mit
// der Front nach unten waren es fast waagerechte Ueberhaenge). Weg von den Clips (die sitzen bei +-i/4).
STOP_T = 1;         // Dicke der Lasche = Tiefe des Falzes
STOP_W = 1.5;       // Ueberstand ueber den Deckelrand (Rahmenwand ist sp_wall() = 4 dick)
STOP_L = 12;        // Laenge an jeder Kante, von der Ecke gemessen
module sp_cover_stops(c) {
    for (sx = [-1, 1], sy = [-1, 1])
        translate([sx > 0 ? c[0] / 2 - STOP_L : -c[0] / 2 - STOP_W, sy > 0 ? c[1] / 2 - STOP_L : -c[1] / 2 - STOP_W, 0])
            cube([STOP_L + STOP_W, STOP_L + STOP_W, STOP_T]);
}
// Falze in der Rahmenwand (in sp_front abziehen), CLIP_GAP Luft um die Laschen
module sp_cover_stop_cuts(i) {
    w = STOP_W + 2 * CLIP_GAP; l = STOP_L + 1;
    for (sx = [-1, 1], sy = [-1, 1])
        translate([sx > 0 ? i[0] / 2 - l : -i[0] / 2 - w + CLIP_GAP, sy > 0 ? i[1] / 2 - l : -i[1] / 2 - w + CLIP_GAP, -1])
            cube([l + w - CLIP_GAP, l + w - CLIP_GAP, STOP_T + 1]);
}

// ---------------- Rueckdeckel ----------------
// keyholes: Aufhaengungen wie beim Bilderrahmen (Liste von x-Positionen oder true = links, Mitte, rechts),
//           Form wie ein Butternut-Kuerbis: unten rundes Loch fuer den Kopf, darueber ein schmaler Hals.
// usbc_x:   USB-C-Buchsenplatine an der Unterkante (gleicher Wert wie bei sp_front)
module sp_cover(rows, cols, keyholes = true, usbc_x = undef) {
    i = sp_inner(rows, cols);
    c = i - [2, 2] * CLIP_GAP;
    kx = keyholes == true ? [-i[0] / 4, 0, i[0] / 4] : keyholes == false ? [] : keyholes;
    ky = sp_keyhole_y(rows, cols);
    difference() {
        union() {
            sp_rrect(c, 1, sp_cover_t());
            for (p = sp_clip_pos(rows, cols)) translate([p[0], p[1], 0]) rotate(p[2]) sp_clip_arm();
            for (x = kx) translate([x, ky, 0]) sp_keyhole_boss();
            if (usbc_x != undef) translate([usbc_x, -i[1] / 2, 0]) sp_usbc_holder();
            sp_cover_stops(c);
            children();
        }
        for (p = sp_clip_pos(rows, cols)) translate([p[0], p[1], 0]) rotate(p[2]) sp_clip_cut();
        for (x = kx) translate([x, ky, 0]) sp_keyhole_cut();
    }
}
function sp_keyhole_y(rows, cols) = sp_inner(rows, cols)[1] / 2 - 28;   // Mitte des runden Lochs

// Federzunge; lokale Koordinaten: Rahmenwand innen bei y = 0 (innen y < 0), Zunge entlang x,
// fest am Ende x = -CLIP_L/2, Haken am freien Ende x = +CLIP_L/2.
module sp_clip_arm() {
    zt = sp_clip_z() + 1.9;
    y0 = -CLIP_GAP - CLIP_T;
    translate([-CLIP_L / 2, y0, 0]) cube([CLIP_L, CLIP_T, zt]);
    // Fuss am festen Ende
    translate([-CLIP_L / 2 - 4, y0 - 3, 0]) cube([4.01, CLIP_T + 3, zt]);
    // Haken: Einfuehrschraege oben, flache Schraege (ca. 20 Grad) unten -> haelt, laesst sich aber abhebeln
    translate([CLIP_L / 2 - 7, 0, 0]) hull() {
        translate([0, -CLIP_GAP - 0.01, sp_clip_z()]) cube([6, 0.01, zt - sp_clip_z()]);
        translate([0, -CLIP_GAP - 0.01, sp_clip_z() + 0.35]) cube([6, CLIP_GAP + CLIP_HOOK - 0.1, 0.25]);
    }
}
// Freischnitt im Deckel hinter und am Ende der Zunge
module sp_clip_cut() {
    y0 = -CLIP_GAP - CLIP_T;
    translate([-CLIP_L / 2, y0 - CLIP_SLOT, -1]) cube([CLIP_L + CLIP_SLOT, CLIP_SLOT, sp_cover_t() + 2]);
    translate([CLIP_L / 2, y0 - CLIP_SLOT, -1]) cube([CLIP_SLOT, CLIP_SLOT + CLIP_T + 1, sp_cover_t() + 2]);
}

// Aufhaengung: Deckel dort nur KH_T dick, dahinter eine Tasche fuer den Kopf.
// Kopf (Schraube mit Kopf <= 9 mm, Nagel mit Kopf >= 4 mm) durch den runden Bauch stecken, Gehaeuse
// nach unten rutschen lassen: Schraube Ø 4 sitzt unten im Hals, ein duenner Nagel rutscht weiter nach oben.
// Schraube/Nagel ca. 4-5 mm aus der Wand stehen lassen.
KH_T = 2;           // Deckeldicke an der Aufhaengung
KH_POCKET = 2.8;    // Hoehe der Kopftasche
module sp_keyhole_boss() {
    translate([-8, -8, 0]) cube([16, 8 + 15 + 5, KH_T + KH_POCKET + 1.5]);
}
module sp_keyhole_cut() {
    // Butternut-Umriss: runder Bauch Ø 9,5 unten, gerundete Schultern, langer Hals Ø 4,4 -> Ø 3,4 oben
    translate([0, 0, -1]) linear_extrude(KH_T + 1.01) offset(r = -1.5, $fn = 24) offset(r = 1.5, $fn = 24) {
        circle(d = 9.5, $fn = 48);
        hull() { translate([0, 2]) circle(d = 4.4, $fn = 32); translate([0, 15]) circle(d = 3.4, $fn = 24); }
    }
    // Kopftasche hinter dem Deckel ueber die ganze Laenge, damit der Kopf nach oben rutschen kann
    translate([0, 0, KH_T]) hull() for (y = [0, 15]) translate([0, y, 0]) cylinder(d = 10, h = KH_POCKET, $fn = 48);
}

// USB-C-Buchsenplatine: liegt auf einer Rippe, Buchse zeigt nach -y zur Rahmenwand (y = 0 = Innenkante).
// Hinten ein Anschlag (nimmt die Steckkraft auf), vorn zwei Nasen (gegen Herausziehen), seitlich Rastnasen.
module sp_usbc_holder() {
    l = USBC_PCB[0]; w = USBC_PCB[1]; t = USBC_PCB[2]; h = USBC_RIB; g = 0.3;
    zt = h + t;
    y1 = CLIP_GAP + USBC_OVER;                      // Platinenvorderkante, von der Rahmenwand gemessen
    translate([0, y1, sp_cover_t() - 0.01]) {
        translate([-l / 2, 1, 0]) cube([l, w - 2, h]);                         // Rippe
        translate([-l / 2, w + g, 0]) cube([l, 2, zt + 3]);                    // Anschlag hinten
        for (s = [-1, 1]) {
            translate([s * (l / 2 - 0.7) - 0.6, -0.9, 0]) cube([1.2, 0.9 - g / 2, zt + 0.8]);   // Nase vorn
            translate([s > 0 ? l / 2 + g : -l / 2 - g - 1.6, w / 4, 0]) {
                cube([1.6, w / 2, zt + 1.6]);
                hull() {
                    translate([s > 0 ? -0.8 : 1.6, 0, zt + 0.15]) cube([0.8, w / 2, 0.5]);
                    translate([s > 0 ? -0.01 : 1.6, 0, zt + 1.5]) cube([0.01, w / 2, 0.1]);
                }
            }
        }
    }
}

// ---------------- Halter ----------------
// Arduino Nano ohne Stiftleisten (18 x 43,2 mm). USB-Buchse zeigt nach +x.
// Liegt auf zwei Querrippen (1,8 mm hoch, Platz fuer die Bauteile unten), USB-Ende unter Nasen schieben,
// am anderen Ende rastet ein Federhaken ein.
NANO = [43.2, 18.0];
module sp_nano_holder(h = 1.8) {
    L = NANO[0]; W = NANO[1]; t = sp_pcb_t(); g = 0.3;
    zt = h + t;
    // Auflagerippen an den Enden (dort liegen keine Loetpunkte der Pinreihen)
    for (x = [L / 2 - 2.2, -L / 2 + 0.2]) translate([x, -W / 2, 0]) cube([2, W, h]);
    // USB-Ende: zwei Pfosten mit Nase ueber der Platinenkante (neben der Buchse)
    for (s = [-1, 1]) translate([L / 2 + g, s > 0 ? 4.8 : -W / 2 - 1, 0]) {
        cube([2, W / 2 - 4.8 + 1, zt + 1.4]);
        translate([-1.2 - g, 0, zt + 0.2]) cube([1.2 + g + 2, W / 2 - 4.8 + 1, 1.2]);
    }
    // Federhaken am anderen Ende
    translate([-L / 2 - g - 1.6, -4, 0]) {
        cube([1.6, 8, zt + 2]);
        hull() {
            translate([1.59, 0, zt + 0.2]) cube([1.0 + g, 8, 0.5]);
            translate([1.59, 0, zt + 1.9]) cube([0.01, 8, 0.1]);
        }
    }
    // seitliche Fuehrungen (ohne Nase, Pinreihen bleiben frei)
    for (s = [-1, 1], x = [-12, 12]) translate([x - 4, s > 0 ? W / 2 + g : -W / 2 - g - 1.5, 0]) cube([8, 1.5, zt]);
}

// kleine Platine l x w x t, auf Rippen (Hoehe h), Rastnasen an den Laengsseiten
module sp_pcb_clip(l, w, t = 1.6, h = 2) {
    g = 0.3; zt = h + t;
    for (x = [-l / 2, l / 2 - 1.5]) translate([x, -w / 2, 0]) cube([1.5, w, h]);
    for (s = [-1, 1]) {
        // Seitenwand
        translate([-l / 4, s > 0 ? w / 2 + g : -w / 2 - g - 1.6, 0]) cube([l / 2, 1.6, zt + 1.6]);
        // Rastnase: unten flach (haelt die Platine), oben Einfuehrschraege.
        // Reicht 0,1 mm in die Seitenwand, sonst beruehrt sie die Wand nur und wird ein loses Teil.
        hull() {
            translate([-l / 4, s > 0 ? w / 2 + g - 0.8 : -w / 2 - g - 0.1, zt + 0.15]) cube([l / 2, 0.9, 0.5]);
            translate([-l / 4, s > 0 ? w / 2 + g - 0.01 : -w / 2 - g - 0.1, zt + 1.5]) cube([l / 2, 0.11, 0.1]);
        }
    }
    // Endanschlag an einer Schmalseite
    translate([l / 2 + g, -w / 4, 0]) cube([1.5, w / 2, zt + 1]);
}

// Ferritantenne (Durchmesser d an der dicksten Stelle inkl. Spule, Laenge l), Achse entlang x.
// Lokale Koordinaten: z = 0 ist die AUSSENSEITE des Deckels. Der Stab liegt in einer Mulde im Deckel
// (Boden z0 = 1 mm), so traegt er im Elektronikraum nur d + z0 - sp_cover_t() auf.
// sp_rod_clip: zwei Halbringe (reichen 0,3 d ueber die Achse, Stab wird eingedrueckt)
// sp_rod_cut:  Mulde, im Deckel per difference() abziehen
module sp_rod_clip(d = 10, l = 60, z0 = 1) {
    za = z0 + d / 2;
    for (x = [-l / 2 + 8, l / 2 - 8]) translate([x, 0, 0]) difference() {
        union() {
            translate([-3, -(d / 2 + 2), 0]) cube([6, d + 4, za]);
            translate([-3, 0, za]) rotate([0, 90, 0]) cylinder(d = d + 4, h = 6, $fn = 48);
        }
        translate([-4, 0, za]) rotate([0, 90, 0]) cylinder(d = d + 0.3, h = 8, $fn = 48);
        translate([-4, -d, za + 0.3 * d]) cube([8, 2 * d, d]);
        // Halbring (Radius d/2 + 2 um za) wuerde sonst um 2 - z0 mm durch die Deckelaussenseite ragen
        translate([-4, -d, -d]) cube([8, 2 * d, d]);
    }
}
module sp_rod_cut(d = 10, l = 60, z0 = 1) {
    translate([-l / 2 - 0.5, -(d + 0.4) / 2, z0]) cube([l + 1, d + 0.4, sp_cover_t()]);
    translate([-4 - l / 2 + 8, 0, z0 + d / 2]) rotate([0, 90, 0]) cylinder(d = d + 0.3, h = l - 8, $fn = 48);
}
