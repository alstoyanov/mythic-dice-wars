"""Encodes the game's music from WAV files into small OGG files in assets/audio/music/.

    python tools/encode_music.py D:/assets/sound/dice_wars

Each WAV is named like `dice_wars_<name>_v<N>.wav` (the prefix and the version are optional); the newest
version of a name wins. `menu`, `victory` and `defeat` keep their names; any other name is a pantheon and
becomes `<pantheon>_war.ogg` (docs/art_prompts/07_music.md); ALIASES maps other spellings to the pantheons' ids.

Background music does not need much: the tracks are levelled to -20 LUFS (under the sound effects),
resampled to 32 kHz (nothing is lost below 16 kHz) and encoded as Vorbis quality 0 (about 50 kbit/s),
roughly 1/30 of the WAV. Silence is cut from both ends and the last seconds fade out, so the game's crossfade
from the end of a track back to its start is smooth. Needs ffmpeg on the PATH.
"""
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "audio" / "music"
KEEP_NAMES = {"menu", "victory", "defeat"}
ALIASES = {"china": "chinese", "india": "indian", "messopotamian": "mesopotamian", "mesopotamia": "mesopotamian",
           "polynesia": "polynesian", "egypt": "egyptian", "maya": "mayan", "greece": "greek"}
FADE_OUT = 3.0  # seconds


def target_name(stem: str) -> tuple[str, int]:
    m = re.fullmatch(r"(?:dice_wars_)?(.+?)(?:_v(\d+))?", stem)
    name, version = ALIASES.get(m.group(1), m.group(1)), int(m.group(2) or 0)
    return (name if name in KEEP_NAMES or name.endswith("_war") else name + "_war"), version


def main() -> None:
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    newest: dict[str, tuple[int, pathlib.Path]] = {}
    for wav in sorted(pathlib.Path(sys.argv[1]).glob("*.wav")):
        name, version = target_name(wav.stem)
        if name not in newest or version > newest[name][0]:
            newest[name] = (version, wav)
    OUT.mkdir(parents=True, exist_ok=True)
    for name, (_, wav) in sorted(newest.items()):
        # The fade-out is a fade-in of the reversed track: no need to know the length after the cut.
        filters = ("silenceremove=start_periods=1:start_threshold=-55dB,loudnorm=I=-20:TP=-2:LRA=11,"
                   f"areverse,silenceremove=start_periods=1:start_threshold=-55dB,afade=t=in:d={FADE_OUT},areverse")
        dest = OUT / f"{name}.ogg"
        subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", str(wav), "-af", filters,
                        "-ar", "32000", "-c:a", "libvorbis", "-q:a", "0", "-map_metadata", "-1", str(dest)], check=True)
        print(f"{wav.name} -> {dest.relative_to(ROOT)}  {wav.stat().st_size // 1024} KB -> {dest.stat().st_size // 1024} KB")


if __name__ == "__main__":
    main()
