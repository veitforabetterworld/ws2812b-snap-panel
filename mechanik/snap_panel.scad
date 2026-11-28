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
//   sp_front_white(...)  weisser Teil der Front (Diffusor, im Modus "schwarz" auch die Buchstaben)
//   sp_cover(...)        Rueckdeckel zum Einklipsen, children() = Halter auf der Innenseite
//   sp_nano_holder()     Halter Arduino Nano ohne Stiftleisten (Clip)
//   sp_pcb_clip(l, w, t) Halter fuer kleine Platinen (Clip an den Laengsseiten)
//   sp_rod_clip(d, l)    Halter fuer Ferritantennen
//
// Druck: Front mit der Sichtseite nach unten. Alle Ueberhaenge sind auf 45 Grad angeschraegt.
//   face = "schwarz": schwarze Front mit weissen Buchstaben -> Mehrfarbdruck (AMS/MMU), zwei STLs
//                     (sp_front schwarz, sp_front_white weiss) als ein Objekt laden.
//   face = "weiss":   weisse Frontschicht, dahinter schwarze Maske -> ein Filamentwechsel
//                     nach sp_diff_t() (Standard 0,6 mm).

// ---------------- feste Masse der Platine ----------------
function sp_pitch() = 20;
function sp_pcb_t() = 1.6;
// Befestigungsloecher je Zelle (relativ zur LED, y nach oben). Beide Loecher gibt es in jeder Zelle,
// auch in gedrehten Reihen/Panels.
function sp_holes() = [[6.5, 6.5], [-6.5, -6.5]];

// ---------------- Standardwerte ----------------
function sp_wall() = 4;          // Aussenwand
function sp_fit() = 0.5;         // Luft zwischen Platinen und Rahmen (je Seite)
function sp_mask_t() = 1.6;      // schwarze Maske mit Buchstaben
function sp_diff_t() = 0.6;      // weisser Diffusor
function sp_front_t() = sp_mask_t() + sp_diff_t();
function sp_cover_t() = 3;       // Rueckdeckel
function sp_cavity() = 16;       // Raum fuer Elektronik zwischen Deckel und LED-Platine
function sp_chamber() = 18;      // Tiefe der Lichtkammern (LED bis Front)
function sp_grid_t() = 1.2;      // Kammerwaende

function sp_inner(rows, cols) = [cols * sp_pitch() + 2 * sp_fit(), rows * sp_pitch() + 2 * sp_fit()];
function sp_outer(rows, cols) = sp_inner(rows, cols) + [2, 2] * sp_wall();
function sp_z_pcb(cav = sp_cavity()) = sp_cover_t() + cav;                 // Unterseite LED-Platine
function sp_z_pcb_top(cav = sp_cavity()) = sp_z_pcb(cav) + sp_pcb_t();
function sp_height(cav = sp_cavity(), ch = sp_chamber()) = sp_z_pcb_top(cav) + ch + sp_front_t();
function sp_cell(r, c, rows, cols) = [(c + 0.5 - cols / 2) * sp_pitch(), (rows / 2 - r - 0.5) * sp_pitch()];

// Clips: Nut in der Rahmenwand, Haken am Deckel
function sp_clip_z() = sp_cover_t() + 12;   // Unterkante der Nut
CLIP_W = 12; CLIP_T = 1.6; CLIP_HOOK = 0.9; CLIP_GAP = 0.3;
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
module sp_letters_2d(letters, rows, cols, size = 12, font = "Liberation Sans:style=Bold") {
    for (r = [0:rows - 1], c = [0:cols - 1]) {
        ch = letters[r][c];
        if (ch != undef && ch != " ")
            translate(sp_cell(r, c, rows, cols))
                if (ch == "*") circle(d = 3, $fn = 32);
                else text(ch, size = (ch == "W" || ch == "M") ? size * 0.85 : size, font = font,
                          halign = "center", valign = "center", $fn = 24);
    }
}

// ---------------- Front ----------------
module sp_front(letters, rows, cols, face = "schwarz", size = 12, cav = sp_cavity(), ch = sp_chamber(),
                posts = "eins", ldr = [0, 0]) {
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
            sp_posts(rows, cols, zp, posts);
            sp_cover_stops(i);
        }
        // weisse Bereiche ausschneiden (werden von sp_front_white gefuellt)
        sp_white_body(letters, rows, cols, face, size, H, i, o, true);
        // Clip-Nuten in der Rahmenwand
        for (p = sp_clip_pos(rows, cols))
            translate([p[0], p[1], sp_clip_z()]) rotate(p[2])
                translate([-(CLIP_W + 1) / 2, -0.01, 0]) cube([CLIP_W + 1, CLIP_HOOK + 0.5, 2]);
        // Hebelschlitz zum Abnehmen des Deckels (unten Mitte)
        translate([-6, -o[1] / 2 - 1, -1]) cube([12, sp_wall() + 1.01, 2.5]);   // bis zur Deckelkante
        // LDR (Helligkeitssensor) in der Unterseite, im Elektronikraum
        if (ldr != [0, 0])
            translate([ldr[0], -i[1] / 2 + 1, sp_cover_t() + ldr[1]]) rotate([90, 0, 0]) cylinder(d = 5.2, h = sp_wall() + 2, $fn = 32);
    }
}

module sp_front_white(letters, rows, cols, face = "schwarz", size = 12, cav = sp_cavity(), ch = sp_chamber()) {
    sp_white_body(letters, rows, cols, face, size, sp_height(cav, ch), sp_inner(rows, cols), sp_outer(rows, cols), false);
}

// weisser Teil: Diffusor (+ Buchstaben bei face = "schwarz"). cut = true: als Ausschnitt mit Uebermass
module sp_white_body(letters, rows, cols, face, size, H, i, o, cut) {
    e = cut ? 0.01 : 0;
    if (face == "schwarz") {
        // Buchstaben durch die Maske, dahinter der Diffusor ueber die ganze Innenflaeche
        translate([0, 0, H - sp_mask_t() - e]) linear_extrude(sp_mask_t() + 2 * e + (cut ? 1 : 0))
            sp_letters_2d(letters, rows, cols, size);
        translate([0, 0, H - sp_front_t() - e]) linear_extrude(sp_diff_t() + 2 * e)
            square(i, center = true);
    } else {
        // weisse Frontschicht ganz vorne, Buchstaben als Loecher in der schwarzen Maske dahinter
        translate([0, 0, H - sp_diff_t() - e]) sp_rrect(o, 3, sp_diff_t() + 2 * e + (cut ? 1 : 0));
        if (cut) translate([0, 0, H - sp_front_t() - e]) linear_extrude(sp_mask_t() + 2 * e)
            sp_letters_2d(letters, rows, cols, size);
    }
}

// Kammerwaende auf den Zellgrenzen
module sp_grid(rows, cols, zp, zf) {
    p = sp_pitch(); t = sp_grid_t();
    i = sp_inner(rows, cols);
    for (c = [1:cols - 1]) translate([(c - cols / 2) * p - t / 2, -i[1] / 2, zp]) cube([t, i[1], zf - zp]);
    for (r = [1:rows - 1]) translate([-i[0] / 2, (rows / 2 - r) * p - t / 2, zp]) cube([i[0], t, zf - zp]);
}

// Schraubdome fuer M2-Kunststoffschrauben (2,2 x 6,5) in den Kammerecken.
// posts = "eins": ein Dom je Zelle (oben rechts), "beide": beide Loecher, "keine"
module sp_posts(rows, cols, zp, posts = "eins", len = 7) {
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
                translate([corner[0] - 0.05, corner[1] - 0.05, zp]) cube([0.1, 0.1, len + 9]);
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

// Anschlaege fuer den Deckel in den Innenecken
module sp_cover_stops(i) {
    for (sx = [-1, 1], sy = [-1, 1]) {
        k = [sx * i[0] / 2, sy * i[1] / 2];
        hull() {
            translate([k[0] - (sx > 0 ? 8 : 0), k[1] - (sy > 0 ? 8 : 0), sp_cover_t()]) cube([8, 8, 2]);
            translate([k[0] - (sx > 0 ? 0.5 : 0), k[1] - (sy > 0 ? 0.5 : 0), sp_cover_t()]) cube([0.5, 0.5, 10]);
        }
    }
}

// ---------------- Rueckdeckel ----------------
// keyholes: Aufhaengung (Schluesselloch fuer Schraube mit Kopf <= 8 mm)
module sp_cover(rows, cols, keyholes = true, dc_jack = [0, 0]) {
    i = sp_inner(rows, cols);
    c = i - [2, 2] * CLIP_GAP;
    difference() {
        union() {
            sp_rrect(c, 1, sp_cover_t());
            for (p = sp_clip_pos(rows, cols)) translate([p[0], p[1], 0]) rotate(p[2]) sp_clip_arm();
            if (keyholes) for (x = [-i[0] / 4, i[0] / 4]) translate([x, i[1] / 2 - 25, 0]) sp_keyhole_boss();
            children();
        }
        if (keyholes) for (x = [-i[0] / 4, i[0] / 4]) translate([x, i[1] / 2 - 25, 0]) sp_keyhole_cut();
        if (dc_jack != [0, 0]) translate([dc_jack[0], dc_jack[1], -1]) cylinder(d = 8.2, h = sp_cover_t() + 2, $fn = 48);
    }
}

// Federarm mit Haken; lokale Koordinaten: Rahmenwand bei y = 0 (innen y < 0), Arm zeigt nach +z
module sp_clip_arm() {
    zt = sp_clip_z() + 1.9;
    translate([-CLIP_W / 2, -CLIP_GAP - CLIP_T, 0]) {
        cube([CLIP_W, CLIP_T, zt]);
        // Fuss verstaerkt
        translate([0, -2, 0]) hull() { cube([CLIP_W, 2 + CLIP_T, sp_cover_t() + 0.5]); cube([CLIP_W, CLIP_T, sp_cover_t() + 3]); }
        // Haken: Haltefläche unten (bei sp_clip_z + 0.3), Einfuehrschraege oben
        hull() {
            translate([0, CLIP_T - 0.01, sp_clip_z() + 0.3]) cube([CLIP_W, CLIP_HOOK + CLIP_GAP - 0.1, 0.6]);
            translate([0, CLIP_T - 0.01, zt - 0.2]) cube([CLIP_W, 0.01, 0.2]);
        }
    }
}

module sp_keyhole_boss() {
    // innen eine Tasche, damit der Schraubenkopf hinter den Deckel greifen kann
    translate([-7, -7, 0]) cube([14, 20, sp_cover_t() + 4]);
}
module sp_keyhole_cut() {
    translate([0, 0, -1]) cylinder(d = 8.5, h = sp_cover_t() + 1.02, $fn = 40);            // Kopf einfuehren
    hull() for (y = [0, 8]) translate([0, y, -1]) cylinder(d = 4.2, h = sp_cover_t() + 1.02, $fn = 24); // Schaft
    hull() for (y = [0, 8]) translate([0, y, sp_cover_t()]) cylinder(d = 8.5, h = 2.5, $fn = 40);      // Kopf-Tasche
}

// ---------------- Halter ----------------
// Arduino Nano ohne Stiftleisten (18 x 43,2 mm). USB-Buchse zeigt nach +x.
// Liegt auf zwei Querrippen (3 mm hoch, Platz fuer Bauteile unten), USB-Ende unter Nasen schieben,
// am anderen Ende rastet ein Federhaken ein.
NANO = [43.2, 18.0];
module sp_nano_holder(h = 3) {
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
        // Rastnase: unten flach (haelt die Platine), oben Einfuehrschraege
        hull() {
            translate([-l / 4, s > 0 ? w / 2 + g - 0.8 : -w / 2 - g, zt + 0.15]) cube([l / 2, 0.8, 0.5]);
            translate([-l / 4, s > 0 ? w / 2 + g - 0.01 : -w / 2 - g, zt + 1.5]) cube([l / 2, 0.01, 0.1]);
        }
    }
    // Endanschlag an einer Schmalseite
    translate([l / 2 + g, -w / 4, 0]) cube([1.5, w / 2, zt + 1]);
}

// Ferritstab (Durchmesser d, Laenge l), zwei offene Ringe zum Einklipsen, Achse entlang x
module sp_rod_clip(d = 10, l = 60, h = 2) {
    for (x = [-l / 2 + 8, l / 2 - 8]) translate([x, 0, 0]) difference() {
        union() {
            translate([-3, -(d / 2 + 2), 0]) cube([6, d + 4, h + d / 2]);
            translate([-3, 0, h + d / 2]) rotate([0, 90, 0]) cylinder(d = d + 4, h = 6, $fn = 48);
        }
        translate([-4, 0, h + d / 2]) rotate([0, 90, 0]) cylinder(d = d + 0.3, h = 8, $fn = 48);
        // Oeffnung oben (ca. 100 Grad), Stab wird eingedrueckt
        translate([-4, -d * 0.38, h + d / 2 + d * 0.3]) cube([8, d * 0.76, d]);
    }
}
