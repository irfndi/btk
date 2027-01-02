#!/bin/sh
set -eu

case "$#:${1-}" in
    0:|1:--check) ;;
    *) echo "usage: sh scripts/sync-version.sh [--check]" >&2; exit 2 ;;
esac

cd "$(dirname "$0")/.."
node - "${1-}" <<'NODE'
const fs = require("node:fs");
const version = require("./package.json").version;
const check = process.argv[2] === "--check";

if (typeof version !== "string" || !/^(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)(?:-[0-9A-Za-z-]+(?:\.[0-9A-Za-z-]+)*)?(?:\+[0-9A-Za-z-]+(?:\.[0-9A-Za-z-]+)*)?$/.test(version)) {
    console.error("package.json: expected a semantic version");
    process.exit(1);
}

const files = [
    ["package.blood", /^([ \t]*version:[ \t]*")[^"\r\n]*(".*)$/gm],
    ["src/cli.blood", /^(pub const VERSION: str = ")[^"\r\n]*(".*)$/gm],
].map(([file, pattern]) => {
    const text = fs.readFileSync(file, "utf8");
    const matches = [...text.matchAll(pattern)];
    if (matches.length !== 1) {
        console.error(`${file}: expected exactly one version declaration`);
        process.exit(1);
    }
    const [{ 0: actual, 1: prefix, 2: suffix, index }] = matches;
    return { file, text, actual, expected: prefix + version + suffix, index };
});

for (const { file, text, actual, expected, index } of files) {
    if (actual === expected) continue;
    if (check) {
        console.error(`--- ${file}\n+++ ${file} (expected from package.json)\n-${actual}\n+${expected}`);
        process.exitCode = 1;
    } else {
        fs.writeFileSync(file, text.slice(0, index) + expected + text.slice(index + actual.length));
    }
}
if (!process.exitCode) console.log(`BTK version: ${version}`);
NODE
