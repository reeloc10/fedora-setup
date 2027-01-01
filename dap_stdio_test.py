# File: dap_stdio_test.py
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10
"""Generic TDD stdio DAP test suite using a safe subprocess pipe."""

import argparse
from collections import defaultdict
import json
import os
import subprocess
import sys
import time


def send_frame(proc, obj):
    payload = json.dumps(obj).encode("utf-8")
    header = f"Content-Length: {len(payload)}\r\n\r\n".encode("ascii")
    proc.stdin.write(header + payload)
    proc.stdin.flush()


def read_frame(stream, timeout=5.0):
    deadline = time.monotonic() + timeout
    content_length = None

    while True:
        if time.monotonic() > deadline:
            raise TimeoutError("Timed out waiting for DAP header")
        line = stream.readline()
        if not line:
            return None
        if line in (b"\r\n", b"\n"):
            break
        lower = line.decode("ascii", errors="replace").strip().lower()
        if lower.startswith("content-length:"):
            content_length = int(lower.split(":", 1)[1].strip())

    if content_length is None:
        raise ValueError("Missing Content-Length header")

    body = b""
    while len(body) < content_length:
        if time.monotonic() > deadline:
            raise TimeoutError("Timed out reading DAP body")
        chunk = stream.read(content_length - len(body))
        if not chunk:
            raise EOFError("Unexpected EOF reading DAP body")
        body += chunk

    return json.loads(body.decode("utf-8"))


def wait_for_response(stream, req_seq, timeout, on_event=None):
    while True:
        msg = read_frame(stream, timeout=timeout)
        if msg is None:
            raise RuntimeError(f"Adapter exited before responding to seq={req_seq}")
        if msg.get("type") == "event" and on_event:
            on_event(msg)
        elif msg.get("type") == "response" and msg.get("request_seq") == req_seq:
            return msg


def wait_for_event(stream, event_name, timeout):
    deadline = time.monotonic() + timeout
    while True:
        remaining = deadline - time.monotonic()
        if remaining <= 0:
            raise TimeoutError(f"Timed out waiting for event '{event_name}'")
        msg = read_frame(stream, timeout=remaining)
        if msg is None:
            raise RuntimeError(f"Adapter exited before emitting '{event_name}'")
        if msg.get("type") == "event" and msg.get("event") == event_name:
            return msg


def wait_for_stop_or_exit(stream, timeout, on_event=None):
    """Wait for a 'stopped' event, or return None on 'exited'/'terminated'/EOF."""
    deadline = time.monotonic() + timeout
    while True:
        remaining = deadline - time.monotonic()
        if remaining <= 0:
            return None
        msg = read_frame(stream, timeout=remaining)
        if msg is None:
            return None
        if msg.get("type") == "event":
            if on_event:
                on_event(msg)
            ev = msg.get("event")
            if ev == "stopped":
                return msg
            if ev in ("exited", "terminated"):
                return None


def _print_dap_event(msg):
    if msg.get("event") == "output":
        body = msg.get("body") or {}
        cat = body.get("category", "stdout")
        text = body.get("output", "")
        if text:
            sys.stderr.write(f"[dap:{cat}] {text}")
            if not text.endswith("\n"):
                sys.stderr.write("\n")
            sys.stderr.flush()


def _parse_positive_int(raw, label):
    try:
        value = int(raw)
    except ValueError as exc:
        raise argparse.ArgumentTypeError(f"Invalid {label}: {raw}") from exc
    if value < 1:
        raise argparse.ArgumentTypeError(f"{label.capitalize()} must be >= 1")
    return value


def parse_breakpoint(spec):
    """Parse <file:line> or <file:line:hits> (hits=0 means unlimited)."""
    parts = spec.rsplit(":", 2)
    if len(parts) < 2:
        raise argparse.ArgumentTypeError(
            "Breakpoint must be formatted as <file:line> or <file:line:hits>"
        )
    if len(parts) == 2:
        path, line_raw = parts
        max_hits = 0
    else:
        path, line_raw, hits_raw = parts
        if not hits_raw.isdigit():
            path = f"{path}:{line_raw}"
            line_raw = hits_raw
            max_hits = 0
        else:
            max_hits = _parse_positive_int(hits_raw, "hit count")

    line = _parse_positive_int(line_raw, "line number")
    return os.path.abspath(path), line, max_hits


def extract_adapter_cmd(raw_cmd):
    if raw_cmd and raw_cmd[0] == "--":
        raw_cmd = raw_cmd[1:]
    if not raw_cmd:
        raise ValueError("Provide an adapter command after --")
    if any("\x00" in arg for arg in raw_cmd):
        raise ValueError("Adapter arguments must not contain NUL bytes")
    return list(raw_cmd)


def format_frame_trace(frames):
    return "\n".join(
        f"    #{idx} {frame.get('name', '<frame>')} "
        f"({(frame.get('source') or {}).get('path', '<unknown>')}:{frame.get('line', '?')})"
        for idx, frame in enumerate(frames)
    )


def _request_and_assert(send_req, stream, command, arguments, timeout, check, err_msg):
    seq = send_req(command, arguments)
    resp = wait_for_response(stream, seq, timeout, on_event=_print_dap_event)
    assert resp.get("success") is True, f"{command} failed: {resp}"
    body = resp.get("body", {})
    assert check(body), f"{err_msg}: {resp}"
    return body


def _request_failure(send_req, stream, command, arguments, timeout, err_msg):
    seq = send_req(command, arguments)
    resp = wait_for_response(stream, seq, timeout, on_event=_print_dap_event)
    assert resp.get("success") is False, f"{command} unexpectedly succeeded: {resp}"
    message = resp.get("message")
    assert message, f"{err_msg}: missing failure message"
    return resp


def _verify_evaluations(args, frame_id, send_req, stream):
    for expr in args.evaluate:
        body = _request_and_assert(
            send_req,
            stream,
            "evaluate",
            {"expression": expr, "frameId": frame_id, "context": "repl"},
            args.timeout,
            lambda b: isinstance(b.get("result"), str) and bool(b["result"].strip()),
            f"evaluate '{expr}' missing string result",
        )
        assert not body["result"].startswith("<not paused>"), (
            f"evaluate '{expr}' returned unpaused placeholder: {body['result']}"
        )
        print(f"[PASS] evaluate {expr!r} -> {body['result']}", file=sys.stderr)


def _verify_strict_protocol(send_req, stream, args):
    body = _request_and_assert(
        send_req,
        stream,
        "setExceptionBreakpoints",
        {"filters": []},
        args.timeout,
        lambda b: isinstance(b, dict),
        "setExceptionBreakpoints rejected an empty filter list",
    )
    print("[PASS] setExceptionBreakpoints (empty filter list)", file=sys.stderr)

    _request_failure(
        send_req,
        stream,
        "launch",
        {},
        args.timeout,
        "launch with no program unexpectedly succeeded",
    )
    print("[PASS] launch rejects missing program", file=sys.stderr)

    _request_failure(
        send_req,
        stream,
        "unsupportedTestCommand",
        {},
        args.timeout,
        "unsupported DAP command unexpectedly succeeded",
    )
    print("[PASS] unsupported request returns failure", file=sys.stderr)


def _configure_breakpoints(args, send_req, stream):
    bp_caps = {}
    bp_verified = {}
    fn_verified = False

    if args.breakpoint:
        by_file = defaultdict(list)
        for bp_file, bp_line, max_hits in args.breakpoint:
            by_file[bp_file].append((bp_line, max_hits))

        for bp_file, entries in by_file.items():
            lines = [ln for ln, _ in entries]
            body = _request_and_assert(
                send_req,
                stream,
                "setBreakpoints",
                {"source": {"path": bp_file}, "breakpoints": [{"line": ln} for ln in lines]},
                args.timeout,
                lambda b: (
                    len(b.get("breakpoints", [])) == len(lines)
                    and all(bp.get("verified") is True for bp in b.get("breakpoints", []))
                ),
                f"Breakpoints not verified for {bp_file}",
            )
            for (ln, max_hits), bp in zip(entries, body["breakpoints"]):
                resolved_line = bp.get("line", ln)
                verified = bool(bp.get("verified"))
                bp_caps[(bp_file, resolved_line)] = max_hits
                bp_verified[(bp_file, ln)] = verified
                bp_verified[(bp_file, resolved_line)] = verified
                cap_label = f"hits<={max_hits}" if max_hits else "hits=inf"
                print(
                    f"[PASS] setBreakpoints {bp_file}:{ln} "
                    f"(verified={verified}, line={resolved_line}, {cap_label})",
                    file=sys.stderr,
                )

    if args.function:
        body = _request_and_assert(
            send_req,
            stream,
            "setFunctionBreakpoints",
            {"functions": [{"name": args.function}]},
            args.timeout,
            lambda b: bool(b.get("breakpoints")) and b["breakpoints"][0].get("verified") is True,
            f"Function breakpoint '{args.function}' not verified",
        )
        fn_verified = bool(body["breakpoints"][0].get("verified"))
        print(f"[PASS] setFunctionBreakpoints ({args.function})", file=sys.stderr)

    return bp_caps, bp_verified, fn_verified


def _print_requested_summary(
    args,
    bp_caps,
    bp_verified,
    fn_verified,
    bp_hits,
    bp_last_stop,
    bp_last_snapshot,
    fn_hits,
    fn_last_stop,
):
    print("  requested breakpoints:", file=sys.stderr)
    for bp_file, bp_line, max_hits in args.breakpoint:
        resolved_line = next(
            (ln for (f, ln), cap in bp_caps.items() if f == bp_file and ln == bp_line and cap == max_hits),
            bp_line,
        )
        key = (bp_file, resolved_line) if (bp_file, resolved_line) in bp_hits else (bp_file, bp_line)
        hits = bp_hits.get(key, 0)
        cap_label = f"/{max_hits}" if max_hits else "/inf"
        verified = bp_verified.get(key, False)
        last_stop, last_reason = bp_last_stop.get(key, (None, "none"))
        print(
            f"    line {bp_file}:{bp_line} verified={verified} "
            f"-> {hits}{cap_label} hit(s) (last=stop#{last_stop}, reason={last_reason})",
            file=sys.stderr,
        )
        snap = bp_last_snapshot.get(key)
        if snap is not None:
            frames, scopes_dump = snap
            print("      call trace:\n" + format_frame_trace(frames), file=sys.stderr)
            for scope_name, variables in scopes_dump:
                print(f"      {scope_name} ({len(variables)} entries):", file=sys.stderr)
                for entry in variables:
                    print(f"        {entry.get('name', '?')} = {entry.get('value', '')}", file=sys.stderr)
    if args.function:
        last_stop, last_reason = fn_last_stop or (None, "none")
        print(
            f"    func {args.function} verified={fn_verified} "
            f"-> {fn_hits} stop(s) (last=stop#{last_stop}, reason={last_reason})",
            file=sys.stderr,
        )


def _inspect_stops(args, bp_caps, bp_verified, fn_verified, send_req, stream):
    hit_count = 0
    fn_hits = 0
    fn_last_stop = None
    bp_hits = defaultdict(int)
    bp_last_stop = {}
    bp_last_snapshot = {}

    while hit_count < args.max_stops:
        stopped = wait_for_stop_or_exit(stream, args.timeout, on_event=_print_dap_event)
        if stopped is None:
            break

        hit_count += 1
        body = stopped.get("body", {})
        thread_id = body.get("threadId", 1)
        reason = body.get("reason", "unknown")

        threads_body = _request_and_assert(
            send_req, stream, "threads", {}, args.timeout,
            lambda b: len(b.get("threads", [])) >= 1, "Expected >=1 thread",
        )
        assert len(threads_body["threads"]) >= 1

        st_body = _request_and_assert(
            send_req, stream, "stackTrace", {"threadId": thread_id}, args.timeout,
            lambda b: len(b.get("stackFrames", [])) >= 1, "Expected >=1 stack frame",
        )
        frames = st_body["stackFrames"]
        top = frames[0]
        top_name = top.get("name", "")
        top_path = (top.get("source") or {}).get("path", "<unknown>")
        top_line = top.get("line", "?")

        if args.function and args.function in top_name and reason == "function breakpoint":
            fn_hits += 1
            fn_last_stop = (hit_count, reason)

        inspect_this_stop = True
        bp_key = None
        if reason == "breakpoint":
            bp_key = (top_path, top_line)
            bp_hits[bp_key] += 1
            bp_last_stop[bp_key] = (hit_count, reason)
            cap = bp_caps.get(bp_key, 0)
            if cap > 0 and bp_hits[bp_key] > cap:
                inspect_this_stop = False

        scopes_dump = []
        if inspect_this_stop:
            if args.trace:
                print(f"\n[STOP #{hit_count}] reason={reason} threadId={thread_id}", file=sys.stderr)
                print("  call trace:\n" + format_frame_trace(frames), file=sys.stderr)
            else:
                print(
                    f"[STOP #{hit_count}] reason={reason} top={top_name} ({top_path}:{top_line})",
                    file=sys.stderr,
                )

            scopes_body = _request_and_assert(
                send_req, stream, "scopes", {"frameId": top["id"]}, args.timeout,
                lambda b: len(b.get("scopes", [])) >= 1, "Expected >=1 scope",
            )
            if getattr(args, "strict_protocol", False):
                _request_failure(
                    send_req,
                    stream,
                    "scopes",
                    {"frameId": 2147483647},
                    args.timeout,
                    "scopes with an invalid frameId unexpectedly succeeded",
                )
                print(f"[PASS] scopes rejects invalid frameId at stop #{hit_count}", file=sys.stderr)
            for scope in scopes_body["scopes"]:
                var_ref = scope.get("variablesReference", 0)
                if not var_ref:
                    continue
                vars_body = _request_and_assert(
                    send_req, stream, "variables", {"variablesReference": var_ref}, args.timeout,
                    lambda b: isinstance(b.get("variables"), list), "Expected variables list",
                )
                variables = vars_body["variables"]
                scopes_dump.append((scope.get("name", "Scope"), variables))
                if args.trace:
                    print(f"  {scope.get('name', 'Scope')} ({len(variables)} entries):", file=sys.stderr)
                    for entry in variables:
                        print(f"    {entry.get('name', '?')} = {entry.get('value', '')}", file=sys.stderr)

            if args.evaluate:
                _verify_evaluations(args, top["id"], send_req, stream)

            if bp_key is not None:
                bp_last_snapshot[bp_key] = (frames, scopes_dump)

        _request_and_assert(
            send_req, stream, "continue", {"threadId": thread_id}, args.timeout,
            lambda _b: True, "continue failed",
        )

    assert hit_count >= 1, "Expected at least one breakpoint stop"
    if args.function:
        assert fn_hits >= 1, (
            f"Expected at least one stop with top frame matching '{args.function}'"
        )
    _print_requested_summary(
        args,
        bp_caps,
        bp_verified,
        fn_verified,
        bp_hits,
        bp_last_stop,
        bp_last_snapshot,
        fn_hits,
        fn_last_stop,
    )
    print(f"[PASS] inspected {hit_count} breakpoint stop(s)", file=sys.stderr)


def _cleanup_process(proc, timeout):
    if proc.stdin and not proc.stdin.closed:
        proc.stdin.close()
    stderr_out = proc.stderr.read().decode("utf-8", errors="replace") if proc.stderr else ""
    for pipe in (proc.stdout, proc.stderr):
        if pipe and not pipe.closed:
            pipe.close()
    try:
        rc = proc.wait(timeout=timeout)
    except subprocess.TimeoutExpired:
        proc.kill()
        rc = proc.wait()
    if stderr_out.strip():
        print(f"[adapter stderr]\n{stderr_out}", file=sys.stderr)
    if rc not in (0, -15):
        print(f"Adapter exited with code {rc}", file=sys.stderr)


def main():
    parser = argparse.ArgumentParser(description="Generic TDD stdio DAP test.")
    parser.add_argument("--adapter-id", default="generic", help="DAP adapterID")
    parser.add_argument("--program", help="Target program path for launch")
    parser.add_argument("--cwd", help="Working directory for launch")
    parser.add_argument(
        "--function",
        default="main",
        help="Function breakpoint name (default: main; empty string to skip)",
    )
    parser.add_argument(
        "--breakpoint",
        type=parse_breakpoint,
        action="append",
        default=[],
        help="Line breakpoint <file:line> or <file:line:hits> (repeatable)",
    )
    parser.add_argument(
        "--evaluate",
        action="append",
        default=[],
        help="Expression to evaluate at each stop (repeatable)",
    )
    parser.add_argument(
        "--max-stops",
        type=int,
        default=32,
        help="Safety cap on repeated breakpoint stops (default: 32)",
    )
    parser.add_argument(
        "--trace",
        action="store_true",
        help="Print full call traces and scope variables at each stop",
    )
    parser.add_argument(
        "--strict-protocol",
        action="store_true",
        help="Verify explicit failures for unsupported and malformed protocol requests",
    )
    parser.add_argument("--timeout", type=float, default=5.0, help="Read timeout (sec)")
    parser.add_argument("cmd", nargs=argparse.REMAINDER, help="Adapter command after --")
    args = parser.parse_args()

    try:
        cmd = extract_adapter_cmd(args.cmd)
    except ValueError as exc:
        parser.error(str(exc))

    proc = subprocess.Popen(
        cmd,
        shell=False,
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
    )

    seq = 0

    def send_req(command, arguments=None):
        nonlocal seq
        seq += 1
        send_frame(proc, {
            "seq": seq,
            "type": "request",
            "command": command,
            "arguments": arguments or {},
        })
        return seq

    exit_code = 0
    try:
        seen_initialized = False

        def track_init(ev):
            nonlocal seen_initialized
            _print_dap_event(ev)
            if ev.get("event") == "initialized":
                seen_initialized = True

        init_seq = send_req("initialize", {
            "clientID": "dap-tdd-test",
            "clientName": "dap-tdd-test",
            "adapterID": args.adapter_id,
            "pathFormat": "path",
            "linesStartAt1": True,
            "columnsStartAt1": True,
        })
        init_resp = wait_for_response(proc.stdout, init_seq, args.timeout, on_event=track_init)
        assert init_resp.get("success") is True, f"initialize failed: {init_resp}"
        if not seen_initialized:
            wait_for_event(proc.stdout, "initialized", args.timeout)
        print("[PASS] initialize + initialized event", file=sys.stderr)

        caps = init_resp.get("body", {})
        supports_memory = bool(caps.get("supportsMemoryRequest"))
        print(f"[INFO] capabilities: supportsMemoryRequest={supports_memory}", file=sys.stderr)

        if args.strict_protocol:
            _verify_strict_protocol(send_req, proc.stdout, args)

        bp_caps, bp_verified, fn_verified = _configure_breakpoints(args, send_req, proc.stdout)

        if args.program:
            prog_abs = os.path.abspath(args.program)
            _request_and_assert(
                send_req,
                proc.stdout,
                "launch",
                {
                    "program": prog_abs,
                    "cwd": args.cwd or os.path.dirname(prog_abs),
                    "args": [],
                },
                args.timeout,
                lambda _b: True,
                "launch failed",
            )
            print(f"[PASS] launch {args.program}", file=sys.stderr)

        _request_and_assert(
            send_req, proc.stdout, "configurationDone", {}, args.timeout,
            lambda _b: True, "configurationDone failed",
        )
        print("[PASS] configurationDone", file=sys.stderr)

        if args.function or args.breakpoint:
            _inspect_stops(args, bp_caps, bp_verified, fn_verified, send_req, proc.stdout)

        _request_and_assert(
            send_req, proc.stdout, "disconnect", {}, args.timeout,
            lambda _b: True, "disconnect failed",
        )
        print("[PASS] disconnect", file=sys.stderr)

    except AssertionError as exc:
        exit_code = 1
        print(f"[FAIL] {exc}", file=sys.stderr)
        raise
    finally:
        _cleanup_process(proc, args.timeout)
        if exit_code:
            sys.exit(exit_code)


if __name__ == "__main__":
    main()
