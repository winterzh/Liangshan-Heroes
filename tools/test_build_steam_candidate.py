"""Unit and self-check tests for tools/build_steam_candidate.py (D0-D)."""
from pathlib import Path
import json
import shutil
import sys
import tempfile
import unittest
import uuid

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import build_steam_candidate as bsc
from run_steam_integration_qa import sources


class BuildSteamCandidateTests(unittest.TestCase):
    def test_identity_contract_import_ignore_rule_unchanged(self):
        provider = (ROOT / "scripts/run_content_identity.gd").read_text(encoding="utf-8")
        self.assertIn('"import_ignore_is_exclusion":false', provider)

    def test_discover_and_filter_gdignore_synthetic(self):
        fake_sources = [
            "project.godot",
            "scripts/battle.gd",
            "assets/characters/hero_ok/idle.png",
            "assets/characters/hero_ok/idle.png.import",
            "assets/characters/hero_ref/.gdignore",
            "assets/characters/hero_ref/ref.png",
            "assets/characters/hero_ref/ref.png.import",
            "assets/characters/hero_ref/nested/deep.png",
            "assets/campaign/source/.gdignore",
            "assets/campaign/source/raw_sheet.png",
            "assets/ui/panel.png",
            "assets/ui/panel_raw.png",
            "assets/ui/atlases/sheet.png",
            "assets/ui/ignored_pack/.gdignore",
            "assets/ui/ignored_pack/icon.png",
        ]
        dirs = bsc.discover_gdignore_dirs(fake_sources)
        self.assertEqual(
            dirs,
            (
                "assets/campaign/source",
                "assets/characters/hero_ref",
                "assets/ui/ignored_pack",
            ),
        )
        kept = [p for p in fake_sources if bsc.allowed(p, dirs)]
        self.assertEqual(
            kept,
            [
                "project.godot",
                "scripts/battle.gd",
                "assets/characters/hero_ok/idle.png",
                "assets/characters/hero_ok/idle.png.import",
                "assets/ui/panel.png",
            ],
        )
        for p in kept:
            self.assertFalse(bsc.is_under_gdignore(p, dirs))

    def test_real_repo_zero_gdignore_leaks(self):
        all_src = sources()
        dirs = bsc.discover_gdignore_dirs(all_src)
        self.assertGreaterEqual(len(dirs), 50)
        staged = [p for p in all_src if bsc.allowed(p, dirs) and p != bsc.DERIVED]
        leaked = [p for p in staged if bsc.is_under_gdignore(p, dirs)]
        self.assertEqual(leaked, [])
        records = [{"path": p} for p in staged]
        bsc.verify_runtime_inventory(records, dirs, current_sources=all_src)

        # Negative: injecting an ignored path must raise.
        ignored_sample = next(p for p in all_src if bsc.is_under_gdignore(p, dirs) and p.endswith(".png"))
        with self.assertRaises(RuntimeError):
            bsc.verify_runtime_inventory(records + [{"path": ignored_sample}], dirs, current_sources=all_src)

        # Negative: drifting gdignore dir set must raise.
        with self.assertRaises(RuntimeError):
            bsc.verify_runtime_inventory(records, dirs[:-1], current_sources=all_src)

    def test_selective_imported_cache_seeding(self):
        with tempfile.TemporaryDirectory() as tmp:
            base = Path(tmp)
            proj = base / "project"
            src_imp = base / "qa_imported"
            dst_imp = proj / ".godot/imported"
            src_imp.mkdir(parents=True)
            (proj / "assets/ui").mkdir(parents=True)
            (proj / "assets/fonts").mkdir(parents=True)

            h1 = "0123456789abcdef0123456789abcdef"
            h2 = "fedcba9876543210fedcba9876543210"
            h3 = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"

            (proj / "assets/ui/ok.png.import").write_text(
                f'[remap]\npath="res://.godot/imported/ok.png-{h1}.ctex"\n'
                f'path.bptc="res://.godot/imported/ok.png-{h1}.bptc.ctex"\n'
                f'[deps]\ndest_files=["res://.godot/imported/ok.png-{h1}.ctex","res://.godot/imported/ok.png-{h1}.bptc.ctex"]\n',
                encoding="utf-8",
            )
            (proj / "assets/fonts/font.ttc.import").write_text(
                f'[remap]\npath="res://.godot/imported/font.ttc-{h2}.fontdata"\n',
                encoding="utf-8",
            )

            # Populate source imported cache with referenced + unreferenced/ignored artifacts
            (src_imp / f"ok.png-{h1}.ctex").write_bytes(b"CTEX1")
            (src_imp / f"ok.png-{h1}.bptc.ctex").write_bytes(b"BPTC1")
            (src_imp / f"ok.png-{h1}.md5").write_bytes(b"MD5_1")
            (src_imp / f"font.ttc-{h2}.fontdata").write_bytes(b"FONT2")
            (src_imp / f"font.ttc-{h2}.md5").write_bytes(b"MD5_2")
            (src_imp / f"stale_ignored.png-{h3}.ctex").write_bytes(b"BLOAT" * 100)
            (src_imp / f"stale_ignored.png-{h3}.md5").write_bytes(b"MD5_BLOAT")

            records = [
                {"path": "assets/ui/ok.png.import"},
                {"path": "assets/fonts/font.ttc.import"},
            ]
            receipt = bsc.seed_referenced_imported_cache(src_imp, dst_imp, proj, records)
            self.assertEqual(receipt["referenced_artifacts"], 3)
            self.assertEqual(receipt["copied_artifacts"], 3)
            self.assertEqual(receipt["copied_md5"], 2)
            self.assertEqual(receipt["missing_artifacts"], 0)
            self.assertEqual(receipt["skipped_unreferenced_files"], 2)

            copied = sorted(p.name for p in dst_imp.iterdir())
            self.assertEqual(
                copied,
                sorted([
                    f"ok.png-{h1}.ctex",
                    f"ok.png-{h1}.bptc.ctex",
                    f"ok.png-{h1}.md5",
                    f"font.ttc-{h2}.fontdata",
                    f"font.ttc-{h2}.md5",
                ]),
            )

            # Negative: traversal inside .import descriptor must fail
            (proj / "assets/ui/bad.png.import").write_text(
                '[remap]\npath="res://.godot/imported/../evil.ctex"\n',
                encoding="utf-8",
            )
            with self.assertRaises(RuntimeError):
                bsc.referenced_import_artifacts(proj, [{"path": "assets/ui/bad.png.import"}])

    def test_identity_contracts_load_and_private_staging_seed_generate_verify(self):
        build_identity, probe_runner, provenance = bsc.load_identity_contracts(ROOT)
        self.assertIn(provenance["source"], {"working_tree", "git_head_cache"})
        self.assertEqual(len(provenance["files"]), len(bsc.IDENTITY_CONTRACT_FILES))
        self.assertTrue(callable(build_identity.seed))
        self.assertTrue(callable(build_identity.generate))
        self.assertTrue(callable(build_identity.verify_generated))
        self.assertTrue(callable(probe_runner.run_locked))
        util = probe_runner.utilities()
        self.assertTrue(util.HELPER.is_file())
        self.assertTrue(util.GUARD.is_file())

        # Verify build_identity seed -> generate -> verify_generated inside ROOT/.godot private staging
        temp_run = ROOT / ".godot" / ("_d0d_test_" + uuid.uuid4().hex[:8])
        proj = temp_run / "project"
        try:
            (proj / "scripts").mkdir(parents=True)
            (proj / "scenes").mkdir(parents=True)
            shutil.copyfile(ROOT / "project.godot", proj / "project.godot")
            shutil.copyfile(ROOT / "scripts/run_content_identity.gd", proj / "scripts/run_content_identity.gd")
            seed_rec = build_identity.seed(proj)
            self.assertEqual(seed_rec["path"], bsc.DERIVED)
            gen_rec = build_identity.generate(proj)
            self.assertEqual(gen_rec["kind"], "content_identity_generation")
            self.assertEqual(len(gen_rec["identity"]["source_sha256"]), 64)
            build_identity.verify_generated(proj, gen_rec)
        finally:
            shutil.rmtree(temp_run, ignore_errors=True)

    def test_size_ledger_categories_and_threshold(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            proj = root / "project"
            win = root / "windows"
            imp = proj / ".godot/imported"
            (proj / "assets/characters/big_pack").mkdir(parents=True)
            (proj / "assets/audio/sfx").mkdir(parents=True)
            (proj / "scripts").mkdir(parents=True)
            imp.mkdir(parents=True)
            win.mkdir(parents=True)

            (proj / "assets/characters/big_pack/a.png").write_bytes(b"x" * 600)
            (proj / "assets/characters/big_pack/b.png").write_bytes(b"y" * 600)
            (proj / "assets/audio/sfx/hit.wav").write_bytes(b"w" * 300)
            (proj / "scripts/battle.gd").write_bytes(b"g" * 100)
            (imp / "a.ctex").write_bytes(b"c" * 400)
            (win / "LiangshanHeroes.pck").write_bytes(b"p" * 2000)

            records = [
                {"path": "assets/characters/big_pack/a.png"},
                {"path": "assets/characters/big_pack/b.png"},
                {"path": "assets/audio/sfx/hit.wav"},
                {"path": "scripts/battle.gd"},
            ]
            ledger = bsc.build_size_ledger(records, proj, imported_dir=imp, windows_dir=win, large_threshold_bytes=1000)
            self.assertEqual(ledger["staged_source_files"], 4)
            self.assertEqual(ledger["staged_source_bytes"], 1600)
            self.assertEqual(ledger["categories"]["characters"]["bytes"], 1200)
            self.assertEqual(ledger["categories"]["audio"]["bytes"], 300)
            self.assertEqual(len(ledger["large_groups_over_threshold"]), 1)
            self.assertEqual(ledger["large_groups_over_threshold"][0]["group"], "assets/characters/big_pack")
            self.assertEqual(ledger["imported_cache"]["bytes"], 400)
            self.assertEqual(ledger["windows_outputs"]["total_bytes"], 2000)


if __name__ == "__main__":
    unittest.main(verbosity=2)
