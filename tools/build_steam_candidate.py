"""Export a private Windows Steam feature candidate from a successful QA snapshot.

No upload or publication; this is not the commercial artwork/readiness gate.
The runtime allowlist includes the reviewed four-language catalog and font.
"""
from pathlib import Path, PurePosixPath
import argparse
import hashlib
import json
import os
import re
import shutil
import struct
import subprocess
import time
import uuid
import zipfile
from run_steam_integration_qa import ROOT, LOCK, install_native, native_dependencies, sources, resolve_godot, resolve_profile_root, create_private_profile
from steam_candidate_verification import verify
from contracts.run_content_identity_20260907.build_identity import seed, generate, verify_generated, DERIVED
from contracts.run_content_identity_20260907.probe_runner import run_locked as probe_content_identity, utilities as identity_utilities

CORE = {"project.godot", "export_presets.cfg", "icon.png", "icon.png.import", "icon.ico"}
LOCALIZATION = {"assets/localization/manifest.json", "assets/localization/zh_TW.json",
                "assets/localization/en.json", "assets/localization/ja.json",
                "assets/localization/ko.json", "assets/localization/ru.json",
                "assets/localization/de.json", "assets/localization/es.json",
                "assets/fonts/NotoSansCJK-Regular.ttc",
                "assets/fonts/NotoSansCJK-Regular.ttc.import", "assets/fonts/OFL.txt"}
RUNTIME = ("assets/anim/", "assets/campaign/anim/", "assets/campaign/objects/",
           "assets/campaign/portraits/", "assets/campaign/environment/", "assets/vfx/", "assets/characters/")
WINDOWS_SURFACE_IMPORTS = (
    "assets/campaign/environment/shared/surfaces/surface_compacted_stone.png.import",
    "assets/campaign/environment/shared/surfaces/surface_forest_earth.png.import",
    "assets/campaign/environment/shared/surfaces/surface_wet_bank.png.import",
)
# The map displays these six original portraits in the same frame.
WINDOWS_MAP_PORTRAITS = (
    "assets/characters/art_full_20260916/lu_zhishen_portrait_20260916.png.import",
    "assets/characters/art_full_20260916/chao_gai_portrait_20260916.png.import",
    "assets/characters/art_full_20260916/wu_song_portrait_20260916.png.import",
    "assets/characters/hero_portraits_aligned_20260926/li_kui.png.import",
    "assets/characters/codex_portraits_20260913/song_jiang.png.import",
    "assets/characters/hero_portraits_20260926/wu_yong.png.import",
)
WINDOWS_OPENING_PORTRAITS = (
    "assets/characters/chao_gai_merchant_20261017/portrait.png.import",
    "assets/characters/gongsun_sheng_merchant_20261017/portrait.png.import",
    "assets/characters/liu_tang_merchant_20261016/portrait.png.import",
    "assets/characters/ruan_xiaoer_merchant_20261016/portrait.png.import",
    "assets/characters/ruan_xiaoqi_merchant_20261016/portrait.png.import",
    "assets/characters/ruan_xiaowu_merchant_20261016/portrait.png.import",
    "assets/characters/wu_yong_merchant_20261017/portrait.png.import",
)
# The chapter HUD uses small portraits. Keep the source's first half-size mip
# dimensions and regenerate the mip chain in the Windows export copy.
WINDOWS_OPENING_PORTRAIT_SIDE = 627

# First use of these large, multi-texture actions was visible in the Windows
# frame timings. Resolve their dependencies from the authored directions so
# frame order, atlas regions and draw offsets stay authored in SpriteFrames.
WINDOWS_COMBAT_ANIMATIONS = (
    "character_traits_v2_gongsun_sheng_daily_attack",
    "character_traits_v7_wu_song_combat_attack",
    "character_traits_v5_wu_song_gait_walk",
)


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def _texture_cache(project, descriptor, variant=""):
    remap_key = ("path." + variant if variant else "path").encode("ascii")
    remap = re.search(rb'(?m)^' + re.escape(remap_key) + rb'="res://(\.godot/imported/[\w.-]+\.ctex)"\r?$', descriptor)
    if remap is None:
        raise RuntimeError("A Windows texture is missing its standard import path")
    cache = project / remap[1].decode("ascii")
    if cache.resolve().parent != (project / ".godot/imported").absolute():
        raise RuntimeError("A Windows texture points outside the private import cache")
    return cache


def _prepare_windows_texture_imports(project, descriptors, setting, before, after, mipmaps):
    prepared = []
    pattern = rb"(?m)^" + re.escape(setting) + b"=" + before + rb"(?=\r?$)"
    for relative in descriptors:
        descriptor = project / relative
        original = descriptor.read_bytes()
        changed, count = re.subn(pattern, setting + b"=" + after, original)
        if (count != 1 or not re.search(rb"(?m)^compress/mode=0\r?$", original)
                or not re.search(rb"(?m)^mipmaps/generate=" + mipmaps + rb"\r?$", original)):
            raise RuntimeError("Unexpected import options for " + relative)
        cache = _texture_cache(project, original)
        # Rebuild the texture with the private Windows descriptor.
        cache.unlink(missing_ok=True)
        cache.with_suffix(".md5").unlink(missing_ok=True)
        descriptor.write_bytes(changed)
        prepared.append({"descriptor": relative, "source_descriptor_sha256": hashlib.sha256(original).hexdigest()})
    return prepared


def _windows_texture_import_receipt(project, prepared, encoding, side=None):
    assets = []
    for entry in prepared:
        descriptor = project / entry["descriptor"]
        contents = descriptor.read_bytes()
        cache = _texture_cache(project, contents)
        with cache.open("rb") as stream:
            header = stream.read(52)
        if len(header) != 52 or header[:4] != b"GST2":
            raise RuntimeError("Invalid Windows texture import: " + entry["descriptor"])
        format_code, width, height = struct.unpack_from("<IHH", header, 36)
        if format_code != encoding or (side is not None and (width, height) != (side, side)):
            raise RuntimeError("Unexpected Windows texture format or dimensions: " + entry["descriptor"])
        assets.append({**entry, "import_descriptor_sha256": hashlib.sha256(contents).hexdigest(),
                       "bytes": cache.stat().st_size, "sha256": sha(cache)})
    return assets


def prepare_windows_surface_imports(project):
    return _prepare_windows_texture_imports(
        project, WINDOWS_SURFACE_IMPORTS, b"compress/mode", b"0", b"3", b"false")


def windows_surface_import_receipt(project, prepared):
    return _windows_texture_import_receipt(project, prepared, 0)


def prepare_windows_map_portraits(project):
    # Preserve the authored size and mip setting while skipping PNG/WebP decoding at first use.
    return _prepare_windows_texture_imports(
        project, WINDOWS_MAP_PORTRAITS, b"compress/mode", b"0", b"3", b"(?:false|true)")


def prepare_windows_opening_portraits(project):
    return _prepare_windows_texture_imports(
        project, WINDOWS_OPENING_PORTRAITS, b"process/size_limit", b"0",
        str(WINDOWS_OPENING_PORTRAIT_SIDE).encode("ascii"), b"true")


def windows_opening_portrait_receipt(project, prepared):
    return _windows_texture_import_receipt(project, prepared, 2, WINDOWS_OPENING_PORTRAIT_SIDE)


def windows_combat_texture_descriptors(project):
    descriptors = set()
    for family in WINDOWS_COMBAT_ANIMATIONS:
        for direction in ("se", "sw", "ne", "nw"):
            animation = project / f"assets/anim/{family}_{direction}.tres"
            paths = re.findall(r'type="Texture2D" path="res://([^"]+)"', animation.read_text(encoding="utf-8"))
            if not paths:
                raise RuntimeError("Windows combat animation has no texture dependencies: " + animation.name)
            for path in paths:
                artwork = PurePosixPath(path)
                if artwork.parts[:2] != ("assets", "characters") or ".." in artwork.parts or artwork.suffix != ".png":
                    raise RuntimeError("Unexpected Windows combat animation texture: " + path)
                descriptors.add(path + ".import")
    return sorted(descriptors)


def prepare_windows_combat_textures(project):
    prepared = _prepare_windows_texture_imports(
        project, windows_combat_texture_descriptors(project), b"compress/mode", b"0", b"2", b"true")
    for entry in prepared:
        descriptor = project / entry["descriptor"]
        data = descriptor.read_bytes()
        updated, count = re.subn(rb"(?m)^compress/high_quality=false(?=\r?$)",
                                 b"compress/high_quality=true", data)
        if count != 1:
            raise RuntimeError("Unexpected Windows combat texture quality option: " + entry["descriptor"])
        descriptor.write_bytes(updated)
    return prepared


def windows_combat_texture_receipt(project, prepared):
    assets = []
    for entry in prepared:
        descriptor = project / entry["descriptor"]
        data = descriptor.read_bytes()
        cache = _texture_cache(project, data, "bptc")
        with cache.open("rb") as stream:
            header = stream.read(56)
        with descriptor.with_suffix("").open("rb") as stream:
            png = stream.read(24)
        if len(header) != 56 or header[:4] != b"GST2" or png[:8] != b"\x89PNG\r\n\x1a\n":
            raise RuntimeError("Invalid Windows combat texture: " + entry["descriptor"])
        width, height = struct.unpack_from("<II", header, 8)
        storage, mipmaps, pixel_format = (struct.unpack_from("<I", header, offset)[0]
                                          for offset in (36, 44, 48))
        # GST2 stores logical dimensions ahead of the block-padded GPU image.
        if (width, height) != struct.unpack_from(">II", png, 16) or storage != 0 or pixel_format != 22 or mipmaps == 0:
            raise RuntimeError("Expected a mipmapped BC7 texture at its original logical size: " + entry["descriptor"])
        assets.append({**entry, "import_descriptor_sha256": hashlib.sha256(data).hexdigest(),
                       "format": "BC7_RGBA", "width": width, "height": height, "mipmaps": mipmaps,
                       "bytes": cache.stat().st_size, "sha256": sha(cache)})
    return assets


def allowed(name):
    path = PurePosixPath(name)
    if name in CORE or name in LOCALIZATION: return True
    if name.startswith("assets/localization/"): return path.suffix == ".json"
    if name.startswith("content/"): return path.suffix == ".json"
    if name.startswith("scripts/"): return path.suffix in {".gd", ".gdshader", ".uid"}
    if name.startswith("scenes/"): return path.suffix == ".tscn"
    if path.parent == PurePosixPath("assets") or name.startswith("assets/ui/"):
        return "_raw" not in name and "/atlases/" not in name and name.endswith((".png", ".png.import"))
    return name.startswith(RUNTIME) and "_raw" not in name and name.endswith((".png", ".png.import", ".tres"))

def verify_runtime_inventory(records):
    expected = {row["path"] for row in records}
    if len(expected) != len(records): raise RuntimeError("Duplicate QA runtime paths")
    current = {name for name in sources() if allowed(name) and name != DERIVED}
    if current != expected:
        raise RuntimeError("Runtime source inventory changed since QA: added=" + repr(sorted(current - expected)) + "; removed=" + repr(sorted(expected - current)))

def package_archive(run, windows):
    archive = run / "LiangshanHeroes_Steam_candidate.zip"
    if archive.exists(): raise RuntimeError("Refusing to overwrite a candidate archive")
    sources = [(p, p.relative_to(windows).as_posix()) for p in sorted(windows.rglob("*")) if p.is_file()]
    sources.append((ROOT / "vendor/godotsteam/license.md", "GODOTSTEAM_LICENSE.txt"))
    sources.append((ROOT / "vendor/steam_stats_reader/GODOT_CPP_LICENSE.md", "STEAM_STATS_READER_GODOT_CPP_LICENSE.txt"))
    rows = [{"path":name,"bytes":path.stat().st_size,"sha256":sha(path)} for path,name in sources]
    with zipfile.ZipFile(archive,"w",compression=zipfile.ZIP_DEFLATED,compresslevel=6) as output:
        for path,name in sources: output.write(path,name)
    with zipfile.ZipFile(archive) as check:
        assert set(check.namelist()) == {row["path"] for row in rows}
        for row in rows:
            digest = hashlib.sha256()
            with check.open(row["path"]) as file:
                for block in iter(lambda:file.read(1024*1024),b""): digest.update(block)
            assert digest.hexdigest() == row["sha256"]
    return {"passed":True,"path":archive.name,"bytes":archive.stat().st_size,"sha256":sha(archive),"members":rows}

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--qa-run", type=Path, required=True)
    parser.add_argument("--godot")
    parser.add_argument("--profile-root", type=Path, help="Absolute short parent for a new, exclusive private profile")
    parser.add_argument("--split-pck", action="store_true", help="Export Windows EXE and PCK side by side")
    parser.add_argument("--run", action="store_true")
    args = parser.parse_args()
    preset = "Windows Steam Split" if args.split_pck else "Windows Steam"
    profile_root = resolve_profile_root(args.profile_root)
    qa = args.qa_run.resolve()
    qa.relative_to((ROOT / ".godot/steam_integration_qa").resolve())
    proof = json.loads((qa / "receipt.json").read_text())
    if not proof.get("complete"): raise RuntimeError("A successful QA run is required")
    if proof.get("native") is not True or proof.get("native_dependencies") != native_dependencies():
        raise RuntimeError("A successful QA snapshot with these exact native dependencies is required")
    records = [row for row in proof["source_files"] if allowed(row["path"]) and row["path"] != DERIVED]
    verify_runtime_inventory(records)
    missing_localization = LOCALIZATION - {row["path"] for row in records}
    if missing_localization:
        raise RuntimeError("The successful QA snapshot must include localization inputs: " + ", ".join(sorted(missing_localization)))
    if not any(row["path"] == "scripts/run_content_identity.gd" for row in records):
        raise RuntimeError("The successful QA snapshot must include the reviewed identity provider")
    for row in records:
        if sha(ROOT / row["path"]) != row["sha256"]:
            raise RuntimeError("Source changed since QA: " + row["path"])
    if not args.run:
        print(json.dumps({"preflight":True, "source_files":len(records), "godot":str(resolve_godot(args.godot)), "profile_root":str(profile_root) if profile_root else None}))
        return
    running = subprocess.check_output(["powershell.exe", "-NoProfile", "-Command", "@(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -like 'Godot*' } | ForEach-Object { $_.Id }) | ConvertTo-Json -Compress"], text=True).strip()
    if running and json.loads(running): raise RuntimeError("Godot engine slot occupied")
    run = ROOT / ".godot/steam_candidates" / (time.strftime("%Y%m%d_%H%M%S") + "_" + uuid.uuid4().hex[:8])
    run.mkdir(parents=True)
    with LOCK.open("x", encoding="utf-8") as lock: lock.write(str(run))
    receipt = {"complete":False, "kind":"windows_steam_feature_candidate", "qa_run":str(qa.relative_to(ROOT)),
               "qa_receipt_sha256":sha(qa / "receipt.json"), "source_head":proof["source_head"],
               "builder_sha256":sha(Path(__file__)), "probe_sha256":sha(ROOT / "tools/steam_package_probe.gd"),
               "source_files":records, "steps":[], "uploaded":False, "live_steam_tested":False}
    child = None
    try:
        project = run / "project"
        for row in records:
            dest = project / row["path"]
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(ROOT / row["path"], dest)
            if sha(dest) != row["sha256"]: raise RuntimeError("Source changed during copy")
        shutil.copytree(qa / "project/.godot/imported", project / ".godot/imported")
        prepared_surfaces = prepare_windows_surface_imports(project)
        prepared_map_portraits = prepare_windows_map_portraits(project)
        prepared_portraits = prepare_windows_opening_portraits(project)
        prepared_combat_textures = prepare_windows_combat_textures(project)
        receipt["native_dependencies"] = install_native(project)
        if receipt["native_dependencies"] != proof["native_dependencies"]:
            raise RuntimeError("Native dependencies changed after QA")
        receipt["native_provenance"] = receipt["native_dependencies"]["godotsteam"]
        env = os.environ.copy()
        for key in list(env):
            if key.endswith(("_TEST", "_QA", "_AUDIT")) or key in {"LEVEL", "SCENARIO", "CUSTOM_DEFENSE", "SKIRMISH", "SKIRMISH_AI", "ARENA", "SCREENSHOT_DIR"}:
                env.pop(key)
        template = Path(os.environ["APPDATA"]) / "Godot/export_templates/4.6.3.stable/windows_release_x86_64.exe"
        profile = create_private_profile(run, profile_root)
        receipt["private_profile"] = str(profile)
        for key in ["APPDATA", "LOCALAPPDATA", "TEMP", "TMP"]:
            private = profile / key.lower()
            private.mkdir()
            env[key] = str(private)
        target = Path(env["APPDATA"]) / "Godot/export_templates/4.6.3.stable/windows_release_x86_64.exe"
        target.parent.mkdir(parents=True)
        shutil.copyfile(template, target)
        receipt["template_sha256"] = sha(target)
        engine = str(resolve_godot(args.godot))
        receipt["godot_sha256"] = sha(Path(engine))
        catalog_sha256 = sha(project / "assets/localization/manifest.json")
        receipt["localization_catalog_sha256"] = catalog_sha256
        env.update(STEAM_DISABLED="1", CONTENT_UPDATE_NO_AUTO="1", STEAM_PACKAGE_REPORT=str(run / "package_report.json"),
                   LSH_QA_CATALOG_SHA=catalog_sha256)
        windows = run / "windows"
        windows.mkdir()
        exe = windows / "LiangshanHeroes.exe"
        receipt["identity_seed"] = seed(project)
        identity_generation = None
        receipt["export_preset"] = preset
        commands = [
            ("import", [engine,"--headless","--path",str(project),"--editor","--import"]),
            ("export", [engine,"--headless","--path",str(project),"--export-release",preset,str(exe)]),
        ]
        for name, command in commands:
            print("RUN " + name + " " + str(run), flush=True)
            started = time.time()
            with (run / (name + ".log")).open("wb") as log:
                child = subprocess.Popen(command, cwd=windows, env=env, stdout=log, stderr=subprocess.STDOUT, creationflags=subprocess.CREATE_NO_WINDOW)
                try: code = child.wait(timeout=600)
                except BaseException:
                    child.kill(); child.wait(timeout=30); raise
            text = (run / (name + ".log")).read_text(encoding="utf-8", errors="replace")
            receipt["steps"].append({"name":name,"exit_code":code,"seconds":round(time.time()-started,2)})
            errors = [line for line in text.splitlines() if any(word in line for word in ["SCRIPT ERROR", "ERROR:", "Parse Error"])]
            if code or errors: raise RuntimeError(name + " failed: " + "\n".join(errors))
            if name == "import":
                receipt["windows_surface_imports"] = windows_surface_import_receipt(project, prepared_surfaces)
                receipt["windows_opening_portraits"] = windows_opening_portrait_receipt(project, prepared_portraits)
                receipt["windows_map_portraits"] = _windows_texture_import_receipt(project, prepared_map_portraits, 0)
                receipt["windows_combat_textures"] = windows_combat_texture_receipt(project, prepared_combat_textures)
                identity_generation = generate(project)
                with (run / "content_identity_generation.json").open("x", encoding="utf-8") as output:
                    output.write(json.dumps(identity_generation, indent=2) + "\n")
                receipt["content_identity"] = identity_generation
            else:
                verify_generated(project, identity_generation)
                if receipt["windows_surface_imports"] != windows_surface_import_receipt(project, prepared_surfaces):
                    raise RuntimeError("Windows ground texture imports changed during export")
                if receipt["windows_opening_portraits"] != windows_opening_portrait_receipt(project, prepared_portraits):
                    raise RuntimeError("Windows opening portrait imports changed during export")
                if receipt["windows_map_portraits"] != _windows_texture_import_receipt(project, prepared_map_portraits, 0):
                    raise RuntimeError("Windows campaign map portraits changed during export")
                if receipt["windows_combat_textures"] != windows_combat_texture_receipt(project, prepared_combat_textures):
                    raise RuntimeError("Windows combat texture imports changed during export")
        pack = exe.with_suffix(".pck")
        if pack.is_file() != args.split_pck:
            raise RuntimeError("Exported payload layout does not match the selected preset")
        verification = verify(run, windows, Path(engine), env, records)
        receipt["steps"].extend(verification["steps"])
        receipt["verification"] = verification
        identity_util = identity_utilities()
        identity_source_guard = identity_util.load_helper(identity_util.GUARD, identity_util.GUARD_SHA, "identity_export_source_guard")
        real_user = Path(os.environ["APPDATA"]) / "Godot/app_userdata" / identity_source_guard.project_name(ROOT)
        identity_players_before = identity_util.tree(real_user)
        identity_sources_before = identity_source_guard.source_receipt(ROOT)
        identity_util.save(run / "identity_players_before.json", identity_players_before)
        identity_util.save(run / "identity_sources_before.json", identity_sources_before)
        def identity_guard():
            if LOCK.read_text(encoding="utf-8") != str(run): raise RuntimeError("Identity probe lost builder lock")
            if identity_util.tree(real_user) != identity_players_before: raise RuntimeError("Real player profile changed")
            if identity_source_guard.source_receipt(ROOT) != identity_sources_before: raise RuntimeError("Production source changed")
            verify_runtime_inventory(records)
            if native_dependencies() != receipt["native_dependencies"]: raise RuntimeError("Native dependencies changed during export")
            for row in records:
                if sha(ROOT / row["path"]) != row["sha256"]: raise RuntimeError("Production source changed before identity probe")
            verify_generated(project, identity_generation)
        for probe_stage, probe_pack in [("source_identity_probe", None), ("content_identity_probe", pack if args.split_pck else exe)]:
            receipt["identity_probe_exit_unconfirmed"] = True
            try:
                receipt[probe_stage] = probe_content_identity(project, probe_pack, Path(engine), run / probe_stage, env, identity_generation["identity"], identity_guard)
            finally:
                process_path = run / probe_stage / "process_receipt.json"
                if process_path.is_file():
                    process = json.loads(process_path.read_text(encoding="utf-8"))
                    receipt["identity_probe_exit_unconfirmed"] = process["child_started"] and not process["child_exit_confirmed"]
        identity_guard()
        identity_util.save(run / "identity_players_after.json", identity_util.tree(real_user))
        identity_util.save(run / "identity_sources_after.json", identity_source_guard.source_receipt(ROOT))
        for expected in ["steam_api64.dll", "libgodotsteam.windows.template_release.x86_64.dll"]:
            found = list(windows.rglob(expected))
            if len(found) != 1 or sha(found[0]) != sha(ROOT / "vendor/godotsteam/win64" / expected):
                raise RuntimeError("Native export dependency missing or changed: " + expected)
        reader = windows / "steam_stats_reader.dll"
        if not reader.is_file() or sha(reader) != sha(ROOT / "vendor/steam_stats_reader/win64/steam_stats_reader.dll"):
            raise RuntimeError("Reader export dependency missing or changed")
        receipt["outputs"] = [{"path":p.relative_to(windows).as_posix(),"bytes":p.stat().st_size,"sha256":sha(p)} for p in sorted(windows.rglob("*")) if p.is_file()]
        for row in records:
            if sha(ROOT / row["path"]) != row["sha256"]: raise RuntimeError("Source changed during export")
            if not row["path"].endswith(".import") and sha(project / row["path"]) != row["sha256"]:
                raise RuntimeError("Exporter changed production source: " + row["path"])
        receipt["checks"] = verification["checks"]
        receipt["archive"] = package_archive(run, windows)
        verify_runtime_inventory(records)
        if native_dependencies() != receipt["native_dependencies"]: raise RuntimeError("Native dependencies changed during packaging")
        receipt["complete"] = True
    finally:
        if child is not None and child.poll() is None: child.kill(); child.wait(timeout=30)
        (run / "receipt.json").write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
        if not receipt.get("identity_probe_exit_unconfirmed", False) and LOCK.read_text(encoding="utf-8") == str(run): LOCK.unlink()
        print(json.dumps({"complete":receipt["complete"],"run":str(run),"checks":receipt.get("checks",0)}), flush=True)

if __name__ == "__main__": main()
