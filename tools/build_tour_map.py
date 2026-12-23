"""Bake the Atlas Natural Earth 5.1.2 snapshot into an offline plate carrée map.

Optional art tool. Run with Pillow and a path to Atlas public/atlas/v1.
Gridlock ships the resulting textures and has no runtime dependency on Atlas.
"""
import argparse
import json
from pathlib import Path

from PIL import Image, ImageDraw

WIDTH = 8192
HEIGHT = WIDTH // 2
OCEAN = "#102f43"
LAND = ("#40756f", "#477f77", "#3d726f", "#467c74", "#497d76")
BORDER = "#305763"
DESTINATION = Path(__file__).resolve().parents[1] / "assets/ui/world.png"


def points(ring):
    return [((x + 180) * WIDTH / 360, (90 - y) * HEIGHT / 180) for x, y in ring]


def build(directory):
    def features(name):
        return json.loads((directory / (name + ".geojson")).read_text())["features"]

    image = Image.new("RGB", (WIDTH, HEIGHT), OCEAN)
    draw = ImageDraw.Draw(image)
    # Paint large polygons first so enclaves and islands sit above their hosts.
    land = []
    for feature in features("countries"):
        if feature["properties"]["place"] == "ata":
            continue
        geometry = feature["geometry"]
        polygons = geometry["coordinates"]
        if geometry["type"] == "Polygon":
            polygons = [polygons]
        for polygon in polygons:
            land.append((polygon, LAND[feature["id"] % len(LAND)]))
    for polygon, color in sorted(land, key=lambda entry: len(entry[0][0]), reverse=True):
        draw.polygon(points(polygon[0]), fill=color)
    for feature in features("context"):
        geometry = feature["geometry"]
        coords = geometry["coordinates"]
        if feature["properties"]["kind"] == "lake":
            draw.polygon(points(coords[0]), fill=OCEAN)
        else:
            for line in ([coords] if geometry["type"] == "LineString" else coords):
                draw.line(points(line), fill=BORDER, width=1)
    # Keep the overview inexpensive. Detailed tiles are loaded only when
    # they intersect the zoomed viewport, including at the Pacific seam.
    image.resize((2048, 1024), Image.Resampling.LANCZOS).save(DESTINATION, optimize=True)
    folder = DESTINATION.parent / "coasts"
    folder.mkdir(exist_ok=True)
    for y in range(4):
        for x in range(8):
            box = (1024*x, 1024*y, 1024*(x+1), 1024*(y+1))
            image.crop(box).save(folder / f"{y}-{x}.png", optimize=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("snapshot", type=Path)
    build(parser.parse_args().snapshot)
