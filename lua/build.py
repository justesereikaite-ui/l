#!/usr/bin/env python3
"""Builds lua/HalloweenMenu.lua: inlines assets/* as base64 into HalloweenMenu.src.lua."""
import base64, pathlib
here = pathlib.Path(__file__).parent
marker = "local EMBEDDED = {} --@EMBEDDED@"
src = (here / "HalloweenMenu.src.lua").read_text(encoding="utf-8")
assert src.count(marker) == 1, "embed marker missing or duplicated"
parts = []
for f in sorted((here / "assets").iterdir()):
    b64 = base64.b64encode(f.read_bytes()).decode("ascii")
    parts.append(f'    {f.stem} = {{ "{f.suffix[1:]}", "{b64}" }},')
table = "local EMBEDDED = {\n" + "\n".join(parts) + "\n}"
out = here / "HalloweenMenu.lua"
out.write_text(src.replace(marker, table), encoding="utf-8")
print(f"wrote {out} ({out.stat().st_size} bytes)")
