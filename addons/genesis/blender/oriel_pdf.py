# Draws one page of a PDF as a PNG, for floor plans, with PDFium (pypdfium2),
# which is among the packages of Oriel's render engines.
#   python3 -I oriel_pdf.py <file.pdf> <page.png> <page, from 1> <dots per inch>
import struct
import sys
import zlib


def write_png(path, width, height, rows):
    """RGB rows as a PNG (no imaging library is needed for it)."""
    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF)
    with open(path + ".part", "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)))
        pack = zlib.compressobj(4)
        for row in rows:
            data = pack.compress(b"\0" + row)
            if data:
                f.write(chunk(b"IDAT", data))
        f.write(chunk(b"IDAT", pack.flush()) + chunk(b"IEND", b""))


def main():
    import os
    import pypdfium2 as pdfium
    source, dest, page, dpi = sys.argv[1], sys.argv[2], int(sys.argv[3]), float(sys.argv[4])
    doc = pdfium.PdfDocument(source)
    if not 1 <= page <= len(doc):
        sys.exit("it has %d page%s" % (len(doc), "" if len(doc) == 1 else "s"))
    sheet = doc[page - 1]
    scale = dpi / 72.0
    # (16384 pixels is as much as the program can hold.)
    longest = max(sheet.get_size()) * scale
    if longest > 16384:
        scale *= 16384 / longest
    bitmap = sheet.render(scale=scale, rev_byteorder=True, prefer_bgrx=False)
    import numpy
    a = bitmap.to_numpy()
    if a.ndim == 2:
        a = numpy.repeat(a[:, :, None], 3, axis=2)
    a = numpy.ascontiguousarray(a[:, :, :3])
    write_png(dest, a.shape[1], a.shape[0], (a[y].tobytes() for y in range(a.shape[0])))
    os.replace(dest + ".part", dest)


main()
