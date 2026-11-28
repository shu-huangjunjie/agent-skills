"""Fill a skill's offline choice form using options available for this task."""

import argparse
import json
from html import escape
from pathlib import Path
import re
import sys
from uuid import uuid4


TEMPLATE = Path(__file__).resolve().parents[1] / "assets" / "choices.html"


def check_fields(config):
    if not all(isinstance(config.get(key), str) and config[key].strip()
               for key in ("title", "action", "reply")) or not config.get("fields"):
        raise ValueError("Provide a title, action, reply prefix and at least one field.")
    previous = set()
    for field in config["fields"]:
        key = field["key"]
        if not re.fullmatch(r"[a-z][a-z0-9_]*", key) or key in previous or not field.get("label"):
            raise ValueError(f"Invalid or duplicate field: {key}")
        rules = [field.get("when", {})]
        if "choices" in field:
            values = set()
            if not field["choices"]:
                raise ValueError(f"Empty choice list: {key}")
            for option in field["choices"]:
                if (not isinstance(option, list) or len(option) not in (2, 3)
                        or not all(isinstance(x, str) and x.strip() for x in option[:2])
                        or option[0] in values):
                    raise ValueError(f"Each choice needs a unique value and label: {key}")
                values.add(option[0])
                if len(option) == 3:
                    rules.append(option[2])
            if "value" in field and field["value"] not in values:
                raise ValueError(f"Unknown initial value: {key}")
        if field.get("fixed") and not field.get("value"):
            raise ValueError(f"Confirmed field needs its value: {key}")
        for rule in rules:
            if (not isinstance(rule, dict) or not rule.keys() <= previous
                    or not all(isinstance(v, list) and v and all(isinstance(i, str) for i in v)
                               for v in rule.values())):
                raise ValueError(f"Conditions must name earlier fields and allowed values: {key}")
        previous.add(key)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--config", type=Path, required=True, help="UTF-8 JSON with the current choices")
    out = parser.add_mutually_exclusive_group(required=True)
    out.add_argument("--out", type=Path, help="Write a Codex visualize fragment")
    out.add_argument("--standalone", action="store_true", help="Print an Antigravity artifact to standard output")
    args = parser.parse_args()
    try:
        config = json.loads(args.config.read_text(encoding="utf-8-sig"))
        check_fields(config)
    except (OSError, ValueError, TypeError, KeyError) as error:
        parser.error(str(error))
    config["host"] = "antigravity" if args.standalone else "codex"
    payload = json.dumps(config, ensure_ascii=False, separators=(",", ":"))
    for char in "<>&\u2028\u2029":
        payload = payload.replace(char, f"\\u{ord(char):04x}")
    form = TEMPLATE.read_text(encoding="utf-8").replace("__FORM_ID__", "choices-" + uuid4().hex)
    form = form.replace("__FORM_CONFIG__", payload)
    if args.standalone:
        title = escape(config["title"])
        page = (f'<!doctype html><html lang="zh-CN"><head><meta charset="utf-8"><title>{title}</title>'
                '<meta name="viewport" content="width=device-width, initial-scale=1">'
                '</head><body class="standalone">' + form + '</body></html>')
        sys.stdout.buffer.write(page.encode("utf-8"))
        return
    if args.out.suffix.lower() != ".html":
        parser.error("--out must name an HTML file.")
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text(form, encoding="utf-8")


if __name__ == "__main__":
    main()
