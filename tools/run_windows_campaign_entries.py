"""Isolated timestamp and first-input checks, paired cold and warm trials on one candidate."""
import argparse
import json
import os
from pathlib import Path
import re
import ctypes as c
from ctypes import wintypes as w
import threading
import time

import run_windows_save_compatibility as native

ORDER = ["level6","level1","level7","level2","level3","level4","level8","level5"]
REPEATED = {"level7","level2","level4","level8","level5"}
PROBE = Path(__file__).with_name("windows_ui_acceptance_probe.gd")


# Poll the same process inventory as the soak, without spawning a shell
# on a measured frame.
kernel = c.WinDLL("kernel32", use_last_error=True)
kernel.CloseHandle.argtypes = [w.HANDLE]
kernel.CloseHandle.restype = w.BOOL


class ProcessEntry(c.Structure):
    _fields_ = [
        ("size", w.DWORD), ("usage", w.DWORD), ("pid", w.DWORD),
        ("heap", c.c_size_t), ("module", w.DWORD), ("threads", w.DWORD),
        ("parent", w.DWORD), ("priority", w.LONG), ("flags", w.DWORD),
        ("exe", w.WCHAR * 260),
    ]

kernel.CreateToolhelp32Snapshot.argtypes = [w.DWORD, w.DWORD]
kernel.CreateToolhelp32Snapshot.restype = w.HANDLE
kernel.Process32FirstW.argtypes = [w.HANDLE, c.POINTER(ProcessEntry)]
kernel.Process32FirstW.restype = w.BOOL
kernel.Process32NextW.argtypes = [w.HANDLE, c.POINTER(ProcessEntry)]
kernel.Process32NextW.restype = w.BOOL

def activity():
    handle = kernel.CreateToolhelp32Snapshot(0x00000002, 0)
    if handle in (None,c.c_void_p(-1).value):
        raise c.WinError(c.get_last_error())
    try:
        entry = ProcessEntry()
        entry.size = c.sizeof(entry)
        matches = []
        more = kernel.Process32FirstW(handle,c.byref(entry))
        while more:
            name = entry.exe
            if name.lower().startswith(("godot", "liangshanheroes")):
                matches.append(entry.pid)
            more = kernel.Process32NextW(handle,c.byref(entry))
        return matches
    finally:
        kernel.CloseHandle(handle)


def play_metrics(report, seconds):
    """Post-draw gaps from the first controllable frame, with no warmup removed."""
    drawn = report["draw_us"]
    if not drawn or drawn[-1] < seconds * 1_000_000:
        raise ValueError("Incomplete fight")
    gaps = [t - last for last, t in zip([0] + drawn, drawn)]
    if min(gaps) <= 0:
        raise ValueError("Non-increasing post-draw clock")
    ranked = sorted(gaps)
    n = len(ranked)
    # A steady 60 Hz cadence alternates 16666 and 16667 on the microsecond
    # clock. Round the limit up to its resolution before checking the tails.
    budget_us = (1_000_000 + 59) // 60
    # Count frames in every full rolling second (start, start + 1 s].
    end = 0
    minimum = n
    for start, mark in enumerate([0] + drawn):
        if mark + 1_000_000 > drawn[-1]:
            break
        while end < n and drawn[end] <= mark + 1_000_000:
            end += 1
        minimum = min(minimum, end - start)
    return {"meets_60": minimum >= 60 and ranked[(99*n - 1)//100] <= budget_us and ranked[-1] <= 2 * budget_us,
            "frames": n, "seconds": drawn[-1] / 1e6, "mean_fps": 1e6 * n / drawn[-1],
            "min_rolling_fps": minimum, "p95_ms": ranked[(95*n - 1)//100] / 1000,
            "p99_ms": ranked[(99*n - 1)//100] / 1000, "worst_ms": ranked[-1] / 1000,
            "over_budget": sum(g > budget_us for g in gaps),
            "over_2x": sum(g > 2 * budget_us for g in gaps),
            "worst_at_s": drawn[gaps.index(ranked[-1])] / 1e6,
            "seconds_with_attack_sample": sum(row[2] > 0 for row in report["snapshots"]),
            "peak_movers": max(row[1] for row in report["snapshots"])}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--bundles", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--label", action="append", help="One or more named runs, e.g. timed_level5_1")
    parser.add_argument("--play-seconds", type=int, help="Time live play per act and classic defense (5 to 180 seconds)")
    parser.add_argument("--full-hd", action="store_true", help="Use 1920x1080 with --play-seconds")
    args = parser.parse_args()
    if args.play_seconds is not None and not 5 <= args.play_seconds <= 180:
        parser.error("--play-seconds must be between 5 and 180")
    if args.full_hd and not args.play_seconds:
        parser.error("--full-hd requires --play-seconds")
    destination = args.output.resolve()
    if destination.exists() or not destination.is_relative_to(Path("D:/CodexTemp").resolve()):
        parser.error("New private output under D:/CodexTemp required")
    matrix = {}
    for level in ORDER:
        for i in range(3 if level in REPEATED else 1):
            matrix[f"timed_{level}_{i+1}"] = ("timed",level)
        matrix[f"wide_{level}"] = ("wide",level)
        if level in REPEATED:
            matrix[f"cancel_{level}"] = ("cancel",level)
    for i in range(3):
        matrix[f"modes_{i+1}"] = ("modes","all")
    if args.play_seconds:
        stage = f"play_{args.play_seconds}" + ("_hd" if args.full_hd else "")
        matrix = {"play_" + level: (stage, level) for level in ORDER + ["classic"]}
    if args.label:
        if len(set(args.label))!=len(args.label) or not set(args.label)<=matrix.keys():
            parser.error("Unknown or duplicated label")
        matrix = {label:matrix[label] for label in args.label}
    bundle = json.loads(args.bundles.read_bytes())["candidate"]
    source = Path(bundle["directory"])

    def verify():
        for name in native.CORE:
            info = bundle["files"][name]
            if (source/name).stat().st_size != info["bytes"] or native.sha256(source/name)!=info["sha256"]:
                raise RuntimeError("Package drift in " + name)

    verify()
    native.PROBE = PROBE
    destination.mkdir(parents=True)
    summary = {"bundle":bundle,"probe_sha256":native.sha256(PROBE),"runner_sha256":native.sha256(Path(__file__)),
               "native_runner_sha256":native.sha256(Path(native.__file__)), "complete":False,
               "expected":list(matrix),"cases":[]}
    path = destination/"matrix.json"
    for label, (stage,level) in matrix.items():
        attempt = 0
        while True:
            while activity(): time.sleep(5)
            attempt += 1
            native.idle()
            base = destination/(label+"_"+str(attempt))
            done = threading.Event()
            samples = []
            def observe():
                while not done.is_set():
                    try:
                        samples.append(activity())
                    except Exception:
                        samples.append([-1])
                    done.wait(0.4)
            observer = threading.Thread(target=observe,daemon=True)
            observer.start()
            try:
                row = native.run_case(source,base/"run",base/"profile","candidate",stage,level,"zh_CN",None)
            finally:
                done.set()
                observer.join(10)
            report = json.loads(Path(row["report"]).read_bytes()) if Path(row["report"]).is_file() else {}
            text = Path(row["log"]).read_text(encoding="utf8",errors="replace")
            pid = report.get("pid")
            others = sorted({v for sample in samples for v in sample if v!=pid})
            exclusive = pid is not None and not others and any(pid in sample for sample in samples)
            intervals = report.get("entry_samples",[])
            warnings = [s[:300] for s in text.splitlines() if re.match(r"^\s*(?:WARNING|SCRIPT ERROR|ERROR):",s)]
            row.update(label=label,attempt=attempt,samples=len(samples),exclusive=exclusive,
                       others=others,entry_samples=intervals,warnings=warnings)
            if args.play_seconds:
                row["passed"] = bool(row["passed"] and exclusive and not warnings)
                if row["passed"]:
                    row["play"] = play_metrics(report, args.play_seconds)
                    print(label, row["play"], flush=True)
            else:
                row["passed"] = bool(row["passed"] and exclusive and not warnings and
                                     len(intervals)==(3 if stage=="timed" else 4 if stage=="modes" else 1))
            summary["cases"].append(row)
            path.write_text(json.dumps(summary,ensure_ascii=False,indent=2)+"\n",encoding="utf8")
            if row["passed"] or exclusive or attempt>=3 or pid is None:
                break
    verify()
    summary["complete"] = all(any(r["passed"] and r["label"]==k for r in summary["cases"]) for k in matrix)
    path.write_text(json.dumps(summary,ensure_ascii=False,indent=2)+"\n",encoding="utf8")
    if args.play_seconds:
        # Functional completion and frame-budget acceptance are distinct.
        summary["meets_60"] = summary["complete"] and all(
            row["play"]["meets_60"] for row in summary["cases"] if row["passed"])
        path.write_text(json.dumps(summary,ensure_ascii=False,indent=2)+"\n",encoding="utf8")
        print("PLAY_60", summary["meets_60"], flush=True)
        if summary["complete"] and not summary["meets_60"]:
            return 2
    print("ENTRY_RESULT",len(matrix),summary["complete"],path,flush=True)
    return 0 if summary["complete"] else 1


if __name__=="__main__":
    raise SystemExit(main())
