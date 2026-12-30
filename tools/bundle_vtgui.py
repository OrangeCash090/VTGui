import argparse
import os
import re
import sys

MODULES = [
    "Utility",
    "Theme",
    "Assets",
    "Enums",
    "Core",
    "Style",
    "Layout",
    "Blocks",
    "Window",
    "Display",
    "ColorPicker",
    "Inputs",
    "Toggles",
    "Containers",
    "Popups",
]

UTILITY_REQUIRE_RE = re.compile(
    r'require\(\s*script\.Parent:FindFirstChild\("Utility"\)'
    r'\s*or\s*error\([^\n]*?\)\s*\)'
)

LOAD_FUNCTION_RE = re.compile(
    r"local function load\(name\).*?\nend\n", re.S
)

LOAD_FUNCTION = """local function load(name)
\tlocal module = __mods[name]
\tassert(module, "VTGui: could not find the " .. name .. " module")
\treturn module
end
"""


def read(path: str) -> str:
    with open(path, "r", encoding="utf-8", newline="") as f:
        text = f.read()
    return text.replace("\r\n", "\n").replace("\r", "\n")


def write(path: str, text: str) -> None:
    with open(path, "w", encoding="utf-8", newline="") as f:
        f.write(text)


def die(message: str) -> None:
    print(f"error: {message}", file=sys.stderr)
    raise SystemExit(1)


def indent_block(text: str, prefix: str = "\t") -> str:
    return "\n".join(prefix + line if line.strip() else "" for line in text.splitlines())


def bundle_module(path: str, name: str) -> str:
    text = read(path)
    text = UTILITY_REQUIRE_RE.sub("__mods.Utility", text)

    # Rewrite the module's final `return` into a registry assignment.
    text, n = re.subn(
        r"(?m)^return[ \t]+([A-Za-z_][A-Za-z0-9_]*)[ \t]*$",
        rf"__mods.{name} = \1",
        text,
        count=1,
    )

    if n == 0:
        text, n = re.subn(
            r"(?m)^return[ \t]*\{(?=[ \t]*$)",
            f"__mods.{name} = {{",
            text,
            count=1,
        )

    if n != 1:
        die(f"{name}: could not find the module's final return")

    body = indent_block(text.strip())
    return f"do\n{body}\nend\n"


def bundle_vtgui(path: str) -> str:
    text = read(path)
    text, n = LOAD_FUNCTION_RE.subn(LOAD_FUNCTION, text, count=1)

    if n != 1:
        die("VTGui: could not find the `load` helper to replace")

    return text.strip() + "\n"


def main() -> None:
    here = os.path.dirname(os.path.abspath(__file__))
    parser = argparse.ArgumentParser(description=__doc__)

    parser.add_argument(
        "--src",
        default=os.path.normpath(os.path.join(here, "..", "src")),
        help="Simple VTGui module folder (default: <project>/src)",
    )

    parser.add_argument(
        "--entry",
        default=None,
        help="path to VTGui.luau (default: <project>/VTGui.luau, or <src>/VTGui.luau)",
    )

    parser.add_argument(
        "-o", "--out", default=os.path.join(here, "VTGui.compact.lua"),
        help="output file (default: tools/VTGui.compact.lua)",
    )

    args = parser.parse_args()

    src = os.path.abspath(args.src)
    if not os.path.isdir(src):
        die(f"source folder not found: {src}")

    for name in MODULES:
        if not os.path.isfile(os.path.join(src, name + ".luau")):
            die(f"missing {name}.luau in {src}")

    if args.entry is not None:
        entry = os.path.abspath(args.entry)
    else:
        entry = os.path.join(os.path.dirname(src), "VTGui.luau")
        if not os.path.isfile(entry):
            entry = os.path.join(src, "VTGui.luau")

    if not os.path.isfile(entry):
        die(f"missing VTGui.luau (looked in {os.path.dirname(src)} and {src})")

    known = set(MODULES) | {"VTGui"}
    for filename in sorted(os.listdir(src)):
        if filename.endswith(".luau"):
            stem = filename[:-5]
            if stem not in known:
                print(f"warning: ignoring {filename} (not in MODULES)", file=sys.stderr)

    parts = ["local __mods = {}\n\n"]

    for name in MODULES:
        parts.append(bundle_module(os.path.join(src, name + ".luau"), name))
        parts.append("\n")

    parts.append(bundle_vtgui(entry))

    output = "".join(parts)

    for name in MODULES:
        if f"__mods.{name} =" not in output:
            die(f"bundle is missing the {name} module")

    if not output.rstrip().endswith("return VTGui"):
        die("bundle does not end with `return VTGui`")

    write(args.out, output)

    kb = len(output.encode("utf-8")) / 1024
    lines = output.count("\n")

    print(f"bundled {len(MODULES) + 1} modules: {kb:.1f} KiB, {lines} line(s) -> {args.out}")


if __name__ == "__main__":
    main()
