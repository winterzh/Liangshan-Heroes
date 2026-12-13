"""Replay verified pre-tactics campaign records in fresh offline processes."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import time

from run_windows_save_compatibility import idle

ROOT = Path(__file__).resolve().parents[1]
TEMP = Path("D:/CodexTemp").resolve()
SEEDS = {
    "direct": ("current06/zh_CN_play_direct", "553669f83ebc8e9f6208dcdfed1bac36e3eef166098be840a3c48c3b5abf479b"),
    "meeting": ("current03/zh_CN_play_story", "5ae7df2c686095cdd6749622cb1f6b5a63a7b9af949e8f67115be74fd0a32d51"),
    "complete": ("current06/zh_CN_play_story", "4c03311979d37adfcd5d8dbba5e5223039f0b0d47b22c27ab03776b190334758"),
}
GAME = "Godot/app_userdata/水浒英雄传：八幕战役/campaign.cfg"


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def run_case(out, engine, seed_dir, case):
    work = out / case
    work.mkdir()
    profile = work / "profile"
    env = {k: v for k, v in os.environ.items() if not k.startswith(("STEAM_", "LSH_", "CAMPAIGN_"))
           and k not in ("SKIRMISH", "SKIRMISH_AI", "ARENA", "LEVEL", "SMOKE_TEST", "CUSTOM_DEFENSE", "SCENARIO")}
    for key in ("APPDATA", "LOCALAPPDATA", "TEMP", "TMP", "XDG_DATA_HOME", "XDG_CONFIG_HOME"):
        folder = profile / key.lower()
        folder.mkdir(parents=True)
        env[key] = str(folder)
    target = profile / "appdata" / GAME
    if seed_dir:
        relative, signature = SEEDS[case]
        source = (seed_dir / relative / "profile/appdata" / GAME).resolve()
        if not source.is_relative_to(seed_dir) or digest(source) != signature:
            raise RuntimeError("Test seed drift: " + case)
        target.parent.mkdir(parents=True)
        shutil.copyfile(source, target)
    report = work / "report.json"
    log = work / "game.log"
    env.update(STEAM_DISABLED="1", CONTENT_UPDATE_NO_AUTO="1", LSH_LANGUAGE="zh_CN",
               LSH_ACCEPT_REPORT=report.as_posix(), LSH_TACTIC_SEED=case if seed_dir else "")
    scene = work / "probe.tscn"
    scene.write_text('[gd_scene load_steps=2 format=3]\n'
                     '[ext_resource type="Script" path="res://tools/campaign_tactics_qa.gd" id="1"]\n'
                     '[node name="CampaignTacticsQA" type="Node"]\nscript=ExtResource("1")\n', encoding="utf8")
    deadline = time.monotonic() + 900
    while True:
        try:
            idle()
            break
        except RuntimeError:
            if time.monotonic() > deadline:
                raise
            time.sleep(4)
    print("RUN", case, flush=True)
    result = subprocess.run([str(engine), "--headless", "--path", str(ROOT), "--log-file", str(log),
                             str(scene), "--", "--offline-playtest"], env=env, cwd=ROOT, timeout=180,
                            creationflags=subprocess.CREATE_NO_WINDOW)
    errors = [s for s in log.read_text(encoding="utf8", errors="replace").splitlines()
              if re.match(r"^\s*(?:SCRIPT ERROR|ERROR|WARNING):", s)]
    data = json.loads(report.read_bytes()) if report.exists() else {}
    unchanged = not seed_dir or digest(source) == signature == digest(target)
    checks = data.get("checks", [])
    passed = (result.returncode == 0 and not errors and data.get("passed") is True
              and len(checks) >= 146 and all(c["passed"] for c in checks) and unchanged)
    print("RESULT", case, passed, len(checks), errors[:3], flush=True)
    return {"case": case, "passed": passed, "checks": len(checks), "rc": result.returncode,
            "seed_sha256": signature if seed_dir else None, "unchanged": unchanged, "log_sha256": digest(log),
            "report_sha256": digest(report) if report.exists() else None, "errors": errors[:5]}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--seeds", type=Path, help="Private step-0 evidence directory. Omit for pure projection tests.")
    parser.add_argument("--godot", type=Path)
    args = parser.parse_args()
    engine = args.godot or Path((ROOT / "godot.local.txt").read_text(encoding="utf-8-sig").strip())
    out = args.output.resolve()
    seeds = args.seeds.resolve() if args.seeds else None
    if not out.is_relative_to(TEMP) or out.exists() or (seeds and not seeds.is_relative_to(TEMP)):
        parser.error("Use a new private directory under D:/CodexTemp and only verified isolated seeds")
    out.mkdir(parents=True)
    cases = []
    for case in SEEDS if seeds else ["unseeded"]:
        cases.append(run_case(out, engine, seeds, case))
        (out / "matrix.json").write_text(json.dumps(cases, indent=2) + "\n", encoding="utf8")
        if not cases[-1]["passed"]:
            raise SystemExit(1)


if __name__ == "__main__":
    main()
