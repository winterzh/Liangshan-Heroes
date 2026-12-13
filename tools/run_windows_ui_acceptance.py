"""Current-package D1-A/D1-B/D4-A UI acceptance; isolated Windows desktop."""
from pathlib import Path
import argparse
import json
import run_windows_save_compatibility as native

ROOT = Path(__file__).resolve().parents[1]
PROBE = Path(__file__).with_name("windows_ui_acceptance_probe.gd")
LOCALES = ("zh_CN", "zh_TW", "en", "ja", "ko", "ru", "de", "es")

def main():
    p = argparse.ArgumentParser()
    p.add_argument("--bundles", type=Path, required=True)
    p.add_argument("--output", type=Path, required=True)
    p.add_argument("--locale", choices=LOCALES, action="append")
    p.add_argument("--kind", choices=("briefing", "hints", "hints_expanded", "trial", "transition", "before_direct", "before_meeting", "route_direct", "route_meeting", "support", "retry_support", "all_options", "endings"), action="append")
    args = p.parse_args()
    out = args.output.resolve()
    if out.exists() or not out.is_relative_to(Path("D:/CodexTemp").resolve()):
        raise RuntimeError("New private directory below D:/CodexTemp required")
    bundle = json.loads(args.bundles.read_bytes())["candidate"]
    source = Path(bundle["directory"]).resolve()
    def verify():
        for name in native.CORE:
            f = source/name
            assert f.stat().st_size == bundle["files"][name]["bytes"], name
            assert native.sha256(f) == bundle["files"][name]["sha256"], name
    verify()
    out.mkdir(parents=True)
    native.PROBE = PROBE
    results = []
    data = {"bundle":bundle, "probe_sha256":native.sha256(PROBE),
            "runner_sha256":native.sha256(Path(__file__)),
            "native_runner_sha256":native.sha256(Path(native.__file__)),
            "cases":results, "complete":False}
    target = out/"matrix.json"
    def save():
        target.write_text(json.dumps(data, ensure_ascii=False, indent=2)+"\n", encoding="utf-8")
    save()
    for locale in args.locale or LOCALES:
        for kind in args.kind or ("briefing", "hints", "trial", "transition"):
            case = out/(locale+"_"+kind)
            row = native.run_case(source,case/"run",case/"profile","candidate",kind,"all",locale,None)
            results.append(row); save()
            if not row["passed"]: raise RuntimeError("UI failed; see "+str(target))
    verify()
    data["complete"] = True
    data["checks"] = sum(r["checks"] for r in results)
    save()
    print("UI_COMPLETE",len(results),data["checks"],flush=True)

if __name__ == "__main__":
    main()
