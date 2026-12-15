from ctypes import wintypes as w
from pathlib import Path
import ctypes as c
import hashlib
import argparse
import json
import os
import re
import shutil
import subprocess
import time

kernel = c.WinDLL("kernel32", use_last_error=True)
user = c.WinDLL("user32", use_last_error=True)


class StartupInfo(c.Structure):
    _fields_ = [("cb", w.DWORD), ("reserved", w.LPWSTR), ("desktop", w.LPWSTR), ("title", w.LPWSTR)] + [
        (name, w.DWORD) for name in ("x", "y", "width", "height", "columns", "rows", "fill", "flags")
    ] + [("show", w.WORD), ("reserved_count", w.WORD), ("reserved_bytes", c.c_void_p),
         ("input", w.HANDLE), ("output", w.HANDLE), ("error", w.HANDLE)]


class ProcessInfo(c.Structure):
    _fields_ = [("process", w.HANDLE), ("thread", w.HANDLE), ("pid", w.DWORD), ("tid", w.DWORD)]


user.CreateDesktopW.argtypes = [w.LPCWSTR, w.LPCWSTR, c.c_void_p, w.DWORD, w.DWORD, c.c_void_p]
user.CreateDesktopW.restype = w.HANDLE
user.CloseDesktop.argtypes = [w.HANDLE]
kernel.CreateProcessW.argtypes = [w.LPCWSTR, w.LPWSTR, c.c_void_p, c.c_void_p, w.BOOL, w.DWORD, c.c_void_p, w.LPCWSTR,
                                  c.POINTER(StartupInfo), c.POINTER(ProcessInfo)]
kernel.CreateProcessW.restype = w.BOOL
kernel.WaitForSingleObject.argtypes = [w.HANDLE, w.DWORD]
kernel.WaitForSingleObject.restype = w.DWORD
kernel.GetExitCodeProcess.argtypes = [w.HANDLE, c.POINTER(w.DWORD)]
kernel.TerminateProcess.argtypes = [w.HANDLE, w.UINT]
kernel.CloseHandle.argtypes = [w.HANDLE]


def sha256(path: Path) -> str:
    with path.open("rb") as s:
        return hashlib.file_digest(s, "sha256").hexdigest()



CORE = {"LiangshanHeroes.exe","LiangshanHeroes.pck","libgodotsteam.windows.template_release.x86_64.dll","steam_api64.dll","steam_stats_reader.dll"}
PROBE = Path(__file__).with_name("windows_save_compatibility_probe.gd")

def idle():
    cmd = "Get-CimInstance Win32_Process | Where-Object { $_.Name -match 'Godot|LiangshanHeroes' } | Select-Object ProcessId,Name | ConvertTo-Json -Compress"
    raw = subprocess.check_output(["powershell.exe","-NoProfile","-Command",cmd],text=True,creationflags=subprocess.CREATE_NO_WINDOW).strip()
    if raw: raise RuntimeError("Engine slot occupied: "+raw)

def records(profile):
    result = {}
    for p in profile.rglob("record_*.json"):
        if "continue" in p.parts:
            result[p.relative_to(profile).as_posix()] = sha256(p)
    return result

def run_case(source, out, profile, build, stage, level, variant, previous):
    idle()
    out.mkdir(parents=True,exist_ok=False)
    game=out/"game";game.mkdir()
    for name in CORE:
        os.link(source/name,game/name)
    if stage in ("cloud", "win", "loss", "invalid"):
        (game/"tools").mkdir()
        for script in (PROBE, PROBE.with_name("steam_fake_api.gd")):
            shutil.copyfile(script, game/"tools"/script.name)
        shutil.copyfile(PROBE.with_name("windows_transaction_probe.gd"), game/"probe.gd")
    else:
        shutil.copyfile(PROBE,game/"probe.gd")
    (game/"probe.tscn").write_text('[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://probe.gd" id="1"]\n[node name="Compatibility" type="Node"]\nscript=ExtResource("1")\n',encoding="utf-8")
    (game/"override.cfg").write_text('[application]\nrun/main_scene="res://probe.tscn"\nrun/flush_stdout_on_print=true\n',encoding="utf-8")
    env={k:v for k,v in os.environ.items() if not k.startswith(("LSH_","STEAM_","CAMPAIGN_")) and k not in ("LEVEL","SCENARIO","CUSTOM_DEFENSE","SKIRMISH","SKIRMISH_AI","ARENA","SCREENSHOT_DIR","AUTO_MICRO","AUTOMICRO")}
    for key in ("APPDATA","LOCALAPPDATA","TEMP","TMP","XDG_DATA_HOME","XDG_CONFIG_HOME"):
        directory=profile/key.lower();directory.mkdir(parents=True,exist_ok=True);env[key]=str(directory)
    report=out/"report.json"
    env.update(STEAM_DISABLED="1",CONTENT_UPDATE_NO_AUTO="1",LSH_LANGUAGE="zh_CN",LSH_CONTINUE_FLOW_QA="1",
      LSH_CONTINUE_FLOW_PROFILE=profile.as_posix(),LSH_ACCEPT_STAGE=stage,LSH_ACCEPT_LEVEL=level,
      LSH_SOURCE_BUILD=build,LSH_SAVE_VARIANT=variant,LSH_EXPECTED_REPORT=str(previous or ""),
      LSH_ACCEPT_REPORT=report.as_posix())
    block=c.create_unicode_buffer("\0".join(k+"="+v for k,v in sorted(env.items(),key=lambda x:x[0].upper()))+"\0\0")
    desktop_name="LSHSaveCompat_"+str(os.getpid())+"_"+build+"_"+level+"_"+stage
    desktop=user.CreateDesktopW(desktop_name,None,None,0,0x01ff,None)
    if not desktop:raise c.WinError(c.get_last_error())
    info=StartupInfo();info.cb=c.sizeof(info);info.desktop="winsta0\\"+desktop_name
    child=ProcessInfo();log=out/"game.log";exe=game/"LiangshanHeroes.exe"
    cmd=c.create_unicode_buffer(subprocess.list2cmdline([str(exe),"--rendering-method","forward_plus","--rendering-driver","vulkan","--resolution","1280x720","--max-fps","90","--log-file",str(log),"--","--offline-playtest"]))
    start=time.monotonic();rc=None
    try:
        if not kernel.CreateProcessW(str(exe),cmd,None,None,False,0x08000400,block,str(game),c.byref(info),c.byref(child)):
            raise c.WinError(c.get_last_error())
        print("RUN",build,level,variant,stage,"pid",child.pid,flush=True)
        while kernel.WaitForSingleObject(child.process,500)==258:
            txt=log.read_text(encoding="utf-8",errors="replace") if log.exists() else ""
            if time.monotonic()-start>240 or re.search(r"SCRIPT ERROR:|Parse Error",txt):
                kernel.TerminateProcess(child.process,124)
                kernel.WaitForSingleObject(child.process,10000)
                break
        code=w.DWORD();kernel.GetExitCodeProcess(child.process,c.byref(code));rc=int(code.value)
    finally:
        if child.process:
            # Own handle only: exceptions must not orphan an isolated game.
            if kernel.WaitForSingleObject(child.process,0)==258:
                kernel.TerminateProcess(child.process,125)
                kernel.WaitForSingleObject(child.process,10000)
            kernel.CloseHandle(child.thread);kernel.CloseHandle(child.process)
        user.CloseDesktop(desktop)
        for name in CORE:
            p=game/name
            if p.is_file() and os.path.samefile(p,source/name):p.unlink()
    txt=log.read_text(encoding="utf-8",errors="replace") if log.exists() else ""
    errs=[v for v in txt.splitlines() if re.search(r"^\s*(?:SCRIPT ERROR|ERROR):|Parse Error",v)]
    result=json.loads(report.read_bytes()) if report.exists() else {"passed":False,"checks":[]}
    ok=rc==0 and not errs and result["passed"] and len(result["checks"])>8
    entry={"build":build,"level":level,"variant":variant,"stage":stage,"passed":ok,"exit_code":rc,"checks":len(result["checks"]),"errors":errs,"seconds":round(time.monotonic()-start,2),"report":str(report),"log":str(log)}
    if report.exists():entry["report_sha256"]=sha256(report)
    print("RESULT",ok,len(result["checks"]),"checks",entry["seconds"],"seconds",flush=True)
    if not ok:
        print(errs[:5],flush=True)
        print([v for v in result["checks"] if not v["passed"]],flush=True)
    return entry

def main():
    parser=argparse.ArgumentParser(description="Isolated Windows three-release save/restore matrix. Never controls the active desktop.")
    sources=parser.add_mutually_exclusive_group(required=True)
    sources.add_argument("--bundles",type=Path,help="Pinned build id -> directory and files with SHA-256")
    sources.add_argument("--transactions",type=Path,help="Windows split bundle for isolated Cloud and settlement probes")
    parser.add_argument("--output",type=Path,required=True,help="New absolute directory below D:/CodexTemp")
    parser.add_argument("--chain",action="append",help="Optional build:level:variant chain; repeat to run selected remaining cases")
    args=parser.parse_args()
    if args.transactions and args.chain:
        parser.error("--chain requires --bundles")
    output=args.output.resolve()
    if not output.is_relative_to(Path("D:/CodexTemp").resolve()) or output.exists():
        raise RuntimeError("A new directory below D:/CodexTemp is required")
    output.mkdir(parents=True)
    if args.transactions:
        source=args.transactions.resolve()
        pins={name:sha256(source/name) for name in CORE}
        for stage in ("cloud","loss","win","invalid"):
            entry=run_case(source,output/stage,output/"profiles"/stage,"split",stage,"level1","opening",None)
            if not entry["passed"]:
                raise RuntimeError("Failed " + stage + " probe: " + entry["log"])
        if pins!={name:sha256(source/name) for name in CORE}:
            raise RuntimeError("Bundle changed during transaction probes")
        return
    bundles=json.loads(args.bundles.read_bytes())
    if set(bundles)!={"candidate","27310426","27290244","27252273"}:raise RuntimeError("Exact three-release manifest required")
    for meta in bundles.values():
        directory=Path(meta["directory"]).resolve()
        for name in CORE:
            if Path(name).name!=name:raise RuntimeError(name)
            row=meta["files"][name];p=directory/name
            if p.stat().st_size!=row["bytes"] or sha256(p)!=row["sha256"]:raise RuntimeError("Bundle drift: "+str(p))
    results=[];retained=[]
    manifest={"bundles":bundles,"probe_sha256":sha256(PROBE),"runner_sha256":sha256(Path(__file__)),"cases":results,"source_records":retained,"complete":False}
    report=output/"matrix.json"
    def save():report.write_text(json.dumps(manifest,ensure_ascii=False,indent=2)+"\n",encoding="utf-8")
    save()
    chains=[("27310426",level,"opening") for level in ("level6","level1","level7","level2","level3","level4","level8","level5")]
    chains += [("27310426","classic30",variant) for variant in ("interwave","combat")]
    chains += [("27290244",level,"opening") for level in ("level7","level3","classic30")]
    chains += [("27252273","level1","obsolete"),("27252273","classic30","interwave")]
    if args.chain:
        selected={tuple(v.split(":")) for v in args.chain}
        if not selected.issubset(set(chains)):raise RuntimeError("Unknown chain")
        chains=[v for v in chains if v in selected]
    manifest["planned_chains"]=[list(v) for v in chains]
    manifest["expected_cases"]=sum(2 if v[2]=="obsolete" else 3 for v in chains)
    save()
    for build,level,variant in chains:
        chain=output/(build+"_"+level+"_"+variant)
        profile=chain/"profile";previous=None;seed_records={}
        stages=["seed","obsolete"] if variant=="obsolete" else ["seed","resume_resave","resume_verify"]
        for stage in stages:
            source=Path(bundles[build if stage=="seed" else "candidate"]["directory"]).resolve()
            entry=run_case(source,chain/stage,profile,build,stage,level,variant,previous)
            results.append(entry);save()
            if not entry["passed"]:raise RuntimeError("Matrix failed; retained evidence at "+str(report))
            if stage=="seed":
                seed_records=records(profile)
                if not seed_records:raise RuntimeError("Seed did not create a real slot")
            else:
                for name,digest in seed_records.items():
                    if sha256(profile/name)!=digest:raise RuntimeError("Old slot rewritten: "+name)
            previous=chain/stage/"report.json"
        retained.append({"build":build,"level":level,"variant":variant,"seed_records_unchanged":seed_records});save()
    for meta in bundles.values():
        for name in CORE:
            if sha256(Path(meta["directory"])/name)!=meta["files"][name]["sha256"]:raise RuntimeError("Post-test bundle drift")
    manifest["complete"]=len(results)==manifest["expected_cases"] and all(x["passed"] for x in results)
    manifest["total_checks"]=sum(x["checks"] for x in results);save()
    print("MATRIX_COMPLETE",manifest["complete"],len(results),manifest["total_checks"],flush=True)
if __name__=="__main__":main()
