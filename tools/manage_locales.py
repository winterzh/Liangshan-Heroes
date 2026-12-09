"""Manage, export, and audit per-language flat JSON locale packs under assets/localization/."""
from __future__ import annotations

import argparse
import json
from pathlib import Path
import re
import sys

PROJECT = Path(__file__).resolve().parents[1]
LOCALES_DIR = PROJECT / "assets" / "localization"
MANIFEST_PATH = LOCALES_DIR / "manifest.json"
TEMP_EXPORT_DIR = Path("D:/CodexTemp/shuihu_locales_export")
PLACEHOLDER_RE = re.compile(r"(?<!\d)%(?:\d+\$)?[-+0#]*(?:\d+)?(?:\.\d+)?[sdifuxX%]")


def placeholders(text: str) -> list[str]:
    return [m.group(0) for m in PLACEHOLDER_RE.finditer(text) if m.group(0) != "%%"]


def load_manifest() -> dict:
    if not MANIFEST_PATH.is_file():
        raise FileNotFoundError(f"Missing locale manifest: {MANIFEST_PATH}")
    data = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
    if not isinstance(data, dict) or not isinstance(data.get("packs"), list):
        raise ValueError("Invalid manifest.json schema")
    return data


def canonical_keys(manifest: dict) -> list[str]:
    """Collect the union of all source keys across enabled packs (preserving en/zh_TW order)."""
    seen: dict[str, None] = {}
    for pack in manifest["packs"]:
        if not pack.get("enabled"):
            continue
        p = LOCALES_DIR / pack["file"]
        if not p.is_file():
            continue
        data = json.loads(p.read_text(encoding="utf-8"))
        for k in data:
            if k not in ("_meta", "_char_map"):
                seen.setdefault(k, None)
    return list(seen.keys())


def cmd_status(strict: bool = True) -> int:
    manifest = load_manifest()
    keys = canonical_keys(manifest)
    key_set = set(keys)
    ok = True
    print(f"Manifest: {MANIFEST_PATH} | Canonical source keys: {len(keys)}")
    for pack in manifest["packs"]:
        code = pack["id"]
        enabled = bool(pack.get("enabled", False))
        p = LOCALES_DIR / pack["file"]
        if not p.is_file():
            print(f"  [{code}] MISSING FILE: {p.name} (enabled={enabled})")
            if enabled:
                ok = False
            continue
        raw = json.loads(p.read_text(encoding="utf-8"))
        if not isinstance(raw, dict):
            print(f"  [{code}] INVALID JSON OBJECT")
            if enabled:
                ok = False
            continue
        entries = {k: v for k, v in raw.items() if k not in ("_meta", "_char_map")}
        missing = [k for k in keys if not isinstance(entries.get(k), str) or not entries[k].strip()]
        extra = [k for k in entries if k not in key_set]
        ph_errors: list[tuple[str, list[str], list[str]]] = []
        esc_nl_errors: list[str] = []
        for k, v in entries.items():
            if not isinstance(v, str) or not v.strip():
                continue
            src_ph = placeholders(k)
            dst_ph = placeholders(v)
            if src_ph != dst_ph:
                ph_errors.append((k, src_ph, dst_ph))
            if "\\n" in v and "\\n" not in k:
                esc_nl_errors.append(k)
        covered = len(keys) - len(missing)
        pct = (covered / len(keys) * 100.0) if keys else 100.0
        tag = "ENABLED " if enabled else "DISABLED"
        print(f"  [{code:5s}] {tag} | {covered}/{len(keys)} ({pct:5.1f}%) | missing={len(missing)} extra={len(extra)} ph_mismatch={len(ph_errors)} esc_nl={len(esc_nl_errors)}")
        if enabled and (missing or ph_errors or esc_nl_errors):
            ok = False
            for m in missing[:5]:
                print(f"      missing: {m!r}")
            for k, sp, dp in ph_errors[:5]:
                print(f"      placeholder mismatch: {k!r} src={sp} dst={dp}")
            for k in esc_nl_errors[:5]:
                print(f"      literal \\n in translation: {k!r}")
    return 0 if (ok or not strict) else 1


def cmd_export(lang: str) -> int:
    manifest = load_manifest()
    keys = canonical_keys(manifest)
    en_path = LOCALES_DIR / "en.json"
    en_map = json.loads(en_path.read_text(encoding="utf-8")) if en_path.is_file() else {}
    out_path = LOCALES_DIR / f"{lang}.json"
    existing = json.loads(out_path.read_text(encoding="utf-8")) if out_path.is_file() else {}
    merged: dict[str, str] = {}
    ref: dict[str, dict[str, str]] = {}
    kept = 0
    for k in keys:
        val = existing.get(k, "")
        if isinstance(val, str) and val:
            kept += 1
            merged[k] = val
        else:
            merged[k] = ""
        ref[k] = {"zh_CN": k, "en": en_map.get(k, ""), lang: merged[k]}
    out_path.write_text(json.dumps(merged, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    TEMP_EXPORT_DIR.mkdir(parents=True, exist_ok=True)
    ref_path = TEMP_EXPORT_DIR / f"{lang}_reference.json"
    ref_path.write_text(json.dumps(ref, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"Exported {out_path} ({kept}/{len(keys)} existing kept, {len(keys) - kept} todo)")
    print(f"Translator reference: {ref_path}")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="cmd", required=True)
    p_status = sub.add_parser("status", help="Audit coverage and placeholder parity")
    p_status.add_argument("--no-strict", action="store_true")
    p_export = sub.add_parser("export", help="Create/refresh a flat language pack template")
    p_export.add_argument("--lang", required=True, help="Target locale id (e.g. ko, ru, de)")
    args = parser.parse_args()
    if args.cmd == "status":
        return cmd_status(strict=not args.no_strict)
    if args.cmd == "export":
        return cmd_export(args.lang.strip())
    return 1


if __name__ == "__main__":
    sys.exit(main())
