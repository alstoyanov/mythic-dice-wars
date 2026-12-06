"""Cuts the generated art (docs/art_prompts) into game assets. Called by prepare_assets.py ("generated").

The generator names files at random: rename them when sorting them into the source folders (for example
dice_towers/norse/tower.jpg), and GENERATED below says which source file becomes which asset. When new
pictures arrive: add their lines (source path under Godot/assets/images/dice-wars -> target under assets/,
and how to cut it), then run  python tools/prepare_assets.py generated
A new pantheon's dice tower needs only its folder in TOWER_FOLDERS (and, if its pieces fit differently,
a line in TOWER_LAYOUT; if its tray is seen straight on, its front can be cut from the tray: FRONT_FROM_TRAY).

Kinds of cutting:
  cutout                   an object on white: the white around it removed (strictly, so white marble
                           stays), only the largest piece kept (stray bits dropped)
  cutout:<white>           the same, but everything at least this light counts as background (an object
                           with no white in it, on a white ground with a soft grey shadow: the shadow goes)
  icon                     like cutout, then centred on a square
  fx:<frames to skip>      a row of 8 animation frames on white (smoke, debris): white turned into
                           transparency, frames sliced, the listed frames left out, saved as one strip
                           of square frames
  glow:<frames to skip>    the same for light painted on white (lightning, sparks, a dome of light): the
                           colour is kept and strengthened, as the white core cannot be told from the
                           background (better: generate glows on black, see docs/art_prompts/05_effects.md)
  cut:<frames to skip>     the same for a solid object in each frame (a white flag): cut out frame by frame
  light:<frames to skip>   light painted on BLACK (the way glows should be generated): black turned into
                           transparency, so the light keeps its full brightness
  front:<share>            a tray's front wall cut from the tray itself (cutout, then everything above
                           <share> of its height made transparent, the size kept): it fits the tray exactly
  picture:<longest side>   a whole painting (key art): scaled down and saved as it is (JPEG for .jpg)
  pieces:<n>               n objects side by side on white (obstacle pieces): each cut out on its own, left
                           to right, saved as 1.png ... n.png next to the target (at most 256 pixels high)
  pieces:<n>:mist          the same, with the pale grey (mist, smoke) made see-through
  pieces:<n>:from=<k>:h=<px>:keep=<m>
                           options (any order, with or without mist): number the files from k (k.png ...
                           k+n-1.png, so two pictures can fill one folder); at most <px> high, not 256;
                           save only the first m pieces (the rest of the sheet is no longer used)
  slices:<n>               n icons in a row cut into n equal columns, every part of each kept (an icon made of
                           separate shapes, like the choir of Temple Choirs)
  appicon:<x0,y0,x1,y1,r>:<side>
                           the app icon: the generator paints the rounded square on a background, so the
                           square (box x0..x1, y0..y1 in the source, corner radius r) is cut out, its
                           corners made transparent, and saved at side × side pixels (a .ico file: at
                           16-256 pixels in one file, for Windows)
  adaptive:<x0,y0,x1,y1,r>:<side>
                           the background layer of Android's adaptive icon: launchers show only the middle
                           two thirds of it, cut to a circle or another shape, so the inside of the rounded
                           square (clear of its corners) is set in the middle of a larger layer of its own
                           background colour, with a soft edge, so the whole picture stays in view
  empty:<side>             a transparent square (the adaptive icon's foreground: the picture is all background)
Needs Pillow, numpy and scipy.
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

G = "Gemini_Generated_Image_"

# The dice towers: source folder (Godot/assets/images/dice-wars/dice_towers/<folder>) -> pantheon id.
# Each folder holds tower.jpg, tray.jpg and tray_front.jpg (not needed where FRONT_FROM_TRAY cuts the front).
TOWER_FOLDERS = {"greece": "greek", "norse": "norse", "egypt": "egyptian", "china": "chinese", "maya": "mayan",
                 "mesopotamia": "mesopotamian", "yoruba": "yoruba", "india": "indian", "polynesian": "polynesian"}

# How each tower's pieces fit together in the battle screen, written to towers/<pantheon>/layout.json
# (missing keys: the defaults in Looks.tower). front: draw tray_front over the dice (off when it does not
# match the tray's shape, e.g. a ledge the tray lacks); floor: where the dice row sits, as a share
# of the tray's height; reach: how far the row spreads from the middle, as a share of the tray's width;
# tray_width: the tray's size against the standard (taller trays drawn a little smaller).
TOWER_LAYOUT = {
    "norse": {"floor": 0.5, "reach": 0.27},
    "mayan": {"floor": 0.48, "reach": 0.26},
    "chinese": {"tray_width": 0.92, "floor": 0.4, "reach": 0.31},
    "yoruba": {"tray_width": 0.92, "floor": 0.4, "reach": 0.31},
    "egyptian": {"floor": 0.43, "reach": 0.31},
    "mesopotamian": {"front": False, "floor": 0.36, "reach": 0.31},
    "indian": {"tray_width": 0.9, "floor": 0.47, "reach": 0.29},
    "polynesian": {"floor": 0.36, "reach": 0.27},
}

# Pieces with no white of their own, painted with a soft grey shadow on the white: a lower threshold for the
# background (see "cutout:<white>"), so the shadow is cut away with it.
CUTOUT_WHITE = {"indian": 175}

# Trays seen straight on whose front wall is cut from the tray picture instead of a separate tray_front.jpg
# (pantheon -> where the front rim begins, as a share of the cut-out tray's height).
FRONT_FROM_TRAY = {"norse": 0.62, "mayan": 0.59}

# The obstacle styles of the campaigns' maps (docs/art_prompts/09_obstacles.md): obstacles/<style>.jpg, four
# pieces in a row, cut into assets/obstacles/<style>/1.png ... 4.png. Only the raised kinds have pieces.
OBSTACLE_STYLES = ["mountains_snow", "mountains_rock", "mountains_karst", "mountains_granite", "mountains_volcanic",
                   "forest_pine", "forest_broadleaf", "forest_jungle", "forest_bamboo"]
MISTY_STYLES = ["mountains_karst", "mountains_volcanic"]  # mist around the pillars, smoke over the craters
# The campaigns (docs/art_prompts/10_campaigns.md): campaigns/<id>/map.jpg and scene.jpg.
CAMPAIGNS = ["long_winter", "two_lands", "between_rivers", "ganga", "middle_kingdom", "jaguar_jungle", "crossroads",
             "great_ocean"]
# Pictures that may not exist yet: made when they do, skipped quietly when not.
OPTIONAL = {
    **{f"obstacles/{st}.jpg": (f"obstacles/{st}/1.png", "pieces:4" + (":mist" if st in MISTY_STYLES else ""))
       for st in OBSTACLE_STYLES},
    **{f"campaigns/{c}/{part}.jpg": (f"campaigns/{c}/{part}.jpg", "picture:1600") for c in CAMPAIGNS
       for part in ("map", "scene")},
    # 17: the main menu's icons (docs/art_prompts/17_main_menu.md)
    **{f"main_menu/{n}.jpg": (f"ui/menu/{n}.png", "icon") for n in ("new_war", "quick_war", "online_war", "campaign")},
}

# The mythic mechanics' art (docs/art_prompts/11-15), sorted into one folder per prompt file under the source root.
MYTHIC = {
    # 11: a row of five per realm (temple, forge, sanctuary, gate, oracle): only the Temple is kept. The one
    # Oracle emblem, assets/sites/oracle.png, was cut once from the Indian sheet and is kept in git.
    f"holy_sites/{G}63v8yt63v8yt63v8.jpg": ("sites/mayan/1.png", "pieces:5:keep=1"),
    f"holy_sites/{G}6odeio6odeio6ode.jpg": ("sites/mesopotamian/1.png", "pieces:5:keep=1"),
    f"holy_sites/{G}8fraqr8fraqr8fra.jpg": ("sites/yoruba/1.png", "pieces:5:keep=1"),
    f"holy_sites/{G}c6f4qqc6f4qqc6f4.jpg": ("sites/egyptian/1.png", "pieces:5:keep=1"),
    f"holy_sites/{G}iztljtiztljtiztl.jpg": ("sites/chinese/1.png", "pieces:5:keep=1"),
    f"holy_sites/{G}pl3kpipl3kpipl3k.jpg": ("sites/norse/1.png", "pieces:5:keep=1"),
    f"holy_sites/{G}u3dgxu3dgxu3dgxu.jpg": ("sites/polynesian/1.png", "pieces:5:keep=1"),
    f"holy_sites/{G}uh2wbruh2wbruh2w.jpg": ("sites/greek/1.png", "pieces:5:keep=1"),
    f"holy_sites/{G}vih2ovvih2ovvih2.jpg": ("sites/indian/1.png", "pieces:5:keep=1"),
    # 12: hero portraits
    f"heroes/{G}1w9bd91w9bd91w9b.jpg": ("heroes/mesopotamian.jpg", "picture:768"),
    f"heroes/{G}7mkztk7mkztk7mkz.jpg": ("heroes/polynesian.jpg", "picture:768"),
    f"heroes/{G}bydzb7bydzb7bydz.jpg": ("heroes/yoruba.jpg", "picture:768"),
    f"heroes/{G}gb79mvgb79mvgb79.jpg": ("heroes/indian.jpg", "picture:768"),
    f"heroes/{G}kuhgv7kuhgv7kuhg.jpg": ("heroes/greek.jpg", "picture:768"),
    f"heroes/{G}ma2smzma2smzma2s.jpg": ("heroes/chinese.jpg", "picture:768"),
    f"heroes/{G}pcqqbcpcqqbcpcqq.jpg": ("heroes/egyptian.jpg", "picture:768"),
    f"heroes/{G}rga4y1rga4y1rga4.jpg": ("heroes/norse.jpg", "picture:768"),
    f"heroes/{G}u8ie7mu8ie7mu8ie.jpg": ("heroes/mayan.jpg", "picture:768"),
    # 13: the wonders (taken out of the game, docs/MECHANICS.md §10): their pictures are no longer made
    # 14: a row of six per realm (four ages, the flood, the end); the omens
    f"ages_omens/{G}3fuvfa3fuvfa3fuv.jpg": ("ages/greek/1.png", "pieces:6"),
    f"ages_omens/{G}4e4jri4e4jri4e4j.jpg": ("ages/indian/1.png", "pieces:6"),
    f"ages_omens/{G}lvs4q7lvs4q7lvs4.jpg": ("ages/mayan/1.png", "pieces:6"),
    f"ages_omens/{G}m7c5nhm7c5nhm7c5.jpg": ("ages/egyptian/1.png", "pieces:6"),
    f"ages_omens/{G}o85afho85afho85a.jpg": ("ages/mesopotamian/1.png", "pieces:6"),
    f"ages_omens/{G}pl0pzfpl0pzfpl0p.jpg": ("ages/polynesian/1.png", "pieces:6"),
    f"ages_omens/{G}q2bkabq2bkabq2bk.jpg": ("ages/chinese/1.png", "pieces:6"),
    f"ages_omens/{G}rjep7lrjep7lrjep.jpg": ("ages/yoruba/1.png", "pieces:6"),
    f"ages_omens/{G}xbzkg6xbzkg6xbzk.jpg": ("ages/norse/1.png", "pieces:6"),
    f"ages_omens/{G}3q9sw3q9sw3q9sw3.jpg": ("omens/comet.png", "icon"),
    f"ages_omens/{G}4fkwps4fkwps4fkw.jpg": ("omens/blood_moon.png", "icon"),
    f"ages_omens/{G}6ft9166ft9166ft9.jpg": ("omens/still_earth.png", "icon"),
    f"ages_omens/{G}7umqxt7umqxt7umq.jpg": ("omens/bountiful_year.png", "icon"),
    f"ages_omens/{G}cdbeh4cdbeh4cdbe.jpg": ("omens/clear.png", "icon"),
    f"ages_omens/{G}kc5pldkc5pldkc5p.jpg": ("omens/favourable_winds.png", "icon"),
    f"ages_omens/{G}m27z8im27z8im27z.jpg": ("omens/lean_year.png", "icon"),
    f"ages_omens/{G}xk2genxk2genxk2g.jpg": ("omens/harvest_moon.png", "icon"),
    f"ages_omens/{G}z2gwd3z2gwd3z2gw.jpg": ("omens/eclipse.png", "icon"),
    # 15: a bronze and a fury die per pantheon; a row of four rites per branch
    f"forged_dice_rites/{G}3tqai3tqai3tqai3.jpg": ("forge/mesopotamian/1.png", "pieces:2"),
    f"forged_dice_rites/{G}5srcps5srcps5src.jpg": ("forge/chinese/1.png", "pieces:2"),
    f"forged_dice_rites/{G}a3hktba3hktba3hk.jpg": ("forge/norse/1.png", "pieces:2"),
    f"forged_dice_rites/{G}anaoimanaoimanao.jpg": ("forge/polynesian/1.png", "pieces:2"),
    f"forged_dice_rites/{G}bnarw2bnarw2bnar.jpg": ("forge/mayan/1.png", "pieces:2"),
    f"forged_dice_rites/{G}cmsnpucmsnpucmsn.jpg": ("forge/greek/1.png", "pieces:2"),
    f"forged_dice_rites/{G}iydmgdiydmgdiydm.jpg": ("forge/egyptian/1.png", "pieces:2"),
    f"forged_dice_rites/{G}m666ogm666ogm666.jpg": ("forge/indian/1.png", "pieces:2"),
    f"forged_dice_rites/{G}sysocvsysocvsyso.jpg": ("forge/yoruba/1.png", "pieces:2"),
    f"forged_dice_rites/{G}fox1c0fox1c0fox1.jpg": ("rites/hearth/1.png", "pieces:4"),
    f"forged_dice_rites/{G}gmn7fygmn7fygmn7.jpg": ("rites/mysteries/1.png", "slices:4"),
    f"forged_dice_rites/{G}ikcldoikcldoikcl.jpg": ("rites/war/1.png", "pieces:4"),
    # 16: the buildings on the map, a row of three per realm (the Temple, an Oracle, a wonder): only the Temple is
    # kept. The one Oracle, assets/buildings/oracle.png, was cut once from the Greek sheet and is kept in git.
    f"buildings/{G}9fke3s9fke3s9fke.jpg": ("buildings/yoruba/1.png", "pieces:3:h=512:keep=1"),
    f"buildings/{G}ade7jaade7jaade7.jpg": ("buildings/indian/1.png", "pieces:3:h=512:keep=1"),
    f"buildings/{G}j5xlqij5xlqij5xl.jpg": ("buildings/norse/1.png", "pieces:3:h=512:keep=1"),
    f"buildings/{G}ln4d04ln4d04ln4d.jpg": ("buildings/mayan/1.png", "pieces:3:h=512:keep=1"),
    f"buildings/{G}ocrgovocrgovocrg.jpg": ("buildings/polynesian/1.png", "pieces:3:h=512:keep=1"),
    f"buildings/{G}oripoooripooorip.jpg": ("buildings/greek/1.png", "pieces:3:h=512:keep=1"),
    f"buildings/{G}x8sghhx8sghhx8sg.jpg": ("buildings/egyptian/1.png", "pieces:3:h=512:keep=1"),
    f"buildings/{G}xih0tfxih0tfxih0.jpg": ("buildings/mesopotamian/1.png", "pieces:3:h=512:keep=1"),
    f"buildings/{G}xlfxxmxlfxxmxlfx.jpg": ("buildings/chinese/1.png", "pieces:3:h=512:keep=1"),
}
# source (relative to Godot/assets/images/dice-wars) -> (target relative to assets/, kind)
GENERATED = {
    # Dice towers, one per pantheon
    **{f"dice_towers/{folder}/{part}.jpg": (f"towers/{pantheon}/{part}.png",
                                               f"cutout:{CUTOUT_WHITE[pantheon]}" if pantheon in CUTOUT_WHITE else "cutout")
       for folder, pantheon in TOWER_FOLDERS.items() for part in ("tower", "tray", "tray_front")
       if not (part == "tray_front" and pantheon in FRONT_FROM_TRAY)},
    **{f"dice_towers/{folder}/tray.jpg#front": (f"towers/{pantheon}/tray_front.png", f"front:{FRONT_FROM_TRAY[pantheon]}")
       for folder, pantheon in TOWER_FOLDERS.items() if pantheon in FRONT_FROM_TRAY},
    # Key art (splash screen, store pages) and the app icon
    "key/key_art.jpg": ("branding/key_art.jpg", "picture:1920"),
    "key/key_art_portrait.jpg": ("branding/key_art_portrait.jpg", "picture:1920"),
    "key/icon.jpg": ("branding/icon.png", "appicon:181,183,1867,1869,360:512"),
    "key/icon.jpg#small": ("../icon.png", "appicon:181,183,1867,1869,360:256"),  # the project / window icon
    "key/icon.jpg#ico": ("branding/icon.ico", "appicon:181,183,1867,1869,360:256"),  # the Windows .exe icon
    "key/icon.jpg#android": ("branding/android_main_192.png", "appicon:181,183,1867,1869,360:192"),
    "key/icon.jpg#adaptive": ("branding/android_bg_432.png", "adaptive:181,183,1867,1869,360:432"),
    "key/icon.jpg#empty": ("branding/android_fg_432.png", "empty:432"),
    # HUD icons (shared)
    f"hud_icons/{G}a2z6uda2z6uda2z6.jpg": ("ui/icons/reinforce.png", "icon"),
    f"hud_icons/{G}d0adu2d0adu2d0ad.jpg": ("ui/icons/defence.png", "icon"),
    f"hud_icons/{G}i5glz3i5glz3i5gl.jpg": ("ui/icons/reserve.png", "icon"),
    f"hud_icons/{G}k5g6jvk5g6jvk5g6.jpg": ("ui/icons/favour.png", "icon"),
    f"hud_icons/{G}os0k6jos0k6jos0k.jpg": ("ui/icons/bless.png", "icon"),
    f"hud_icons/{G}pnqbjxpnqbjxpnqb.jpg": ("ui/icons/crown.png", "icon"),
    f"hud_icons/{G}pqxh00pqxh00pqxh.jpg": ("ui/icons/asleep.png", "icon"),
    f"hud_icons/{G}qjwnnnqjwnnnqjwn.jpg": ("ui/icons/attack.png", "icon"),
    f"hud_icons/{G}r6vjr3r6vjr3r6vj.jpg": ("ui/icons/ward.png", "icon"),
    f"hud_icons/{G}ruafexruafexruaf.jpg": ("ui/icons/end_turn.png", "icon"),
    f"hud_icons/{G}vgqjvgvgqjvgvgqj.jpg": ("ui/icons/smite.png", "icon"),
    f"hud_icons/{G}wbntrfwbntrfwbnt.jpg": ("ui/icons/awaken.png", "icon"),
    # Effects (shared)
    f"effects/{G}4yw2cu4yw2cu4yw2.jpg": ("vfx/ward_dome.png", "glow:"),
    f"effects/{G}5qmyk15qmyk15qmy.jpg": ("vfx/dust.png", "fx:"),
    # effects/...6p3pvf (the white flag) is not used: white on white cannot be cut out; the game draws its pennants
    f"effects/{G}ar6w3var6w3var6w.jpg": ("vfx/lightning.png", "glow:0,1,2"),  # frames 2-3 are broken (grey boxes), frame 1 catches their edge
    f"effects/{G}mn05l6mn05l6mn05.jpg": ("vfx/motes.png", "glow:"),
    f"effects/{G}sx5l2qsx5l2qsx5l.jpg": ("vfx/crumble.png", "fx:"),
}

SIZES = {"cutout": 512, "icon": 128, "fx": 192}


def _rgb(img: Image.Image) -> np.ndarray:
    return np.asarray(img.convert("RGB")).astype(np.int16)


def _shape_mask(a: np.ndarray, white: int = 244) -> np.ndarray:
    return a.min(axis=2) < white


def _cutout(img: Image.Image, white: int = 246, no_white: bool = False, keep_all: bool = False) -> Image.Image:
    """Removes the white around an object: only near-white pixels connected to the picture's edge go, so
    white marble inside the object stays. The 2-pixel rim is softened (white turned into transparency),
    and only the largest piece is kept (every piece with keep_all)."""
    a = _rgb(img)
    light = a.min(axis=2) >= white
    labels, _n = ndimage.label(light)
    edge = np.unique(np.concatenate([labels[0], labels[-1], labels[:, 0], labels[:, -1]]))
    bg = np.isin(labels, edge[edge > 0])
    obj = ~bg
    lab, n = ndimage.label(obj)
    if n > 1 and not keep_all:
        sizes = ndimage.sum(obj, lab, range(1, n + 1))
        obj = lab == (int(np.argmax(sizes)) + 1)
        obj = ndimage.binary_fill_holes(obj)
    # Holes: the background seen through an opening (a tower's window) is enclosed, so it survived the
    # step above. It is told apart from white marble by being large, flat and almost pure white.
    holes = np.zeros(light.shape, dtype=bool)
    inner, n_inner = ndimage.label(light & obj)
    if n_inner:
        sizes = ndimage.sum(np.ones(light.shape), inner, range(1, n_inner + 1))
        for i in np.nonzero(sizes >= 120)[0] + 1:
            px = a[inner == i]
            if px.mean() >= 248 and px.std(axis=0).max() < 6:
                holes |= inner == i
    obj &= ~holes
    if no_white:  # an object with no white of its own: white seen through small gaps goes too
        obj &= ~(a.min(axis=2) >= 240)
    alpha = obj.astype(np.float32)
    # The outermost pixels of the object: alpha from how far they are from white (soft edges). Along the
    # outline a little is always kept (the object's edge must not fray); around a hole the near-white edge
    # fades out completely, or it would draw a light frame round the opening.
    rim = obj & ~ndimage.binary_erosion(obj, iterations=2)
    hole_rim = rim & ndimage.binary_dilation(holes, iterations=3)
    lightness = a.min(axis=2).astype(np.float32)
    soft = np.clip((255.0 - lightness) / (255.0 - 200.0), 0.0, 1.0)
    alpha = np.where(rim, np.clip(soft * 1.4, 0.3, 1.0), alpha)
    alpha = np.where(hole_rim, np.clip(soft * 1.4, 0.0, 1.0), alpha)
    rgba = np.dstack([a.astype(np.uint8), (alpha * 255).astype(np.uint8)])
    out = Image.fromarray(rgba, "RGBA")
    return out.crop(out.getbbox())


def _cutout_bbox(img: Image.Image) -> tuple[int, int, int, int]:
    """Where _cutout's crop lies in the original picture (to keep a frame's object in place)."""
    a = _rgb(img)
    ys, xs = np.nonzero(a.min(axis=2) < 236)
    return int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())


def _mist(img: Image.Image) -> Image.Image:
    """Makes the pale grey of a cut-out piece (mist, smoke) partly see-through, the palest the most."""
    a = np.asarray(img.convert("RGBA")).astype(np.float32)
    rgb = a[..., :3]
    pale = np.clip((rgb.min(axis=2) - 185.0) / 45.0, 0.0, 1.0)
    grey = np.clip((32.0 - (rgb.max(axis=2) - rgb.min(axis=2))) / 16.0, 0.0, 1.0)
    a[..., 3] *= 1.0 - 0.6 * pale * grey
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def _white_to_alpha(img: Image.Image, glow: bool = False) -> Image.Image:
    """Turns white into transparency (smoke painted on white). `glow`: light painted on white; its colour
    is kept, lifted towards white, and made more opaque, so it still shines on a dark map."""
    a = np.asarray(img.convert("RGB")).astype(np.float32) / 255.0
    alpha = (1.0 - a).max(axis=2)
    alpha = np.clip((alpha - 0.08) / 0.92, 0.0, 1.0)  # JPEG noise and the faint frame borders in the white
    safe = np.maximum(alpha, 1e-4)[..., None]
    rgb = np.clip((a - (1.0 - safe)) / safe, 0.0, 1.0)
    if glow:
        rgb = rgb * 0.45 + 0.55
        alpha = np.clip(alpha * 2.6, 0.0, 1.0)
    return Image.fromarray(np.dstack([(rgb * 255).astype(np.uint8), (alpha * 255).astype(np.uint8)]), "RGBA")


def _black_to_alpha(img: Image.Image) -> Image.Image:
    """Turns black into transparency (light painted on black): alpha from the brightest channel."""
    a = np.asarray(img.convert("RGB")).astype(np.float32) / 255.0
    alpha = np.clip((a.max(axis=2) - 0.06) / 0.94, 0.0, 1.0)
    rgb = np.clip(a / np.maximum(a.max(axis=2, keepdims=True), 1e-4), 0.0, 1.0)
    return Image.fromarray(np.dstack([(rgb * 255).astype(np.uint8), (alpha * 255).astype(np.uint8)]), "RGBA")


def _clear_edges(frame: Image.Image, band: float = 0.05) -> Image.Image:
    """Fades out a frame's outer edge, where the generator's faint cell borders lie."""
    a = np.asarray(frame).copy()
    h, w = a.shape[:2]
    ramp_y = np.clip(np.minimum(np.arange(h), h - 1 - np.arange(h)) / (h * band), 0.0, 1.0)
    ramp_x = np.clip(np.minimum(np.arange(w), w - 1 - np.arange(w)) / (w * band), 0.0, 1.0)
    a[..., 3] = (a[..., 3] * np.minimum.outer(ramp_y, ramp_x)).astype(np.uint8)
    return Image.fromarray(a, "RGBA")


def _fit(img: Image.Image, longest: int) -> Image.Image:
    w, h = img.size
    k = longest / max(w, h)
    return img.resize((max(1, round(w * k)), max(1, round(h * k))), Image.LANCZOS)


def process(src: Path, dst: Path, kind: str) -> None:
    img = Image.open(src)
    dst.parent.mkdir(parents=True, exist_ok=True)
    if kind == "cutout" or kind.startswith("cutout:"):
        small = _fit(img.convert("RGB"), 1024)
        out = _cutout(small, int(kind.split(":")[1]), no_white=True) if ":" in kind else _cutout(small)
        _fit(out, SIZES["cutout"]).save(dst, optimize=True)
    elif kind.startswith("front:"):
        out = _cutout(_fit(img.convert("RGB"), 1024))
        a = np.asarray(out).copy()
        cut = float(kind.split(":")[1]) * a.shape[0]
        # Soft over 3 pixels, so the rim's edge is not a hard line across the dice.
        keep = np.clip((np.arange(a.shape[0]) - cut) / 3.0 + 0.5, 0.0, 1.0)
        a[..., 3] = (a[..., 3] * keep[:, None]).astype(np.uint8)
        _fit(Image.fromarray(a, "RGBA"), SIZES["cutout"]).save(dst, optimize=True)
    elif kind == "icon":
        out = _cutout(_fit(img.convert("RGB"), 1024), white=236)
        side = max(out.size)
        square = Image.new("RGBA", (side, side), (0, 0, 0, 0))
        square.paste(out, ((side - out.size[0]) // 2, (side - out.size[1]) // 2))
        square.resize((SIZES["icon"], SIZES["icon"]), Image.LANCZOS).save(dst, optimize=True)
    elif kind.split(":")[0] in ("fx", "glow", "cut", "light"):
        mode, rest = kind.split(":")
        skip = {int(x) for x in rest.split(",") if x != ""}
        rgb = img.convert("RGB")
        fw = rgb.size[0] / 8.0
        margin = 16  # the generator draws faint frame borders: stay clear of them
        cells = [rgb.crop((round(i * fw) + margin, margin, round((i + 1) * fw) - margin, rgb.size[1] - margin))
                 for i in range(8) if i not in skip]
        s = SIZES["fx"]
        strip = Image.new("RGBA", (s * len(cells), s), (0, 0, 0, 0))
        for i, cell in enumerate(cells):
            if mode == "cut":
                obj = _cutout(cell, white=236)
                frame = Image.new("RGBA", cell.size, (0, 0, 0, 0))
                bbox = _cutout_bbox(cell)
                frame.paste(obj, bbox[:2])
            elif mode == "light":
                frame = _clear_edges(_black_to_alpha(cell))
            else:
                frame = _white_to_alpha(cell, glow=mode == "glow")
                frame = _clear_edges(frame)
            strip.paste(frame.resize((s, s), Image.LANCZOS), (i * s, 0))
        strip.save(dst, optimize=True)
    elif kind.startswith("picture:"):
        out = _fit(img.convert("RGB"), int(kind.split(":")[1]))
        if dst.suffix == ".jpg":
            out.save(dst, quality=88, optimize=True)
        else:
            out.save(dst, optimize=True)
    elif kind.startswith("appicon:"):
        _, box, side = kind.split(":")
        x0, y0, x1, y1, r = (int(v) for v in box.split(","))
        square = img.convert("RGB").crop((x0, y0, x1, y1))
        # The rounded corners, drawn 4× larger and scaled down for a smooth edge.
        big = Image.new("L", (square.size[0] * 4, square.size[1] * 4), 0)
        ImageDraw.Draw(big).rounded_rectangle((0, 0, big.size[0] - 1, big.size[1] - 1), radius=r * 4, fill=255)
        square.putalpha(big.resize(square.size, Image.LANCZOS))
        out = square.resize((int(side), int(side)), Image.LANCZOS)
        if dst.suffix == ".ico":
            out.save(dst, sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
        else:
            out.save(dst, optimize=True)
    elif kind.startswith("adaptive:"):
        _, box, side = kind.split(":")
        x0, y0, x1, y1, r = (int(v) for v in box.split(","))
        inset = round(r * 0.32)  # clear of the rounded corners
        inner = img.convert("RGB").crop((x0 + inset, y0 + inset, x1 - inset, y1 - inset))
        # The picture fills 62% of the layer (the launcher shows 67%, and a round mask cuts the corners).
        layer = round(inner.size[0] / 0.62)
        edge = np.asarray(inner).reshape(-1, 3)
        ring = np.concatenate([np.asarray(inner)[:8].reshape(-1, 3), np.asarray(inner)[-8:].reshape(-1, 3),
                               np.asarray(inner)[:, :8].reshape(-1, 3), np.asarray(inner)[:, -8:].reshape(-1, 3)])
        colour = tuple(int(c) for c in np.median(ring if len(ring) else edge, axis=0))
        canvas = Image.new("RGB", (layer, layer), colour)
        feather = inner.size[0] // 6
        ramp = np.minimum(np.arange(inner.size[0]), np.arange(inner.size[0])[::-1]) / feather
        ramp = np.clip(ramp, 0.0, 1.0)
        mask = Image.fromarray((np.minimum.outer(ramp, ramp) * 255).astype(np.uint8), "L")
        offset = (layer - inner.size[0]) // 2
        canvas.paste(inner, (offset, offset), mask)
        canvas.resize((int(side), int(side)), Image.LANCZOS).convert("RGBA").save(dst, optimize=True)
    elif kind.startswith("pieces:"):
        opts = kind.split(":")
        n = int(opts[1])
        first = next((int(o[5:]) for o in opts[2:] if o.startswith("from=")), 1)
        tall = next((int(o[2:]) for o in opts[2:] if o.startswith("h=")), 256)
        keep = next((int(o[5:]) for o in opts[2:] if o.startswith("keep=")), n)
        small = _fit(img.convert("RGB"), 2048)
        a = _rgb(small)
        light = a.min(axis=2) >= 240
        labels, _count = ndimage.label(light)
        edge = np.unique(np.concatenate([labels[0], labels[-1], labels[:, 0], labels[:, -1]]))
        objects, count = ndimage.label(~np.isin(labels, edge[edge > 0]))
        sizes = ndimage.sum(np.ones(objects.shape), objects, range(1, count + 1))
        biggest = sorted(np.argsort(sizes)[::-1][:n] + 1,
                         key=lambda i: ndimage.center_of_mass(objects == i)[1])  # left to right
        for k, i in enumerate(biggest[:keep], start=1):
            ys, xs = np.nonzero(objects == i)
            pad = 6
            box = (max(0, xs.min() - pad), max(0, ys.min() - pad), min(a.shape[1], xs.max() + pad + 1),
                   min(a.shape[0], ys.max() + pad + 1))
            piece = _cutout(small.crop(box))
            if "mist" in opts:
                piece = _mist(piece)
            if piece.size[1] > tall:
                piece = piece.resize((round(piece.size[0] * tall / piece.size[1]), tall), Image.LANCZOS)
            piece.save(dst.parent / f"{first + k - 1}.png", optimize=True)
    elif kind.startswith("slices:"):  # n icons in a row, some made of separate parts: equal columns, all parts kept
        n = int(kind.split(":")[1])
        small = _fit(img.convert("RGB"), 2048)
        step = small.width / n
        for k in range(n):
            piece = _cutout(small.crop((round(k * step), 0, round((k + 1) * step), small.height)), keep_all=True)
            if piece.size[1] > 256:
                piece = piece.resize((round(piece.size[0] * 256 / piece.size[1]), 256), Image.LANCZOS)
            piece.save(dst.parent / f"{k + 1}.png", optimize=True)
    elif kind.startswith("empty:"):
        n = int(kind.split(":")[1])
        Image.new("RGBA", (n, n), (0, 0, 0, 0)).save(dst, optimize=True)
    else:
        raise ValueError(kind)


def _source(root: Path, rel: str) -> Path:
    """A source picture: under the root, or under root/done (where pictures already made into assets are kept)."""
    src = root / rel
    return src if src.exists() or not (root / "done" / rel).exists() else root / "done" / rel


def prepare(source_root: Path, project_assets: Path, only_mythic: bool = False) -> list[Path]:
    made = []
    for rel, (target, kind) in MYTHIC.items():
        src = _source(source_root, rel)
        if not src.exists():
            print("missing", src)
            continue
        dst = project_assets / target
        process(src, dst, kind)
        made.append(dst)
    if only_mythic:
        print("mythic art:", len(made), "files")
        return made
    for rel, (target, kind) in GENERATED.items():
        src = _source(source_root, rel.split("#")[0])  # "#..." tells apart two assets made from one source
        if not src.exists():
            print("missing", src)
            continue
        dst = project_assets / target
        process(src, dst, kind)
        made.append(dst)
    for rel, (target, kind) in OPTIONAL.items():
        src = _source(source_root, rel)
        if src.exists():
            dst = project_assets / target
            process(src, dst, kind)
            made.append(dst)
    for pantheon, layout in TOWER_LAYOUT.items():
        dst = project_assets / "towers" / pantheon / "layout.json"
        if dst.parent.exists():
            dst.write_text(json.dumps(layout, indent=1) + "\n", encoding="utf-8")
            made.append(dst)
    print("generated art:", len(made), "files")
    return made
