"""Refresh pinned counts using the published filters; never execute recorded commands."""

import argparse
import json
import os
from pathlib import Path
import subprocess


def execute(argv, cwd, *, data=None):
    env = os.environ | {"NO_COLOR": "1", "RTK_TELEMETRY_DISABLED": "1"}
    env.pop("TOKF_PRESERVE_COLOR", None)
    binary = argv[0]
    if os.sep in binary or (os.altsep and os.altsep in binary):
        argv = [os.path.abspath(binary), *argv[1:]]
    proc = subprocess.run(argv, cwd=cwd, env=env, input=data, capture_output=True, timeout=30, check=False)
    if proc.returncode != 0:
        raise SystemExit(f"{argv}: exit {proc.returncode}\n{proc.stderr.decode(errors='replace')}")
    return proc.stdout


def estimate(data):
    return (len(data) + 3) // 4


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--rtk", default="rtk")
    parser.add_argument("--tokf", default="tokf")
    parser.add_argument("--tokf-filters", type=Path, required=True)
    parser.add_argument("--check", action="store_true", help="compare live counts with the committed pins")
    args = parser.parse_args()
    root = Path(__file__).resolve().parent / "corpus"
    path = root / "manifest.json"
    original = path.read_text(encoding="utf-8")
    manifest = json.loads(original)
    for name in ("rtk", "tokf"):
        version = execute([getattr(args, name), "--version"], root).decode().split()
        if version != [name, manifest[f"{name}_version"]]:
            raise SystemExit(f"expected {name} {manifest[f'{name}_version']}, found {' '.join(version)}")
    for item in manifest["commands"]:
        fixture = (root / item["path"]).resolve()
        raw = fixture.read_bytes()
        raw.decode("utf-8")
        if item["rtk_filter"]:
            rtk = execute([args.rtk, "pipe", "--filter", item["rtk_filter"]], root, data=raw)
            item["rtk"] = {"tokens": estimate(rtk), "mode": "pinned"}
        else:
            item["rtk"] = {"tokens": estimate(raw), "mode": "passthrough"}
        if item["tokf_filter"]:
            config = (args.tokf_filters / item["tokf_filter"]).resolve()
            tokf = execute(
                [args.tokf, "apply", str(config), str(fixture), "--exit-code", str(item["exit_code"]),
                 "--no-mask-exit-code"],
                root,
            )
            item["tokf"] = {"tokens": estimate(tokf), "mode": "pinned"}
        else:
            item["tokf"] = {"tokens": estimate(raw), "mode": "passthrough"}
        print(f"{item['id']}: raw={estimate(raw)}, rtk={item['rtk']['tokens']}, tokf={item['tokf']['tokens']} (live replay)")
    if args.check:
        if manifest != json.loads(original):
            raise SystemExit("live baseline counts differ from pins")
    else:
        path.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
