"""Export and inspect the local, ad-hoc signed Universal 2 zip on Windows or macOS."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import plistlib
import re
import shutil
import struct
import subprocess
import sys
import tempfile
import zipfile
import zlib

from build_common import GAME, LOG, checked, content_stamp, versions
from get_godot import MACOS_SHA256, ROOT, desktop_editor, install_mac_editor, macos_template, sha

CACHE = ROOT / ".cache/macos"
OUT = ROOT / "builds/macOS"
NAME = "LiangshanHeroes3D.zip"
GUIDE = ROOT / "docs/PLAY_MACOS.md"
NOTICE = "THIRD_PARTY_NOTICES.txt"
REPORT = "macos-build.json"
FILES = (NAME, "PLAY.txt", NOTICE, REPORT)
TITLE = "水浒英雄传 3D"
BUNDLE = "com.liangshan.heroes3d"
ARCH = {0x01000007: "x86_64", 0x0100000c: "arm64"}
ICON = GAME / "ui/launcher/hall.icns"


def require(ok, reason):
    if not ok:
        raise ValueError(reason)


def hand_bindings():
    """Follow the importer's atlas, including the maps outside res://."""
    atlas = checked(GAME / "chronicle/ensemble/hands92.gd").read_text("utf-8")
    pairs = re.findall(r'\[\s*"(R[0-9a-f]{12}\.bind92)"\s*,\s*"(L[0-9a-f]{12}\.bind92)"'
                       r'\s*,\s*(true|false)\s*\]', atlas)
    require(pairs and len(pairs) * 2 == atlas.count(".bind92"), "Unrecognized hands92.gd atlas")
    folder = checked(ROOT / "blender/characters/hands92")
    charts = {}
    for right, left, moving in pairs:
        for side, name in enumerate((right, left)):
            path = checked(folder / name)
            spec = side, int(moving == "true")
            require(charts.setdefault(path, spec) == spec, f"Conflicting hand binding {name}")
    missing = sorted(p.name for p in charts if not p.is_file())
    require(not missing, f"Missing {len(missing)} hand bindings in {folder}\n"
            + "\n".join(missing) + "\nUpdate the complete 3d/ directory, including blender/characters/hands92/.")
    for path, (side, moving) in charts.items():
        data = path.read_bytes()
        error = f"Damaged or mismatched hand binding {path}"
        require(len(data) > 20 and data[:4] == b"P092", error)
        n, size, hand, joints = struct.unpack_from("<4I", data, 4)
        start = 180 * moving
        require((hand, joints) == (side, moving) and n in (9112, 9815)
                and size == n * (60 if moving else 48) + start, error)
        try:
            decoded = zlib.decompress(data[20:])
        except zlib.error as exc:
            raise ValueError(error) from exc
        geometry = hashlib.sha256(decoded[start:start + n * 12]).hexdigest()
        require(len(decoded) == size and geometry[:12] == path.stem[1:], error)
    return sorted(charts)


def run(tag, *arguments):
    env = {k: v for k, v in os.environ.items() if not k.upper().startswith(
        ("GODOT_MACOS_", "GODOT_APPLE_", "LS_TOUCH", "TOUCH_UI"))}
    env_paths = {"TEMP": "tmp", "TMP": "tmp", "TMPDIR": "tmp"}
    if sys.platform == "darwin":
        env_paths["HOME"] = "home"
    else:
        env_paths.update(APPDATA="roaming", LOCALAPPDATA="local")
    for key, folder in env_paths.items():
        place = checked(CACHE / folder)
        place.mkdir(exist_ok=True, parents=True)
        env[key] = str(place)
    log = checked(LOG / f"macos-{tag}.log")
    with log.open("wb") as stream:
        result = subprocess.run([checked(desktop_editor(sys.platform)), "--headless", *arguments], cwd=ROOT, env=env,
                                stdin=subprocess.DEVNULL, stdout=stream, stderr=subprocess.STDOUT,
                                creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0))
    output = log.read_text("utf-8", errors="replace")
    errors = [v for v in output.splitlines() if "ERROR:" in v]
    if result.returncode or errors:
        raise RuntimeError(f"Godot {tag} failed. See {log}\n" + "\n".join(errors[:4]))
    return output


def source_stamp(shared):
    digest = hashlib.sha256(bytes.fromhex(shared) + bytes.fromhex(MACOS_SHA256))
    for path in (Path(__file__).resolve(), ROOT / "tools/get_godot.py",
                 ROOT / "tools/check_mipmaps.gd", GUIDE, *hand_bindings()):
        digest.update(bytes.fromhex(sha(checked(path))))
    return digest.hexdigest()


def macho(binary):
    # Inspect each slice, since an outer fat header alone does not prove that
    # both launchers have their own signature. macOS does the OS-level check.
    require(struct.unpack_from(">II", binary) == (0xcafebabe, 2), "Expected Universal 2")
    arches = []
    for i in range(2):
        cpu, _, base, size, _ = struct.unpack_from(">5I", binary, 8 + i * 20)
        require(cpu in ARCH and base + size <= len(binary) and size >= 32, "Bad architecture slice")
        magic, actual, _, kind, count, length, _, _ = struct.unpack_from("<8I", binary, base)
        require(magic == 0xfeedfacf and actual == cpu and kind == 2 and 32 + length <= size,
                "Expected 64-bit Mach-O executable")
        cursor = base + 32
        end = cursor + length
        signed = False
        for _ in range(count):
            command, stride = struct.unpack_from("<II", binary, cursor)
            require(stride >= 8 and cursor + stride <= end, "Corrupt load command")
            if command == 0x1d:  # LC_CODE_SIGNATURE
                pos, n = struct.unpack_from("<II", binary, cursor + 8)
                require(n >= 12 and pos + n <= size, "Missing signature data")
                blob, used, entries = struct.unpack_from(">3I", binary, base + pos)
                signed = blob == 0xfade0cc0 and 12 + 8 * entries <= used <= n and entries > 0
            cursor += stride
        require(cursor == end and signed, "Missing embedded signature for " + ARCH[cpu])
        arches.append(ARCH[cpu])
    require(set(arches) == set(ARCH.values()), "Missing Intel or Apple Silicon")
    return sorted(arches)


def inspect(archive, stage, apk):
    version, code = versions()
    prefix = TITLE + ".app/Contents/"
    exe = prefix + "MacOS/" + TITLE
    resources = ("Resources/icon.icns", "Resources/PrivacyInfo.xcprivacy", "Resources/" + TITLE + ".pck")
    wanted = {prefix + n for n in (*resources, "_CodeSignature/CodeResources", "Info.plist", "PkgInfo")}
    wanted.update((exe, "PLAY.txt", NOTICE))
    pack = checked(stage / "macOS.pck")
    with zipfile.ZipFile(archive) as z:
        require(len(z.infolist()) == len(wanted) and set(z.namelist()) == wanted,
                "Missing, duplicate or unexpected ZIP entry " + str(wanted ^ set(z.namelist())))
        for item in z.infolist():
            mode = item.external_attr >> 16
            require(item.create_system == 3 and mode == (0o100755 if item.filename == exe else 0o100644),
                    "Incorrect Mac file permissions for " + item.filename)
            if item.filename.startswith(prefix):
                require(item.flag_bits & 0x800, "Missing UTF-8 path marker")
        plist = plistlib.loads(z.read(prefix + "Info.plist"))
        expected = dict(CFBundleIdentifier=BUNDLE, CFBundleExecutable=TITLE, CFBundlePackageType="APPL",
                        CFBundleDisplayName=TITLE, CFBundleIconFile="icon.icns", CFBundleVersion=code,
                        CFBundleShortVersionString=version, NSHighResolutionCapable=True)
        for key, value in expected.items():
            require(plist.get(key) == value, f"{key} mismatch, expected {value}")
        arches = macho(z.read(exe))
        require(z.read(prefix + "PkgInfo").startswith(b"APPL"), "Incorrect PkgInfo")
        require(z.read("PLAY.txt") == GUIDE.read_bytes() and z.read(NOTICE) == (stage / NOTICE).read_bytes(),
                "Missing play guide or license text")
        sealed = plistlib.loads(z.read(prefix + "_CodeSignature/CodeResources"))["files2"]
        require(set(sealed) == set(resources), "Unexpected signature resource inventory")
        for key in resources:
            if key.endswith(".pck"):
                with z.open(prefix + key) as stream, pack.open("xb") as target:
                    shutil.copyfileobj(stream, target, 1024 * 1024)
                signature = bytes.fromhex(sha(pack))
            else:
                raw = z.read(prefix + key)
                if key.endswith(".icns"):
                    require(raw.startswith(b"icns") and raw == ICON.read_bytes(), "Incorrect Dock icon")
                else:
                    plistlib.loads(raw)
                signature = hashlib.sha256(raw).digest()
            require(signature == sealed[key]["hash2"], "Resource differs from signed manifest: " + key)
    run("mipmaps", "--main-pack", pack, "--script", ROOT / "tools/check_mipmaps.gd", "--", GAME)
    if apk:
        from build_android import compare_pack
        compare_pack(pack, apk)
    return dict(bundle=BUNDLE, version=version, build=int(code), architectures=arches, signing="ad-hoc",
                notarized=False, bytes=archive.stat().st_size, sha256=sha(archive), pck_sha256=sha(pack))


def checksums(folder, archive_sha=None):
    return "".join(f"{archive_sha if archive_sha and f == NAME else sha(checked(folder / f))}  {f}\n"
                   for f in FILES)


def current(stamp, apk_hash):
    files = [checked(OUT / f) for f in (*FILES, "SHA256SUMS")]
    if not all(f.is_file() for f in files):
        return False
    report = json.loads((OUT / REPORT).read_text("utf-8"))
    if report.get("source_sha256") != stamp or (apk_hash and report.get("paired_apk") != apk_hash):
        return False
    digest = checksums(OUT)
    return (digest.startswith(report["sha256"] + "  " + NAME + "\n")
            and digest == (OUT / "SHA256SUMS").read_text("ascii"))


def publish(stage, shared, stamp, apk, apk_hash):
    # Only add siblings to the outer archive. Do not unpack, edit or re-sign the app.
    archive = checked(stage / NAME)
    run("notices", "--path", GAME, "--script", ROOT / "tools/notices.gd", "--", stage / NOTICE)
    shutil.copyfile(GUIDE, stage / "PLAY.txt")
    with zipfile.ZipFile(archive, "a") as z:
        for name in ("PLAY.txt", NOTICE):
            info = zipfile.ZipInfo(name)
            info.create_system = 3
            info.external_attr = 0o100644 << 16
            z.writestr(info, (stage / name).read_bytes(), compress_type=zipfile.ZIP_DEFLATED)
    report = inspect(archive, stage, apk)
    report.update(source_sha256=stamp, paired_apk=apk_hash)
    (stage / REPORT).write_text(json.dumps(report, indent=2, sort_keys=True) + "\n", encoding="utf-8", newline="\n")
    (stage / "SHA256SUMS").write_text(checksums(stage, report["sha256"]), encoding="ascii", newline="\n")
    require(shared == content_stamp() and source_stamp(shared) == stamp, "Source changed during Mac export")
    if apk:
        require(sha(apk) == apk_hash, "APK changed during Mac export")
    for name in (*FILES, "SHA256SUMS"):
        checked(stage / name).replace(checked(OUT / name))
    print("macOS Universal 2 ZIP verified", OUT / NAME, report["bytes"], report["sha256"])


def build(args):
    require(Path.cwd() == ROOT, "Run in the 3D workspace root")
    bindings = hand_bindings()
    print(f"Verified {len(bindings)} hand bindings for build {versions()[1]}", flush=True)
    if args.check_inputs:
        return
    editor = checked(desktop_editor(sys.platform))
    if sys.platform == "darwin" and not args.verify:
        install_mac_editor()
    require(editor.is_file(), "Run python3 tools/get_godot.py --templates first")
    for path in (CACHE, LOG, OUT):
        checked(path).mkdir(parents=True, exist_ok=True)
    version = run("version", "--version").strip()
    require(version.startswith("4.6.3.stable."), f"Unexpected Godot editor version: {version}")
    if not args.verify:
        macos_template()
        if not args.skip_import:
            run("import", "--path", GAME, "--import")
    shared = content_stamp()
    stamp = source_stamp(shared)
    apk = apk_hash = None
    if args.with_apk:
        from build_android import NAME as APK_NAME, OUT as ANDROID, RECEIPT, content_stamp as android_stamp
        apk = checked(ANDROID / APK_NAME)
        mobile = json.loads(checked(ANDROID / RECEIPT).read_text("utf-8"))
        apk_hash = sha(apk)
        require(mobile["source_sha256"] == android_stamp(shared) and mobile["sha256"] == apk_hash,
                "Build the matching Android package first")
    with tempfile.TemporaryDirectory(prefix="stage-", dir=CACHE) as folder:
        stage = checked(Path(folder))
        if args.verify:
            require(current(stamp, apk_hash), "Missing or stale Mac package, run tools/build_macos.py")
            shutil.copyfile(checked(OUT / NOTICE), stage / NOTICE)
            report = inspect(checked(OUT / NAME), stage, apk)
            print(json.dumps(report, indent=2, ensure_ascii=False))
        elif args.reuse and current(stamp, apk_hash):
            print("Verified unchanged macOS Universal 2 ZIP", OUT / NAME)
        else:
            print("Exporting macOS Local, Universal 2, ad-hoc signature...", flush=True)
            run("export", "--path", GAME, "--export-release", "macOS Local", stage / NAME)
            publish(stage, shared, stamp, apk, apk_hash)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--check-inputs", action="store_true",
                        help="Check version and hand bindings without downloading or running Godot")
    parser.add_argument("--skip-import", action="store_true", help="After a successful common import")
    parser.add_argument("--reuse", action="store_true", help="Reuse identical verified output for another entry")
    parser.add_argument("--with-apk", action="store_true", help="Require source, version and shared asset parity")
    parser.add_argument("--verify", action="store_true", help="Inspect archive and sealed resources again")
    build(parser.parse_args())
