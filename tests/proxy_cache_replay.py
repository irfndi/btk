"""Five-request coding-agent replay using the repo's recorded command-output corpus.

Provider request envelopes and repetition are synthetic. The loopback upstream
models cache reads with estimated tokens (ceil(UTF-8 bytes / 4)), not provider
tokenizers or live billing. Each provider/profile starts with a cold cache.
"""

import http.client
import json
import os
import socket
import subprocess
import sys
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from threading import Thread


def encode(value, *, sort_keys=False):
    return json.dumps(value, ensure_ascii=False, separators=(",", ":"), sort_keys=sort_keys).encode()


def tokens(data):
    return (len(data) + 3) // 4


def prompt_parts(api, request):
    yield ("model", request["model"]), False
    for tool in request["tools"]:
        yield part("tool", tool)
    if api == "anthropic":
        for block in request["system"]:
            yield part("system", block)
        for message in request["messages"]:
            for block in message["content"]:
                yield part(message["role"], block)
    else:
        for message in request["messages"]:
            yield message, False


def part(kind, block):
    value = dict(block)
    marked = value.pop("cache_control", None) == {"type": "ephemeral"}
    return (kind, value), marked


class Cache:
    def __init__(self):
        self.explicit = set()
        self.implicit = []

    def usage(self, api, request):
        prompt = b""
        ends = []
        marked = []
        for block, breakpoint in prompt_parts(api, request):
            prompt += encode(block, sort_keys=True) + b"\n"
            ends.append(len(prompt))
            if breakpoint:
                marked.append(len(ends) - 1)
        total = tokens(prompt)
        read = 0
        if api == "anthropic":
            for index in marked:
                for end in ends[max(0, index - 19):index + 1]:
                    if prompt[:end] in self.explicit:
                        read = max(read, tokens(prompt[:end]))
            created = 0
            for index in marked:
                prefix = prompt[:ends[index]]
                if tokens(prefix) >= 1024:
                    self.explicit.add(prefix)
                    created = max(created, tokens(prefix) - read)
            return {
                "input_tokens": total - read - created,
                "cache_creation_input_tokens": created,
                "cache_read_input_tokens": read,
                "output_tokens": 1,
            }
        for prior in self.implicit:
            common = next((i for i, (a, b) in enumerate(zip(prior, prompt)) if a != b),
                          min(len(prior), len(prompt)))
            if common >= 4096:
                read = max(read, common // 512 * 128)
        self.implicit.append(prompt)
        return {
            "prompt_tokens": total,
            "prompt_tokens_details": {"cached_tokens": read},
            "completion_tokens": 1,
        }


class Upstream(BaseHTTPRequestHandler):
    def do_POST(self):
        raw = self.rfile.read(int(self.headers["Content-Length"]))
        self.server.received = raw
        api = "anthropic" if self.path == "/v1/messages" else "openai"
        result = encode({"usage": self.server.cache.usage(api, json.loads(raw))})
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(result)))
        self.end_headers()
        self.wfile.write(result)

    def log_message(self, *args):
        pass


def recorded_replay(api):
    corpus = Path(__file__).with_name("fixtures")
    system = (
        "Fix the failing CI checks. Use read-only commands first and cite evidence. "
        "Here are the previous job excerpts for comparison:\n"
        + "\n".join((corpus / name).read_text(encoding="utf-8") for name in
                    ("git_diff.txt", "docker_build.txt", "vitest.txt", "cargo_test.txt", "pytest.txt"))
    )
    schema = {"type": "object", "properties": {"command": {"type": "string"}}, "required": ["command"]}
    tools = [("inspect", "Inspect a file without writing it."), ("shell", "Run a shell command.")]
    question = "Investigate why the checks fail after the dependency update."
    if api == "anthropic":
        tools = [{"name": name, "description": description, "input_schema": schema}
                 for name, description in tools]
        tools[0]["cache_control"] = {"type": "ephemeral"}
        header = {"model": "claude-replay", "max_tokens": 100, "tools": tools,
                  "system": [{"type": "text", "text": system}]}
        messages = [{"role": "user", "content": [{"type": "text", "text": question}]}]
    else:
        tools = [{"type": "function",
                  "function": {"name": name, "description": description, "parameters": schema}}
                 for name, description in tools]
        header = {"model": "gpt-replay", "tools": tools}
        messages = [{"role": "system", "content": system}, {"role": "user", "content": question}]
    yield header | {"messages": messages}
    for i, (command, fixture) in enumerate((
        ("docker build .", "docker_build.txt"),
        ("cargo test", "cargo_test.txt"),
        ("pytest -q", "pytest.txt"),
        ("npm run test", "vitest.txt"),
    )):
        sample = (corpus / fixture).read_text(encoding="utf-8")
        output = sample * 16 + "CI log replay completed\n" + sample
        call_id = f"replay-{i}"
        if api == "anthropic":
            # Anthropic can deliver duplicate runner sections in one textual result.
            messages = messages + [
                {"role": "assistant", "content": [
                    {"type": "tool_use", "id": call_id, "name": "shell", "input": {"command": command}}]},
                {"role": "user", "content": [
                    {"type": "tool_result", "tool_use_id": call_id, "content": output}]},
            ]
        else:
            messages = messages + [
                {"role": "assistant", "tool_calls": [
                    {"type": "function", "id": call_id,
                     "function": {"name": "shell", "arguments": json.dumps({"command": command})}}]},
                {"role": "tool", "tool_call_id": call_id, "content": output},
            ]
        yield header | {"messages": messages}


def protected_prefix(api, request, raw):
    if api == "anthropic":
        marker = b'"cache_control":{"type":"ephemeral"}}'
        return raw[:raw.index(marker) + len(marker)]
    for message in request["messages"]:
        if message["role"] == "tool" and message["content"]:
            encoded = encode(message)
            field = b'"content":'
            return raw[:raw.index(encoded) + encoded.index(field) + len(field)]
    return raw


def wait_port(port, process):
    for _ in range(160):
        if process.poll() is not None:
            raise RuntimeError("BTK proxy exited before opening its listener")
        try:
            with socket.create_connection(("127.0.0.1", port), 0.1):
                return
        except OSError:
            time.sleep(0.05)
    raise RuntimeError("BTK proxy listener did not start")


def replay(binary, directory, stub, profile):
    home = directory / profile
    home.mkdir()
    (home / "config.toml").write_text("[proxy.profiles.off]\nenabled = false\n", encoding="utf-8")
    with socket.socket() as listener:
        listener.bind(("127.0.0.1", 0))
        port = listener.getsockname()[1]
    upstream = f"http://127.0.0.1:{stub.server_port}"
    command = [binary, "proxy", "--port", str(port),
               "--upstream", f"anthropic={upstream}", "--upstream", f"openai={upstream}"]
    if profile == "off":
        command.extend(("--profile", profile))
    with subprocess.Popen(command, env=os.environ | {"BTK_HOME": str(home)}) as process:
        try:
            wait_port(port, process)
            return {api: measure(api, port, stub, profile) for api in ("anthropic", "openai")}
        finally:
            process.terminate()
            try:
                process.wait(timeout=3)
            except subprocess.TimeoutExpired:
                process.kill()


def measure(api, port, stub, profile):
    stub.cache = Cache()
    path = "/v1/messages" if api == "anthropic" else "/v1/chat/completions"
    input_tokens = cache_read = invalidations = 0
    previous_messages = []
    for request in recorded_replay(api):
        raw = encode(request)
        conn = http.client.HTTPConnection("127.0.0.1", port, timeout=8)
        try:
            conn.request("POST", path, body=raw, headers={"Content-Type": "application/json"})
            response = conn.getresponse()
            assert response.status == 200, (api, profile, response.status)
            usage = json.load(response)["usage"]
        finally:
            conn.close()
        if profile == "off":
            assert stub.received == raw
        invalidations += not stub.received.startswith(protected_prefix(api, request, raw))
        if api == "anthropic":
            cache_read += usage["cache_read_input_tokens"]
            input_tokens += sum(usage[key] for key in (
                "input_tokens", "cache_read_input_tokens", "cache_creation_input_tokens"))
        else:
            messages = json.loads(stub.received)["messages"]
            assert messages[:len(previous_messages)] == previous_messages, (api, profile)
            previous_messages = messages
            cache_read += usage["prompt_tokens_details"]["cached_tokens"]
            input_tokens += usage["prompt_tokens"]
    return dict(total_input_tokens=input_tokens, cache_read_tokens=cache_read,
                cache_hit_pct=round(100 * cache_read / input_tokens, 2),
                effective_uncached_tokens=input_tokens - cache_read, prefix_invalidations=invalidations)


def main():
    binary, directory = sys.argv[1:]
    with ThreadingHTTPServer(("127.0.0.1", 0), Upstream) as stub:
        thread = Thread(target=stub.serve_forever, daemon=True)
        thread.start()
        try:
            baseline = replay(binary, Path(directory), stub, "off")
            shaped = replay(binary, Path(directory), stub, "btk")
        finally:
            stub.shutdown()
            thread.join()
    for api in baseline:
        print(json.dumps({"provider": api, "baseline": baseline[api], "btk": shaped[api]}))
    for api in baseline:
        assert baseline[api]["prefix_invalidations"] == shaped[api]["prefix_invalidations"] == 0
        assert shaped[api]["total_input_tokens"] < baseline[api]["total_input_tokens"]
    assert shaped["anthropic"]["cache_read_tokens"] > baseline["anthropic"]["cache_read_tokens"]
    assert shaped["openai"]["cache_hit_pct"] >= baseline["openai"]["cache_hit_pct"]
    assert shaped["openai"]["effective_uncached_tokens"] < baseline["openai"]["effective_uncached_tokens"]


if __name__ == "__main__":
    main()
