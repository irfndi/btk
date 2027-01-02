import argparse
from contextlib import contextmanager
import json
import os
from pathlib import Path
import re
import shutil
import signal
import subprocess
import tempfile
import threading
from urllib.parse import urljoin

from mock_llm import FINAL, Handler, Server

ROOT = Path(__file__).resolve().parents[2]
HARNESSES = {"claude": "claude-code", "opencode": "opencode", "codex": "codex"}
FILES = tuple(f"report-{i:02}.md" for i in range(1, 24)) + ("commit deadbeef", "    report-25.md")
TASKS = {
    "status": ("Inspect git status to identify uncommitted files.", ("git", "status"), (FILES[0],)),
    "history": ("Inspect the last 25 commits, including the files changed in each.",
                ("git", "log", "-n", "25", "--stat"), FILES),
}


def require(condition, message):
    if not condition:
        raise RuntimeError(message)


def isolated_env(home):
    env = {key: os.environ[key] for key in ("PATH", "TERM", "TMPDIR") if key in os.environ}
    env.update(HOME=str(home), XDG_CONFIG_HOME=str(home / ".config"),
               XDG_DATA_HOME=str(home / ".local/share"), XDG_CACHE_HOME=str(home / ".cache"),
               XDG_STATE_HOME=str(home / ".local/state"), CI="1", LC_ALL="C", GIT_PAGER="cat",
               GIT_CONFIG_NOSYSTEM="1", GIT_AUTHOR_NAME="BTK Fixture",
               GIT_AUTHOR_EMAIL="fixture@example.invalid", GIT_COMMITTER_NAME="BTK Fixture",
               GIT_COMMITTER_EMAIL="fixture@example.invalid", GIT_AUTHOR_DATE="2026-01-01T00:00:00Z",
               GIT_COMMITTER_DATE="2026-01-01T00:00:00Z")
    return env


def run(args, cwd, env, log=None, timeout=90, check=True):
    with subprocess.Popen(args, cwd=cwd, env=env, stdin=subprocess.DEVNULL,
                          stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                          start_new_session=True) as proc:
        try:
            out, err = proc.communicate(timeout=timeout)
        except subprocess.TimeoutExpired:
            os.killpg(proc.pid, signal.SIGKILL)
            out, err = proc.communicate()
            if log:
                log.with_suffix(".stdout").write_bytes(out)
                log.with_suffix(".stderr").write_bytes(err)
            raise RuntimeError(f"{Path(args[0]).name} timed out after {timeout}s; logs: {log}")
    result = subprocess.CompletedProcess(args, proc.returncode, out.decode(), err.decode())
    if log:
        log.with_suffix(".stdout").write_bytes(out)
        log.with_suffix(".stderr").write_bytes(err)
    if check and result.returncode:
        raise RuntimeError(f"{Path(args[0]).name} exited {result.returncode}; logs: {log}\n"
                           + "\n".join(result.stderr.splitlines()[-8:]))
    return result


def git(repo, env, *args):
    return run(["git", *args], repo, env).stdout


def source_install(work, env):
    repo = work / "source"
    repo.mkdir()
    git(repo, env, "init", "--quiet", "--initial-branch=toolchain/skeleton")
    git(repo, env, "commit", "--quiet", "--allow-empty", "-m", "Skeleton without BTK")
    git(repo, env, "switch", "--quiet", "-c", "main")
    for path in ("src", "corpus", "skills"):
        shutil.copytree(ROOT / path, repo / path)
    for path in ("package.blood", "package.lock"):
        shutil.copyfile(ROOT / path, repo / path)
    git(repo, env, "add", "src", "corpus", "skills", "package.blood", "package.lock")
    git(repo, env, "commit", "--quiet", "-m", "BTK from working tree")
    git(repo, env, "switch", "--quiet", "toolchain/skeleton")
    release = work / "empty-release"
    release.mkdir()
    installed = work / "bin"
    command = ["sh", "-c", 'curl -fsSL "$1" | sh', "btk-install",
               (ROOT / "scripts/install.sh").as_uri()]
    install_env = dict(env, BTK_INSTALL_DIR=str(installed), BTK_RELEASE_BASE=release.as_uri())
    canonical_env = dict(install_env, GIT_CONFIG_COUNT="1",
                         GIT_CONFIG_KEY_0=f"url.{repo.as_uri()}.insteadOf",
                         GIT_CONFIG_VALUE_0="https://github.com/irfndi/btk.git")
    result = run(command, work, canonical_env, work / "install", timeout=600)
    require("building from source" in result.stdout, "installer did not take the source fallback")
    require((installed / "btk").is_file(), "installer did not produce a BTK binary")
    print("ok: one-line installer built main despite the remote HEAD pointing at toolchain/skeleton", flush=True)

    git(repo, env, "switch", "--quiet", "main")
    git(repo, env, "branch", "-m", "fixture-default")
    custom = work / "custom-bin"
    custom_env = dict(install_env, BTK_SOURCE_URL=repo.as_uri(), BTK_INSTALL_DIR=str(custom))
    run(command, work, custom_env, work / "install-custom", timeout=600)
    require((custom / "btk").is_file(), "custom remote without main did not build its default branch")
    print("ok: one-line installer built a custom remote's default branch without main", flush=True)

    override = dict(custom_env, BTK_SOURCE_REF="toolchain/skeleton")
    result = run(command, work, override, work / "install-explicit-ref", timeout=600, check=False)
    require(result.returncode != 0 and "blood build failed" in result.stderr,
            "explicit source ref did not select the intentionally unbuildable skeleton branch")
    print("ok: explicit source ref overrides a custom remote's default branch", flush=True)
    return installed


def init(home, fixture, data, bindir, harness_dir, log):
    env = isolated_env(home)
    shutil.copytree(data, home / ".local/share/btk", dirs_exist_ok=True)
    env["PATH"] = os.pathsep.join((str(bindir), str(harness_dir), env["PATH"]))
    result = json.loads(run(["btk", "init", "--all", "--json"], fixture, env, log).stdout)
    require(result["corpus"] == str(home / ".local/share/btk/capabilities.yaml"),
            "init did not use the installed corpus")
    detected = {item["id"] for item in result["detected"] if item["detected"]}
    require(set(HARNESSES.values()) <= detected, f"init missed harnesses: {detected}")
    created = {item["harness"] for item in result["ops"] if item["action"] == "create"}
    require(set(HARNESSES.values()) <= created and not any(item["action"] == "error" for item in result["ops"]),
            f"init did not wire all harnesses; see {log.with_suffix('.stdout')}")
    return env


def make_fixture(path, env):
    path.mkdir()
    git(path, env, "init", "--quiet", "--initial-branch=main")
    for index, name in enumerate(FILES, 1):
        (path / name).write_text(f"# Report feature {index}\n\nExample output.\n")
        git(path, env, "add", name)
        git(path, env, "commit", "--quiet", "-m", f"Document report feature {index}",
            "-m", "Describe how to render a predictable report. Document the example and its expected output.")
    (path / FILES[0]).write_text("# Revised report title\n")


def check_log_modes(btk, fixture, env):
    for flag in ("--stat", "--numstat", "--name-only", "--name-status"):
        cmd = ("git", "log", "-n", "25", flag)
        raw = run(cmd, fixture, env).stdout
        shaped = run([btk, "exec", "--", *cmd], fixture, env).stdout
        require(all(name in shaped for name in FILES) and len(shaped) < len(raw), f"lost stats for {flag}")
    cmd = ("git", "log", "-n", "25", "--stat")
    require(run([btk, "exec", "--budget", "32", "--", *cmd], fixture, env).stdout ==
            run(cmd, fixture, env).stdout, "small budget removed file statistics instead of failing open")
    require(not run([btk, "exec", "--", "git", "log", "-n", "0", "--stat"], fixture, env).stdout,
            "empty git history output was changed")
    cmd = ("git", "log", "--stat", "refs/heads/not-a-branch")
    raw = run(cmd, fixture, env, check=False)
    shaped = run([btk, "exec", "--", *cmd], fixture, env, check=False)
    require((raw.returncode, raw.stderr) == (shaped.returncode, shaped.stderr) and raw.returncode != 0,
            "BTK changed git log's error exit or stderr")
    print("ok: git log --stat, --numstat, --name-only, --name-status preserve all filenames", flush=True)

    cmd = ["git", "log", "-1"]
    plain = run([btk, "exec", "--", *cmd], fixture, env).stdout
    for suppress in ("--no-patch", "-s"):
        suppressed = run([btk, "exec", "--", *cmd, "--stat", suppress], fixture, env).stdout
        restored = run([btk, "exec", "--", *cmd, suppress, "--stat"], fixture, env).stdout
        require(suppressed == plain and FILES[-1] in restored,
                f"BTK did not honor the order of --stat and {suppress}")
    print("ok: git log file-stat shaping honors --no-patch and -s option order", flush=True)

    filters = Path(env["XDG_CONFIG_HOME"]) / "btk" / "filters"
    filters.mkdir(parents=True)
    pack = filters / "git-log.toml"
    pack.write_text('name = "git-log"\nkinds = ["git-log"]\n'
                    'drop_blank = true\ndrop_contains = ["report-"]\n'
                    'keep_contains = ["expected output"]\n')
    cmd = ("git", "log", "-n", "25", "--stat")
    raw = run(cmd, fixture, env).stdout
    packed = run([btk, "exec", "--", *cmd], fixture, env).stdout
    pack.write_text('name = "git-log"\nenabled = false\n')
    builtin = run([btk, "exec", "--", *cmd], fixture, env).stdout
    pack.unlink()
    require("expected output" in packed and "expected output" not in builtin,
            "git-log pack did not affect the file-stat log")
    for label, shaped in (("custom pack", packed), ("built-in", builtin)):
        require(all(name in shaped for name in FILES) and len(shaped) < len(raw),
                f"{label} did not compact git log while preserving every filename")
    print("ok: built-in and custom git-log pack shaping preserve file-stat rows", flush=True)


@contextmanager
def endpoint(log, fixture, command, repetitions):
    with Server(("127.0.0.1", 0), Handler) as server:
        server.log, server.cwd, server.command = log, str(fixture), command
        server.repetitions = repetitions
        thread = threading.Thread(target=server.serve_forever)
        thread.start()
        try:
            yield f"http://127.0.0.1:{server.server_port}/"
        finally:
            server.shutdown()
            thread.join()


def harness_command(binary, home, env, url, task, use_btk):
    prompt, argv, _ = task
    if binary.name == "claude":
        env.update(ANTHROPIC_BASE_URL=url.rstrip("/"), ANTHROPIC_API_KEY="sk-ant-fixture",
                   CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC="1")
        return [binary, "-p", "--output-format", "json", "--model", "claude-sonnet-4-6",
                "--allowedTools", f"Bash({' '.join(argv)})", "--", prompt]
    if binary.name == "opencode":
        env.update(OPENCODE_DISABLE_MODELS_FETCH="1", OPENCODE_DISABLE_AUTOUPDATE="1",
                   OPENCODE_EXPERIMENTAL_DISABLE_LSP="1")
        config = home / ".config/opencode/opencode.json"
        config.parent.mkdir(parents=True, exist_ok=True)
        config.write_text(json.dumps({
            "provider": {"fixture": {"npm": "@ai-sdk/openai-compatible", "name": "Fixture",
                                     "options": {"baseURL": urljoin(url, "v1"), "apiKey": "fixture"},
                                     "models": {"fixture": {"name": "Fixture",
                                                            "limit": {"context": 128000, "output": 4096}}}}},
            "enabled_providers": ["fixture"], "autoupdate": False,
            "permission": {"bash": {"*": "deny", " ".join(argv): "allow"}},
        }))
        return [binary, "run", "--format", "json", "--model", "fixture/fixture", prompt]
    codex = home / ".codex"
    codex.mkdir(exist_ok=True)
    env.update(CODEX_HOME=str(codex), OPENAI_API_KEY="sk-fixture")
    (codex / "config.toml").write_text(
        'model_provider = "fixture"\napproval_policy = "never"\n'
        '[model_providers.fixture]\nname = "Fixture"\n'
        f'base_url = "{urljoin(url, "v1")}"\nwire_api = "responses"\n'
        'env_key = "OPENAI_API_KEY"\nsupports_websockets = false\n')
    flags = ["--dangerously-bypass-hook-trust"] if use_btk else []
    return [binary, "exec", "--json", "--sandbox", "read-only", "--model", "gpt-5.4", *flags, prompt]


def run_task(binary, task, work, fixture, data, bindir, opencode_deps, use_btk, repetitions):
    work.mkdir(parents=True)
    home = work / "home"
    home.mkdir()
    env = init(home, fixture, data, bindir, binary.parent, work / "init") if use_btk else isolated_env(home)
    if binary.name == "opencode":
        shutil.copytree(opencode_deps, home / ".config/opencode", dirs_exist_ok=True)
    _, argv, files = task
    api = work / "api.jsonl"
    with endpoint(api, fixture, " ".join(argv), repetitions) as url:
        cmd = harness_command(binary, home, env, url, task, use_btk)
        result = run(cmd, fixture, env, work / "harness")
    require(FINAL in result.stdout, f"no final model response; see {work}")
    measurements = [event for line in api.read_text().splitlines()
                    if (event := json.loads(line))["kind"] == "tool_result"]
    require(len(measurements) == repetitions, f"expected {repetitions} model-facing tool results; see {api}")
    measure = measurements[0]
    require(all(name in measure["text"] for name in files), f"tool result lost changed filenames; see {api}")
    raw_stdout = run(argv, fixture, env).stdout.rstrip() if repetitions > 1 and not use_btk else None
    if use_btk:
        gain = json.loads(run([bindir / "btk", "gain", "--json", "--harness", HARNESSES[binary.name]],
                              fixture, env, work / "gain").stdout)
        require(gain["events"] > 0 and gain["saved"] > 0 and "[btk]" in measure["text"],
                f"BTK hook did not shape the model-facing output; see {work}")
    for repeated in measurements[1:]:
        if use_btk:
            ref = re.search(r"\[btk dedup: unchanged .*?btk exec --recall ([a-f0-9]+)\]", repeated["text"])
            require(ref is not None and repeated["bytes"] < measure["bytes"],
                    f"BTK did not deduplicate repeated tool output; see {api}")
            recalled = run([bindir / "btk", "exec", "--recall", ref[1]], fixture, env, work / "recall")
            require(all(name in recalled.stdout for name in files), f"BTK recall lost changed filenames; see {work}")
        else:
            require(raw_stdout in repeated["text"] and raw_stdout in measure["text"],
                    f"baseline repeated command output changed; see {api}")
    return sum(m["bytes"] for m in measurements), sum(m["estimated_tokens"] for m in measurements)


def main(work, harness_dir):
    home = work / "installer-home"
    home.mkdir()
    env = isolated_env(home)
    for tool in ("blood", "clang", "curl", "git", "npm"):
        require(shutil.which(tool, path=env["PATH"]), f"missing required tool: {tool}")
    for name in HARNESSES:
        require(os.access(harness_dir / name, os.X_OK), f"missing executable: {harness_dir / name}")
    bindir = source_install(work, env)
    data = home / ".local/share/btk"
    fixture = work / "fixture"
    make_fixture(fixture, env)
    check_log_modes(bindir / "btk", fixture, env)
    opencode_deps = work / "opencode-deps"
    opencode_deps.mkdir()
    version = run([harness_dir / "opencode", "--version"], work, env).stdout.strip()
    # OpenCode waits for its npm bootstrap for any local plugin. Preinstall the same SDK
    # with npm to avoid depending on timing of the CLI's automatic bootstrap.
    run(["npm", "install", "--prefix", opencode_deps, "--ignore-scripts", "--no-audit", "--no-fund",
         f"@opencode-ai/plugin@{version}"], work, env, work / "opencode-deps", timeout=120)

    rows = []
    for name in HARNESSES:
        before = [0, 0]
        after = [0, 0]
        errors = []
        for task_name, task in TASKS.items():
            measured = {}
            for mode, total in (("baseline", before), ("btk", after)):
                try:
                    size, tokens = run_task(harness_dir / name, task, work / name / task_name / mode,
                                            fixture, data, bindir, opencode_deps, mode == "btk",
                                            2 if task_name == "history" else 1)
                    measured[mode] = (size, tokens)
                    total[0] += size
                    total[1] += tokens
                except (OSError, RuntimeError, ValueError) as error:
                    errors.append(f"{task_name}/{mode}: {error}")
            if len(measured) == 2:
                if not all(btk < raw for btk, raw in zip(measured["btk"], measured["baseline"])):
                    errors.append(f"{task_name}: tool result did not shrink: {measured}")
        rows.append((name, errors, before, after))

    print("\nTool results across git status and two git log --stat calls (bytes / estimated tokens):")
    print("| Harness | Works? | Without BTK | With BTK |")
    print("|---|---|---:|---:|")
    for name, errors, before, after in rows:
        print(f"| {name} | {'no' if errors else 'yes'} | {before[0]:,} / {before[1]:,} | "
              f"{after[0]:,} / {after[1]:,} |")
    for name, errors, _, _ in rows:
        for error in errors:
            print(f"{name}: {error}")
    return not any(row[1] for row in rows)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Dogfood BTK in real harness CLIs against loopback.")
    parser.add_argument("--harness-dir", type=Path, required=True,
                        help="directory containing claude, opencode and codex")
    parser.add_argument("--work-dir", type=Path, help="parent directory for run artifacts")
    args = parser.parse_args()
    work = Path(tempfile.mkdtemp(prefix="btk-e2e-", dir=args.work_dir)).resolve()
    print(f"Artifacts: {work}", flush=True)
    raise SystemExit(0 if main(work, args.harness_dir.resolve()) else 1)
