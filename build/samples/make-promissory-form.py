#!/usr/bin/env python3
"""Draws promissory-note-form.jpg, the blank bank form of the sample
promissory-note.rep: what a scanner gives from the sheet the bank hands out,
before anything is printed on it.

It is an A4 sheet (210 x 297 mm) with the promissory note (pagare) at the
bottom right, separated by a perforation, as the Spanish banking standard
allows for promissory notes printed with a letter or an invoice: "Pagare de
cuenta corriente normalizado", serie normas y procedimientos bancarios n. 56
(AEB, CECA and UNACC). The note measures 175 x 80 mm; the bottom 15 mm of it
are the band of the magnetic characters (CMC-7), where nothing else may be
printed; its lines of text are a sixth of an inch apart.

The bank, the account, the numbers and the code line are invented.

    python make-promissory-form.py <output.jpg>

The image is drawn at 150 dots per inch, the resolution of the scan, and that
is the value of the Resolution (dpi) property of the section that shows it:
1240 x 1754 pixels at 150 dpi are 210 x 297 mm. It is a JPEG, as a scanner
gives it and because every engine embeds a JPEG in the PDF as is (the PDF
writer of the .NET engine on Linux drew PNG images with no size).
make-sample-reports.py embeds the file in the report. The fonts are DejaVu
Sans and DejaVu Sans Mono; the JPEG in the repository was drawn with them.
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

DPI = 150
PAGE_W_MM, PAGE_H_MM = 210.0, 297.0

# The note, at the bottom right of the sheet
NOTE_W_MM, NOTE_H_MM = 175.0, 80.0
NOTE_X_MM = PAGE_W_MM - NOTE_W_MM          # 35 mm from the left edge
NOTE_Y_MM = PAGE_H_MM - NOTE_H_MM          # 217 mm from the top edge
BAND_MM = 15.0                             # magnetic band, at the bottom
SIXTH = 25.4 / 6                           # line spacing: 1/6 inch

INK = (31, 78, 121)          # the printing of the bank
PALE = (226, 236, 246)       # the tint of the note
BLIND = (205, 221, 238)      # the euro sign "en tinta ciega"
FIELD = (255, 255, 255)      # the boxes to write in
GRAY = (150, 150, 150)       # the perforation
CODE = (40, 40, 40)          # the code line, magnetic ink

FONT_DIRS = ['/usr/share/fonts/truetype/dejavu', '/usr/share/fonts/dejavu',
             os.path.join(os.environ.get('WINDIR', 'C:\\Windows'), 'Fonts')]


def font(name, size_pt):
    for folder in FONT_DIRS:
        path = os.path.join(folder, name)
        if os.path.exists(path):
            return ImageFont.truetype(path, int(round(size_pt * DPI / 72)))
    raise SystemExit('Font not found: %s' % name)


def px(mm):
    return int(round(mm * DPI / 25.4))


class Form:
    def __init__(self):
        self.img = Image.new('RGB', (px(PAGE_W_MM), px(PAGE_H_MM)), (255, 255, 255))
        self.d = ImageDraw.Draw(self.img)

    # coordinates in mm from the top left corner of the note
    def p(self, x, y):
        return px(NOTE_X_MM + x), px(NOTE_Y_MM + y)

    def text(self, x, y, s, f, fill=INK, anchor='ls'):
        self.d.text(self.p(x, y), s, font=f, fill=fill, anchor=anchor)

    def rect(self, x, y, w, h, fill=None, outline=INK, width=2):
        x0, y0 = self.p(x, y)
        x1, y1 = self.p(x + w, y + h)
        self.d.rectangle([x0, y0, x1, y1], fill=fill, outline=outline, width=width)

    def dots(self, x0, x1, y):
        """A dotted line to write on, from x0 to x1 (mm), at the baseline y."""
        step = px(0.9)
        ax, ay = self.p(x0, y)
        bx, _ = self.p(x1, y)
        for x in range(ax, bx, step):
            self.d.ellipse([x, ay - 1, x + 2, ay + 1], fill=INK)


def main():
    if len(sys.argv) != 2:
        print(__doc__)
        return 2
    f = Form()
    d = f.d
    small = font('DejaVuSans.ttf', 6)
    tiny = font('DejaVuSans.ttf', 5)
    label = font('DejaVuSans-Bold.ttf', 6.5)
    bank = font('DejaVuSans-Bold.ttf', 11)
    title = font('DejaVuSans-Bold.ttf', 13)
    mono = font('DejaVuSansMono.ttf', 9)
    euro = font('DejaVuSans-Bold.ttf', 120)

    # The perforation that separates the note from the letter
    for (xa, ya, xb, yb) in ((0, NOTE_Y_MM, PAGE_W_MM, NOTE_Y_MM),
                             (NOTE_X_MM, NOTE_Y_MM, NOTE_X_MM, PAGE_H_MM)):
        if ya == yb:
            for x in range(px(xa), px(xb), px(3)):
                d.line([x, px(ya), x + px(1.8), px(ya)], fill=GRAY, width=2)
        else:
            for y in range(px(ya), px(yb), px(3)):
                d.line([px(xa), y, px(xa), y + px(1.8)], fill=GRAY, width=2)
    d.text((px(NOTE_X_MM - 2), px(NOTE_Y_MM - 1.5)), 'Corte por la línea de puntos',
           font=tiny, fill=GRAY, anchor='rs')

    # The note: the tint, without the magnetic band
    f.rect(0.8, 0.8, NOTE_W_MM - 1.6, NOTE_H_MM - BAND_MM - 0.8, fill=PALE, outline=None)
    # The euro sign in blind ink, in the middle zone
    f.text(NOTE_W_MM / 2, 52, '€', euro, fill=BLIND, anchor='ms')

    # Top zone: the bank and the paying branch (up to 20 mm), the account
    f.text(5, 8.5, 'BANCO DE EJEMPLO', bank)
    f.text(5, 12.5, 'Oficina 0345 · Avenida de la Marina, 100 · 08000 Barcelona · España',
           small)
    f.text(5, 16, 'DOMICILIO DE PAGO', tiny)
    f.text(NOTE_W_MM - 5, 8.5, 'PAGARÉ', title, anchor='rs')
    f.text(NOTE_W_MM - 5, 12.5, 'Serie AN  nº 2.434.157 0', label, anchor='rs')
    f.text(NOTE_W_MM - 80, 16.5, 'CCC  0000 0345 00 0000000000', small)
    f.text(NOTE_W_MM - 80, 19.5, 'IBAN  ES00 0000 0345 0000 0000 0000', small)
    f.text(NOTE_W_MM - 5, 19.5, '8200 0', small, anchor='rs')

    # Middle zone: due date and amount in figures
    base = 26.0
    f.text(5, base, 'VENCIMIENTO:', label)
    f.rect(25, base - 4.6, 11, 6, fill=FIELD, width=1)       # day
    f.text(37.2, base, 'de', small)
    f.rect(40, base - 4.6, 28, 6, fill=FIELD, width=1)       # month
    f.text(69.2, base, 'de', small)
    f.rect(73, base - 4.6, 15, 6, fill=FIELD, width=1)       # year
    f.text(110, base, 'EUR', label, anchor='rs')
    f.rect(112, base - 5.6, 52, 7.5, fill=FIELD, width=2)    # amount in figures
    f.text(166, base, '€', label)

    # The promise, the payee, the amount in words, place and date: a sixth of
    # an inch apart
    y = base + 6.0
    f.text(5, y, 'POR ESTE PAGARÉ ME COMPROMETO A PAGAR EL DÍA DEL VENCIMIENTO INDICADO',
           label)
    lines = [y + SIXTH * n for n in range(1, 5)]
    f.text(5, lines[0], 'A', label)
    f.dots(10, 170, lines[0])
    f.text(5, lines[1], 'EUROS', label)
    f.dots(18, 170, lines[1])
    f.dots(5, 170, lines[2])
    f.text(5, lines[3], '(Plaza)', small)
    f.dots(15, 45, lines[3])
    f.text(47, lines[3], 'A', label)
    f.dots(51, 79, lines[3])
    f.text(81, lines[3], 'DE', label)
    f.dots(88, 115, lines[3])
    f.text(117, lines[3], 'DE', label)
    f.dots(124, 170, lines[3])
    f.text(15, lines[3] + 2.6, '(Lugar y fecha de emisión, en letra)', tiny)

    # Bottom zone: the holder of the account, and the signature
    holder_y = NOTE_H_MM - BAND_MM - 11.5
    f.rect(5, holder_y, 80, 10, fill=FIELD, width=1)
    f.text(7, holder_y + 3, 'TÍTULO DE LA CUENTA', tiny)
    f.text(7, holder_y + 8, 'MARE NOSTRUM FINE FOODS, S.L.', label)
    f.text(110, holder_y + 3, 'Firma del librador', tiny)
    f.dots(100, 168, holder_y + 9)

    # The magnetic band: the code line, printed by the bank in magnetic ink
    f.text(NOTE_W_MM - 8, NOTE_H_MM - 6, '2434157  0000  0345  0000000000  8200', mono,
           fill=CODE, anchor='rs')

    out = sys.argv[1]
    img = f.img
    img.save(out, 'JPEG', quality=75, optimize=True, subsampling=2, dpi=(DPI, DPI))
    print('%s: %d x %d pixels, %d bytes' % (out, img.width, img.height, os.path.getsize(out)))
    return 0


if __name__ == '__main__':
    sys.exit(main())
