"""Compare frozen unit poses in two isolated Windows Split packages."""

import argparse
import json
from pathlib import Path
from statistics import median
import threading
import time

import run_windows_save_compatibility as native
from run_windows_campaign_entries import activity


def verify(bundles):
    for bundle in bundles.values():
        if set(bundle["files"]) != native.CORE:
            raise ValueError("Unexpected Windows file set")
        for name, info in bundle["files"].items():
            path = Path(bundle["directory"]) / name
            if path.stat().st_size != info["bytes"] or native.sha256(path) != info["sha256"]:
                raise ValueError(f"Bundle drift: {name}")


def capture(bundle, case, label):
    while activity():
        time.sleep(3)
    active = set()
    done = threading.Event()

    def monitor():
        while not done.is_set():
            active.update(activity())
            done.wait(0.5)

    thread = threading.Thread(target=monitor, daemon=True)
    thread.start()
    try:
        row = native.run_case(Path(bundle["directory"]), case / "run", case / "profile",
                              label, "poses", "classic", "zh_CN", None)
    finally:
        done.set()
        thread.join()
    if not row["passed"]:
        raise RuntimeError(f"Review the game log under {case}")
    report = json.loads(Path(row["report"]).read_bytes())
    images = {}
    for image in report["images"]:
        path = case / "run" / (image["mode"] + ".png")
        images[image["mode"]] = {**image, "png_sha256": native.sha256(path)}
    if set(images) != {"idle", "walk", "attack", "hurt", "death", "select", "hidden", "return"}:
        raise ValueError("Missing animation state")
    samples = report["samples"]
    if len(samples) != 48 or any(len(sample) != 3 for sample in samples):
        raise ValueError("Missing CPU timing samples")
    return {"build": label, "case": case.name, "checks": row["checks"],
            "exclusive": active == {report["pid"]}, "report_sha256": row["report_sha256"],
            "log_sha256": native.sha256(Path(row["log"])), "images": images,
            "median_us": dict(zip(("shadow_still", "shadow_moving", "redraw"),
                                  (median(c) for c in zip(*samples))))}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--before", type=Path, required=True, help="Baseline bundles.json")
    parser.add_argument("--after", type=Path, required=True, help="New bundles.json")
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--pairs", type=int, default=3)
    args = parser.parse_args()
    root = args.output.resolve()
    if root.exists() or not root.is_relative_to(Path("D:/CodexTemp").resolve()) or args.pairs < 1:
        parser.error("Supply a new directory below D:/CodexTemp and a positive pair count")
    paths = {"before": args.before, "after": args.after}
    bundles = {label: json.loads(path.read_bytes())["candidate"] for label, path in paths.items()}
    verify(bundles)
    root.mkdir(parents=True)
    native.PROBE = Path(__file__).with_name("windows_unit_render_probe.gd")
    cases = []
    result = {"complete": False, "cases": cases, "runner_sha256": native.sha256(Path(__file__)),
              "probe_sha256": native.sha256(native.PROBE),
              "versions": {k: v["files"]["LiangshanHeroes.pck"]["sha256"] for k, v in bundles.items()}}

    def save():
        (root / "summary.json").write_text(json.dumps(result, indent=2) + "\n", encoding="utf8")

    for i in range(args.pairs):
        for label in (["before", "after"] if i % 2 == 0 else ["after", "before"]):
            for attempt in range(3):
                case = root / f"{label}_{i}_{attempt}"
                row = capture(bundles[label], case, label)
                cases.append(row)
                save()
                if row["images"] != cases[0]["images"]:
                    raise ValueError(f"Rendered pixels or shadow slots changed: {case}")
                if row["exclusive"]:
                    break
            else:
                raise RuntimeError("Another engine overlapped three runs")
    verify(bundles)
    result["complete"] = True
    save()
    print("UNIT_POSES_MATCH", len(cases), "runs")


if __name__ == "__main__":
    main()
