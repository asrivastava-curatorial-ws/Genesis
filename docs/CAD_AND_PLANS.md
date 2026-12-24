# Plans and CAD

*Build > Import > Drawings*.

- **Floor plans** from an image or a PDF page, laid on the ground. *Set its scale*: click two points whose distance you know and type it. White paper can be made clear.
- **CAD drawings**: DXF (read by Oriel itself: lines, polylines and arcs, circles, ellipses, splines, 3D faces, text, blocks with nesting), a PDF plotted from CAD (read as vectors, one layer per pen), or DWG. They come in at true size in their own layers and colours. Tick layers to show them, or to raise their lines as walls.
- **Measuring** snaps to a drawing's corners and line ends.

Plans and drawings are copied into the project's `data/plans` and `data/cad`, so the project travels with them.

**DWG** is read by GNU LibreDWG, which comes with Oriel: files from AutoCAD R14 to the 2018 format (which AutoCAD still writes). If a very new or unusual file does not come through, save it as DXF, or install the free ODA File Converter (opendesign.com), which Oriel then uses instead.

Tested in this release: DXF import; DWG files of seven versions (R14, 2000, 2004, 2007, 2010, 2013, 2018), each read with the same layers and lines; a CAD-plotted PDF read as lines at scale; a PDF floor plan as a picture at scale.
