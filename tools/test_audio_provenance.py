"""Unit and real-Godot import tests for D2-A audio provenance & packaging gate."""
from pathlib import Path
import hashlib
import json
import math
import os
import shutil
import struct
import subprocess
import sys
import tempfile
import unittest
import wave

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import build_steam_candidate as bsc
import verify_audio_provenance as vap


def _write_test_wav(path: Path, freq: float = 440.0, seconds: float = 0.12, rate: int = 22050) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    n = int(rate * seconds)
    frames = bytearray()
    for i in range(n):
        t = i / rate
        env = min(1.0, t / 0.01) * math.exp(-8.0 * t)
        val = int(max(-1.0, min(1.0, math.sin(2.0 * math.pi * freq * t) * 0.4 * env)) * 32767)
        frames.extend(struct.pack("<h", val))
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(rate)
        wf.writeframes(bytes(frames))


def _write_test_ogg(path: Path, freq: float = 330.0, seconds: float = 0.25) -> None:
    wav_tmp = path.with_suffix(".tmp.wav")
    _write_test_wav(wav_tmp, freq=freq, seconds=seconds)
    try:
        subprocess.run(
            ["ffmpeg", "-y", "-loglevel", "error", "-i", str(wav_tmp), "-c:a", "libvorbis", "-q:a", "3", str(path)],
            check=True,
            creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0),
        )
    finally:
        wav_tmp.unlink(missing_ok=True)


def _approved_entry(root: Path, aid: str, kind: str, slot: str, rel: str) -> dict:
    p = root / rel
    raw = p.read_bytes()
    return {
        "id": aid,
        "kind": kind,
        "slot": slot,
        "path": rel,
        "import_path": rel + ".import",
        "bytes": len(raw),
        "sha256": hashlib.sha256(raw).hexdigest(),
        "provenance": {
            "origin": "self_authored",
            "license": "Project internal self-authored QA fixture (CC0)",
            "commercial_game_ok": True,
            "promo_trailer_ok": True,
            "repo_redistribution_ok": True,
            "non_generative_verified": True,
            "approval_status": "approved",
            "reviewed_by": "qa_self_test",
            "reviewed_date": "2026-12-11",
        },
    }


def _write_manifest(root: Path, assets: list, budget: int = vap.MAX_BUDGET_BYTES) -> None:
    p = root / vap.MANIFEST_REL
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(
        json.dumps(
            {
                "schema": 1,
                "budget_bytes": budget,
                "commercial_delivery_status": "qa_test_fixture" if assets else "pending_external_supply",
                "allowed_sfx_slots": sorted(vap.ALLOWED_SFX_SLOTS),
                "allowed_bgm_moods": sorted(vap.ALLOWED_BGM_MOODS),
                "assets": assets,
            },
            indent=2,
        )
        + "\n",
        encoding="utf-8",
    )


class AudioProvenanceTests(unittest.TestCase):
    def test_real_repo_manifest_passes(self):
        res = vap.validate_audio_manifest(ROOT)
        self.assertTrue(res["passed"], res)
        self.assertEqual(res["declared_assets"], 0)
        self.assertEqual(res["commercial_delivery_status"], "pending_external_supply")

    def test_positive_and_negative_gates(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            wav_rel = "assets/audio/sfx/select_01.wav"
            ogg_rel = "assets/audio/bgm/calm_01.ogg"
            _write_test_wav(root / wav_rel)
            _write_test_ogg(root / ogg_rel)
            (root / (wav_rel + ".import")).write_text("[remap]\nimporter=\"wav\"\n", encoding="utf-8")
            (root / (ogg_rel + ".import")).write_text("[remap]\nimporter=\"oggvorbisstr\"\n", encoding="utf-8")

            entries = [
                _approved_entry(root, "sfx_select_01", "sfx", "select", wav_rel),
                _approved_entry(root, "bgm_calm_01", "bgm", "calm", ogg_rel),
            ]
            _write_manifest(root, entries)

            # 1. Positive pass
            ok = vap.validate_audio_manifest(root)
            self.assertTrue(ok["passed"], ok)
            self.assertEqual(ok["declared_assets"], 2)

            # 2. Candidate allowlist & validate_staged_audio positive
            staged = [vap.MANIFEST_REL, wav_rel, wav_rel + ".import", ogg_rel, ogg_rel + ".import"]
            for s in staged:
                self.assertTrue(bsc.allowed(s, ()), f"Expected allowed: {s}")
            self.assertFalse(bsc.allowed("assets/audio/sfx/select_raw.wav", ()))
            self.assertFalse(bsc.allowed("assets/audio/sfx/foo.mp3", ()))
            bsc.validate_staged_audio(root, staged)

            # 3. Negative: declared audio missing from staged records must raise
            with self.assertRaises(RuntimeError):
                bsc.validate_staged_audio(root, [vap.MANIFEST_REL, wav_rel, wav_rel + ".import"])

            # 4. Negative: missing declared file on disk
            backup = (root / wav_rel).read_bytes()
            (root / wav_rel).unlink()
            res_missing = vap.validate_audio_manifest(root)
            self.assertFalse(res_missing["passed"])
            self.assertTrue(any("missing declared audio file" in e for e in res_missing["errors"]))
            (root / wav_rel).write_bytes(backup)

            # 5. Negative: missing .import sidecar
            imp_bak = (root / (ogg_rel + ".import")).read_text(encoding="utf-8")
            (root / (ogg_rel + ".import")).unlink()
            res_no_imp = vap.validate_audio_manifest(root)
            self.assertFalse(res_no_imp["passed"])
            self.assertTrue(any("missing Godot import sidecar" in e for e in res_no_imp["errors"]))
            (root / (ogg_rel + ".import")).write_text(imp_bak, encoding="utf-8")

            # 6. Negative: SHA-256 hash drift
            bad_hash = [dict(entries[0], sha256="0" * 64), entries[1]]
            _write_manifest(root, bad_hash)
            res_hash = vap.validate_audio_manifest(root)
            self.assertFalse(res_hash["passed"])
            self.assertTrue(any("sha256 mismatch" in e for e in res_hash["errors"]))

            # 7. Negative: budget exceeded
            _write_manifest(root, entries, budget=100)
            res_budget = vap.validate_audio_manifest(root)
            self.assertFalse(res_budget["passed"])
            self.assertTrue(any("exceeds budget" in e for e in res_budget["errors"]))

            # 8. Negative: unapproved provenance / non-generative / repo redistribution false
            for field, val in [
                ("approval_status", "pending"),
                ("commercial_game_ok", False),
                ("repo_redistribution_ok", False),
                ("non_generative_verified", False),
            ]:
                bad_prov = dict(entries[0]["provenance"])
                bad_prov[field] = val
                _write_manifest(root, [dict(entries[0], provenance=bad_prov), entries[1]])
                res_p = vap.validate_audio_manifest(root)
                self.assertFalse(res_p["passed"], f"Expected failure when provenance.{field}={val!r}")

            # 9. Negative: undeclared stray audio file in assets/audio/
            _write_manifest(root, entries)
            _write_test_wav(root / "assets/audio/sfx/stray_unreviewed.wav")
            res_stray = vap.validate_audio_manifest(root)
            self.assertFalse(res_stray["passed"])
            self.assertTrue(any("Undeclared audio file" in e for e in res_stray["errors"]))

    def test_real_godot_import_and_load_self_authored_wav_ogg(self):
        godot = Path((ROOT / "godot.local.txt").read_text(encoding="utf-8-sig").strip())
        if not godot.is_file():
            self.skipTest("Godot executable not available")
        tmp_base = Path(r"D:\CodexTemp\lsh_d2a_godot_import_test")
        if tmp_base.exists():
            shutil.rmtree(tmp_base)
        proj = tmp_base / "project"
        prof = tmp_base / "profile"
        proj.mkdir(parents=True)
        try:
            (proj / "project.godot").write_text(
                'config_version=5\n[application]\nconfig/name="D2AAudioImportTest"\n',
                encoding="utf-8",
            )
            wav_rel = "assets/audio/sfx/qa_select.wav"
            ogg_rel = "assets/audio/bgm/qa_calm.ogg"
            _write_test_wav(proj / wav_rel)
            _write_test_ogg(proj / ogg_rel)

            env = {k: v for k, v in os.environ.items() if not k.startswith(("LSH_", "CAMPAIGN_", "STEAM_"))}
            for k in ("APPDATA", "LOCALAPPDATA", "TEMP", "TMP"):
                d = prof / k.lower()
                d.mkdir(parents=True, exist_ok=True)
                env[k] = str(d)
            env["STEAM_DISABLED"] = "1"

            # 1. Real Godot headless import generates .wav.import and .ogg.import
            imp_log = tmp_base / "import.log"
            with imp_log.open("wb") as f:
                p_imp = subprocess.run(
                    [str(godot), "--headless", "--path", str(proj), "--editor", "--import"],
                    cwd=proj, env=env, stdout=f, stderr=subprocess.STDOUT, timeout=120,
                    creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0),
                )
            self.assertEqual(p_imp.returncode, 0, imp_log.read_text(encoding="utf-8", errors="replace"))
            self.assertTrue((proj / (wav_rel + ".import")).is_file())
            self.assertTrue((proj / (ogg_rel + ".import")).is_file())

            # 2. Manifest validates cleanly with real Godot-generated .import sidecars!
            entries = [
                _approved_entry(proj, "qa_sfx_select", "sfx", "select", wav_rel),
                _approved_entry(proj, "qa_bgm_calm", "bgm", "calm", ogg_rel),
            ]
            _write_manifest(proj, entries)
            val = vap.validate_audio_manifest(proj)
            self.assertTrue(val["passed"], val)

            # 3. Verify selective .godot/imported seeding copies BOTH imported audio artifacts!
            records = [
                {"path": wav_rel + ".import"},
                {"path": ogg_rel + ".import"},
            ]
            seeded = bsc.seed_referenced_imported_cache(
                proj / ".godot/imported", tmp_base / "seeded_imp", proj, records
            )
            self.assertEqual(seeded["referenced_artifacts"], 2, seeded)
            self.assertEqual(seeded["copied_artifacts"], 2, seeded)
            self.assertEqual(seeded["missing_artifacts"], 0, seeded)

            # 4. Real Godot headless ResourceLoader.load() confirms AudioStreamWAV & AudioStreamOggVorbis
            probe = proj / "probe_audio.gd"
            probe.write_text(
                'extends SceneTree\n'
                'func _initialize():\n'
                '\tvar w = ResourceLoader.load("res://assets/audio/sfx/qa_select.wav")\n'
                '\tvar o = ResourceLoader.load("res://assets/audio/bgm/qa_calm.ogg")\n'
                '\tvar ok = (w is AudioStreamWAV) and (o is AudioStreamOggVorbis) and w.get_length() > 0.05 and o.get_length() > 0.1\n'
                '\tprint("AUDIO_LOAD_OK=", ok, " wav_len=", w.get_length() if w else -1, " ogg_len=", o.get_length() if o else -1)\n'
                '\tquit(0 if ok else 1)\n',
                encoding="utf-8",
            )
            load_log = tmp_base / "load.log"
            with load_log.open("wb") as f:
                p_load = subprocess.run(
                    [str(godot), "--headless", "--path", str(proj), "--script", "res://probe_audio.gd"],
                    cwd=proj, env=env, stdout=f, stderr=subprocess.STDOUT, timeout=120,
                    creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0),
                )
            txt = load_log.read_text(encoding="utf-8", errors="replace")
            self.assertEqual(p_load.returncode, 0, txt)
            self.assertIn("AUDIO_LOAD_OK=true", txt)
        finally:
            shutil.rmtree(tmp_base, ignore_errors=True)


if __name__ == "__main__":
    unittest.main(verbosity=2)
