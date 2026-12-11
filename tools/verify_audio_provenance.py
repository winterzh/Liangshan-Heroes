"""Validate assets/audio/manifest.json provenance, checksums, imports, and 45 MiB budget."""
from __future__ import annotations

from pathlib import Path, PurePosixPath
import argparse
import hashlib
import json
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
MANIFEST_REL = "assets/audio/manifest.json"
MAX_BUDGET_BYTES = 45 * 1024 * 1024  # 45 MiB = 47,185,920 bytes
ALLOWED_SFX_SLOTS = {"select", "order", "cant", "alert", "hit", "complete"}
ALLOWED_BGM_MOODS = {"calm", "battle"}
ALLOWED_EXTS = {".ogg", ".wav"}
SHA256_RE = re.compile(r"^[0-9a-f]{64}$")
DATE_RE = re.compile(r"^\d{4}-\d{2}-\d{2}$")


def _file_sha256(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def _safe_audio_rel(rel: str) -> bool:
    if not isinstance(rel, str) or not rel or "\\" in rel or ":" in rel or rel.startswith("/"):
        return False
    parts = PurePosixPath(rel).parts
    if any(p in ("", ".", "..") for p in parts):
        return False
    return len(parts) >= 3 and parts[0] == "assets" and parts[1] == "audio" and "_raw" not in rel


def _is_under_gdignore(path: Path, audio_root: Path) -> bool:
    cur = path.parent
    while True:
        if (cur / ".gdignore").is_file():
            return True
        if cur == audio_root or cur.parent == cur:
            break
        cur = cur.parent
    return False


def validate_audio_manifest(
    root: Path = ROOT,
    manifest_rel: str = MANIFEST_REL,
    require_import: bool = True,
) -> dict:
    root = Path(root).resolve()
    manifest_path = root / manifest_rel
    errors: list[str] = []
    if not manifest_path.is_file():
        return {
            "passed": False,
            "manifest": manifest_rel,
            "errors": [f"Missing audio manifest: {manifest_rel}"],
        }

    try:
        data = json.loads(manifest_path.read_text(encoding="utf-8"))
    except Exception as exc:
        return {
            "passed": False,
            "manifest": manifest_rel,
            "errors": [f"Invalid JSON in {manifest_rel}: {exc}"],
        }

    if not isinstance(data, dict):
        errors.append("Manifest root must be a JSON object")
        return {"passed": False, "manifest": manifest_rel, "errors": errors}

    if data.get("schema") != 1:
        errors.append(f"Unsupported manifest schema: {data.get('schema')!r}")

    budget = data.get("budget_bytes")
    if not isinstance(budget, int) or budget <= 0 or budget > MAX_BUDGET_BYTES:
        errors.append(f"Invalid budget_bytes ({budget!r}); must be 1..{MAX_BUDGET_BYTES}")
        budget = MAX_BUDGET_BYTES

    assets = data.get("assets")
    if not isinstance(assets, list):
        errors.append("Manifest 'assets' must be a list")
        assets = []

    seen_ids: set[str] = set()
    seen_paths: set[str] = set()
    total_bytes = 0
    sfx_counts: dict[str, int] = {}
    bgm_counts: dict[str, int] = {}
    declared_paths: set[str] = set()

    for idx, entry in enumerate(assets):
        tag = f"assets[{idx}]"
        if not isinstance(entry, dict):
            errors.append(f"{tag}: entry must be an object")
            continue

        aid = entry.get("id")
        if not isinstance(aid, str) or not aid.strip():
            errors.append(f"{tag}: missing non-empty 'id'")
        elif aid in seen_ids:
            errors.append(f"{tag}: duplicate id '{aid}'")
        else:
            seen_ids.add(aid)

        kind = entry.get("kind")
        slot = entry.get("slot")
        if kind == "sfx":
            if slot not in ALLOWED_SFX_SLOTS:
                errors.append(f"{tag} ({aid}): invalid sfx slot '{slot}'")
            else:
                sfx_counts[slot] = sfx_counts.get(slot, 0) + 1
        elif kind == "bgm":
            if slot not in ALLOWED_BGM_MOODS:
                errors.append(f"{tag} ({aid}): invalid bgm mood '{slot}'")
            else:
                bgm_counts[slot] = bgm_counts.get(slot, 0) + 1
        else:
            errors.append(f"{tag} ({aid}): invalid kind '{kind}' (expected 'sfx' or 'bgm')")

        rel = entry.get("path")
        if not _safe_audio_rel(rel):
            errors.append(f"{tag} ({aid}): unsafe or out-of-scope audio path '{rel}'")
            continue
        ext = PurePosixPath(rel).suffix.lower()
        if ext not in ALLOWED_EXTS:
            errors.append(f"{tag} ({aid}): disallowed audio extension '{ext}'")
        if kind == "bgm" and ext != ".ogg":
            errors.append(f"{tag} ({aid}): BGM tracks must use .ogg Vorbis (got '{ext}')")
        if rel in seen_paths:
            errors.append(f"{tag} ({aid}): duplicate path '{rel}'")
        seen_paths.add(rel)
        declared_paths.add(rel)

        imp_rel = entry.get("import_path")
        if imp_rel != rel + ".import":
            errors.append(f"{tag} ({aid}): import_path must equal '{rel}.import' (got '{imp_rel}')")

        disk_file = root / rel
        if not disk_file.is_file():
            errors.append(f"{tag} ({aid}): missing declared audio file '{rel}'")
        else:
            actual_bytes = disk_file.stat().st_size
            decl_bytes = entry.get("bytes")
            if not isinstance(decl_bytes, int) or decl_bytes != actual_bytes:
                errors.append(f"{tag} ({aid}): byte size mismatch for '{rel}' (declared={decl_bytes!r}, actual={actual_bytes})")
            total_bytes += actual_bytes

            decl_sha = entry.get("sha256")
            if not isinstance(decl_sha, str) or not SHA256_RE.match(decl_sha):
                errors.append(f"{tag} ({aid}): invalid sha256 format '{decl_sha!r}'")
            else:
                actual_sha = _file_sha256(disk_file)
                if actual_sha != decl_sha:
                    errors.append(f"{tag} ({aid}): sha256 mismatch for '{rel}' (declared={decl_sha}, actual={actual_sha})")

        if require_import and isinstance(imp_rel, str):
            imp_file = root / imp_rel
            if not imp_file.is_file():
                errors.append(f"{tag} ({aid}): missing Godot import sidecar '{imp_rel}'")

        prov = entry.get("provenance")
        if not isinstance(prov, dict):
            errors.append(f"{tag} ({aid}): missing 'provenance' object")
        else:
            for req_str in ("origin", "license", "reviewed_by", "reviewed_date"):
                val = prov.get(req_str)
                if not isinstance(val, str) or not val.strip():
                    errors.append(f"{tag} ({aid}): provenance.{req_str} must be non-empty string")
            rdate = prov.get("reviewed_date")
            if isinstance(rdate, str) and rdate and not DATE_RE.match(rdate):
                errors.append(f"{tag} ({aid}): provenance.reviewed_date must be YYYY-MM-DD (got '{rdate}')")
            for req_bool in (
                "commercial_game_ok",
                "promo_trailer_ok",
                "repo_redistribution_ok",
                "non_generative_verified",
            ):
                if prov.get(req_bool) is not True:
                    errors.append(f"{tag} ({aid}): provenance.{req_bool} must be true")
            if prov.get("approval_status") != "approved":
                errors.append(f"{tag} ({aid}): provenance.approval_status must be 'approved' (got {prov.get('approval_status')!r})")

    if total_bytes > budget:
        errors.append(
            f"Total declared audio bytes ({total_bytes}) exceeds budget ({budget} bytes / {budget / 1048576:.2f} MiB)"
        )

    # Reject undeclared stray .ogg/.wav files sitting inside assets/audio/ (outside .gdignore dirs)
    audio_root = root / "assets/audio"
    if audio_root.is_dir():
        for disk in sorted(audio_root.rglob("*")):
            if not disk.is_file():
                continue
            if disk.suffix.lower() not in ALLOWED_EXTS:
                continue
            if _is_under_gdignore(disk, audio_root):
                continue
            rel = disk.relative_to(root).as_posix()
            if rel not in declared_paths:
                errors.append(f"Undeclared audio file in assets/audio/: '{rel}'")

    return {
        "passed": len(errors) == 0,
        "manifest": manifest_rel,
        "commercial_delivery_status": data.get("commercial_delivery_status", "unknown"),
        "declared_assets": len(assets),
        "sfx_slots": sfx_counts,
        "bgm_moods": bgm_counts,
        "total_bytes": total_bytes,
        "budget_bytes": budget,
        "declared_paths": sorted(declared_paths),
        "errors": errors,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=ROOT)
    parser.add_argument("--manifest", default=MANIFEST_REL)
    parser.add_argument("--no-require-import", action="store_true")
    args = parser.parse_args()
    result = validate_audio_manifest(args.root, args.manifest, require_import=not args.no_require_import)
    print(json.dumps(result, ensure_ascii=False, indent=2))
    return 0 if result["passed"] else 1


if __name__ == "__main__":
    sys.exit(main())
