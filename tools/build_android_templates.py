"""Builds small Android export templates (arm64) for this game from the Godot source.

The official templates carry the whole engine: 3D, Vulkan, physics and every module.
This game is 2D, draws with the Compatibility renderer (OpenGL ES) and needs only a few
modules, so a template built without the rest is much smaller (and so is the APK).

    python tools/build_android_templates.py [--source build/engine/godot] [--jobs 16] [--skip-debug]

Needs: SCons (pip install scons; run this script with that Python), git, the Android SDK with
the NDK version the Godot source asks for (platform/android/java/app/config.gradle), and JDK 17
(JAVA_HOME). ANDROID_HOME defaults to %LOCALAPPDATA%/Android/Sdk.

Writes build/android_templates/android_release.apk and android_debug.apk (the "Android" export preset
points at them: custom_template/release and custom_template/debug) and android_source.zip, the Gradle
build template with the same engine (the "Google Play" preset: gradle_build/android_source_template; it
is installed into android/ by exporting with --install-android-build-template, or Project > Install
Android Build Template).
Rebuild when the engine version changes (GODOT_TAG must match the editor) or when the game
starts to use something left out below.
"""
import argparse
import os
import shutil
import subprocess
import sys
from pathlib import Path

GODOT_TAG = "4.7.2-stable"  # must be the editor's version exactly
ROOT = Path(__file__).resolve().parent.parent

# Modules the game uses; every other module is left out (modules_enabled_by_default=no).
MODULES = [
    "gdscript",
    "freetype",  # fonts
    "text_server_adv",  # shaping and line breaking for Chinese and Japanese
    "msdfgen",  # the fonts are imported as MSDF
    "svg",  # Godot's default theme draws its icons (checkbox, option arrow, slider) from SVG
    "ogg",  # music
    "vorbis",
    "webp",  # pictures are imported as lossy WebP
    "mbedtls",  # https for the Mytholore server
    "websocket",  # online wars
]

COMMON = [
    "platform=android",
    "arch=arm64",
    "production=yes",
    "swappy=no",  # frame pacing for Vulkan only
    "vulkan=no",  # the game uses the Compatibility renderer (rendering_method.mobile)
    "opengl3=yes",
    "disable_3d=yes",  # also leaves out 3D physics, 3D navigation and XR
    "disable_physics_2d=yes",  # no physics bodies or areas in the game
    "disable_navigation_2d=yes",
    "modules_enabled_by_default=no",
] + [f"module_{m}_enabled=yes" for m in MODULES]

TARGETS = {
    "template_release": ["optimize=size_extra", "lto=full"],
    "template_debug": ["optimize=size"],
}


def run(cmd, cwd, env=None):
    print("+", " ".join(str(c) for c in cmd), flush=True)
    subprocess.run([str(c) for c in cmd], cwd=cwd, env=env, check=True)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--source", default=str(ROOT / "build" / "engine" / "godot"), help="Godot source checkout")
    ap.add_argument("--jobs", type=int, default=os.cpu_count() or 4)
    ap.add_argument("--skip-debug", action="store_true", help="build only the release template")
    args = ap.parse_args()

    src = Path(args.source)
    if not src.exists():
        src.parent.mkdir(parents=True, exist_ok=True)
        run(["git", "clone", "--depth", "1", "--branch", GODOT_TAG, "https://github.com/godotengine/godot.git", src], cwd=src.parent)

    env = dict(os.environ)
    env.setdefault("ANDROID_HOME", str(Path(os.environ.get("LOCALAPPDATA", "")) / "Android" / "Sdk"))
    if "JAVA_HOME" not in env:
        sys.exit("Set JAVA_HOME to a JDK 17.")
    # Gradle looks for scons on the PATH even when the libraries are already built.
    env["PATH"] = str(Path(sys.executable).parent) + os.pathsep + env.get("PATH", "")

    targets = ["template_release"] if args.skip_debug else list(TARGETS)
    for target in targets:
        run([sys.executable, "-m", "SCons", f"-j{args.jobs}", f"target={target}"] + COMMON + TARGETS[target], cwd=src, env=env)

    java = src / "platform" / "android" / "java"
    gradlew = java / ("gradlew.bat" if os.name == "nt" else "gradlew")
    run([gradlew, "generateGodotTemplates"], cwd=java, env=env)

    out = ROOT / "build" / "android_templates"
    out.mkdir(parents=True, exist_ok=True)
    names = ["android_release.apk" if t == "template_release" else "android_debug.apk" for t in targets]
    for name in names + ["android_source.zip"]:
        shutil.copy2(src / "bin" / name, out / name)
        print(f"{out / name}: {(out / name).stat().st_size / 1e6:.1f} MB")


if __name__ == "__main__":
    main()
