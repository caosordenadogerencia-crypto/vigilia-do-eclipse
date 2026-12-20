"""Import, test and optionally export a Godot project using its existing presets."""
import argparse
from pathlib import Path
import re
import subprocess
import sys
import zipfile


def run(godot, project, args, timeout):
    command = [godot, "--headless", "--path", str(project), *args]
    try:
        result = subprocess.run(
            command, capture_output=True, text=True, encoding="utf-8",
            errors="replace", timeout=timeout
        )
    except subprocess.TimeoutExpired:
        print(f"TIMEOUT: {args}")
        return False
    output = result.stdout + result.stderr
    errors = re.search(
        r"SCRIPT ERROR|Assertion failed|^ERROR: (?!Failed to read the root certificate store)",
        output, re.MULTILINE
    )
    success = result.returncode == 0 and errors is None
    if not success:
        print(output)
    return success


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default="godot")
    parser.add_argument("--project", type=Path, default=Path("Vigilia"))
    parser.add_argument("--output", type=Path, default=Path("dist"))
    parser.add_argument("--export", action="store_true")
    args = parser.parse_args()
    project = args.project.resolve()
    godot = str(Path(args.godot).resolve()) if Path(args.godot).is_file() else args.godot
    if not (project / "project.godot").is_file():
        parser.error("project.godot not found")
    if not run(godot, project, ["--import"], 300):
        return 1
    tests = sorted(p for p in (project / "tests").glob("*.gd") if not p.name.startswith("capture_"))
    if not tests:
        print("No automated tests found.")
        return 1
    failed = []
    for test in tests:
        ok = run(godot, project, [
            "--fixed-fps", "60", "--quit-after", "2200",
            "--script", f"res://tests/{test.name}"
        ], 120)
        print(f"{'PASS' if ok else 'FAIL'} {test.name}", flush=True)
        if not ok:
            failed.append(test.name)
    print(f"Tests: {len(tests) - len(failed)}/{len(tests)} passed")
    if failed:
        return 1
    if args.export:
        output = args.output.resolve()
        web = output / "Web"
        web.mkdir(parents=True, exist_ok=True)
        for preset, destination in (("Windows", output / "Vigilia.exe"), ("Web", web / "index.html")):
            if not run(godot, project, ["--export-release", preset, str(destination)], 300):
                print(f"Export failed: {preset}")
                return 1
            if not destination.is_file():
                return 1
        with zipfile.ZipFile(output / "Vigilia-itch-web.zip", "w", zipfile.ZIP_DEFLATED) as archive:
            for path in sorted(web.rglob("*")):
                if path.is_file():
                    archive.write(path, path.relative_to(web))
        print(f"Exports: {output}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
