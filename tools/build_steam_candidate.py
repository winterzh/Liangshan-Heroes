"""Export a private Windows Steam feature candidate from a successful QA snapshot.

No upload or publication; this is not the commercial artwork/readiness gate.
The runtime allowlist includes the reviewed four-language catalog and font.
"""
from pathlib import Path, PurePosixPath
import argparse
import hashlib
import importlib.util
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
from verify_audio_provenance import validate_audio_manifest, MANIFEST_REL as AUDIO_MANIFEST_REL

DERIVED = "scripts/run_build_identity.gd"
LARGE_LEDGER_THRESHOLD_BYTES = 10 * 1024 * 1024
IDENTITY_CONTRACT_FILES = (
    "tools/contracts/run_content_identity_20260907/build_identity.py",
    "tools/contracts/run_content_identity_20260907/probe_runner.py",
    "tools/contracts/run_content_identity_20260907/pck_probe.gd",
    "qa/run_gameplay_rng_20260907/sources/run_gameplay_rng_r1/run_qa.py.txt",
    "qa/run_gameplay_rng_20260907/dependencies/scratchpad/separation_sections_diag/frozen/process_safety.py.txt",
    "qa/run_gameplay_rng_20260907/dependencies/tools/run_reduced_effects_qa.py.txt",
)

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
    # The classic opening prefetch cycles these eight backing textures
    # between the arena and the AI battle. Preserve each original mip policy.
    "guan_dao_hurt",
    "guan_gong_hurt",
    "siege_cata_walk",
    "siege_cata_attack",
    "siege_cata_idle",
    # These are first seen mid-fight. Skip image decoding on the first draw
    # without adding more sheets to the persistent opening cache.
    "siege_cata_death",
    "guan_zhanzi_idle",
    "guan_zhanzi_walk",
    "guan_zhanzi_attack",
    "guan_zhanzi_hurt",
    "guan_zhanzi_death",
)

WINDOWS_SINGLE_LEVEL_ATLASES = frozenset({
    "assets/characters/art_full_20260916/guan_dao_hurt_direction4.png.import",
    "assets/characters/art_full_20260916/guan_gong_hurt_direction4.png.import",
})


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def _load_python_module(module_name, path):
    spec = importlib.util.spec_from_file_location(module_name, str(path))
    if spec is None or spec.loader is None:
        raise RuntimeError("Unable to load Python helper: " + str(path))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def load_identity_contracts(root=ROOT):
    """Load frozen content-identity helpers from checkout or tracked Git HEAD cache.

    Supports both full checkouts and sparse checkouts where tools/contracts/ or qa/
    are omitted from the working tree, with zero dependency on external temp folders.
    """
    root = Path(root).resolve()
    on_disk = all((root / rel).is_file() for rel in IDENTITY_CONTRACT_FILES)
    if on_disk:
        base_root = root
        source_kind = "working_tree"
        hashes = {rel: sha(root / rel) for rel in IDENTITY_CONTRACT_FILES}
    else:
        base_root = root / ".godot/identity_contract_cache"
        source_kind = "git_head_cache"
        hashes = {}
        for rel in IDENTITY_CONTRACT_FILES:
            raw = subprocess.check_output(["git", "show", "HEAD:" + rel], cwd=root)
            dest = base_root / rel
            dest.parent.mkdir(parents=True, exist_ok=True)
            if not dest.is_file() or dest.read_bytes() != raw:
                dest.write_bytes(raw)
            digest = hashlib.sha256(raw).hexdigest()
            if sha(dest) != digest:
                raise RuntimeError("Identity contract cache drift: " + rel)
            hashes[rel] = digest

    build_path = base_root / IDENTITY_CONTRACT_FILES[0]
    probe_path = base_root / IDENTITY_CONTRACT_FILES[1]
    build_identity = _load_python_module("lsh_identity_build_identity", build_path)
    probe_runner = _load_python_module("lsh_identity_probe_runner", probe_path)
    if build_identity.DERIVED != DERIVED:
        raise RuntimeError("Unexpected derived identity path: " + str(build_identity.DERIVED))

    if not on_disk:
        probe_runner.BASE = base_root / IDENTITY_CONTRACT_FILES[3]
        raw_utilities = probe_runner.utilities
        helper_path = base_root / IDENTITY_CONTRACT_FILES[4]
        guard_path = base_root / IDENTITY_CONTRACT_FILES[5]

        def _bound_utilities():
            util = raw_utilities()
            util.ROOT = root
            util.LOCK = root / ".godot/redraw_rejection_source.lock"
            util.HELPER = helper_path
            util.GUARD = guard_path
            return util

        probe_runner.utilities = _bound_utilities

    # Smoke-validate frozen utility hashes immediately (pure read-only verification).
    probe_runner.utilities()
    provenance = {
        "source": source_kind,
        "base_dir": str(base_root.relative_to(root).as_posix()) if base_root != root else ".",
        "files": hashes,
    }
    return build_identity, probe_runner, provenance


def discover_gdignore_dirs(paths=None):
    """Return sorted POSIX directory paths containing a .gdignore marker."""
    if paths is None:
        paths = sources()
    dirs = set()
    for name in paths:
        posix = PurePosixPath(name)
        if posix.name == ".gdignore":
            parent = posix.parent.as_posix()
            dirs.add(parent)
    return tuple(sorted(dirs))


def is_under_gdignore(name, gdignore_dirs):
    """Return True if a POSIX relative path lies inside any .gdignore directory."""
    if not gdignore_dirs:
        return False
    for directory in gdignore_dirs:
        if directory == "." or name == directory or name.startswith(directory + "/"):
            return True
    return False


def _referenced_import_artifacts_from_bytes(raw_bytes):
    artifacts = set()
    for match in re.findall(rb'"res://\.godot/imported/([^"\r\n]+)"', raw_bytes):
        artifact = match.decode("utf-8", errors="strict")
        if "/" in artifact or "\\" in artifact or artifact in ("", ".", ".."):
            raise RuntimeError("Invalid .godot/imported reference: " + artifact)
        artifacts.add(artifact)
    return artifacts


def referenced_import_artifacts(project, records):
    """Collect every .godot/imported artifact referenced by staged *.import files."""
    project = Path(project)
    referenced = set()
    for row in records:
        rel = row["path"] if isinstance(row, dict) else row
        if not rel.endswith(".import"):
            continue
        descriptor = project / rel
        if not descriptor.is_file():
            raise RuntimeError("Missing staged import descriptor: " + rel)
        referenced.update(_referenced_import_artifacts_from_bytes(descriptor.read_bytes()))
    return referenced


def _md5_candidates_for_artifact(artifact):
    candidates = {Path(artifact).stem + ".md5"}
    match = re.match(r"^(.+?-[0-9a-f]{32})", artifact)
    if match:
        candidates.add(match.group(1) + ".md5")
    return candidates


def seed_referenced_imported_cache(source_imported, dest_imported, project, records):
    """Copy only .godot/imported files referenced by staged .import descriptors."""
    source_imported = Path(source_imported)
    dest_imported = Path(dest_imported)
    dest_imported.mkdir(parents=True, exist_ok=True)
    referenced = referenced_import_artifacts(project, records)
    needed_md5 = set()
    for artifact in referenced:
        needed_md5.update(_md5_candidates_for_artifact(artifact))

    copied_artifacts = 0
    copied_md5 = 0
    missing_artifacts = 0
    copied_bytes = 0
    copied_names = set()

    for artifact in sorted(referenced):
        src = source_imported / artifact
        if src.is_file():
            dst = dest_imported / artifact
            shutil.copyfile(src, dst)
            copied_artifacts += 1
            copied_bytes += dst.stat().st_size
            copied_names.add(artifact)
        else:
            missing_artifacts += 1

    for md5_name in sorted(needed_md5):
        src = source_imported / md5_name
        if src.is_file() and md5_name not in copied_names:
            dst = dest_imported / md5_name
            shutil.copyfile(src, dst)
            copied_md5 += 1
            copied_bytes += dst.stat().st_size
            copied_names.add(md5_name)

    total_source_files = sum(1 for item in source_imported.iterdir() if item.is_file()) if source_imported.is_dir() else 0
    return {
        "referenced_artifacts": len(referenced),
        "copied_artifacts": copied_artifacts,
        "copied_md5": copied_md5,
        "missing_artifacts": missing_artifacts,
        "source_total_files": total_source_files,
        "skipped_unreferenced_files": max(0, total_source_files - len(copied_names)),
        "copied_bytes": copied_bytes,
    }


def classify_size_category(path):
    if path.startswith("assets/characters/"):
        return "characters"
    if path.startswith("assets/campaign/environment/"):
        return "campaign_environment"
    if path.startswith("assets/campaign/portraits/"):
        return "campaign_portraits"
    if path.startswith("assets/campaign/objects/"):
        return "campaign_objects"
    if path.startswith("assets/campaign/anim/"):
        return "campaign_anim"
    if path.startswith("assets/anim/"):
        return "anim"
    if path.startswith("assets/ui/") or PurePosixPath(path).parent == PurePosixPath("assets"):
        return "ui"
    if path.startswith("assets/vfx/"):
        return "vfx"
    if path.startswith("assets/fonts/"):
        return "fonts"
    if path.startswith("assets/localization/"):
        return "localization"
    if path.startswith("assets/audio/"):
        return "audio"
    if path.startswith(("scripts/", "scenes/", "content/")) or path in CORE:
        return "scripts_scenes_content"
    return "other"


def classify_size_group(path):
    parts = PurePosixPath(path).parts
    if len(parts) >= 4 and parts[:2] == ("assets", "campaign"):
        return "/".join(parts[:4])
    if len(parts) >= 3 and parts[0] == "assets":
        return "/".join(parts[:3])
    if len(parts) >= 2:
        return "/".join(parts[:2])
    return parts[0]


def build_size_ledger(records, source_root, imported_dir=None, windows_dir=None,
                      large_threshold_bytes=LARGE_LEDGER_THRESHOLD_BYTES):
    """Produce a deterministic category/group size ledger and >10 MiB breakdown."""
    source_root = Path(source_root)
    categories = {}
    groups = {}
    large_files = []
    total_source_bytes = 0
    for row in records:
        rel = row["path"] if isinstance(row, dict) else row
        size = (source_root / rel).stat().st_size
        total_source_bytes += size
        cat = classify_size_category(rel)
        entry = categories.setdefault(cat, {"files": 0, "bytes": 0})
        entry["files"] += 1
        entry["bytes"] += size
        grp = classify_size_group(rel)
        g_entry = groups.setdefault(grp, {"group": grp, "category": cat, "files": 0, "bytes": 0})
        g_entry["files"] += 1
        g_entry["bytes"] += size
        if size > large_threshold_bytes:
            large_files.append({"path": rel, "category": cat, "bytes": size, "mib": round(size / 1048576, 2)})

    sorted_categories = {}
    for cat, stats in sorted(categories.items(), key=lambda kv: (-kv[1]["bytes"], kv[0])):
        sorted_categories[cat] = {
            "files": stats["files"],
            "bytes": stats["bytes"],
            "mib": round(stats["bytes"] / 1048576, 2),
        }

    large_groups = [
        {**g, "mib": round(g["bytes"] / 1048576, 2)}
        for g in sorted(groups.values(), key=lambda item: (-item["bytes"], item["group"]))
        if g["bytes"] > large_threshold_bytes
    ]
    large_files.sort(key=lambda item: (-item["bytes"], item["path"]))

    ledger = {
        "schema": 1,
        "large_threshold_bytes": large_threshold_bytes,
        "staged_source_files": len(records),
        "staged_source_bytes": total_source_bytes,
        "staged_source_mib": round(total_source_bytes / 1048576, 2),
        "categories": sorted_categories,
        "large_groups_over_threshold": large_groups,
        "large_files_over_threshold": large_files,
    }

    if imported_dir is not None and Path(imported_dir).is_dir():
        imp_files = [p for p in Path(imported_dir).iterdir() if p.is_file()]
        imp_bytes = sum(p.stat().st_size for p in imp_files)
        ledger["imported_cache"] = {
            "files": len(imp_files),
            "bytes": imp_bytes,
            "mib": round(imp_bytes / 1048576, 2),
        }

    if windows_dir is not None and Path(windows_dir).is_dir():
        outputs = []
        total_out = 0
        for p in sorted(Path(windows_dir).rglob("*")):
            if p.is_file():
                sz = p.stat().st_size
                total_out += sz
                outputs.append({"path": p.relative_to(windows_dir).as_posix(), "bytes": sz, "mib": round(sz / 1048576, 2)})
        ledger["windows_outputs"] = {
            "files": outputs,
            "total_bytes": total_out,
            "total_mib": round(total_out / 1048576, 2),
        }
    return ledger


def _sparse_source_receipt(root, records):
    """Deterministic production-source guard compatible with sparse checkouts."""
    root = Path(root)
    watched = sorted(set(sources()) | {row["path"] for row in records} | {
        "tools/build_steam_candidate.py",
        "tools/steam_package_probe.gd",
        "tools/steam_candidate_verification.py",
    })
    rows = {rel: sha(root / rel) for rel in watched}
    return {
        "mode": "sparse_checkout_runtime_guard",
        "file_count": len(rows),
        "combined_sha256": hashlib.sha256(json.dumps(rows, sort_keys=True).encode("utf-8")).hexdigest(),
    }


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
    descriptors = windows_combat_texture_descriptors(project)
    if not WINDOWS_SINGLE_LEVEL_ATLASES.issubset(descriptors):
        raise RuntimeError("Missing shared directional atlas in Windows combat animations")
    prepared = []
    for single_level, mip_setting in ((False, b"true"), (True, b"false")):
        group = [path for path in descriptors if (path in WINDOWS_SINGLE_LEVEL_ATLASES) == single_level]
        prepared.extend(_prepare_windows_texture_imports(
            project, group, b"compress/mode", b"0", b"2", mip_setting))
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
        needs_mips = entry["descriptor"] not in WINDOWS_SINGLE_LEVEL_ATLASES
        expected = struct.unpack_from(">II", png, 16)
        # Five existing portrait sheets use a 768 px import cap. Preserve the
        # authored atlas coordinates at 512 x 768, including the supplement.
        if entry["descriptor"].startswith("assets/characters/guan_zhanzi_direction4_20260915/") and expected == (1024, 1536):
            if not re.search(rb"(?m)^process/size_limit=768\r?$", data):
                raise RuntimeError("Unexpected import cap: " + entry["descriptor"])
            expected = (512, 768)
        if ((width, height) != expected or storage != 0
                or pixel_format != 22 or bool(mipmaps) != needs_mips):
            raise RuntimeError("Expected BC7 with original logical size and mip policy: " + entry["descriptor"])
        assets.append({**entry, "import_descriptor_sha256": hashlib.sha256(data).hexdigest(),
                       "format": "BC7_RGBA", "width": width, "height": height, "mipmaps": mipmaps,
                       "bytes": cache.stat().st_size, "sha256": sha(cache)})
    return assets


def allowed(name, gdignore_dirs=None):
    if gdignore_dirs is None:
        gdignore_dirs = discover_gdignore_dirs()
    if is_under_gdignore(name, gdignore_dirs):
        return False
    path = PurePosixPath(name)
    if name in CORE or name in LOCALIZATION: return True
    if name.startswith("assets/localization/"): return path.suffix == ".json"
    if name.startswith("content/"): return path.suffix == ".json"
    if name.startswith("scripts/"): return path.suffix in {".gd", ".gdshader", ".uid"}
    if name.startswith("scenes/"): return path.suffix == ".tscn"
    if path.parent == PurePosixPath("assets") or name.startswith("assets/ui/"):
        return "_raw" not in name and "/atlases/" not in name and name.endswith((".png", ".png.import"))
    if name == AUDIO_MANIFEST_REL:
        return True
    if name.startswith("assets/audio/"):
        return "_raw" not in name and name.endswith((".ogg", ".ogg.import", ".wav", ".wav.import"))
    return name.startswith(RUNTIME) and "_raw" not in name and name.endswith((".png", ".png.import", ".tres"))


def validate_staged_audio(root, records, require_import=True):
    """Validate audio provenance, budget, and ensure all declared audio assets are staged."""
    report = validate_audio_manifest(root, AUDIO_MANIFEST_REL, require_import=require_import)
    if not report.get("passed"):
        raise RuntimeError("Audio provenance check failed: " + "; ".join(report.get("errors", [])))
    staged_paths = {row["path"] if isinstance(row, dict) else row for row in records}
    if AUDIO_MANIFEST_REL not in staged_paths:
        raise RuntimeError("Staged candidate inventory is missing " + AUDIO_MANIFEST_REL)
    missing_staged = []
    for rel in report.get("declared_paths", []):
        if rel not in staged_paths:
            missing_staged.append(rel)
        if require_import and (rel + ".import") not in staged_paths:
            missing_staged.append(rel + ".import")
    if missing_staged:
        raise RuntimeError("Declared audio assets missing from candidate staging: " + ", ".join(missing_staged))
    return report

def verify_runtime_inventory(records, gdignore_dirs=None, current_sources=None):
    expected = {row["path"] for row in records}
    if len(expected) != len(records): raise RuntimeError("Duplicate QA runtime paths")
    if current_sources is None:
        current_sources = sources()
    active_gdignore = discover_gdignore_dirs(current_sources)
    if gdignore_dirs is not None and tuple(gdignore_dirs) != active_gdignore:
        raise RuntimeError("Active .gdignore directory set changed since QA: before=" + repr(list(gdignore_dirs)) + "; after=" + repr(list(active_gdignore)))
    leaked = sorted(p for p in expected if is_under_gdignore(p, active_gdignore))
    if leaked:
        raise RuntimeError("Ignored .gdignore paths leaked into runtime inventory: " + repr(leaked[:10]))
    current = {name for name in current_sources if allowed(name, active_gdignore) and name != DERIVED}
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

def wait_for_engine(seconds):
    """Optionally queue behind unrelated tests. The existing launch checks still apply."""
    if not seconds:
        return False
    from run_windows_campaign_entries import activity

    deadline = time.monotonic() + seconds
    waiting = False
    while activity():
        if not waiting:
            print("WAIT for a free Windows engine slot", flush=True)
            waiting = True
        if time.monotonic() >= deadline:
            raise RuntimeError("Timed out waiting for the Windows engine slot")
        time.sleep(0.5)
    return waiting


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--qa-run", type=Path)
    parser.add_argument("--godot")
    parser.add_argument("--profile-root", type=Path, help="Absolute short parent for a new, exclusive private profile")
    parser.add_argument("--split-pck", action="store_true", help="Export Windows EXE and PCK side by side")
    parser.add_argument("--audit-inventory", action="store_true", help="Read-only inventory, .gdignore, toolchain, and size-ledger audit")
    parser.add_argument("--run", action="store_true")
    parser.add_argument("--wait-for-engine", type=int, default=0, metavar="SECONDS",
                        help="Maximum queue time at each engine check. Default fails immediately.")
    args = parser.parse_args()
    if args.wait_for_engine < 0:
        parser.error("--wait-for-engine must be nonnegative")

    if args.audit_inventory:
        all_sources = sources()
        gdignore_dirs = discover_gdignore_dirs(all_sources)
        staged = [name for name in all_sources if allowed(name, gdignore_dirs) and name != DERIVED]
        leaked = [name for name in staged if is_under_gdignore(name, gdignore_dirs)]
        if leaked:
            raise RuntimeError("Ignored paths leaked into audit inventory: " + repr(leaked[:10]))
        _, _, contracts_provenance = load_identity_contracts(ROOT)
        audio_provenance = validate_staged_audio(ROOT, staged)
        ledger = build_size_ledger(staged, ROOT)
        print(json.dumps({
            "audit_inventory": True,
            "total_sources": len(all_sources),
            "gdignore_dirs_count": len(gdignore_dirs),
            "staged_runtime_files": len(staged),
            "gdignore_leaks": len(leaked),
            "audio_provenance": audio_provenance,
            "identity_contracts": contracts_provenance,
            "size_ledger": ledger,
        }, ensure_ascii=False, indent=2))
        return

    if args.qa_run is None:
        parser.error("--qa-run is required unless --audit-inventory is specified")

    preset = "Windows Steam Split" if args.split_pck else "Windows Steam"
    profile_root = resolve_profile_root(args.profile_root)
    qa = args.qa_run.resolve()
    qa.relative_to((ROOT / ".godot/steam_integration_qa").resolve())
    proof = json.loads((qa / "receipt.json").read_text())
    if not proof.get("complete"): raise RuntimeError("A successful QA run is required")
    if proof.get("native") is not True or proof.get("native_dependencies") != native_dependencies():
        raise RuntimeError("A successful QA snapshot with these exact native dependencies is required")
    gdignore_dirs = discover_gdignore_dirs([row["path"] for row in proof["source_files"]])
    records = [row for row in proof["source_files"] if allowed(row["path"], gdignore_dirs) and row["path"] != DERIVED]
    verify_runtime_inventory(records, gdignore_dirs)
    missing_localization = LOCALIZATION - {row["path"] for row in records}
    if missing_localization:
        raise RuntimeError("The successful QA snapshot must include localization inputs: " + ", ".join(sorted(missing_localization)))
    audio_provenance = validate_staged_audio(ROOT, records)
    if not any(row["path"] == "scripts/run_content_identity.gd" for row in records):
        raise RuntimeError("The successful QA snapshot must include the reviewed identity provider")
    for row in records:
        if sha(ROOT / row["path"]) != row["sha256"]:
            raise RuntimeError("Source changed since QA: " + row["path"])
    build_identity, probe_runner, contracts_provenance = load_identity_contracts(ROOT)
    seed = build_identity.seed
    generate = build_identity.generate
    verify_generated = build_identity.verify_generated
    probe_content_identity = probe_runner.run_locked
    identity_utilities = probe_runner.utilities
    if not args.run:
        ledger = build_size_ledger(records, ROOT)
        print(json.dumps({
            "preflight": True,
            "source_files": len(records),
            "gdignore_dirs_count": len(gdignore_dirs),
            "identity_contracts_source": contracts_provenance["source"],
            "audio_declared_assets": audio_provenance["declared_assets"],
            "audio_commercial_status": audio_provenance["commercial_delivery_status"],
            "staged_source_mib": ledger["staged_source_mib"],
            "large_groups_count": len(ledger["large_groups_over_threshold"]),
            "godot": str(resolve_godot(args.godot)),
            "profile_root": str(profile_root) if profile_root else None,
        }))
        return
    wait_for_engine(args.wait_for_engine)
    running = subprocess.check_output(["powershell.exe", "-NoProfile", "-Command", "@(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -like 'Godot*' } | ForEach-Object { $_.Id }) | ConvertTo-Json -Compress"], text=True).strip()
    if running and json.loads(running): raise RuntimeError("Godot engine slot occupied")
    run = ROOT / ".godot/steam_candidates" / (time.strftime("%Y%m%d_%H%M%S") + "_" + uuid.uuid4().hex[:8])
    run.mkdir(parents=True)
    with LOCK.open("x", encoding="utf-8") as lock: lock.write(str(run))
    receipt = {"complete":False, "kind":"windows_steam_feature_candidate", "qa_run":str(qa.relative_to(ROOT)),
               "qa_receipt_sha256":sha(qa / "receipt.json"), "source_head":proof["source_head"],
               "builder_sha256":sha(Path(__file__)), "probe_sha256":sha(ROOT / "tools/steam_package_probe.gd"),
               "identity_contracts":contracts_provenance, "audio_provenance":audio_provenance,
               "gdignore_dirs":list(gdignore_dirs),
               "source_files":records, "steps":[], "uploaded":False, "live_steam_tested":False}
    child = None
    try:
        project = run / "project"
        for row in records:
            dest = project / row["path"]
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(ROOT / row["path"], dest)
            if sha(dest) != row["sha256"]: raise RuntimeError("Source changed during copy")
        receipt["imported_cache_seeding"] = seed_referenced_imported_cache(
            qa / "project/.godot/imported", project / ".godot/imported", project, records)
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
        use_full_source_guard = (ROOT / "tools/contracts/reduced_effects").is_dir()
        def current_source_receipt():
            return identity_source_guard.source_receipt(ROOT) if use_full_source_guard else _sparse_source_receipt(ROOT, records)
        identity_players_before = identity_util.tree(real_user)
        identity_sources_before = current_source_receipt()
        identity_util.save(run / "identity_players_before.json", identity_players_before)
        identity_util.save(run / "identity_sources_before.json", identity_sources_before)
        def identity_guard():
            if LOCK.read_text(encoding="utf-8") != str(run): raise RuntimeError("Identity probe lost builder lock")
            if identity_util.tree(real_user) != identity_players_before: raise RuntimeError("Real player profile changed")
            if current_source_receipt() != identity_sources_before: raise RuntimeError("Production source changed")
            verify_runtime_inventory(records, gdignore_dirs)
            if native_dependencies() != receipt["native_dependencies"]: raise RuntimeError("Native dependencies changed during export")
            for row in records:
                if sha(ROOT / row["path"]) != row["sha256"]: raise RuntimeError("Production source changed before identity probe")
            verify_generated(project, identity_generation)
        def checked_launch():
            identity_guard()
            # A new run can start during export or hashing. Revalidate the
            # snapshot after a wait. The frozen runner checks exclusivity too.
            if wait_for_engine(args.wait_for_engine):
                identity_guard()

        for probe_stage, probe_pack in [("source_identity_probe", None), ("content_identity_probe", pack if args.split_pck else exe)]:
            receipt["identity_probe_exit_unconfirmed"] = True
            try:
                receipt[probe_stage] = probe_content_identity(project, probe_pack, Path(engine), run / probe_stage, env, identity_generation["identity"], checked_launch)
            finally:
                process_path = run / probe_stage / "process_receipt.json"
                if process_path.is_file():
                    process = json.loads(process_path.read_text(encoding="utf-8"))
                    receipt["identity_probe_exit_unconfirmed"] = process["child_started"] and not process["child_exit_confirmed"]
        identity_guard()
        identity_util.save(run / "identity_players_after.json", identity_util.tree(real_user))
        identity_util.save(run / "identity_sources_after.json", current_source_receipt())
        for expected in ["steam_api64.dll", "libgodotsteam.windows.template_release.x86_64.dll"]:
            found = list(windows.rglob(expected))
            if len(found) != 1 or sha(found[0]) != sha(ROOT / "vendor/godotsteam/win64" / expected):
                raise RuntimeError("Native export dependency missing or changed: " + expected)
        reader = windows / "steam_stats_reader.dll"
        if not reader.is_file() or sha(reader) != sha(ROOT / "vendor/steam_stats_reader/win64/steam_stats_reader.dll"):
            raise RuntimeError("Reader export dependency missing or changed")
        receipt["outputs"] = [{"path":p.relative_to(windows).as_posix(),"bytes":p.stat().st_size,"sha256":sha(p)} for p in sorted(windows.rglob("*")) if p.is_file()]
        size_ledger = build_size_ledger(records, project, imported_dir=project / ".godot/imported", windows_dir=windows)
        (run / "size_ledger.json").write_text(json.dumps(size_ledger, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        receipt["size_ledger"] = size_ledger
        for row in records:
            if sha(ROOT / row["path"]) != row["sha256"]: raise RuntimeError("Source changed during export")
            if not row["path"].endswith(".import") and sha(project / row["path"]) != row["sha256"]:
                raise RuntimeError("Exporter changed production source: " + row["path"])
        receipt["checks"] = verification["checks"]
        receipt["archive"] = package_archive(run, windows)
        verify_runtime_inventory(records, gdignore_dirs)
        if native_dependencies() != receipt["native_dependencies"]: raise RuntimeError("Native dependencies changed during packaging")
        receipt["complete"] = True
    finally:
        if child is not None and child.poll() is None: child.kill(); child.wait(timeout=30)
        (run / "receipt.json").write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
        if not receipt.get("identity_probe_exit_unconfirmed", False) and LOCK.read_text(encoding="utf-8") == str(run): LOCK.unlink()
        print(json.dumps({"complete":receipt["complete"],"run":str(run),"checks":receipt.get("checks",0)}), flush=True)

if __name__ == "__main__": main()
