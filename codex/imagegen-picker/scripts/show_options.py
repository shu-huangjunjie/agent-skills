"""Prepare one offline, request-scoped image settings form for the conversation."""

import argparse
import json
from math import gcd
from pathlib import Path
import re
from uuid import uuid4


TEMPLATE = Path(__file__).resolve().parents[1] / "assets" / "options.html"
CATALOG = json.loads(TEMPLATE.with_name("models.json").read_text(encoding="utf-8"))
FIELDS = {
    "channel": ("builtin", "api"), "model": (), "quality": ("low", "medium", "high", "xhigh", "max", "auto"),
    "aspect": (), "size": (), "complexity": ("low", "medium", "high"), "background": ("opaque", "transparent", "auto"),
    "format": ("png", "jpeg", "webp"), "n": (), "modelLike": tuple(CATALOG["models"]),
}


def settings(items, parser):
    result = {}
    for item in items:
        key, separator, value = item.partition("=")
        value = value.strip().lower()
        if not separator or key not in FIELDS or not value or key in result:
            parser.error(f"Invalid or repeated setting: {key}. Use one field=value per flag.")
        if FIELDS[key] and value not in FIELDS[key]:
            parser.error(f"Invalid {key}. Expected one of {', '.join(FIELDS[key])}.")
        if key == "n":
            if not value.isascii() or not value.isdecimal() or not 1 <= int(value) < 2**53:
                parser.error("n must be a positive, exactly representable integer.")
            value = int(value)
        elif key == "aspect" and value != "auto":
            try:
                value = aspect_ratio(value)
            except argparse.ArgumentTypeError as exc:
                parser.error(str(exc))
        elif key == "size" and value != "auto":
            match = re.fullmatch(r"([1-9][0-9]*)\s*[x×]\s*([1-9][0-9]*)", value)
            if not match:
                parser.error("size must be WIDTHxHEIGHT or auto.")
            value = "x".join(match.groups())
        elif key == "model" and value not in ("system", "chatgpt-image-latest") and not re.fullmatch(r"gpt-image-[a-z0-9.-]+", value):
            parser.error("model must be system or an official GPT Image model ID.")
        result[key] = value
    if "model" in result:
        route = "builtin" if result["model"] == "system" else "api"
        if result.setdefault("channel", route) != route:
            parser.error("The selected model and channel conflict.")
    return result


def aspect_ratio(value):
    if value in ("landscape", "portrait", "square", "auto"):
        return value
    match = re.fullmatch(r"([1-9][0-9]{0,4})[:：]([1-9][0-9]{0,4})", value)
    if not match:
        raise argparse.ArgumentTypeError("Use a ratio such as 16:9, or landscape, portrait, square.")
    w, h = map(int, match.groups())
    divisor = gcd(w, h)
    return f"{w // divisor}:{h // divisor}"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--subject", default="", help="Short task label. Leave empty to ask in this form.")
    parser.add_argument("--intent", choices=("preview", "generate", "choose"), required=True)
    parser.add_argument("--fixed", action="append", default=[], metavar="FIELD=VALUE")
    parser.add_argument("--last", action="append", default=[], metavar="FIELD=VALUE")
    parser.add_argument("--aspect", type=aspect_ratio, help="A ratio or orientation already requested.")
    parser.add_argument("--model-like", choices=CATALOG["models"],
                        help="Verified controls for another fixed API model with identical capabilities.")
    parser.add_argument("--need-reference", action="store_true", help="Ask for a missing edit/reference image.")
    args = parser.parse_args()
    fixed, last = settings(args.fixed, parser), settings(args.last, parser)
    fixed_aspect = fixed.pop("aspect", None)
    if fixed_aspect and args.aspect and fixed_aspect != args.aspect:
        parser.error("Use the same ratio in --fixed aspect and --aspect, or specify only one.")
    aspect = fixed_aspect or args.aspect
    model_like = fixed.pop("modelLike", None) or args.model_like
    if model_like and (fixed.get("channel") != "api" or not fixed.get("model")):
        parser.error("--model-like requires --fixed model=MODEL_ID.")
    if last:
        required = FIELDS.keys() - {"aspect", "complexity", "modelLike"}
        model_info = CATALOG["models"].get(last.get("model")) or CATALOG["models"].get(last.get("modelLike"), {})
        family = model_info.get("family")
        if last.get("channel") == "builtin" or CATALOG["families"].get(family, {}).get("complexity"):
            required = required | {"complexity"}
        if not required.issubset(last):
            parser.error("--last requires the complete previously confirmed settings for the selected model.")
    if args.out.suffix.lower() != ".html":
        parser.error("--out must point to an HTML file.")
    config = {"subject": args.subject.strip(), "intent": args.intent, "fixed": fixed, "last": last or None,
              "aspect": aspect, "modelLike": model_like, "catalog": CATALOG, "needReference": args.need_reference}
    data = json.dumps(config, ensure_ascii=False, separators=(",", ":"))
    # Protect the JSON script element even when the task label contains markup.
    for char in "<>&\u2028\u2029":
        data = data.replace(char, f"\\u{ord(char):04x}")
    fragment = TEMPLATE.read_text(encoding="utf-8")
    if fragment.count("__PICKER_CONFIG__") != 1:
        parser.error("The settings template is missing its single configuration placeholder.")
    fragment = fragment.replace("__PICKER_ID__", f"image-options-{uuid4().hex}").replace("__PICKER_CONFIG__", data)
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text(fragment, encoding="utf-8")
    print(args.out.resolve().as_posix())


if __name__ == "__main__":
    main()
