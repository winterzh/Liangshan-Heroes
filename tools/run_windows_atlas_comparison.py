"""Compare two Windows Split packages without using the player's desktop or saves."""
import argparse
from pathlib import Path
import json
import time

import run_windows_save_compatibility as native
from run_windows_campaign_entries import activity


def compare_images(first, second, side):
    import numpy as np
    from PIL import Image

    def rgb(folder):
        with Image.open(folder / ("atlas_%d.png" % side)) as image:
            assert image.size == (side * 44, side * 8)
            return np.asarray(image.convert("RGB"), dtype=np.int16)

    old = rgb(first)
    new = rgb(second)
    diff = np.abs(old - new)
    active = np.abs(old - old[-1, -1]).max(axis=2) > 8
    assert int(active.sum()) > 10000
    # Check each tile, not just the full sheet with its empty background.
    means = []
    for i in range(8):
        for j in range(44):
            cell = np.s_[i * side:(i+1) * side, j * side:(j+1) * side]
            foreground = active[cell]
            if foreground.any():
                means.append(float(diff[cell][foreground].mean()))
    return {"side": side, "foreground_pixels": int(active.sum()), "nonempty_tiles": len(means),
            "rgb_mae": float(diff.mean()), "foreground_mae": float(diff[active].mean()),
            "worst_tile_mae": max(means), "foreground_p99": float(np.percentile(diff[active], 99))}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--before", type=Path, required=True, help="Baseline bundles.json")
    parser.add_argument("--after", type=Path, required=True, help="New bundles.json")
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    root = args.output.resolve()
    if root.exists() or not root.is_relative_to(Path("D:/CodexTemp").resolve()):
        parser.error("Use a new directory below D:/CodexTemp")
    native.PROBE = Path(__file__).with_name("windows_atlas_residency_probe.gd")
    bundles = {key: json.loads(file.read_bytes())["candidate"]
               for key, file in [("baseline", args.before), ("candidate", args.after)]}

    def verify():
        for data in bundles.values():
            for name in native.CORE:
                p = Path(data["directory"]) / name
                item = data["files"][name]
                assert p.stat().st_size == item["bytes"] and native.sha256(p) == item["sha256"]

    verify()
    root.mkdir(parents=True)
    cases = []
    summary = {"cases": cases, "complete": False, "probe_sha256": native.sha256(native.PROBE),
               "runner_sha256": native.sha256(Path(__file__)),
               "package_sha256": {k: b["files"]["LiangshanHeroes.pck"]["sha256"] for k, b in bundles.items()}}

    def write():
        (root / "summary.json").write_text(json.dumps(summary, indent=2) + "\n", encoding="utf8")

    results = {}
    for stage in ["atlas", "interrupt", "reuse"]:
        for label, data in bundles.items():
            if stage == "reuse" and label != "candidate":
                continue
            while activity():
                time.sleep(3)
            folder = root / (stage + "_" + label)
            row = native.run_case(Path(data["directory"]), folder / "run", folder / "profile",
                                  label, stage, "all", "zh_CN", None)
            cases.append(row)
            write()
            if not row["passed"]:
                raise RuntimeError("Probe failed: " + str(folder))
            results[stage, label] = json.loads(Path(row["report"]).read_bytes())
    verify()
    old = results["atlas", "baseline"]
    new = results["atlas", "candidate"]
    assert old["frames"] == new["frames"] and len(new["frames"]) == 44
    assert old["textures"].keys() == new["textures"].keys() and len(new["textures"]) == 18
    for key, texture in new["textures"].items():
        src = old["textures"][key]
        assert src["logical"] == texture["logical"] and src["mips"] == texture["mips"]
    summary["frame_sets"] = len(new["frames"])
    summary["actual_frames"] = sum(len(value) for value in new["frames"].values())
    summary["texture_bytes"] = [sum(v["bytes"] for v in x["textures"].values()) for x in (old, new)]
    assert summary["texture_bytes"][1] < summary["texture_bytes"][0]
    summary["pixels"] = [compare_images(root / "atlas_baseline/run", root / "atlas_candidate/run", side)
                         for side in [96, 160]]
    assert all(item["nonempty_tiles"] == summary["actual_frames"] for item in summary["pixels"])
    summary["complete"] = True
    write()
    print("ATLAS_COMPARE", summary["actual_frames"], summary["texture_bytes"], summary["pixels"])


if __name__ == "__main__":
    main()
