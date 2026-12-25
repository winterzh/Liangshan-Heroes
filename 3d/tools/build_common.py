"""Version checks and game inputs shared by desktop and mobile exporters."""
import hashlib
import os
from pathlib import Path
import re

from get_godot import ROOT, sha

GAME = ROOT / "game"
LOG = ROOT / "qa/runs"


def checked(path):
    if path.resolve() != path or not path.is_relative_to(ROOT):
        raise ValueError("Refusing path outside the 3D tree or linked folder")
    return path


def versions():
    game = (GAME / "project.godot").read_text("utf-8")
    presets = (GAME / "export_presets.cfg").read_text("utf-8")
    version = re.search(r'^config/version="(\d+\.\d+\.\d+)"$', game, re.M).group(1)
    major, minor, patch = map(int, version.split("."))
    code = int(re.search(r"^version/code=(\d+)$", presets, re.M).group(1))
    if code // 100 != 10000 * major + 100 * minor + patch or minor >= 100 or patch >= 100:
        raise ValueError("Update Android version/code to match project.godot")
    for field in ("product", "file"):
        if f'application/{field}_version="{version}.{code % 100}"' not in presets:
            raise ValueError(f"Expected Windows {field} version {version}.{code % 100} in export_presets.cfg")
    if f'application/version="{code}"' not in presets or f'application/short_version="{version}"' not in presets:
        raise ValueError("Update macOS version and short_version to match project.godot and version/code")
    return version, str(code)


def content_stamp():
    """Hash common inputs only. Each exporter adds its own tooling and play guide."""
    digest = hashlib.sha256()
    files = [Path(__file__).resolve(), ROOT / "tools/notices.gd"]
    for base, folders, names in os.walk(GAME):
        folders[:] = sorted(d for d in folders if not d.startswith("."))
        for name in sorted(names):
            if not name.startswith(".") and name != "export_credentials.cfg":
                files.append(Path(base) / name)
    for file in files:
        digest.update(file.relative_to(ROOT).as_posix().encode("utf-8") + b"\0")
        digest.update(bytes.fromhex(sha(checked(file))))
    return digest.hexdigest()
