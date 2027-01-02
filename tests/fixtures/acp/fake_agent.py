#!/usr/bin/env python3
"""Minimal ACP v1 agent used by the BTK relay E2E tests.

Reads newline-delimited JSON-RPC requests from stdin and answers the few methods the tests
send, streaming one `session/update` tool-call notification for `session/prompt`. Flags let the
tests exercise exit-code propagation (`--exit-code N`), non-JSON passthrough (`--raw-line`) and
stderr passthrough (`--stderr TEXT`).
"""
import json
import sys


def emit(message):
    sys.stdout.write(json.dumps(message, separators=(",", ":")) + "\n")
    sys.stdout.flush()


def response(request_id, result):
    emit({"jsonrpc": "2.0", "id": request_id, "result": result})


def notification(method, params):
    emit({"jsonrpc": "2.0", "method": method, "params": params})


TOOL_OUTPUT = "\n".join(
    ["pytest -q", "collected 120 items"]
    + [f"tests/test_pipeline.py::test_case_{i:02d} PASSED" for i in range(80)]
    + [
        "tests/test_pipeline.py::test_contract FAILED",
        "E   AssertionError: shaped output exceeded budget",
        "tests/test_pipeline.py:118: AssertionError",
        "1 failed, 79 passed in 0.42s",
    ]
) + "\n"


def main():
    exit_code = 0
    raw_line = None
    stderr_text = None
    args = sys.argv[1:]
    i = 0
    while i < len(args):
        if args[i] == "--exit-code" and i + 1 < len(args):
            exit_code = int(args[i + 1])
            i += 2
        elif args[i] == "--raw-line" and i + 1 < len(args):
            raw_line = args[i + 1]
            i += 2
        elif args[i] == "--stderr" and i + 1 < len(args):
            stderr_text = args[i + 1]
            i += 2
        else:
            i += 1
    if stderr_text is not None:
        sys.stderr.write(stderr_text)
        sys.stderr.flush()
    if raw_line is not None:
        sys.stdout.write(raw_line + "\n")
        sys.stdout.flush()

    for line in sys.stdin:
        line = line.strip()
        if not line:
            continue
        try:
            message = json.loads(line)
        except ValueError:
            continue
        method = message.get("method")
        request_id = message.get("id")
        if method == "initialize":
            response(request_id, {
                "protocolVersion": 1,
                "agentCapabilities": {"loadSession": False},
                "authMethods": [],
            })
        elif method == "session/new":
            response(request_id, {"sessionId": "sess-acp-1"})
        elif method == "session/prompt":
            notification("session/update", {
                "sessionId": "sess-acp-1",
                "update": {
                    "sessionUpdate": "tool_call_update",
                    "toolCallId": "call-1",
                    "title": "pytest -q",
                    "kind": "execute",
                    "status": "completed",
                    "rawInput": {"command": "pytest -q"},
                    "content": [
                        {"type": "content", "content": {"type": "text", "text": TOOL_OUTPUT}},
                    ],
                },
            })
            notification("session/update", {
                "sessionId": "sess-acp-1",
                "update": {
                    "sessionUpdate": "agent_message_chunk",
                    "content": {"type": "text", "text": "one failure"},
                },
            })
            response(request_id, {"stopReason": "end_turn"})
            if exit_code != 0:
                sys.exit(exit_code)
    sys.exit(exit_code)


if __name__ == "__main__":
    main()
