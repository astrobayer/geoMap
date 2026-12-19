#!/usr/bin/env python3
"""build_manual.py - the PDF reference manual for geoMap.

THE PYTHON HALF OF A TWO-PART BUILD.  ``tools/docbuild/build_manual.m`` runs
first: it dumps every catalogued function's PARSED help, renders one
example map per projection and the steps of the walkthrough, and writes a
manifest tying each figure to the code that made it.  This turns all of
that into ``docs/geoMap-manual.pdf``.

WHAT THIS FILE MAY AND MAY NOT DO.  It may lay out.  It may not restate
anything the toolbox already says: every function's sections, every
projection's name, class, distortion property and example code come from
the two JSON files, and the version comes from ``Contents.m`` through
``geo.version``.  The prose it does own - the purpose, the installation
notes, the theory, the references - is prose, and it is written here
because there is nowhere else for it to live.

WHY REPORTLAB AND NOT LATEX.  A LaTeX toolchain is a second environment
to install and keep, on a project whose whole verification story is "one
command, reproducible".  reportlab is a pure-Python wheel; the manual
builds from a pip install and nothing else.

Run:  python3 tools/docbuild/build_manual.py
"""

from __future__ import annotations

import datetime
import html
import json
import os
import pathlib
import re
import sys

from reportlab.lib import colors
from reportlab.lib.enums import TA_CENTER, TA_JUSTIFY
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.lib.units import cm, mm
from reportlab.platypus import (
    BaseDocTemplate, Frame, Image, KeepTogether, NextPageTemplate,
    PageBreak, PageTemplate, Paragraph, Preformatted, Spacer, Table,
    TableStyle,
)
from reportlab.platypus.tableofcontents import TableOfContents

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parent.parent
OUT = HERE / "out"
PDF = ROOT / "docs" / "geoMap-manual.pdf"

# --------------------------------------------------------------------
# Text hygiene
# --------------------------------------------------------------------
# reportlab's built-in Helvetica has no glyph for a character outside
# WinAnsi, and a missing glyph renders as a SOLID BLACK BOX rather than
# as an error - a failure that looks like a typesetting choice.  The help
# blocks are ASCII apart from two characters, checked at build time
# below, so the map is short and the assertion is what keeps it short.
TRANSLITERATE = {
    "—": " - ",      # em dash
    "–": "-",        # en dash
    "§": "Sec. ",    # section sign
    "‘": "'", "’": "'",
    "“": '"', "”": '"',
    "…": "...",
    "×": "x",
    "≤": "<=", "≥": ">=",
    "→": "->",
    "°": " deg",
}


def plain(text: str) -> str:
    """Everything reportlab's base fonts can render, and nothing else."""
    for bad, good in TRANSLITERATE.items():
        text = text.replace(bad, good)
    left = {c for c in text if ord(c) > 126}
    if left:
        raise SystemExit(
            "build_manual: characters with no transliteration and no "
            "guaranteed glyph: %s. Add them to TRANSLITERATE rather than "
            "letting them print as black boxes."
            % sorted("U+%04X %r" % (ord(c), c) for c in left))
    return text


def esc(text: str) -> str:
    """Paragraph markup is XML-ish, so & < > must be escaped."""
    return html.escape(plain(text), quote=False)


def sized(path: pathlib.Path, width: float) -> Image:
    """An image at a chosen width, sized THROUGH THE CONSTRUCTOR.

    Assigning drawWidth after construction is honoured when the image is
    wrapped in a KeepTogether and NOT honoured when it is placed on its
    own - the cover then drew at the file's natural size, 867 points, and
    ran off both edges of an A4 page. Passing the size in is the
    documented route and behaves the same in both places.
    """
    probe = Image(str(path))
    height = width * probe.imageHeight / probe.imageWidth
    img = Image(str(path), width=width, height=height)
    img.hAlign = "CENTER"
    return img


def dedent(lines: list[str]) -> list[str]:
    """Strip the common leading blank space a help section carries."""
    body = [l for l in lines if l.strip()]
    if not body:
        return []
    pad = min(len(l) - len(l.lstrip()) for l in body)
    return [l[pad:] if len(l) >= pad else l for l in lines]


def paragraphs(text: str) -> list[list[str]]:
    """Split a help section into blank-line-separated blocks."""
    out, current = [], []
    for line in dedent(text.split("\n")):
        if line.strip():
            current.append(line)
        elif current:
            out.append(current)
            current = []
    if current:
        out.append(current)
    return out


def looks_preformatted(block: list[str]) -> bool:
    """A block whose shape carries meaning: a table, a list, a snippet.

    Reflowing one of these destroys the only thing it had.  The test is
    deliberately generous - two or more lines that are indented relative
    to the first, or that contain a run of two spaces, are left alone.
    """
    if len(block) < 2:
        return False
    indented = sum(1 for l in block[1:] if l.startswith(" "))
    spaced = sum(1 for l in block if re.search(r"\S {2,}\S", l))
    return indented >= 1 or spaced >= max(2, len(block) // 2)


# --------------------------------------------------------------------
# Styles
# --------------------------------------------------------------------
def styles() -> dict:
    base = getSampleStyleSheet()
    s = {}
    s["body"] = ParagraphStyle(
        "body", parent=base["BodyText"], fontName="Helvetica", fontSize=9.5,
        leading=13.5, alignment=TA_JUSTIFY, spaceAfter=6)
    s["lead"] = ParagraphStyle(
        "lead", parent=s["body"], fontSize=11, leading=16, spaceAfter=10)
    s["h1"] = ParagraphStyle(
        "h1", parent=base["Heading1"], fontName="Helvetica-Bold",
        fontSize=20, leading=24, spaceBefore=0, spaceAfter=14,
        textColor=colors.HexColor("#14304a"))
    s["h2"] = ParagraphStyle(
        "h2", parent=base["Heading2"], fontName="Helvetica-Bold",
        fontSize=13, leading=17, spaceBefore=16, spaceAfter=6,
        textColor=colors.HexColor("#14304a"))
    s["h3"] = ParagraphStyle(
        "h3", parent=base["Heading3"], fontName="Helvetica-Bold",
        fontSize=10.5, leading=14, spaceBefore=10, spaceAfter=4,
        textColor=colors.HexColor("#2c4a63"))
    s["api"] = ParagraphStyle(
        "api", parent=s["h2"], fontName="Courier-Bold", fontSize=12,
        spaceBefore=18, spaceAfter=2)
    s["apisub"] = ParagraphStyle(
        "apisub", parent=s["body"], fontSize=9, leading=12,
        textColor=colors.HexColor("#555555"), spaceAfter=8)
    s["sec"] = ParagraphStyle(
        "sec", parent=base["BodyText"], fontName="Helvetica-Bold",
        fontSize=8.5, leading=11, spaceBefore=8, spaceAfter=2,
        textColor=colors.HexColor("#7a4b16"))
    s["code"] = ParagraphStyle(
        "code", parent=base["Code"], fontName="Courier", fontSize=8,
        leading=10.4, leftIndent=6, spaceBefore=2, spaceAfter=2,
        textColor=colors.HexColor("#122430"))
    s["pre"] = ParagraphStyle(
        "pre", parent=s["code"], fontSize=8, leading=10.4,
        textColor=colors.HexColor("#333333"))
    s["caption"] = ParagraphStyle(
        "caption", parent=s["body"], fontSize=8.5, leading=11,
        alignment=TA_CENTER, textColor=colors.HexColor("#555555"),
        spaceBefore=4, spaceAfter=10)
    s["title"] = ParagraphStyle(
        "title", parent=base["Title"], fontName="Helvetica-Bold",
        fontSize=30, leading=36, alignment=TA_CENTER,
        textColor=colors.HexColor("#14304a"))
    s["subtitle"] = ParagraphStyle(
        "subtitle", parent=base["Title"], fontName="Helvetica",
        fontSize=14, leading=20, alignment=TA_CENTER,
        textColor=colors.HexColor("#41627d"))
    s["cover"] = ParagraphStyle(
        "cover", parent=s["body"], fontSize=10, leading=15,
        alignment=TA_CENTER)
    s["ref"] = ParagraphStyle(
        "ref", parent=s["body"], fontSize=9, leading=12,
        leftIndent=18, firstLineIndent=-18, alignment=1, spaceAfter=5)
    s["toc1"] = ParagraphStyle(
        "toc1", fontName="Helvetica-Bold", fontSize=10.5, leading=17)
    s["toc2"] = ParagraphStyle(
        "toc2", fontName="Helvetica", fontSize=9.5, leading=14,
        leftIndent=16)
    s["toc3"] = ParagraphStyle(
        "toc3", fontName="Courier", fontSize=8.5, leading=12,
        leftIndent=32)
    return s


# --------------------------------------------------------------------
# Document template: headings register themselves with the contents
# --------------------------------------------------------------------
class Manual(BaseDocTemplate):
    """A document whose headings notify the table of contents.

    reportlab builds a contents page by REPLAYING the document: the first
    pass records where each heading landed, the second writes the page
    numbers in.  Nothing here counts pages by hand, which is the only way
    a contents page stays right.
    """

    def __init__(self, path, version):
        super().__init__(
            str(path), pagesize=A4,
            leftMargin=2.2 * cm, rightMargin=2.2 * cm,
            topMargin=2.0 * cm, bottomMargin=1.8 * cm,
            title="geoMap %s - Reference Manual" % version,
            author="Matthias Weigelt",
            subject="Cartographic visualisation in base MATLAB",
        )
        self.version = version
        frame = Frame(self.leftMargin, self.bottomMargin,
                      self.width, self.height, id="body")
        self.addPageTemplates([
            PageTemplate(id="cover", frames=[frame]),
            PageTemplate(id="main", frames=[frame], onPage=self._furniture),
        ])

    def _furniture(self, canvas, doc):
        canvas.saveState()
        canvas.setFont("Helvetica", 7.5)
        canvas.setFillColor(colors.HexColor("#8a8a8a"))
        canvas.drawString(self.leftMargin, A4[1] - 1.35 * cm,
                          "geoMap %s - Reference Manual" % self.version)
        canvas.drawRightString(A4[0] - self.rightMargin, 1.2 * cm,
                               "%d" % doc.page)
        canvas.setStrokeColor(colors.HexColor("#dddddd"))
        canvas.line(self.leftMargin, A4[1] - 1.5 * cm,
                    A4[0] - self.rightMargin, A4[1] - 1.5 * cm)
        canvas.restoreState()

    def afterFlowable(self, flowable):
        if not isinstance(flowable, Paragraph):
            return
        name = flowable.style.name
        level = {"h1": 0, "h2": 1, "api": 2}.get(name)
        if level is None:
            return
        text = re.sub(r"<[^>]+>", "", flowable.getPlainText())
        self.notify("TOCEntry", (level, text, self.page))


# --------------------------------------------------------------------
# Reference list
# --------------------------------------------------------------------
REFERENCES = [
    ("snyder1987",
     "Snyder, J. P. (1987). Map Projections - A Working Manual. "
     "U.S. Geological Survey Professional Paper 1395. Washington: USGPO. "
     "doi:10.3133/pp1395"),
    ("snyder1989",
     "Snyder, J. P. & Voxland, P. M. (1989). An Album of Map Projections. "
     "U.S. Geological Survey Professional Paper 1453."),
    ("savric2018",
     "Savric, B., Patterson, T. & Jenny, B. (2018). The Equal Earth map "
     "projection. International Journal of Geographical Information "
     "Science, 32(12), 2153-2165. doi:10.1080/13658816.2018.1504949"),
    ("robinson1974",
     "Robinson, A. H. (1974). A new map projection: its development and "
     "characteristics. International Yearbook of Cartography, 14, 145-155."),
    ("lambert1772",
     "Lambert, J. H. (1772). Anmerkungen und Zusaetze zur Entwerfung der "
     "Land- und Himmelscharten. Beitraege zum Gebrauche der Mathematik "
     "und deren Anwendung, Part 3. Berlin."),
    ("behrmann1910",
     "Behrmann, W. (1910). Zur Kritik der flaechentreuen Projektionen der "
     "ganzen Erde und einer Halbkugel. Sitzungsberichte der Koeniglich "
     "Bayerischen Akademie der Wissenschaften."),
    ("gall1885",
     "Gall, J. (1885). Use of cylindrical projections for geographical, "
     "astronomical, and scientific purposes. Scottish Geographical "
     "Magazine, 1(4), 119-123."),
    ("aitoff1892",
     "Hammer, E. (1892). Ueber die Planisphaere von Aitow und verwandte "
     "Entwuerfe. Petermanns Geographische Mitteilungen, 38, 85-87."),
    ("winkel1921",
     "Winkel, O. (1921). Neue Gradnetzkombinationen. Petermanns "
     "Geographische Mitteilungen, 67, 248-252."),
    ("moritz1980",
     "Moritz, H. (1980). Geodetic Reference System 1980. Bulletin "
     "Geodesique, 54(3), 395-405. doi:10.1007/BF02521480"),
    ("proj",
     "PROJ contributors (2026). PROJ coordinate transformation software "
     "library. Open Source Geospatial Foundation. doi:10.5281/zenodo.5884394"),
    ("wessel2019",
     "Wessel, P., Luis, J. F., Uieda, L., Scharroo, R., Wobbe, F., Smith, "
     "W. H. F. & Tian, D. (2019). The Generic Mapping Tools version 6. "
     "Geochemistry, Geophysics, Geosystems, 20(11), 5556-5564. "
     "doi:10.1029/2019GC008515"),
    ("crameri2018",
     "Crameri, F. (2018). Scientific colour maps. Zenodo. "
     "doi:10.5281/zenodo.1243862"),
    ("crameri2020",
     "Crameri, F., Shephard, G. E. & Heron, P. J. (2020). The misuse of "
     "colour in science communication. Nature Communications, 11, 5444. "
     "doi:10.1038/s41467-020-19160-7"),
    ("tapley2004",
     "Tapley, B. D., Bettadpur, S., Watkins, M. & Reigber, C. (2004). The "
     "gravity recovery and climate experiment: Mission overview and early "
     "results. Geophysical Research Letters, 31, L09607. "
     "doi:10.1029/2004GL019920"),
    ("landerer2020",
     "Landerer, F. W. et al. (2020). Extending the global mass change "
     "data record: GRACE Follow-On instrument and science data "
     "performance. Geophysical Research Letters, 47, e2020GL088306. "
     "doi:10.1029/2020GL088306"),
    ("wahr1998",
     "Wahr, J., Molenaar, M. & Bryan, F. (1998). Time variability of the "
     "Earth's gravity field: Hydrological and oceanic effects and their "
     "possible detection using GRACE. Journal of Geophysical Research, "
     "103(B12), 30205-30229. doi:10.1029/98JB02844"),
    ("horn1981",
     "Horn, B. K. P. (1981). Hill shading and the reflectance map. "
     "Proceedings of the IEEE, 69(1), 14-47. "
     "doi:10.1109/PROC.1981.11918"),
    ("gdal",
     "GDAL/OGR contributors (2026). GDAL/OGR Geospatial Data Abstraction "
     "software Library. Open Source Geospatial Foundation. "
     "doi:10.5281/zenodo.5884351"),
    ("naturalearth",
     "Natural Earth (2026). Free vector and raster map data. "
     "naturalearthdata.com. Public domain."),
    ("etopo2022",
     "NOAA National Centers for Environmental Information (2022). ETOPO "
     "2022 15 Arc-Second Global Relief Model. "
     "doi:10.25921/fd45-gt74"),
    ("tissot1881",
     "Tissot, N. A. (1881). Memoire sur la representation des surfaces et "
     "les projections des cartes geographiques. Paris: Gauthier-Villars."),
]
REF_INDEX = {key: n + 1 for n, (key, _) in enumerate(REFERENCES)}


def cite(*keys: str) -> str:
    return "[" + ", ".join(str(REF_INDEX[k]) for k in keys) + "]"


# --------------------------------------------------------------------
# Building blocks
# --------------------------------------------------------------------
class Builder:
    def __init__(self, s: dict):
        self.s = s
        self.story: list = []

    def h1(self, text):
        self.story.append(PageBreak())
        self.story.append(Paragraph(esc(text), self.s["h1"]))

    def h2(self, text):
        self.story.append(Paragraph(esc(text), self.s["h2"]))

    def h3(self, text):
        self.story.append(Paragraph(esc(text), self.s["h3"]))

    def p(self, text, style="body"):
        self.story.append(Paragraph(esc(text), self.s[style]))

    def raw(self, markup, style="body"):
        """Markup already escaped and carrying deliberate <b>/<i> tags."""
        self.story.append(Paragraph(markup, self.s[style]))

    def code(self, text, style="code"):
        self.story.append(Preformatted(plain(text), self.s[style]))

    def gap(self, h=6):
        self.story.append(Spacer(1, h))

    def figure(self, path: pathlib.Path, caption: str, width=14.5 * cm):
        block = [sized(path, width),
                 Paragraph(esc(caption), self.s["caption"])]
        self.story.append(KeepTogether(block))

    def table(self, rows, widths=None, header=True):
        data = [[Paragraph(esc(str(c)), self.s["body"]) for c in row]
                for row in rows]
        t = Table(data, colWidths=widths, hAlign="LEFT")
        style = [
            ("VALIGN", (0, 0), (-1, -1), "TOP"),
            ("GRID", (0, 0), (-1, -1), 0.4, colors.HexColor("#cccccc")),
            ("LEFTPADDING", (0, 0), (-1, -1), 5),
            ("RIGHTPADDING", (0, 0), (-1, -1), 5),
            ("TOPPADDING", (0, 0), (-1, -1), 3),
            ("BOTTOMPADDING", (0, 0), (-1, -1), 3),
        ]
        if header:
            style.append(("BACKGROUND", (0, 0), (-1, 0),
                          colors.HexColor("#eef2f5")))
        t.setStyle(TableStyle(style))
        self.story.append(t)
        self.gap(10)


# --------------------------------------------------------------------
def read_inputs():
    help_path = OUT / "help.json"
    manifest_path = OUT / "manual.json"
    for p in (help_path, manifest_path):
        if not p.is_file():
            raise SystemExit(
                "build_manual: %s is missing. Run build_manual in MATLAB "
                "first - it renders the figures and dumps the parsed help, "
                "and this half restates none of it." % p)
    helpdata = json.loads(help_path.read_text(encoding="utf-8"))
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    return helpdata["functions"], manifest


def section_prose(b: Builder, text: str):
    """A help section, as paragraphs, keeping the shape of shaped blocks."""
    for block in paragraphs(text):
        if looks_preformatted(block):
            b.code("\n".join(block), style="pre")
        else:
            b.p(" ".join(l.strip() for l in block))


# --------------------------------------------------------------------
def cover(b: Builder, manifest):
    s = b.s
    b.gap(4.2 * cm)
    b.story.append(Paragraph("geoMap", s["title"]))
    b.gap(2)
    b.story.append(Paragraph(
        "Cartographic visualisation in base MATLAB", s["subtitle"]))
    b.gap(1.1 * cm)
    hero = OUT / "walkthrough" / "step6.png"
    if hero.is_file():
        b.story.append(sized(hero, 13 * cm))
    b.gap(1.2 * cm)
    b.story.append(Paragraph(
        "<b>Reference Manual</b><br/>Version %s &middot; %s"
        % (esc(manifest["version"]), esc(manifest["date"])), s["cover"]))
    b.gap(10)
    b.story.append(Paragraph(
        "Matthias Weigelt<br/>MIT License &middot; "
        "github.com/astrobayer/geoMap", s["cover"]))
    b.gap(14)
    b.story.append(Paragraph(
        "<i>This manual is generated. Every function description is the "
        "toolbox's own help block, every figure was drawn by the code "
        "printed beside it, and the projection list comes from the "
        "toolbox's projection register - so none of it can quietly stop "
        "being true.</i>", s["cover"]))
    b.story.append(NextPageTemplate("main"))
    b.story.append(PageBreak())


def contents(b: Builder, toc: TableOfContents):
    b.story.append(Paragraph("Contents", b.s["h1"]))
    toc.levelStyles = [b.s["toc1"], b.s["toc2"], b.s["toc3"]]
    b.story.append(toc)


def chapter_purpose(b: Builder, manifest, functions):
    b.h1("1  The toolbox and its purpose")
    b.p("geoMap draws maps of gridded and along-track geophysical data in "
        "MATLAB, at publication quality, without any paid toolbox. It was "
        "written for satellite gravimetry - GRACE and GRACE-FO equivalent "
        "water height fields, mascon solutions, trend maps with "
        "significance masking " + cite("tapley2004", "landerer2020",
                                       "wahr1998") + " - and it is useful "
        "for anything that arrives on a longitude/latitude grid.", "lead")

    b.h2("1.1  What it does")
    b.p("Give it a field on a lon/lat grid and a coordinate reference "
        "system, and it produces a figure a journal will accept: the "
        "raster, a coastline, a graticule whose labels do not collide, a "
        "frame drawn on the projection's own boundary, a colour bar that "
        "carries its unit, a scale bar that states how much the scale "
        "varies, an inset, a north arrow, and an export at a width given "
        "in centimetres.")
    b.p("The intent is that a user gets GMT's cartographic competence "
        + cite("wessel2019") + " without leaving MATLAB and without "
        "learning a second command language.")

    b.h2("1.2  What it does not do")
    b.p("It draws and renders. It does not fetch, process or analyse "
        "data. Filtering, spherical-harmonic synthesis, leakage "
        "correction and trend estimation belong upstream; a function here "
        "that started to compute would be out of scope and is refused "
        "rather than absorbed.")
    b.p("It models the Earth as a SPHERE. That is a deliberate limit, and "
        "section 3.1 gives the size of the error it costs.")

    b.h2("1.3  The rules the code is written to")
    b.p("These are worth knowing because they explain the shape of the "
        "interface - in particular why so many options default to empty "
        "and why several functions refuse rather than choose.")
    b.table([
        ["Rule", "What it means for you"],
        ["One authority per fact",
         "A value, string or location is defined once. The version, the "
         "projection list and the option names all have exactly one home, "
         "and the rest of the toolbox reads it."],
        ["Measured, never declared",
         "A property is read from the data, not inferred from a name or a "
         "convention. Diagnostic text is derived from what the run "
         "actually holds."],
        ["Refuse, report, or proceed",
         "No status codes and no silent degradation. A call either does "
         "what you asked, warns and names the assumption it made, or "
         "raises an identified error. A NaN-filled result where an error "
         "belonged is treated as the worst outcome available."],
        ["Empty defaults",
         "An option you did not set is distinguishable from one you set "
         "to the value it would have taken. Two statements of one fact "
         "are refused rather than resolved by precedence."],
        ["A tolerance names its source",
         "Every numerical tolerance carries a comment saying what it "
         "bounds and where it came from. None is ever widened to make "
         "something pass."],
    ], widths=[4.6 * cm, 10.4 * cm])

    b.h2("1.4  How much of this is checked")
    b.raw("The patch component of the version <b>is</b> the number of "
          "verified test points: this manual was built at "
          "<b>%s</b>, so %s points were passing when it was generated. "
          "Points are tagged in seven categories - contract, reference, "
          "precision, speed, robustness, vectorisation and metamorphic - "
          "and a public function that lacks one carries a written "
          "exemption saying why it is impossible rather than "
          "inconvenient."
          % (esc(manifest["version"]),
             esc(manifest["version"].split(".")[-1])))
    b.p("Numerical claims are pre-validated in an independent Python "
        "implementation before any MATLAB is written, and checked against "
        "PROJ " + cite("proj") + " and GDAL " + cite("gdal") + " where "
        "those have the feature, and against published worked examples "
        + cite("snyder1987") + " where they do not.")
    b.p("The manual you are reading is part of that: %d functions are "
        "documented below, and each description is the function's own "
        "help block rather than a summary of it." % len(functions))


def chapter_install(b: Builder, manifest):
    b.h1("2  Installation")
    b.p("geoMap needs MATLAB R2026a or later and nothing else. No Mapping "
        "Toolbox, no Image Processing Toolbox, no Statistics Toolbox - "
        "the test suite asserts this, and it has fired: wrapTo180 is a "
        "Mapping Toolbox function and the toolbox has its own.", "lead")

    b.h2("2.1  Install")
    b.p("Clone the repository, then put its root on the MATLAB path. "
        "Everything a user needs is at the root; everything only a "
        "developer needs is under dev/.")
    b.code('git clone https://github.com/astrobayer/geoMap.git\n'
           'cd geoMap\n'
           '\n'
           '% then, in MATLAB, from that folder:\n'
           'setup_geoMap;')
    b.p("setup_geoMap is the toolbox's one setup and its one path "
        "authority. It checks the MATLAB release, adds the root and the "
        "four developer folders, saves the path so the toolbox is there "
        "in every later session, and lists the data products geoMap can "
        "read with where each comes from. It downloads nothing. "
        "setup_geoMap(Save = false) changes this session only.")

    b.h2("2.2  Check the installation")
    b.p("Check reports and changes nothing - no folder added, none "
        "removed, the saved path untouched - so it is safe to run when "
        "something is already wrong.")
    b.code('setup_geoMap(Check = true);')
    b.p("It answers four questions that are otherwise awkward to ask: is "
        "the toolbox on the path, is the developer half on it too, is "
        "data/ present, and has html been built so that "
        "doc geoMap resolves. It also reports two things that are easy to "
        "get wrong and hard to see:")
    b.table([
        ["What it reports", "Why it matters"],
        ["Shadowed",
         "Where geo.version ACTUALLY resolved from. A second clone of the "
         "toolbox on the path answers your calls and looks entirely "
         "normal; the file behind the answer is what gives it away."],
        ["SavedStale",
         "Entries in the SAVED path, under this root, that no longer "
         "exist. A reorganisation leaves these behind and every later "
         "MATLAB start warns about folders that are gone."],
    ], widths=[3.4 * cm, 11.6 * cm])
    b.p("Ask for an output and you get the report as a struct instead of "
        "as printed text:")
    b.code('report = setup_geoMap(Check = true);\n'
           'report.Installed\n'
           'report.SavedStale')

    b.h2("2.3  This session only, and your data folder")
    b.p("The setup saves the path. To leave the machine's saved path "
        "alone, say so:")
    b.code('setup_geoMap(Save = false);')
    b.p("If pathdef.m is not writable by your account the default call "
        "raises geo:setup:PathNotSaved and names the file - it does not "
        "return a status code for you to ignore. The alternative is to "
        "call setup_geoMap(Save = false) from your own startup.m.")
    b.p("Name your data folder, by its absolute path, and the setup also "
        "says which of the products are there. The folder is inspected "
        "only: not created, not stored, and nothing looks it up later.")
    b.code('setup_geoMap(DataPool = "E:\\DATAPOOL");')

    b.h2("2.4  Uninstall")
    b.code('setup_geoMap(Uninstall = true);               % and saved\n'
           'setup_geoMap(Uninstall = true, Save = false); % this session')
    b.p("It removes every path entry at or under the toolbox root, so a "
        "folder some harness added is removed too - one folder of a "
        "toolbox left on the path is worse than all of it, because what "
        "remains resolves and the rest does not. A second geoMap "
        "somewhere else is left alone.")
    b.p("It removes nothing from disk: not the clone, and not anything "
        "MATLAB's Add-On manager installed. Those are different owners.")

    b.h2("2.5  Documentation")
    b.p("info.xml registers the toolbox under Supplemental Software, so "
        "doc geoMap opens the generated help tree in the MATLAB Help "
        "browser. The pages ship with the clone; they are regenerated "
        "from the help blocks by the documentation builder, and a static "
        "check compares each page against a hash of the help block it was "
        "built from, so a page describing a function that has since "
        "changed fails the gate.")

    b.h2("2.6  Verify it yourself")
    b.p("Everything the project's own CI runs is runnable locally, "
        "byte-identically:")
    b.code('runTest_geoMap("fast");  % what every pull request runs\n'
           'runTest_geoMap("deep");  % adds whole-product and speed points\n'
           'preflight();             % the audit with its self-test, then "fast"')
    b.p("runTest_geoMap is the one test entry point. It sets the path "
        "itself, restores the path it found, and reads no data folder in "
        "the fast tier.")


def chapter_theory(b: Builder, manifest):
    b.h1("3  Theory")
    b.p("This chapter is the minimum a reader needs to choose a "
        "projection defensibly and to know what the toolbox is and is not "
        "claiming about the numbers underneath the picture.", "lead")

    b.h2("3.1  The Earth is a sphere here")
    b.p("Every projection in geoMap operates on a SPHERE of authalic "
        "radius 6371.0072 km - the radius of the sphere with the same "
        "surface area as the GRS80 ellipsoid " + cite("moritz1980") + ". "
        "The resulting geometric error against an ellipsoidal treatment "
        "is at most about 0.3%.")
    b.p("That is invisible in a figure and unacceptable in a survey. It "
        "is the reason this is a visualisation tool: if you need "
        "coordinates that hold on the ground, use a projection library "
        "with an ellipsoid " + cite("proj") + ". The authalic radius "
        "rather than the mean radius is the right choice precisely "
        "because the toolbox's main job is to preserve AREA.")

    b.h2("3.2  What a projection is here")
    b.p("A projection maps a longitude and latitude to a plane. In this "
        "toolbox the plane is measured in EARTH RADII, so a projected "
        "coordinate is dimensionless and the same numbers describe a map "
        "at any printed size. Points outside a projection's domain come "
        "back as NaN, always, on every projection - never as a clamped "
        "value that looks plausible.")
    b.p("A coordinate reference system is a value, not a scattering of "
        "options. geo.crs validates its parameters together and can be "
        "handed to every overlay, so a track cannot land in a different "
        "coordinate system from the map beneath it. Its domain is "
        "queryable:")
    b.code('crs = geo.crs("lambertconformal", ...\n'
           '    StandardParallel = 30, StandardParallel2 = 60, ...\n'
           '    CenterLongitude = -100);\n'
           'disp(crs.Domain)')

    b.h2("3.3  Distortion, and the two properties that matter")
    b.p("No projection of a sphere onto a plane preserves everything. At "
        "each point a projection has two principal scale factors: h along "
        "the meridian and k along the parallel " + cite("tissot1881") +
        ". Their product hk is the AREA scale and their ratio is the "
        "shape distortion.")
    b.table([
        ["Property", "Condition", "What it preserves"],
        ["Equal-area", "h k = 1 everywhere",
         "Area. Two regions of equal size on the Earth cover equal area "
         "on the map."],
        ["Conformal", "h = k everywhere",
         "Angles, and therefore local shape. Area is not preserved and "
         "usually badly so."],
        ["Compromise", "neither",
         "Nothing exactly; the error is spread deliberately so that the "
         "map looks right."],
    ], widths=[2.8 * cm, 3.4 * cm, 8.8 * cm])
    b.p("No projection is both equal-area and conformal, and a compromise "
        "projection is neither. This is not a matter of opinion and you "
        "can check it yourself: geo.scaleFactors returns h and k at any "
        "point, and the test suite asserts hk = 1 or h = k per projection "
        "rather than quoting the classification.")
    b.code('s = geo.scaleFactors(30, 45, geo.crs("mollweide"));\n'
           'disp(s.H * s.K)   % 1, to within the difference step')

    b.h2("3.4  Why a mass field needs equal area")
    b.p("A mass anomaly is read BY AREA. If the projection distorts area, "
        "the reader is comparing distorted quantities without knowing it, "
        "and the comparison is wrong before any analysis begins.")
    b.p("The size of the problem is worth stating concretely. Robinson "
        + cite("robinson1974") + " is the most attractive general-purpose "
        "world projection here, and it is not equal-area: its area scale "
        "is 0.82 at the equator against 1.92 at 80 degrees north. That is "
        "a 2.35-fold swing across one map, inherited directly by any "
        "field drawn on it.")
    b.p("Equal Earth " + cite("savric2018") + " exists for exactly this "
        "case: equal-area, with the least shape distortion of the global "
        "equal-area family, and it is the projection chapter 5 builds on.")

    b.h2("3.5  Classes, and which can carry the whole world")
    b.p("A projection's class describes the surface it is constructed "
        "on: cylindrical, pseudocylindrical, conic or azimuthal "
        + cite("snyder1989") + ". The distinction that matters in "
        "practice is whether it can show the whole world at once.")
    b.p("An azimuthal projection shows a hemisphere at most - a gnomonic "
        "projection strictly less, since at 90 degrees from its centre it "
        "is at infinity. Hand one a global extent and geoMap does not "
        "quietly draw a partial map: geo.frame refuses, because the "
        "projection's domain cuts the extent and there is no closed "
        "boundary to draw. That refusal is why every azimuthal example in "
        "chapter 4 is shown at a regional extent.")
    b.p("Where a projection is capped but the boundary does close, the "
        "frame is drawn on the projection's own RIM - the limit of the "
        "projection, sampled in bearing, not the limit of the data.")

    b.h2("3.6  The graticule, and a criterion instead of a sample count")
    b.p("A graticule line is a curve on the map, and how finely to sample "
        "it depends on the projection and the extent. Sampling every line "
        "at a fixed number of points is too many for a small regional map "
        "and visibly too few near the rim of an azimuthal projection, "
        "where the projected curvature is greatest.")
    b.p("Instead a line is bisected only where its PROJECTED segments "
        "exceed 1/200 of the map diagonal, so points land where the "
        "projection bends and nowhere else. The criterion is a property "
        "of the drawn result rather than of the input, and it is met by "
        "every projection in the toolbox - the worst case clears it by "
        "about 0.05 per cent, which is a narrow margin honestly reported "
        "rather than a comfortable one asserted.")
    b.p("A segment that will not shrink under bisection is a branch cut "
        "and is broken with a NaN rather than drawn across. That is what "
        "stops a transverse Mercator meridian on the back of the cylinder "
        "from being drawn as a straight line across the whole map.")

    b.h2("3.7  Colour")
    b.p("A colour map that is not perceptually uniform invents structure "
        "that is not in the data, and a rainbow scale does it worst "
        + cite("crameri2020") + ". geoMap ships Crameri's scientific "
        "colour maps " + cite("crameri2018") + " - vik, roma, broc and "
        "the rest - alongside MATLAB's own, and a set chosen for "
        "colour-vision deficiency.")
    b.p("For an anomaly field about zero, a divergent scale with a "
        "symmetric range is almost always right: the zero crossing then "
        "sits at the colour map's neutral point, and positive and "
        "negative anomalies of equal size read as equally strong.")

    b.h2("3.8  Shaded relief")
    b.p("Hillshading follows the standard reflectance formulation "
        + cite("horn1981") + ", with GMT's HSV illumination available as "
        "an option " + cite("wessel2019") + ". Slope and aspect are "
        "checked against gdaldem " + cite("gdal") + " on an analytically "
        "known plane before any result cites the oracle - an oracle wired "
        "up wrongly agrees with nothing and looks exactly like a defect "
        "in the code under test.")
    b.p("Normalisation is opt-in. GMT's -Ne0.6 is treated as advice "
        "rather than as behaviour, because a default reaches every stored "
        "figure.")

    b.h2("3.9  How the numbers are checked")
    b.p("Every numerical claim is pre-validated in an independent Python "
        "implementation before the MATLAB is written. Where PROJ has the "
        "feature the two are compared directly over thousands of points; "
        "where it does not, the check is against published worked "
        "examples " + cite("snyder1987") + " or against an analytic "
        "invariant such as hk = 1.")
    b.p("Agreement is currently at or below 1e-12 in projected units for "
        "eighteen of the nineteen projections. Robinson is the exception "
        "at 8.9e-4, because PROJ interpolates the same defining table "
        "differently; it is instead asserted against its own table nodes, "
        "exactly. A residual that is zero in exact arithmetic is treated "
        "as noise and registered as such, with the bound that is "
        "asserted - never widened to make a run pass.")

    b.h2("3.10  Data the toolbox ships")
    b.p("A sample coastline derived from Natural Earth " +
        cite("naturalearth") + " and a coarse sample topography derived "
        "from ETOPO 2022 " + cite("etopo2022") + " are included so that "
        "every example runs on a fresh clone. They are samples for "
        "drawing, not sources for analysis; docs/DATA_POOL.md section 6 "
        "says where the full products go when you need them.")


def chapter_projections(b: Builder, manifest):
    b.h1("4  The projections")
    b.p("Every projection in the toolbox, with the code that drew its "
        "figure. The list comes from the toolbox's own projection "
        "register rather than from this document, so it cannot omit "
        "one.", "lead")
    b.p("The distortion column is the classification of section 3.3 "
        + cite("snyder1987", "snyder1989") + "; the class column is read "
        "from geo.crs itself. Where a projection cannot carry the whole "
        "world the example is drawn at a regional extent, for the reason "
        "given in section 3.5.")

    rows = [["Projection", "Class", "Distortion", "Note"]]
    for p in manifest["projections"]:
        rows.append([p["name"], p["class"], p["distortion"], p["note"]])
    b.table(rows, widths=[3.4 * cm, 3.2 * cm, 2.3 * cm, 6.1 * cm])

    for p in manifest["projections"]:
        b.story.append(PageBreak())
        b.h2("4.%d  %s" % (
            manifest["projections"].index(p) + 1, p["name"]))
        b.raw("<b>%s</b> &middot; %s &middot; %s"
              % (esc(p["class"]), esc(p["distortion"]),
                 "whole world" if p["whole"] else "capped domain"),
              "apisub")
        b.p(p["note"])
        fig = OUT / p["figure"].replace("/", "\\")
        if not fig.is_file():
            fig = OUT / p["figure"]
        if fig.is_file():
            b.figure(fig, "geo.crs(\"%s\") - drawn by the code below."
                     % p["name"], width=13.0 * cm)
        b.code(p["code"])


FRAME_EXAMPLES = (
    '% a plain frame with a 1.2 pt pen\n'
    'geo.map(G, crs, Frame = struct(Type = "plain", EdgeWidth = 1.2));\n'
    '\n'
    '% a fancy frame, a thinner band, alternating grey\n'
    'geo.map(G, crs, Frame = struct( ...\n'
    '    Thickness = "5pt", Colors = [0.2 0.2 0.2; 1 1 1]));\n'
    '\n'
    '% no frame at all\n'
    'geo.map(G, crs, Frame = false);')


def chapter_walkthrough(b: Builder, manifest):
    b.h1("5  Step by step: gridded data on Equal Earth")
    b.p("From a field on a longitude/latitude grid to a figure at the "
        "width a journal asked for, one decision at a time. Each step "
        "adds exactly one thing, and each figure is what the code beside "
        "it produced when this manual was built.", "lead")
    b.p("The field is synthetic - two anti-symmetric lobes and a zonal "
        "component - because a shape you can predict makes each step's "
        "effect visible. Substitute your own grid and nothing else "
        "changes.")

    for n, step in enumerate(manifest["steps"], 1):
        b.story.append(PageBreak())
        b.h2("5.%d  %s" % (n, step["title"]))
        b.p(step["why"])
        b.code(step["code"])
        fig = OUT / step["figure"].replace("/", "\\")
        if not fig.is_file():
            fig = OUT / step["figure"]
        if fig.is_file():
            b.figure(fig, "Step %d." % n, width=13.5 * cm)

    b.story.append(PageBreak())
    b.h2("5.7  What to change for your own data")
    b.table([
        ["If you want", "Change"],
        ["A different unit",
         'geo.grid(..., Units = "mm") and the colour bar label to match. '
         "The unit travels with the data."],
        ["A fixed colour range across several epochs",
         "Set the basemap's CLim, or draw the epochs with geo.panel, "
         "which shares one colour scale across map tiles by default."],
        ["Significance masking",
         "Stipple = struct(G = mask) on geo.map. The stipple spacing is "
         "given in points, so it is the same on screen and in print."],
        ["A regional map",
         "Subset the grid. The extent comes from the data, so there is no "
         "second place to state it."],
        ["A different equal-area projection",
         'geo.crs("mollweide"), "hammer", "sinusoidal", or '
         '"cylindricalequalarea" with the standard parallel you want '
         "true."],
        ["Vector output",
         'geo.export(H.Figure, "figure3.pdf", Width = 17). The width is '
         "in centimetres."],
    ], widths=[4.8 * cm, 10.2 * cm])

    b.h2("5.8  The frame, and how to make it plain")
    b.raw("The default frame is GMT's <i>fancy</i> type: a black and white "
        "band that alternates once per graticule interval, so the frame "
        "is also a scale. It is not the only choice, and on a panel of "
        "twelve tiles twelve scales are noise.")
    b.table([
        ["Option", "What it does"],
        ["Type",
         'One of "fancy" (the default), "plain" or "inside". A plain '
         "frame is the same boundary with the checkerboard left out and "
         "one neatline in its place; an inside frame puts the ticks "
         "within the map. The band's margin is reserved either way, so "
         "switching Type does not move the map."],
        ["EdgeWidth",
         "The outline pen, in points. Empty derives it: a tenth of the "
         "band width on a fancy frame, which is GMT's rule, so a "
         "hairline band gets a hairline edge; 1.5 pt on a plain one."],
        ["Thickness",
         "The band's width. A number is a fraction of the projected "
         'diagonal; a string carries its unit, so "0.8pt" is a width in '
         "points - the quantity that stays invariant when the figure is "
         "resized, and the one a journal asks for."],
        ["Ticks, TickLength",
         "Ticks are off on a fancy frame, whose alternation IS the tick, "
         "and on for a plain one, which marks nothing without them. The "
         "length is in points, positive outside the map."],
        ["Colors",
         "The two alternating colours, as a 2-by-3 matrix. The first row "
         "also fills the corners."],
    ], widths=[3.4 * cm, 11.6 * cm])
    b.code(FRAME_EXAMPLES)
    b.p("Two cases refuse rather than draw something misleading. A "
        "projection that clips the extent to a cap has a rim, not a "
        "graticule, at its edge, and a fancy band alternates once per "
        "graticule interval - so it raises rather than inventing "
        "intervals, and a plain frame draws the rim as a neatline. And "
        "an extent that crosses the projection's branch cut - a global "
        "field on an oblique Mercator, which wraps - has a boundary that "
        "runs off one edge of the map and back in at the other; a frame "
        "on it is a line across the middle of the map, so that raises "
        "too.")


def chapter_api(b: Builder, functions):
    b.h1("6  The complete API")
    b.p("Every public function, in the toolbox's own layer order. Each "
        "entry below is the function's help block, parsed by the "
        "documentation builder - the same parse that produces the HTML "
        "pages - so this chapter cannot describe a different function "
        "from the one MATLAB's help command shows you.", "lead")

    order, groups = [], {}
    for f in functions:
        g = plain(f["group"])
        if g not in groups:
            groups[g] = []
            order.append(g)
        groups[g].append(f)

    b.h2("6.1  The layers")
    b.p("The toolbox is layered, and the layer a function belongs to "
        "tells you what it is allowed to do. A front declares and "
        "orchestrates; an element draws one thing into an axes; the "
        "numeric layer touches no graphics at all. This is enforced by a "
        "static check, not by convention.")
    b.table([["Layer", "Functions"]] +
            [[g, ", ".join(f["name"] for f in groups[g])] for g in order],
            widths=[5.4 * cm, 9.6 * cm])

    for n, g in enumerate(order, 2):
        b.story.append(PageBreak())
        b.h2("6.%d  %s" % (n, g))
        for f in groups[g]:
            api_entry(b, f)


SECTION_ORDER = [
    ("SYNTAX", "Syntax"),
    ("DESCRIPTION", "Description"),
    ("INPUTS", "Inputs"),
    ("OPTIONS", "Options"),
    ("OUTPUTS", "Outputs"),
    ("ACCURACY", "Accuracy"),
    ("ERRORS", "Errors"),
    ("WARNINGS", "Warnings"),
    ("EXAMPLE", "Example"),
    ("LIMITATIONS", "Limitations"),
    ("Seealso", "See also"),
]


def api_entry(b: Builder, f: dict):
    b.story.append(Paragraph(esc(f["name"]), b.s["api"]))
    b.story.append(Paragraph(esc(f["summary"]), b.s["apisub"]))
    sections = f.get("sections", {})
    for key, title in SECTION_ORDER:
        if key not in sections or not sections[key].strip():
            continue
        b.story.append(Paragraph(title.upper(), b.s["sec"]))
        text = sections[key]
        if key in ("SYNTAX", "EXAMPLE"):
            b.code("\n".join(dedent(text.split("\n"))).strip("\n"))
        elif key == "Seealso":
            b.p(" ".join(l.strip() for l in text.split("\n") if l.strip()))
        else:
            section_prose(b, text)


def chapter_citing(b: Builder, manifest):
    b.h1("7  Citing geoMap")
    b.p("The repository carries a CITATION.cff, which GitHub and most "
        "reference managers read directly. Cite the version you used - "
        "the patch component is the number of verified test points, so it "
        "identifies the evidence and not just the code.", "lead")
    b.code("Weigelt, M. (2026). GeoMapper (geoMap v2): cartographic\n"
           "visualisation in base MATLAB for GRACE-like gravimetry.\n"
           "Version %s. https://github.com/astrobayer/geoMap"
           % manifest["version"])
    b.p("If a figure's projection matters to your argument - and for a "
        "mass field it does - cite the projection as well. Section 4 "
        "gives the primary reference for each.")
    b.h2("7.1  What to say in a caption")
    b.p("A caption that lets a reader check your figure names three "
        "things: the projection, whether it is equal-area, and the unit "
        "on the colour bar. For example: \"Equivalent water height (cm), "
        "Equal Earth projection (equal-area), 2003-2016 trend.\"")


def chapter_references(b: Builder):
    b.h1("8  References")
    for n, (_, text) in enumerate(REFERENCES, 1):
        b.raw("[%d]&nbsp;&nbsp;%s" % (n, esc(text)), "ref")


# --------------------------------------------------------------------
def source_date_epoch(date: str) -> str:
    """The version's date (geo.version, from Contents.m) as seconds since 1970, UTC."""
    for fmt in ("%d-%b-%Y", "%Y-%m-%d"):
        try:
            day = datetime.datetime.strptime(date, fmt)
        except ValueError:
            continue
        return str(int(day.replace(tzinfo=datetime.timezone.utc).timestamp()))
    raise SystemExit("build_manual.py: the manifest's date %r is not dd-Mmm-yyyy" % date)


def main() -> int:
    functions, manifest = read_inputs()
    # REPRODUCIBLE BYTES (5.0.2). reportlab takes the PDF's creation date and
    # its /ID from SOURCE_DATE_EPOCH; without it both are the clock, and two
    # builds of the same inputs differ. The version's date makes the same
    # inputs and the same reportlab (requirements.txt pins it) give the same
    # file. A caller's value wins.
    os.environ.setdefault("SOURCE_DATE_EPOCH", source_date_epoch(manifest["date"]))
    s = styles()
    b = Builder(s)

    toc = TableOfContents()
    cover(b, manifest)
    contents(b, toc)
    chapter_purpose(b, manifest, functions)
    chapter_install(b, manifest)
    chapter_theory(b, manifest)
    chapter_projections(b, manifest)
    chapter_walkthrough(b, manifest)
    chapter_api(b, functions)
    chapter_citing(b, manifest)
    chapter_references(b)

    PDF.parent.mkdir(parents=True, exist_ok=True)
    doc = Manual(PDF, manifest["version"])
    doc.multiBuild(b.story)
    size = PDF.stat().st_size
    print("build_manual.py: %s" % PDF)
    print("  version %s, %d functions, %d projections, %d steps, %.1f MB"
          % (manifest["version"], len(functions),
             len(manifest["projections"]), len(manifest["steps"]),
             size / 1e6))
    return 0


if __name__ == "__main__":
    sys.exit(main())
