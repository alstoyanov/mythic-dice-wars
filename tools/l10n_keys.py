"""The texts to translate, and what the translation tables (session/l10n/) still lack.

The keys are the English texts: those of the catalogs (written by tools/l10n_dump.gd, run here with Godot)
and those of the code: every literal passed to tr(), Localization.t(), TranslationServer.translate() or a
`t.call()`, and in presentation/ every literal that reads like a text on the screen (the helpers there,
Ui.title, WarSetup.add_tile, IconButton.new..., translate what they are given). IGNORE lists the
literals of presentation/ that look like text but are not shown.

    python tools/l10n_keys.py                    # what is missing, by table, and the tables' unused keys
    python tools/l10n_keys.py --missing=out.json # also the missing keys as JSON: {"ui": [...], ...}

Needs GODOT (the console build) in the environment or the default path below.
"""
import json
import os
import re
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GODOT = os.environ.get("GODOT", "C:/Users/Alexander/Documents/Godot/ide/Godot_v4.7.2-stable_win64_console.exe")
TABLES = {"ui": "session/l10n/locale_ui.gd", "gods": "session/l10n/locale_gods.gd", "lore": "session/l10n/locale_lore.gd",
          "campaigns": "session/l10n/locale_campaigns.gd"}
CODE_DIRS = ["core", "presentation", "session", "ai"]
SKIP_FILES = {"god_catalog.gd", "god_lore.gd", "campaign_story.gd", "locale_ui.gd", "locale_gods.gd", "locale_lore.gd", "locale_campaigns.gd",
              "localization.gd"}

STRING = re.compile(r'"((?:[^"\\\n]|\\.)*)"')
CALL = re.compile(r'(?:\btr|Localization\.t|TranslationServer\.translate|\bt\.call)\(\s*"((?:[^"\\\n]|\\.)*)"')
# Lines whose literals are not shown (theme names, signals, meta keys, sounds, paths...).
NOT_SHOWN = re.compile(r'add_theme_|_meta\(|theme_type_variation|Sound\.play|is_action|push_error|push_warning|'
                       r'print\(|tween_property|Input\.|set_value|get_value|class_name')
IGNORE = {
    "VS", "Mythic Dice Wars", "Mythic Dice Wars (%s)", "Escape", "Mytholore", "Alexander Stoyanov", "Master",
    "Label", "zzz %d", "cannot be crossed", "Georgia", "Palatino Linotype", "Book Antiqua", "Cambria", "Times New Roman",
    "Button", "OptionButton", "IconButton", "IconButtonPrimary", "CheckButton", "CheckBox", "LineEdit", "HSlider",
    "FlagButton", "PopupMenu", "PanelContainer", "TopBar", "TitleLabel", "RichTextLabel", "Android", "Linux", "FreeBSD",
    "NetBSD", "OpenBSD", "BSD", "GenericDevice",
}


def unescape(s):
    return s.encode("utf-8").decode("unicode_escape").encode("latin-1").decode("utf-8") if "\\" in s else s


def looks_shown(s):
    if not re.search(r"[A-Za-z]", re.sub(r"%[-+0-9.]*[sdf]", "", s)) or s in IGNORE:
        return False
    if re.fullmatch(r"[a-z0-9_\-:./%]+", s):  # ids, keys, paths, property names
        return False
    if re.fullmatch(r"[A-Z][A-Za-z0-9]+", s) and s.isupper():
        return False
    return " " in s or s[0].isupper()


def code_keys():
    keys = {}
    for d in CODE_DIRS:
        for base, _dirs, files in os.walk(os.path.join(ROOT, d)):
            for name in files:
                if not name.endswith(".gd") or name in SKIP_FILES:
                    continue
                path = os.path.join(base, name)
                rel = os.path.relpath(path, ROOT).replace("\\", "/")
                for n, line in enumerate(open(path, encoding="utf-8"), 1):
                    code = line.split("##")[0] if line.lstrip().startswith("#") else line
                    if code.lstrip().startswith("#"):
                        continue
                    found = [m.group(1) for m in CALL.finditer(code)]
                    if rel.startswith("presentation/") and not NOT_SHOWN.search(code):
                        hash_at = _comment_start(code)
                        for m in STRING.finditer(code):
                            if hash_at >= 0 and m.start() > hash_at:
                                break
                            if looks_shown(unescape(m.group(1))) and not code[m.end():].lstrip().startswith(":"):
                                found.append(m.group(1))
                    for s in found:
                        s = unescape(s)
                        if s != "" and s not in IGNORE and re.search(r"[A-Za-z]", re.sub(r"%[-+0-9.]*[sdf]", "", s)):
                            keys.setdefault(s, "%s:%d" % (rel, n))
    return keys


def _comment_start(line):
    inside = False
    i = 0
    while i < len(line):
        c = line[i]
        if c == "\\" and inside:
            i += 2
            continue
        if c == '"':
            inside = not inside
        elif c == "#" and not inside:
            return i
        i += 1
    return -1


def catalog_keys():
    out = os.path.join(tempfile.gettempdir(), "mdw_l10n_dump.json")
    subprocess.run([GODOT, "--headless", "--path", ROOT, "--script", "res://tools/l10n_dump.gd", "--", "--out=" + out],
                   check=True, capture_output=True)
    return json.load(open(out, encoding="utf-8"))


def table_keys(rel):
    keys = []
    for line in open(os.path.join(ROOT, rel), encoding="utf-8"):
        m = re.match(r'\t"((?:[^"\\]|\\.)*)": \[', line)
        if m:
            keys.append(unescape(m.group(1)))
    return keys


def main():
    catalog = catalog_keys()
    code = code_keys()
    wanted = {t: list(catalog[t]) for t in ("gods", "lore", "ui", "campaigns")}
    placed = set().union(*wanted.values())
    for k in code:
        if k not in placed:
            wanted["ui"].append(k)
            placed.add(k)
    have = {t: table_keys(p) for t, p in TABLES.items()}
    every = set().union(*have.values())
    missing = {t: [k for k in wanted[t] if k not in every] for t in wanted}
    for t in wanted:
        print("%s: %d keys, %d missing" % (t, len(wanted[t]), len(missing[t])))
        for k in missing[t]:
            print("   %r  (%s)" % (k[:90], code.get(k, "catalog")))
    unused = [k for t in have for k in have[t] if k not in placed]
    if unused:
        print("unused keys in the tables:")
        for k in unused:
            print("   %r" % k[:90])
    for arg in sys.argv[1:]:
        if arg.startswith("--missing="):
            json.dump(missing, open(arg[10:], "w", encoding="utf-8"), ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main()
