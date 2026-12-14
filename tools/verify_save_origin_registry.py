# -*- coding: utf-8 -*-
"""Verify every published Windows Steam split release receipt is registered in both
APPROVED_WINDOWS_ORIGINS and classic_from_release inside scripts/run_campaign_save_version.gd.
Works in both full and sparse Git checkouts.
"""
import hashlib
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SAVE_VERSION = ROOT / "scripts/run_campaign_save_version.gd"
RECEIPT_REL_DIR = "qa/battle_entry_timing_20261116"


def parse_save_version(text: str) -> tuple[dict[str, str], dict[str, str], set[str]]:
    consts = dict(re.findall(r'^const\s+(BUILD_\d+_[A-Z0-9_]+)\s*:=\s*"([^"]+)"', text, re.M))
    origins_block = re.search(r"const\s+APPROVED_WINDOWS_ORIGINS\s*:=\s*\{([^}]+)\}", text, re.S)
    if not origins_block:
        raise RuntimeError("Missing APPROVED_WINDOWS_ORIGINS block")
    origins: dict[str, str] = {}
    for k, v in re.findall(r"(BUILD_\d+_CONTENT)\s*:\s*(BUILD_\d+_[A-Z0-9_]+)", origins_block.group(1)):
        origins[consts[k]] = consts[v]
    classic_block = re.search(r"var\s+classic_from_release.*?in\s*\[([^\]]+)\]", text, re.S)
    if not classic_block:
        raise RuntimeError("Missing classic_from_release list")
    classic_consts = set(re.findall(r"(BUILD_\d+_CONTENT)", classic_block.group(1)))
    classic_versions = {consts[k] for k in classic_consts}
    return consts, origins, classic_versions


def load_release_receipts() -> list[tuple[str, dict]]:
    entries: dict[str, bytes] = {}
    receipt_re = re.compile(
        r"^(?:qa/battle_entry_timing_20261116/windows_steam_release_\d+\.json|qa/steam_release_\d+/release_\d+\.json)$"
    )
    # 1. Tracked receipts in HEAD across both legacy and steam_release_YYYYMMDD folders (works under sparse-checkout)
    listed = subprocess.check_output(
        ["git", "ls-tree", "-r", "--name-only", "HEAD", "qa"],
        cwd=ROOT,
        text=True,
        encoding="utf-8",
    ).splitlines()
    for rel in sorted(listed):
        if receipt_re.fullmatch(rel):
            raw = subprocess.check_output(["git", "show", f"HEAD:{rel}"], cwd=ROOT)
            entries[rel] = raw
    # 2. Override / supplement with any working-tree files on disk
    qa_dir = ROOT / "qa"
    if qa_dir.is_dir():
        for pattern in ("battle_entry_timing_20261116/windows_steam_release_*.json", "steam_release_*/release_*.json"):
            for path in sorted(qa_dir.glob(pattern)):
                rel = path.relative_to(ROOT).as_posix()
                if receipt_re.fullmatch(rel):
                    entries[rel] = path.read_bytes()
    return [(rel, json.loads(raw)) for rel, raw in sorted(entries.items())]


def main() -> None:
    text = SAVE_VERSION.read_text(encoding="utf-8")
    consts, origins, classic_versions = parse_save_version(text)
    receipts = load_release_receipts()
    if not receipts:
        raise RuntimeError(f"No release receipts found under {RECEIPT_REL_DIR}")

    checked: list[str] = []
    errors: list[str] = []
    for name, data in receipts:
        build_id = str(data.get("build_id", ""))
        ident = data.get("content_identity")
        if not isinstance(ident, dict):
            continue
        cv = ident.get("content_version", "")
        split_id = ident.get("split_engine_sha256", "")
        if not cv or not split_id:
            errors.append(f"{name}: incomplete content_identity")
            continue
        wf = data.get("windows_files")
        if isinstance(wf, dict) and "LiangshanHeroes.exe" in wf and "LiangshanHeroes.pck" in wf:
            material = "\n".join((
                "liangshan-windows-split-v1",
                wf["LiangshanHeroes.exe"]["sha256"],
                wf["LiangshanHeroes.pck"]["sha256"],
            ))
            computed = hashlib.sha256(material.encode("ascii")).hexdigest()
            if computed != split_id:
                errors.append(f"Build {build_id}: receipt split_engine_sha256 mismatch ({split_id} != {computed})")
        if origins.get(cv) != split_id:
            errors.append(f"Build {build_id}: missing/mismatched APPROVED_WINDOWS_ORIGINS entry for {cv}")
        if cv not in classic_versions:
            errors.append(f"Build {build_id}: missing classic_from_release entry for {cv}")
        checked.append(build_id)

    print(
        json.dumps(
            {
                "passed": not errors and len(checked) > 0,
                "checked_builds": checked,
                "approved_origins": len(origins),
                "classic_releases": len(classic_versions),
                "errors": errors,
            },
            ensure_ascii=False,
        )
    )
    if errors or not checked:
        sys.exit(1)


if __name__ == "__main__":
    main()
