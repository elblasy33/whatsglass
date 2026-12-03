#!/usr/bin/env python3
"""Generate plasmoid/contents/code/inject.js from the canonical qml/whatsapp_inject.js.

The standalone app loads qml/whatsapp_inject.js from Qt resources, while the
plasmoid cannot read arbitrary files from QML, so it needs the same source
embedded as a string inside a `.pragma library` module. Keeping one canonical
file avoids the two copies drifting apart.

Usage: tools/gen_plasmoid_inject.py [--check]
"""
import json
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC = ROOT / "qml" / "whatsapp_inject.js"
DST = ROOT / "plasmoid" / "contents" / "code" / "inject.js"

HEADER = """.pragma library
// AUTO-GENERATED from qml/whatsapp_inject.js by tools/gen_plasmoid_inject.py.
// Do not edit by hand: edit the canonical file and re-run the generator.

"""

FOOTER = """

function buildScript(cfg) {
    return CORE_SOURCE + "\\nif (window.__whatsGlass) { window.__whatsGlass.apply(" + JSON.stringify(cfg) + "); }"
}
"""


def render() -> str:
    source = SRC.read_text(encoding="utf-8")
    # json.dumps with ensure_ascii escapes U+2028/U+2029 too, so it is a valid JS string literal.
    return HEADER + "var CORE_SOURCE = " + json.dumps(source, ensure_ascii=True) + FOOTER


def main() -> int:
    out = render()
    if "--check" in sys.argv:
        if not DST.exists() or DST.read_text(encoding="utf-8") != out:
            print(f"{DST.relative_to(ROOT)} is stale: run tools/gen_plasmoid_inject.py", file=sys.stderr)
            return 1
        return 0
    DST.write_text(out, encoding="utf-8")
    print(f"wrote {DST.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
