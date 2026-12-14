# File: Gemini/locate_entry.py
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 reeloc10

import html
import json
import re
import sys


def strip_tags(raw_html: str) -> str:
    unescaped = html.unescape(raw_html)
    text = re.sub(r"<[^>]+>", "", unescaped)
    return re.sub(r"\n{3,}", "\n\n", text).strip()

def search_activity(path: str, needle: str, show_response: bool = False) -> None:
    with open(path, "r", encoding="utf-8") as f:
        data = json.load(f)

    matches = []
    for idx, item in enumerate(data):
        if item.get("header") != "Gemini Apps":
            continue
        ts = item.get("time", "")
        title = item.get("title", "")
        html_blocks = [
            entry.get("html", "")
            for entry in item.get("safeHtmlItem", [])
            if isinstance(entry, dict)
        ]
        plain_resp = "\n".join(strip_tags(h) for h in html_blocks)

        if needle in ts or needle in title or needle in plain_resp:
            matches.append((idx, ts, title, plain_resp, item.get("details", [])))

    for idx, ts, title, plain_resp, details in matches:
        print(f"--- [{idx}] {ts} ---")
        print(title)
        for d in details:
            if isinstance(d, dict) and d.get("url"):
                print("URL:", d["url"])
        if show_response:
            print("\nResponse:\n" + plain_resp)
        print()

    print(f"Total matches: {len(matches)}")

# In Gemini/locate_entry.py __main__ guard:
if __name__ == "__main__":
    if len(sys.argv) < 3:
        sys.stderr.write(
            f"Usage: python3 {sys.argv[0]} <MyActivity.json> <needle>"
            " [--full]\n"
        )
        sys.exit(1)
    search_activity(
        sys.argv[1], sys.argv[2], show_response="--full" in sys.argv[3:]
    )
