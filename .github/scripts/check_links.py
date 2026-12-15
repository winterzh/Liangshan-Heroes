"""Check inline relative links in the entry docs, including sparse Git paths."""
from pathlib import Path
import posixpath
import re
import subprocess
from urllib.parse import unquote, urlsplit

ROOT = Path(__file__).resolve().parents[2]
PAGES = ("README.md", "CONTRIBUTING.md", "docs/README.md",
         "docs/GITHUB_REPOSITORY.md", "qa/README.md")


def main() -> int:
    paths = subprocess.check_output(["git", "ls-files", "-z"], cwd=ROOT)
    tracked = set(paths.decode("utf-8").split("\0"))
    checked = errors = 0
    for page in PAGES:
        file = ROOT / page
        # An existing sparse checkout may omit the entire QA directory.
        if not file.exists() and page in tracked:
            text = subprocess.check_output(["git", "show", ":" + page], cwd=ROOT).decode("utf-8")
        else:
            text = file.read_text(encoding="utf-8")
        for number, line in enumerate(text.splitlines(), 1):
            for link in re.findall(r"\]\(([^)\s]+)\)", line):
                url = urlsplit(link)
                if url.scheme or url.netloc or not url.path:
                    continue
                target = posixpath.normpath(posixpath.join(posixpath.dirname(page), unquote(url.path)))
                checked += 1
                if target not in tracked and not any(p.startswith(target + "/") for p in tracked):
                    print(f"{page}:{number}: missing {target}")
                    errors += 1
    print(f"{len(PAGES)} pages, {checked} local links, {errors} missing")
    return int(errors != 0)


if __name__ == "__main__":
    raise SystemExit(main())
