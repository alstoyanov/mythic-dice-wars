"""Makes the small Chinese and Japanese fonts the game ships with:  python tools/make_cjk_fonts.py [SC.ttf JP.ttf]

SC.ttf and JP.ttf are Noto Serif SC and Noto Serif JP (SIL Open Font License), e.g. NotoSerifSC[wght].ttf
and NotoSerifJP[wght].ttf from https://github.com/google/fonts (ofl/notoserifsc, ofl/notoserifjp).
The full fonts are 25 and 13 MB; the game only needs the characters its Chinese and Japanese texts use,
so each is cut down to those (plus the language names on the Settings screen). Run it again after
changing the tables in session/l10n/, or new characters show up as empty boxes on systems without
CJK fonts of their own (and in a browser). Without SC.ttf and JP.ttf the two fonts are downloaded once
into tools/.cache/. Needs fontTools:  pip install fonttools"""
import glob
import json
import os
import re
import sys

from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
TABLES = os.path.join(ROOT, "session", "l10n", "locale_*.gd")
OUT = os.path.join(ROOT, "assets", "fonts")
COLUMN = {"zh": 7, "ja": 8}  # columns of the tables (see Localization.TRANSLATED)
ALWAYS = "中文日本語"  # the language names on the Settings screen, shown whatever the language
TOKEN = re.compile(r'"(?:[^"\\]|\\.)*"|[\[\]]')  # a string literal, or a bracket outside of strings


def texts(column: int) -> str:
    """All translations in one column of the tables (each entry: "key": ["text", "text", ...])."""
    out = []
    for path in sorted(glob.glob(TABLES)):
        src = open(path, encoding="utf-8").read()
        entry = None  # the strings of the list being read
        for tok in TOKEN.findall(src[src.index("const DATA := {"):]):
            if tok == "[":
                entry = []
            elif tok == "]":
                if entry is not None and len(entry) > column:
                    out.append(entry[column])
                entry = None
            elif entry is not None:
                entry.append(json.loads(tok))
    return "".join(out)


def make(source: str, lang: str, name: str) -> None:
    chars = {c for c in texts(COLUMN[lang]) + ALWAYS if ord(c) >= 0x2E80}  # CJK and full-width forms only
    font = TTFont(source)
    if "fvar" in font:
        font = instancer.instantiateVariableFont(font, {"wght": 400})
    options = subset.Options()
    options.hinting = False
    options.name_IDs = ["*"]
    options.notdef_outline = True
    sub = subset.Subsetter(options)
    sub.populate(unicodes=[ord(c) for c in chars])
    sub.subset(font)
    path = os.path.join(OUT, name)
    font.save(path)
    print("%s: %d characters, %d KB" % (name, len(chars), os.path.getsize(path) // 1024))


SOURCES = {
    "zh": "https://github.com/google/fonts/raw/main/ofl/notoserifsc/NotoSerifSC%5Bwght%5D.ttf",
    "ja": "https://github.com/google/fonts/raw/main/ofl/notoserifjp/NotoSerifJP%5Bwght%5D.ttf",
}


def cached(lang: str) -> str:
    """The full font for `lang`, downloaded into tools/.cache/ the first time."""
    import urllib.request
    cache = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".cache")
    os.makedirs(cache, exist_ok=True)
    path = os.path.join(cache, f"NotoSerif-{lang}.ttf")
    if not os.path.exists(path):
        print("downloading", SOURCES[lang])
        urllib.request.urlretrieve(SOURCES[lang], path)
    return path


if __name__ == "__main__":
    if len(sys.argv) not in (1, 3):
        sys.exit(__doc__)
    sc, jp = sys.argv[1:3] if len(sys.argv) == 3 else (cached("zh"), cached("ja"))
    make(sc, "zh", "NotoSerifSC-Subset.ttf")
    make(jp, "ja", "NotoSerifJP-Subset.ttf")
