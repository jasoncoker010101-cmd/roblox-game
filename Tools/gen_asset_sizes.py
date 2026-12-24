"""Generate Roblox/src/ReplicatedStorage/LastLight/AssetSizes.lua.

Roblox cannot measure an uploaded PNG, but the layout code needs the real pixel
size of every environment image to place it at its baseline. Those numbers come
from Assets/manifest.json, which Tools/build_assets.py writes from the PNGs
themselves. Run this after every asset build; the file is generated, so do not
hand-edit it.
"""
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MANIFEST = os.path.join(ROOT, "Assets", "manifest.json")
TARGET = os.path.join(
    ROOT, "Roblox", "src", "ReplicatedStorage", "LastLight", "AssetSizes.lua"
)

HEADER = """--!strict
--[[
\tTHE LAST LIGHT - generated asset sizes. Do not edit.

\tWritten by Tools/gen_asset_sizes.py from Assets/manifest.json, which is itself
\tbuilt from the PNG files. Every entry is { width, height } in source pixels.
\tLayout code uses these so a house stands on the ground at its true height
\tinstead of being squashed into a fixed box.
]]

return {
"""


def main() -> None:
    with open(MANIFEST) as fh:
        manifest = json.load(fh)
    sizes = manifest["envSizes"]
    lines = [HEADER]
    for name in sorted(sizes):
        w, h = sizes[name]
        lines.append('\t["%s"] = { %d, %d },\n' % (name, w, h))
    lines.append("}\n")
    with open(TARGET, "w") as fh:
        fh.write("".join(lines))
    print("wrote", TARGET, len(sizes), "entries")


if __name__ == "__main__":
    main()
