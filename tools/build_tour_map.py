"""Bake the Atlas Natural Earth 5.1.2 snapshot into an offline plate carrée map.

Optional art tool. Run with Pillow and a path to Atlas public/atlas/v1.
Gridlock ships the resulting coastline mask and has no runtime dependency on Atlas.
"""
import argparse
import json
from pathlib import Path

from PIL import Image, ImageDraw

WIDTH = 2048
HEIGHT = WIDTH // 2
DESTINATION = Path(__file__).resolve().parents[1] / "assets/ui/world.png"


def points(ring):
    return [((x + 180) * WIDTH / 360, (90 - y) * HEIGHT / 180) for x, y in ring]


def build(directory):
    def features(name):
        return json.loads((directory / (name + ".geojson")).read_text())["features"]

    image = Image.new("L", (WIDTH, HEIGHT), 0)
    draw = ImageDraw.Draw(image)
    for feature in features("countries"):
        if feature["properties"]["place"] == "ata":
            continue
        geometry = feature["geometry"]
        polygons = geometry["coordinates"]
        if geometry["type"] == "Polygon":
            polygons = [polygons]
        for polygon in polygons:
            draw.polygon(points(polygon[0]), fill=255)
    for feature in features("context"):
        if feature["properties"]["kind"] == "lake":
            draw.polygon(points(feature["geometry"]["coordinates"][0]), fill=0)
    image.save(DESTINATION, optimize=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("snapshot", type=Path)
    build(parser.parse_args().snapshot)
