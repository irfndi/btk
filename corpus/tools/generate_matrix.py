#!/usr/bin/env python3
"""Regenerate corpus/compatibility-matrix.md from corpus/capabilities.yaml.

Usage: python3 corpus/tools/generate_matrix.py
The YAML is the single source of truth; this script only renders tables.
"""
import os
import yaml

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
YAML_PATH = os.path.join(ROOT, "capabilities.yaml")
OUT_PATH = os.path.join(ROOT, "compatibility-matrix.md")

SYM = {"full": "●", "partial": "◐", "rules-only": "○", "unknown": "?", "none": "—"}


def row_table(caps, harnesses, meta):
    lines = []
    short = {h: meta["harnesses"][h]["name"].split(" (")[0] for h in harnesses}
    lines.append("| Capability | Layer | " + " | ".join(short[h] for h in harnesses) + " |")
    lines.append("|---|---|" + "|".join([":-:"] * len(harnesses)) + "|")
    for c in caps:
        cells = [SYM.get(c["harness_support"].get(h, {}).get("support", "none"), "—") for h in harnesses]
        lines.append(f"| `{c['id']}` | {c['layer']} | " + " | ".join(cells) + " |")
    return "\n".join(lines)


def mechanism_table(harnesses, by_id):
    lines = ["| Harness | Facet | Exact mechanism (from YAML) | Confidence |", "|---|---|---|---|"]
    facet_caps = {
        "rewrite": "exec.command_rewrite",
        "output": "exec.output_transform",
        "proxy": "proxy.gateway.anthropic",
        "inject": "memory.inject.session_start",
        "precompact": "memory.checkpoint_precompact",
        "mcp": "adapters.mcp_register",
        "transcript": "memory.ingest.transcripts",
    }
    for h in harnesses:
        for facet, cid in facet_caps.items():
            e = by_id[cid]["harness_support"].get(h)
            if e and e.get("support") != "none":
                lines.append(f"| {h} | {facet} | {e['mechanism']} | {e.get('confidence', 'verified')} |")
    return "\n".join(lines)


def main():
    data = yaml.safe_load(open(YAML_PATH, encoding="utf-8"))
    meta = data["meta"]
    tier1 = [h for h, m in meta["harnesses"].items() if m["tier"] == "tier1"]
    tier2 = [h for h, m in meta["harnesses"].items() if m["tier"] == "tier2"]
    tier3 = [h for h, m in meta["harnesses"].items() if m["tier"] == "tier3"]
    by_id = {c["id"]: c for c in data["capabilities"]}

    md = []
    md.append("# BTK compatibility matrix (generated from corpus/capabilities.yaml)\n")
    md.append(f"> Generated {meta.get('updated', '')} from `corpus/capabilities.yaml` by `corpus/tools/generate_matrix.py`. Do not edit by hand.\n")
    md.append("Legend: ● full · ◐ partial · ○ rules-only · ? unknown/unverified · — none/unlisted. Every cell traces to a mechanism string in `capabilities.yaml` and a source in `research/harnesses.md`.\n")
    md.append("## 1. Tier-1 harnesses × capabilities\n")
    for layer in ["exec", "proxy", "memory", "adapters", "corpus", "telemetry", "reporting", "install", "verify"]:
        caps = [c for c in data["capabilities"] if c["layer"] == layer]
        if caps:
            md.append(f"### {layer}\n")
            md.append(row_table(caps, tier1, meta))
            md.append("")
    key_layers = {"exec", "proxy", "memory", "adapters", "install"}
    selected = [c for c in data["capabilities"] if c["layer"] in key_layers]
    md.append("## 2. Tier-2 harnesses × capabilities (selected layers)\n")
    md.append(row_table(selected, tier2, meta))
    md.append("")
    md.append("## 3. Tier-3 / plugin / ACP harnesses\n")
    md.append(row_table(selected, tier3, meta))
    md.append("")
    md.append("## 4. Exact hook mechanism by harness (from YAML)\n")
    md.append(mechanism_table(tier1 + tier2, by_id))
    md.append("")
    md.append("## 5. Capability inventory\n")
    md.append("| id | layer | promise | evidence | status | harnesses with support |")
    md.append("|---|---|---|---|---|---|")
    for c in data["capabilities"]:
        n = len(c.get("harness_support", {}))
        h = "all" if c.get("harness_independent") else (str(n) if n else "n/a")
        md.append(f"| `{c['id']}` | {c['layer']} | {c['promise']} | {', '.join(c['evidence'])} | {c['status']} | {h} |")
    md.append("")
    md.append("## 6. Coverage gaps (from the YAML)\n")
    missing = [c["id"] for c in data["capabilities"] if not c.get("harness_support") and not c.get("harness_independent")]
    md.append("Capabilities with no harness mechanism declared: " + (", ".join(f"`{x}`" for x in missing) if missing else "none") + ".\n")
    unv = sorted({h for c in data["capabilities"] for h, e in c.get("harness_support", {}).items() if e.get("confidence") == "unverified"})
    md.append("Harnesses with at least one **unverified** mechanism entry: " + ", ".join(f"`{h}`" for h in unv) + ".\n")
    unk = sorted({h for c in data["capabilities"] for h, e in c.get("harness_support", {}).items() if e.get("support") == "unknown"})
    md.append("Harnesses with at least one capability marked `support: unknown`: " + ", ".join(f"`{h}`" for h in unk) + ".\n")
    stats = {}
    for layer in ["exec", "proxy", "memory", "adapters"]:
        hs = sorted({h for c in data["capabilities"] if c["layer"] == layer for h, e in c.get("harness_support", {}).items() if e.get("support") in ("full", "partial", "rules-only")})
        stats[layer] = len(hs)
    md.append("Harness coverage per layer (distinct harnesses with any declared mechanism): " + ", ".join(f"{k}={v}" for k, v in stats.items()) + ".\n")

    with open(OUT_PATH, "w", encoding="utf-8") as f:
        f.write("\n".join(md))
    print("wrote", OUT_PATH, os.path.getsize(OUT_PATH), "bytes")


if __name__ == "__main__":
    main()
