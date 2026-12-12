"""Verify fixed-trial retry and menu reentry in an isolated Windows desktop."""
from pathlib import Path
import argparse
import json
import run_windows_save_compatibility as native

PROBE = Path(__file__).with_name("windows_trial_replay_probe.gd")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--bundles", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    output = args.output.resolve()
    if output.exists() or not output.is_relative_to(Path("D:/CodexTemp").resolve()):
        raise RuntimeError("New private directory below D:/CodexTemp required")
    bundle = json.loads(args.bundles.read_bytes())["candidate"]
    source = Path(bundle["directory"]).resolve()

    def verify():
        for name in native.CORE:
            row = bundle["files"][name]
            path = source / name
            if path.stat().st_size != row["bytes"] or native.sha256(path) != row["sha256"]:
                raise RuntimeError("Bundle drift: " + name)

    verify()
    output.mkdir(parents=True)
    native.PROBE = PROBE
    data = {"bundle": bundle, "probe_sha256": native.sha256(PROBE),
            "runner_sha256": native.sha256(Path(__file__)),
            "native_runner_sha256": native.sha256(Path(native.__file__)),
            "complete": False, "cases": []}

    def save():
        (output / "summary.json").write_text(
            json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    save()
    for case in ("replay_default", "replay_nondefault"):
        row = native.run_case(source, output / case / "run", output / case / "profile",
                              "candidate", case, "all", "zh_CN", None)
        data["cases"].append(row)
        save()
        if not row["passed"]:
            raise RuntimeError("Replay failed; inspect " + str(output / "summary.json"))
    verify()
    data["complete"] = True
    data["checks"] = sum(row["checks"] for row in data["cases"])
    save()
    print("REPLAY_COMPLETE", data["checks"], flush=True)


if __name__ == "__main__":
    main()
