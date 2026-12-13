"""Run the full fake-cloud/Presence cases on a private Windows logic snapshot.

Keep production scripts, scenes, data, UI fonts, preloaded textures and test
drivers. Exclude unrelated battle artwork from the many installation scans.
This does not check asset completeness, Steam service or release performance.
"""
import argparse
import os
from pathlib import Path
import re
import sys

import run_rts_refinement_qa as suite
from verify_platform_exports import allowlist


def cloud_inputs(root: Path) -> list[str]:
    files = set(allowlist(root))
    required = set()
    for name in files:
        if name.startswith("scripts/") and name.endswith(".gd"):
            required.update(re.findall(r'preload\("res://(assets/[^"]+)"\)', (root / name).read_text(encoding="utf8")))
    # The presence probe mounts a live skirmish as well as the campaign.
    required.update(["assets/terrain_sheet.png", "assets/terrain2.png", "assets/objects.png",
                     "assets/units_sheet.png", "assets/units2.png", "assets/units3.png",
                     "assets/buildings.png", "assets/buildings2.png", "assets/buildings3.png",
                     "assets/ui/app_icon_256.png", "assets/ui/boot_splash.png",
                     "assets/campaign/objects/daming_south_gate_default.png"])
    required.update(x + ".import" for x in tuple(required))
    return sorted(name for name in files if not name.startswith("assets/") or name in required
                  or name.endswith((".json", ".txt", ".tres", ".gd", ".cfg")) or name.startswith("assets/fonts/"))


def main():
    if sys.platform != "win32" or os.environ.get("STEAM_DISABLED") != "1":
        raise RuntimeError("Use isolated Windows with STEAM_DISABLED=1")
    parser = argparse.ArgumentParser(add_help=False)
    parser.add_argument("--suite", choices=("cloud", "presence", "both"), default="both")
    args, remaining = parser.parse_known_args()
    sys.argv[1:] = remaining
    suites = ["steam_cloud_regression_qa.gd", "steam_presence_regression_qa.gd"]
    if args.suite != "both":
        suites = ["steam_" + args.suite + "_regression_qa.gd"]
    return suite.main(suites=suites, select_inputs=cloud_inputs)


if __name__ == "__main__":
    sys.exit(main())
