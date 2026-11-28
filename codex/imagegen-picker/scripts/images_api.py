"""Submit the selected model's supported settings to the official Images API."""

import argparse
import base64
from contextlib import ExitStack
import json
import os
from pathlib import Path
import re
import sys
from tempfile import TemporaryDirectory

from openai import APIConnectionError, APIStatusError, OpenAI
from PIL import Image


CATALOG = json.loads((Path(__file__).resolve().parents[1] / "assets" / "models.json").read_text(encoding="utf-8"))
FORMATS = {".png": "png", ".jpg": "jpeg", ".jpeg": "jpeg", ".webp": "webp"}


def pixel_size(value):
    if value.strip().lower() == "auto":
        return "auto"
    match = re.fullmatch(r"\s*(\d+)\s*[xX×]\s*(\d+)\s*", value)
    if not match:
        raise argparse.ArgumentTypeError("Use WIDTHxHEIGHT or auto.")
    width, height = map(int, match.groups())
    if (width % 16 or height % 16 or max(width, height) > 3840
            or max(width, height) > 3 * min(width, height)
            or not 655_360 <= width * height <= 8_294_400):
        raise argparse.ArgumentTypeError("Both sides must be multiples of 16, at most 3840 px, "
                                         "within 3:1 and cover 655360–8294400 pixels.")
    return f"{width}x{height}"


def project_key():
    key = os.environ.get("OPENAI_API_KEY", "").strip()
    if not key and os.name == "nt":
        import winreg
        try:
            with winreg.OpenKey(winreg.HKEY_CURRENT_USER, "Environment") as variables:
                key = winreg.QueryValueEx(variables, "OPENAI_API_KEY")[0].strip()
        except FileNotFoundError:
            pass
    if not key:
        raise ValueError("Set OPENAI_API_KEY in your local user environment.")
    return key


def save_images(items, paths, image_format, background):
    if not items or len(items) != len(paths):
        raise ValueError("The returned image count differs from the requested count.")
    details = []
    with TemporaryDirectory(dir=paths[0].parent) as directory:
        staged = []
        for item, path in zip(items, paths):
            source = Path(directory) / path.name
            if not item.b64_json:
                raise ValueError("The API returned an image without binary data.")
            source.write_bytes(base64.b64decode(item.b64_json, validate=True))
            with Image.open(source) as native:
                native.load()
                if (native.format or "").lower() != image_format:
                    raise ValueError(f"Requested {image_format} but received {native.format}.")
                transparent = native.convert("RGBA").getchannel("A").getextrema()[0] < 255
                details.append({"path": str(path), "native_size": f"{native.width}x{native.height}",
                                "transparent_pixels": transparent})
                if background != "auto" and transparent != (background == "transparent"):
                    print(f"Background differs from the request. Check {path.name}.", file=sys.stderr)
            staged.append(source)
        published = []
        try:
            for source, path in zip(staged, paths):
                # On Windows rename is exclusive. Hard links provide the same guarantee on POSIX.
                if os.name == "nt":
                    source.rename(path)
                else:
                    os.link(source, path)
                published.append(path)
        except OSError:
            for path in published:
                path.unlink(missing_ok=True)
            raise
    return details


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--model", required=True)
    parser.add_argument("--model-like", choices=CATALOG["models"], help="Verified controls for an additional official model.")
    parser.add_argument("--quality", choices=("low", "medium", "high", "xhigh", "max", "auto"), required=True)
    parser.add_argument("--size", type=pixel_size, required=True)
    parser.add_argument("--complexity", choices=("low", "medium", "high"))
    parser.add_argument("--background", choices=("opaque", "transparent", "auto"), required=True)
    parser.add_argument("--out", required=True, type=Path, help="PNG, JPEG or WebP path. Determines output_format.")
    parser.add_argument("--n", type=int, choices=range(1, 11), default=1)
    prompts = parser.add_mutually_exclusive_group(required=True)
    prompts.add_argument("--prompt")
    prompts.add_argument("--prompt-file", type=Path)
    parser.add_argument("--image", type=Path, action="append", default=[], help="Edit target or reference image.")
    parser.add_argument("--mask", type=Path)
    parser.add_argument("--output-compression", type=int)
    parser.add_argument("--dry-run", action="store_true", help="Validate settings without credentials or network.")
    args = parser.parse_args(argv)

    spec = CATALOG["models"].get(args.model) or CATALOG["models"].get(args.model_like)
    if not spec or not re.fullmatch(r"gpt-image-[a-z0-9.-]+|chatgpt-image-latest", args.model):
        parser.error("Choose a listed GPT Image model or supply a verified --model-like profile.")
    capabilities = CATALOG["families"][spec["family"]]
    if args.quality not in capabilities["quality"]:
        parser.error("Supported quality settings: " + ", ".join(capabilities["quality"]))
    if args.size != "auto" and "sizes" in capabilities and args.size not in capabilities["sizes"]:
        parser.error("Supported sizes: " + ", ".join(capabilities["sizes"]) + ", auto")
    image_format = FORMATS.get(args.out.suffix.lower())
    if not image_format:
        parser.error("--out must end in .png, .jpg, .jpeg or .webp.")
    if args.background == "transparent" and image_format == "jpeg":
        parser.error("Transparent output requires PNG or WebP.")
    if args.output_compression is not None and (image_format == "png" or not 0 <= args.output_compression <= 100):
        parser.error("Compression must be 0–100 for JPEG or WebP.")
    if len(args.image) > 16 or (args.mask and not args.image):
        parser.error("Edits accept up to 16 images. A mask requires an input image.")
    for path in args.image + ([args.mask] if args.mask else []):
        if not path.is_file():
            parser.error(f"Input image not found: {path}")

    prompt = args.prompt_file.read_text(encoding="utf-8-sig") if args.prompt_file else args.prompt
    if not prompt.strip():
        parser.error("The prompt is empty.")
    paths = ([args.out] if args.n == 1 else
             [args.out.with_name(f"{args.out.stem}-{i:02d}{args.out.suffix}") for i in range(1, args.n + 1)])
    fields = {"model": args.model, "quality": args.quality, "size": args.size,
              "background": args.background, "n": args.n, "output_format": image_format}
    if args.complexity:
        if capabilities["complexity"]:
            fields["complexity"] = args.complexity
        else:
            # Older picker invocations included this flag for every Sunburst/Flare model.
            print(f"Omitting unsupported complexity for {args.model}.", file=sys.stderr)
    if args.output_compression is not None:
        fields["output_compression"] = args.output_compression
    endpoint = "/v1/images/edits" if args.image else "/v1/images/generations"
    if args.dry_run:
        print(json.dumps({"endpoint": endpoint, "parameters": fields, "prompt_chars": len(prompt),
                          "images": list(map(str, args.image)), "mask": str(args.mask) if args.mask else None,
                          "outputs": list(map(str, paths))}, ensure_ascii=False, indent=2))
        return

    if any(path.exists() for path in paths):
        parser.error("An output file already exists. Choose a new filename.")
    args.out.parent.mkdir(parents=True, exist_ok=True)
    os.environ["OPENAI_API_KEY"] = project_key()
    with OpenAI(base_url="https://api.openai.com/v1", max_retries=0) as client, ExitStack() as files:
        if args.image:
            fields["image"] = [files.enter_context(path.open("rb")) for path in args.image]
            if args.mask:
                fields["mask"] = files.enter_context(args.mask.open("rb"))
            result = client.images.edit(prompt=prompt, **fields)
        else:
            result = client.images.generate(prompt=prompt, **fields)
    outputs = save_images(result.data, paths, image_format, args.background)
    usage = result.usage.model_dump(exclude_none=True) if result.usage is not None else None
    print(json.dumps({"model": args.model, "requested_size": args.size, "outputs": outputs, "usage": usage},
                     ensure_ascii=False, indent=2))


if __name__ == "__main__":
    try:
        main()
    except APIStatusError as exc:
        sys.exit(f"OpenAI HTTP {exc.status_code}, error {exc.code}, request {exc.request_id}.")
    except APIConnectionError:
        sys.exit("The connection ended without a confirmed API result. Check the request in the dashboard.")
    except (OSError, ValueError) as exc:
        sys.exit(str(exc))
