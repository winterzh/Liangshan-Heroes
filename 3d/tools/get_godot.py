"""Fetch portable Godot 4.6.3 tools for Windows and macOS into .tools."""
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
from hashlib import file_digest
import argparse
import shutil
import subprocess
import sys
import tempfile
import time
import zipfile

BASE = 'https://godot-releases.nbg1.your-objectstorage.com/4.6.3-stable/'
# SHA-256 from https://api.github.com/repos/godotengine/godot/releases/tags/4.6.3-stable
PACKAGES = [
    ('Godot_v4.6.3-stable_win64.exe.zip', 79844616,
     'e39986a178d585ce7ac198fb8de6ea436366dc0cc00e594810c2e3e104c04b90'),
    ('Godot_v4.6.3-stable_export_templates.tpz', 1255918323,
     '3fbe2c0e2dec9d537ab9ec97bcf8da91dcf23357fc51f67092dd068d839290a8')
]
# Official release asset digest from https://github.com/godotengine/godot/releases/expanded_assets/4.6.3-stable
MAC_EDITOR = ("Godot_v4.6.3-stable_macos.universal.zip", 161192407,
              "30630f3e9b11e10b35c1f90ba8814185dcec43fae1a48345159be7552c64bfe8")
ROOT = Path(__file__).resolve().parents[1]
CACHE = ROOT / '.cache' / 'downloads'
DEST = ROOT / '.tools' / 'godot'
STEP = 4 * 1024 * 1024

def sha(path):
    with path.open('rb') as stream:
        return file_digest(stream, 'sha256').hexdigest()

def obtain(pkg, jobs):
    name, size, digest = pkg
    target = CACHE / name
    if target.exists() and sha(target) == digest:
        return target
    chunks = CACHE / (name + '.parts')
    chunks.mkdir(parents=True, exist_ok=True)
    # A cleanly interrupted full response may still provide complete early chunks.
    if target.exists() and target.stat().st_size < size:
        with target.open('rb') as stream:
            for i in range(target.stat().st_size // STEP):
                (chunks / str(i)).write_bytes(stream.read(STEP))

    def fetch(i):
        start = i * STEP
        end = min(size, start + STEP) - 1
        out = chunks / str(i)
        if out.exists() and out.stat().st_size == end + 1 - start:
            return out
        tmp = out.with_suffix('.partial')
        for attempt in range(5):
            r = subprocess.run(['curl.exe' if sys.platform == 'win32' else 'curl', '-fsSL', '--max-time', '120',
                                '--connect-timeout', '20', '--range', f'{start}-{end}',
                                BASE + name, '-o', str(tmp)])
            if r.returncode == 0 and tmp.stat().st_size == end + 1 - start:
                tmp.replace(out)
                return out
            time.sleep(2 + attempt)
        raise RuntimeError(f'Cannot fetch {name} at {start}')

    with ThreadPoolExecutor(max_workers=jobs) as pool:
        n = (size + STEP - 1) // STEP
        merged = chunks / 'complete'
        with merged.open('wb') as out:
            for i, path in enumerate(pool.map(fetch, range(n))):
                with path.open('rb') as part:
                    shutil.copyfileobj(part, out)
                if i % 12 == 0 or i == n - 1:
                    print(name, i + 1, '/', n, flush=True)
    if sha(merged) != digest:
        raise RuntimeError(f'SHA256 mismatch, keep tool disabled. Inspect {chunks}.')
    merged.replace(target)
    for i in range(n):
        (chunks / str(i)).unlink()
    return target

MACOS_SHA256 = "700a5759952b2260b7d894dc9bc4908d99ce9abe2964a76c6d2bddd4af4738b2"
TEMPLATES = DEST / "editor_data" / "export_templates" / "4.6.3.stable"


def macos_template(jobs=6):
    """Install the original Universal 2 template without changing a local editor."""
    target = TEMPLATES / "macos.zip"
    if target.resolve() != target:
        raise ValueError("Linked macOS template")
    if target.is_file() and sha(target) == MACOS_SHA256:
        return target
    archive = obtain(PACKAGES[1], jobs)
    TEMPLATES.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(archive) as z, tempfile.TemporaryDirectory(dir=TEMPLATES, prefix="mac-") as folder:
        temp = Path(folder) / target.name
        with z.open("templates/macos.zip") as src, temp.open("xb") as dst:
            shutil.copyfileobj(src, dst)
        if sha(temp) != MACOS_SHA256:
            raise ValueError("macOS template differs from the pinned 4.6.3 release")
        temp.replace(target)
    return target


def desktop_editor(host):
    if host == "win32":
        return DEST / "Godot_v4.6.3-stable_win64_console.exe"
    if host == "darwin":
        return DEST / "Godot.app/Contents/MacOS/Godot"
    raise ValueError(f"Unsupported desktop build host {host!r}. Use Windows or macOS.")


def install_mac_editor(jobs=6):
    """Use the official Universal editor, with _sc_ outside the signed app bundle."""
    if sys.platform != "darwin":
        raise ValueError("Installing Godot.app requires a macOS build host")
    editor = desktop_editor(sys.platform)
    app = DEST / "Godot.app"
    marker = DEST / "_sc_"
    if any(p.resolve() != p for p in (editor, marker, CACHE)):
        raise ValueError("Linked Godot editor, marker or cache")
    DEST.mkdir(parents=True, exist_ok=True)
    if not app.exists():
        archive = obtain(MAC_EDITOR, jobs)
        with tempfile.TemporaryDirectory(prefix="editor-", dir=DEST) as folder:
            subprocess.run(["/usr/bin/ditto", "-x", "-k", archive, folder], check=True)
            binary = Path(folder) / editor.relative_to(DEST)
            if not binary.is_file() or binary.resolve() != binary:
                raise ValueError("Missing native Godot executable")
            (Path(folder) / "Godot.app").rename(app)
    if not editor.is_file():
        raise ValueError(f"Incomplete Godot.app at {app}")
    if not marker.exists():
        marker.touch(exist_ok=False)
    if not marker.is_file():
        raise ValueError(f"Invalid portable editor marker {marker}")


def install(idx, jobs):
    archive = obtain(PACKAGES[idx], jobs)
    DEST.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(archive) as z:
        if idx == 0:
            for suffix in ('', '_console'):
                z.extract(f'Godot_v4.6.3-stable_win64{suffix}.exe', DEST)
            (DEST / '_sc_').touch()
        else:
            templates = TEMPLATES
            templates.mkdir(parents=True, exist_ok=True)
            for item in z.namelist():
                if Path(item).name in ['version.txt', 'macos.zip', 'windows_release_x86_64.exe',
                                      'd3d12core.windows.release.x86_64.dll',
                                      'pix.windows.release.x86_64.dll',
                                      'libEGL.windows.release.x86_64.dll',
                                      'libGLESv2.windows.release.x86_64.dll']:
                    with z.open(item) as src, (templates / Path(item).name).open('wb') as dst:
                        shutil.copyfileobj(src, dst)
            assert (templates / 'windows_release_x86_64.exe').exists()
            macos_template(jobs)
    print(f'Verified and installed {archive.name}', flush=True)

if __name__ == '__main__':
    ap = argparse.ArgumentParser()
    ap.add_argument('--templates', action='store_true')
    ap.add_argument('--jobs', type=int, default=6)
    args = ap.parse_args()
    if sys.platform == "darwin":
        install_mac_editor(args.jobs)
        if args.templates:
            macos_template(args.jobs)
    elif sys.platform == "win32":
        install(0, args.jobs)
        if args.templates:
            install(1, args.jobs)
    else:
        ap.error("Only Windows and macOS build hosts are supported.")
