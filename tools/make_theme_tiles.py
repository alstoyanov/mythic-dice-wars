"""Makes each realm's tile picture, assets/themes/<pantheon>/tile.jpg: its wide background cut down to 640 px.

    python tools/make_theme_tiles.py

The pantheon tiles of New War show a realm's painting small; this copy is all they need. It also lets the
Android build leave out the wide backgrounds (2560 px, export_presets.cfg): a phone is held upright, so its
menus show the tall ones. Run it again after changing a background.jpg. Needs Pillow.
"""
import pathlib

from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parent.parent
WIDTH = 640


def main() -> None:
    for src in sorted((ROOT / "assets" / "themes").glob("*/background.jpg")):
        dest = src.with_name("tile.jpg")
        with Image.open(src) as im:
            im = im.convert("RGB")
            im = im.resize((WIDTH, round(im.height * WIDTH / im.width)), Image.LANCZOS)
            im.save(dest, "JPEG", quality=88, optimize=True)
        print(f"{dest.relative_to(ROOT)}  {dest.stat().st_size // 1024} KB")


if __name__ == "__main__":
    main()
