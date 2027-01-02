import json
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

FINAL = "I inspected the requested repository output."


def call_id(index):
    return f"call_btk_fixture_{index}"


def arguments(name, cwd, command):
    if name == "Bash":
        return {"command": command, "description": "Inspect fixture repository"}
    if name == "bash":
        return {"command": command, "description": "Inspect fixture repository", "workdir": cwd}
    if name == "shell_command":
        return {"command": command, "workdir": cwd}
    return {"cmd": command, "workdir": cwd}


def tool_text(value):
    if isinstance(value, str):
        return value
    if isinstance(value, list):
        return "\n".join(tool_text(part) for part in value)
    if isinstance(value, dict):
        return tool_text(value.get("text", value.get("content", "")))
    return ""


class Server(ThreadingHTTPServer):
    def record(self, **event):
        with self.log.open("a") as file:
            file.write(json.dumps(event, ensure_ascii=False) + "\n")


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def reply(self, body, sse=False):
        self.server.record(kind="response", path=self.path, body=body)
        if sse:
            parts = []
            for event, data in body:
                parts.append((f"event: {event}\n" if event else "") +
                             f"data: {data if isinstance(data, str) else json.dumps(data)}\n\n")
            raw = "".join(parts).encode()
        else:
            raw = json.dumps(body).encode()
        self.send_response(200)
        self.send_header("Content-Type", "text/event-stream" if sse else "application/json")
        self.send_header("Content-Length", str(len(raw)))
        self.end_headers()
        self.wfile.write(raw)

    def do_GET(self):
        self.server.record(kind="request", path=self.path)
        self.reply({"object": "list", "data": []} if "models" in self.path else {})

    def do_POST(self):
        prompt = json.loads(self.rfile.read(int(self.headers.get("Content-Length", "0"))) or "{}")
        self.server.record(kind="request", path=self.path, body=prompt)
        path = self.path.split("?")[0]
        if path.endswith("/count_tokens"):
            self.reply({"input_tokens": 100})
        elif path.endswith("/messages"):
            self.anthropic(prompt)
        elif path.endswith("/chat/completions"):
            self.chat(prompt)
        elif path.endswith("/responses"):
            self.openai_responses(prompt)
        else:
            self.reply({})

    def result(self, value):
        text = tool_text(value)
        self.server.record(kind="tool_result", text=text, bytes=len(text.encode()),
                           estimated_tokens=len(text) // 4)

    def anthropic(self, prompt):
        contents = [block for msg in prompt.get("messages", [])
                    if isinstance(msg.get("content"), list)
                    for block in msg["content"] if block.get("type") == "tool_result"]
        if contents:
            self.result(contents[-1]["content"])
        finished = len(contents) >= self.server.repetitions
        if finished:
            block = {"type": "text", "text": FINAL}
            delta = {"type": "text_delta", "text": FINAL}
            empty = {"type": "text", "text": ""}
        else:
            args = arguments("Bash", self.server.cwd, self.server.command)
            block = {"type": "tool_use", "id": call_id(len(contents)), "name": "Bash", "input": args}
            delta = {"type": "input_json_delta", "partial_json": json.dumps(args)}
            empty = {**block, "input": {}}
        stop = "end_turn" if finished else "tool_use"
        message = {"id": "msg_fixture", "type": "message", "role": "assistant",
                   "model": prompt["model"], "content": [], "stop_reason": None,
                   "stop_sequence": None, "usage": {"input_tokens": 100, "output_tokens": 0}}
        if not prompt.get("stream"):
            self.reply({**message, "content": [block], "stop_reason": stop})
            return
        events = [("message_start", {"message": message}),
                  ("content_block_start", {"index": 0, "content_block": empty}),
                  ("content_block_delta", {"index": 0, "delta": delta}),
                  ("content_block_stop", {"index": 0}),
                  ("message_delta", {"delta": {"stop_reason": stop, "stop_sequence": None},
                                     "usage": {"output_tokens": 20}}),
                  ("message_stop", {})]
        self.reply([(name, {"type": name, **data}) for name, data in events], True)

    def chat(self, prompt):
        contents = [msg["content"] for msg in prompt.get("messages", []) if msg["role"] == "tool"]
        has_bash = any(tool.get("function", {}).get("name") == "bash" for tool in prompt.get("tools", []))
        if contents:
            self.result(contents[-1])
        finished = len(contents) >= self.server.repetitions
        if finished:
            delta = {"content": FINAL}
        elif not has_bash:
            delta = {"content": "Inspect fixture history"}
        else:
            name = "bash"
            delta = {"tool_calls": [{"index": 0, "id": call_id(len(contents)), "type": "function",
                                     "function": {"name": name, "arguments": json.dumps(
                                         arguments(name, self.server.cwd, self.server.command))}}]}
        reason = "stop" if finished or not has_bash else "tool_calls"
        usage = {"prompt_tokens": 100, "completion_tokens": 20, "total_tokens": 120}
        common = {"id": "chatcmpl-fixture", "created": 1, "model": prompt["model"]}
        if not prompt.get("stream"):
            self.reply({**common, "object": "chat.completion", "usage": usage,
                        "choices": [{"index": 0, "message": {"role": "assistant", **delta},
                                     "finish_reason": reason}]})
            return
        common["object"] = "chat.completion.chunk"
        events = [(None, {**common, "choices": [{"index": 0, "delta": {"role": "assistant", **delta},
                                                 "finish_reason": None}]}),
                  (None, {**common, "choices": [{"index": 0, "delta": {}, "finish_reason": reason}]}),
                  (None, {**common, "choices": [], "usage": usage}),
                  (None, "[DONE]")]
        self.reply(events, True)

    def openai_responses(self, prompt):
        contents = [item["output"] for item in prompt.get("input", [])
                    if isinstance(item, dict) and item.get("type") == "function_call_output"]
        if contents:
            self.result(contents[-1])
        finished = len(contents) >= self.server.repetitions
        if finished:
            part = {"type": "output_text", "text": FINAL, "annotations": []}
            item = {"id": "msg_fixture", "type": "message", "role": "assistant",
                    "content": [part], "status": "completed"}
            empty = {**item, "content": [], "status": "in_progress"}
            chunks = [("response.content_part.added", {"content_index": 0, "part": {**part, "text": ""}}),
                      ("response.output_text.delta", {"content_index": 0, "delta": FINAL}),
                      ("response.output_text.done", {"content_index": 0, "text": FINAL}),
                      ("response.content_part.done", {"content_index": 0, "part": part})]
        else:
            tools = [t.get("name") for t in prompt.get("tools", [])]
            name = next(n for n in ("shell_command", "exec_command", "bash") if n in tools)
            args = json.dumps(arguments(name, self.server.cwd, self.server.command))
            item = {"id": f"fc_fixture_{len(contents)}", "type": "function_call", "name": name,
                    "call_id": call_id(len(contents)),
                    "arguments": args, "status": "completed"}
            empty = {**item, "arguments": "", "status": "in_progress"}
            chunks = [("response.function_call_arguments.delta", {"delta": args}),
                      ("response.function_call_arguments.done", {"arguments": args, "name": name})]
        response = {"id": f"resp_fixture_{len(contents)}", "object": "response", "created_at": 1,
                    "status": "completed", "model": prompt["model"], "output": [item],
                    "usage": {"input_tokens": 100, "input_tokens_details": {"cached_tokens": 0},
                              "output_tokens": 20, "output_tokens_details": {"reasoning_tokens": 0},
                              "total_tokens": 120}}
        if not prompt.get("stream"):
            self.reply(response)
            return
        events = [("response.created", {"response": {**response, "output": [], "status": "in_progress"}}),
                  ("response.output_item.added", {"output_index": 0, "item": empty}),
                  *((name, {"output_index": 0, "item_id": item["id"], **data}) for name, data in chunks),
                  ("response.output_item.done", {"output_index": 0, "item": item}),
                  ("response.completed", {"response": response})]
        self.reply([(name, {"type": name, "sequence_number": i, **data})
                    for i, (name, data) in enumerate(events)], True)
