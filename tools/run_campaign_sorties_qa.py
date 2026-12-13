"""Launch source probes on an isolated desktop and profile. Never attach to a player process."""
from pathlib import Path
import argparse
import ctypes as c
import hashlib
import json
import os
import re
import subprocess
import sys
import time
from ctypes import wintypes as w

import run_windows_save_compatibility as n
project = Path(__file__).resolve().parents[1]
TEMP = Path("D:/CodexTemp").resolve()
EARLY_SAVES = {"gao_hall":"level5","gao_boat":"level5","gao_shore":"level5","gao_escort":"level5","gao_interrupted":"level5",
               "gao_ambush":"level5","gao_relief":"level5","gao_flanks":"level5","gao_fire":"level5","hooks_north":"level4","hooks_south":"level4","hooks_supply":"level4",
               "city_fire":"level8","city_escape":"level8","city_scout":"level8","city_wounded":"level8",
               "city_wu":"level8","city_rear":"level8","pine_wait":"level6","pine_escort":"level6","wine_check":"level1","wine_last":"level1","wine_relay":"level1",
               "wu_road":"level7","wu_duel":"level7","jiang_rally":"level2","jiang_cover":"level2","zhu_lin":"level3"}
HERO_RUNS = {"forest":("YF","yezhulin"),"convoy":("HNS","huangnigang"),"duel":("KH","kuaihuolin")}
CHECKPOINTS = list(EARLY_SAVES)+["jiang_before","jiang_met","jiang_dock","jiang_wounded",
               "zhu_pre","zhu_cover","zhu_scout","zhu_return","zhu_prison"]
MODES = ["gao_story","gao_assault","gao_orders","endings","lhm_orders","lhm_defend","lhm_raid","dm_orders","dm_signal","dm_assault","forest_all","forest_south","forest_force","forest_north","forest_boundaries",
         "convoy_all","convoy_boundaries","convoy_wine","convoy_rear","convoy_force","convoy_relay",
         "duel_all","duel_wine","duel_steady","duel_direct","duel_standing","duel_trade","all_options","support","link_direct","link_story","play_direct","play_story","play_south","play_south_meet",
         "zhu_idle","zhu_north","zhu_south","zhu_direct","zhu_inside","zhu_camp","zhu_quiet","retry_support"]
MODES += ["timed_level"+str(k) for k in range(1,9)]
exe = Path((project/"godot.local.txt").read_text(encoding="utf-8-sig").strip())
def one(folder,stage,locale,checkpoint=None):
    # Other projects also use Godot on this PC. Waiting for a clear
    # engine slot is separate from the timeout of the process we launch.
    waiting=False
    while True:
        try:
            n.idle()
            break
        except RuntimeError:
            if not waiting:
                print("WAIT",stage,"another engine process is active",flush=True)
                waiting=True
            time.sleep(5)
    out=folder/(locale+"_"+stage)
    out.mkdir(parents=True,exist_ok=False)
    profile=(folder if checkpoint else out)/"profile"
    env={k:v for k,v in os.environ.items() if not k.startswith(("LSH_","STEAM_","CAMPAIGN_")) and k not in ("LEVEL","SCENARIO","CUSTOM_DEFENSE","SKIRMISH","SKIRMISH_AI","ARENA","SCREENSHOT_DIR","AUTO_MICRO","AUTOMICRO")}
    for key in ("APPDATA","LOCALAPPDATA","TEMP","TMP","XDG_DATA_HOME","XDG_CONFIG_HOME"):
        d=profile/key.lower();d.mkdir(parents=True,exist_ok=bool(checkpoint));env[key]=str(d)
    report=out/"report.json"
    env.update(STEAM_DISABLED="1",CONTENT_UPDATE_NO_AUTO="1",LSH_LANGUAGE="zh_CN",LSH_CONTINUE_FLOW_QA="1",
      LSH_CONTINUE_FLOW_PROFILE=profile.as_posix(),LSH_ACCEPT_STAGE=stage,LSH_ACCEPT_LEVEL="all",
      LSH_SOURCE_BUILD="candidate",LSH_SAVE_VARIANT=locale,LSH_ACCEPT_REPORT=report.as_posix())
    log=out/'game.log'
    args=[str(exe),"--path",str(project),"--log-file",str(log)]
    if checkpoint:
        env.update(LSH_ACCEPT_LEVEL=EARLY_SAVES.get(checkpoint,"level2" if checkpoint.startswith("jiang_") else "level3"),
                   LSH_SAVE_VARIANT=checkpoint,
                   LSH_EXPECTED_REPORT=(folder/(locale+"_seed")/"report.json").as_posix())
        scene=out/"probe.tscn"
        scene.write_text('[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://tools/windows_save_compatibility_probe.gd" id="1"]\n[node name="Checkpoint" type="Node"]\nscript=ExtResource("1")\n',encoding="utf8")
        args+=["--rendering-method","forward_plus","--rendering-driver","vulkan","--resolution","1280x720","--max-fps","90",str(scene)]
    elif stage.partition("_")[0] in HERO_RUNS:
        key,_,route=stage.partition("_")
        prefix,script=HERO_RUNS[key]
        env.update({prefix+"_CASE":route,prefix+"_OUT":out.as_posix(),prefix+"_VISUAL":"0","CAMPAIGN_QA":"1"})
        args+=["--headless","--fixed-fps","60","--script",f"res://tools/{script}_short_test.gd"]
    elif stage.startswith("gao_"):
        env.update(RTS_TEST_OUT=out.as_posix(),GAO_ROUTE=stage[4:],CAMPAIGN_QA="1",GAO_VISUAL="0")
        args+=["--headless","--fixed-fps","60","--script","res://tools/gao_rts_play.gd"]
    elif stage.startswith(("dm_","lhm_")):
        prefix,_,route=stage.partition("_")
        env.update(RTS_TEST_OUT=out.as_posix(), CAMPAIGN_QA="1", LSH_SORTIE_ROUTE=route)
        script="lianhuanma_rts_test" if prefix=="lhm" else "daming_rts_test"
        args+=["--headless","--fixed-fps","60","--script",f"res://tools/{script}.gd"]
    elif stage.startswith("link_"):
        env.update(RTS_TEST_OUT=out.as_posix(),JZ_ROUTE=stage[5:],JZ_JOIN_NEXT="1",CAMPAIGN_QA="1")
        args+=["--rendering-method","forward_plus","--rendering-driver","vulkan","--resolution","1280x720","--fixed-fps","60","--script","res://tools/jiangzhou_rts_play.gd"]
    elif stage.startswith("zhu_"):
        env.update(RTS_TEST_OUT=out.as_posix(),RTS_TEST_ROUTE=stage[4:],CAMPAIGN_QA="1")
        args+=["--headless","--fixed-fps","60","--script","res://tools/campaign_siege_qa.gd"]
    elif stage.startswith("play_"):
        env.update(RTS_TEST_OUT=out.as_posix(),JZ_ROUTE=stage[5:],CAMPAIGN_QA="1")
        args+=["--headless","--fixed-fps","60","--script","res://tools/jiangzhou_rts_play.gd"]
    else:
        if stage.startswith("timed_"):
            env.update(LSH_ACCEPT_STAGE="timed",LSH_ACCEPT_LEVEL=stage.split("_",1)[1])
        scene=out/"probe.tscn"
        scene.write_text('[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://tools/windows_ui_acceptance_probe.gd" id="1"]\n[node name="UI" type="Node"]\nscript=ExtResource("1")\n')
        args+=["--rendering-method","forward_plus","--rendering-driver","vulkan","--resolution","1280x720","--max-fps","90",str(scene)]
    args+=["--","--offline-playtest"]
    block=c.create_unicode_buffer(chr(0).join(k+"="+v for k,v in sorted(env.items(),key=lambda x:x[0].upper()))+chr(0)*2)
    name="LSHRoutes_"+str(os.getpid())
    desk=n.user.CreateDesktopW(name,None,None,0,0x01ff,None)
    if not desk: raise c.WinError(c.get_last_error())
    info=n.StartupInfo();info.cb=c.sizeof(info);info.desktop="winsta0"+chr(92)+name
    child=n.ProcessInfo()
    start=time.monotonic()
    try:
        if not n.kernel.CreateProcessW(str(exe),c.create_unicode_buffer(subprocess.list2cmdline(args)),None,None,False,0x08000400,block,str(project),c.byref(info),c.byref(child)):
            raise c.WinError(c.get_last_error())
        print("RUN",folder.name,locale,stage,child.pid,flush=True)
        # A multi-route case verifies and settles each victory in the same
        # process. Account for the repeated full source verifications.
        timeout=900 if stage.endswith(("_all","_orders","_boundaries")) else 420
        while n.kernel.WaitForSingleObject(child.process,500)==258:
            txt=log.read_text(encoding="utf-8",errors="replace") if log.exists() else ""
            if time.monotonic()-start>timeout or re.search(r"SCRIPT ERROR:|Parse Error|Failed loading scene",txt):
                n.kernel.TerminateProcess(child.process,124)
                n.kernel.WaitForSingleObject(child.process,10000)
                break
        code=w.DWORD();n.kernel.GetExitCodeProcess(child.process,c.byref(code));rc=int(code.value)
    finally:
        if child.process:
            if n.kernel.WaitForSingleObject(child.process,0)==258:
                n.kernel.TerminateProcess(child.process,125)
                n.kernel.WaitForSingleObject(child.process,10000)
            n.kernel.CloseHandle(child.thread);n.kernel.CloseHandle(child.process)
        n.user.CloseDesktop(desk)
    txt=log.read_text(encoding="utf-8",errors="replace") if log.exists() else ""
    errs=[v for v in txt.splitlines() if re.search(r"^\s*(?:SCRIPT ERROR|ERROR|WARNING):|Parse Error",v)]
    row=json.loads(report.read_bytes()) if report.exists() else {}
    ok=rc==0 and not errs and row.get("passed",False)
    print("RESULT",ok,rc,errs[:3],round(time.monotonic()-start,1),flush=True)
    if not ok:print(txt[-700:],flush=True)
    return {"case":checkpoint or stage, "stage":stage, "passed":ok, "code":rc,
            "checks":len(row["checks"]) if isinstance(row.get("checks"),list) else row.get("checks",0),
            "report_sha256":hashlib.sha256(report.read_bytes()).hexdigest() if report.exists() else None,
            "log_sha256":hashlib.sha256(log.read_bytes()).hexdigest() if log.exists() else None}


def main():
    parser=argparse.ArgumentParser(description="Private Windows source tests for campaign deployments and checkpoints")
    parser.add_argument("--output",type=Path,required=True)
    parser.add_argument("--case",choices=MODES+CHECKPOINTS,action="append",required=True)
    args=parser.parse_args()
    folder=args.output.resolve()
    if sys.platform!="win32" or folder.exists() or not folder.is_relative_to(TEMP):
        parser.error("Use Windows and a new directory under D:/CodexTemp")
    if len(set(args.case))!=len(args.case):
        parser.error("Duplicate case")
    folder.mkdir(parents=True)
    rows=[]
    for case in args.case:
        if case in CHECKPOINTS:
            for stage in ("seed","resume_verify"):
                rows.append(one(folder/case,stage,"zh_CN",case))
                if not rows[-1]["passed"]:
                    break
        else:
            rows.append(one(folder,case,"zh_CN"))
        (folder/"matrix.json").write_text(json.dumps(rows,indent=2)+"\n",encoding="utf8")
    return 0 if all(r["passed"] for r in rows) else 1


if __name__ == "__main__":
    sys.exit(main())
