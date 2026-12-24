# Light, depth and city silhouettes · Gridlock 1.43

The brightest pavement in the old Web build erased details across the beach and around houses. At night, signs looked bright but the adjacent pavement seldom picked up their color. Roofs repeated in rows, and some landmarks lost their silhouette against that backdrop. I worked from the way the whole neighborhood reads at 390 × 844.

## Five streets at phone size

Each pair uses the exported Web pack in desktop Godot Compatibility. Both sides use the same city, camera, weather, seed 1725, and 399 simulation steps, with the same controller making a decision every 45 ticks. All images are full frames. They include the in-game HUD.

| Rio de Janeiro · 1.42 | Rio de Janeiro · 1.43 |
| --- | --- |
| ![Bright cyan ocean and a nearly white promenade](review/districts/rio-old.png) | ![Deep blue ocean, a turquoise shelf, sandy beach and paving behind the palms](review/districts/rio-new.png) |

Look along the shoreline. The color now changes with distance from shore. White glints break into shorter runs, and the promenade has visible paving between the dark waves of the mosaic.

| Barcelona · 1.42 | Barcelona · 1.43 |
| --- | --- |
| ![Similar red roofs and a central spire](review/districts/barcelona-old.png) | ![A cluster of ribbed towers, stone paving, skylights and varied clay roofs](review/districts/barcelona-new.png) |

The Sagrada Família has a central group of spires, a small star, bell openings and an entrance with an inset circular window. Warm and cool clay roofs, skylights and courtyards give the surrounding blocks a different rhythm.

| Tokyo in the rain · 1.42 | Tokyo in the rain · 1.43 |
| --- | --- |
| ![Tokyo Tower and isolated bright signs](review/districts/tokyo-old.png) | ![Lit tower decks with pools of colored light on wet paving](review/districts/tokyo-new.png) |

Light from the tower, signs and windows reaches the pavement. The pools stay anchored to their sources as the camera moves. The crosswalk and mint arrows still occupy the center of the street.

| Paris · 1.42 | Paris · 1.43 |
| --- | --- |
| ![Pale plaza and a simplified tower](review/districts/paris-old.png) | ![Open arches, stone feet and a planted plaza around the tower](review/districts/paris-new.png) |

| Banff · 1.42 | Banff · 1.43 |
| --- | --- |
| ![A single green hillside color and repeated small trees](review/districts/banff-old.png) | ![Green slopes with clustered shadow, tapered trees and a stream](review/districts/banff-new.png) |

## What informed the changes

**Ground contact.** [GPU Gems on ambient occlusion](https://developer.nvidia.com/gpugems/gpugems/part-iii-materials/chapter-17-ambient-occlusion) describes how local surroundings affect the ambient light reaching a surface. Gridlock approximates this with a top-down map of the actual neighborhood. The [baker](../scripts/streetscapes/district_light.gd) stamps the dimensions and rotation of nearby structures into the red channel, and the warm and cool sources into green and blue. The shader samples two levels of the 256 × 256 texture for the close shadow and wider falloff. This method approximates contact on the ground. It cannot reproduce full 3D light transport, especially where decks overlap.

**Materials and silhouettes.** The [low-poly environment breakdown on 80 Level](https://80.lv/articles/creating-visual-interest-in-low-poly-artworks) uses simple color gradients to vary surfaces economically. Here, grass, stone, clay and foliage have distinct treatments. Planting position sets tree shape and height. Lots can have planted terraces, vents, roof windows, awnings or solar panels. The same static geometry batch contains the extra details. Slender gutters follow World Tour roads, fading out at the junctions to keep crossing paint legible.

**Coastal water.** [Steven Smith’s stylized water study](https://www.stevensmith-art.com/blog/vertex-color-blending-in-unreal-5-rmbyz) separates depth, breaking foam and surface movement. Gridlock uses the authored bank and shoreline coordinates to approximate depth. The waves use world coordinates and the existing animation clock. The wet street effect samples nearby sources along the view direction. It is a stylized reflection and does not render the scene a second time.

**Local identity.** The [basilica’s history](https://sagradafamilia.org/en/history-of-the-temple) informed the group of central towers in Barcelona. The [Eiffel Tower’s architectural history](https://www.toureiffel.paris/en/the-monument/history) describes the stone bases, arches and glass on the first level. [Tokyo Tower’s own guide](https://en.tokyotower.co.jp/plan/towerpedia/) explains its orange and white bands and lighting. The models simplify those details to fit the existing six-by-four landmark lots.

**Browser and phone.** [Godot’s renderer comparison](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html) describes differences that can require lighting adjustments. The [weather shader](../assets/shaders/town_weather.gdshader) now compresses the brightest pale surfaces on the sRGB rendering path and the Web build uses a gentler key light. Vehicles, road paint and HUD remain separate from that highlight adjustment.

## How to check the result

The [measurements from 20 pairs](review/districts/highlights.csv) count pixels below the first 96 rows. Each record uses the zero-based board index with optional time and weather indices. The default is clear daylight. The white columns report the percentage of pixels with all three channels at least 250 out of 255. The clipping columns report the percentage with at least one channel at 255, including intentionally saturated colors.

| Scene | Nearly white before | Nearly white after |
| --- | ---: | ---: |
| Park Avenue | 11.19% | 0.04% |
| Rio de Janeiro | 9.15% | 0.47% |
| Coastal Loop | 3.65% | 0.20% |
| Barcelona | 0.85% | 0.22% |

Use this measure to find areas where bright surfaces may have lost detail. It cannot measure enjoyment or prove legibility. For example, New York’s saturated night signs still reach maximum channel values. The local Web game pack grew from 33,776,268 to 35,444,032 bytes, about 1.59 MiB. All baked scenes carry their own light map. Changing the time or weather reuses it.

### Repeat the capture

Use the pinned editor with an exported game pack. Keep the viewport visible for the entire run. The [capture script](../tests/district_capture.gd) prints its output folder under `user://district-study`. Each version gets a separate folder containing the full frames and a CSV. The same command also works with the Mac app’s `Contents/Resources/Gridlock.pck` to check Mobile.

```sh
godot --path . --resolution 390x844 --main-pack "$PWD/build/web/game.pck" --script "$PWD/tests/district_capture.gd"
```

Run the [conditions fixture](../tests/conditions_test.gd) to verify board coverage, gutter coordinates and reuse of the lighting texture. Follow the [device checklist](DEVICE_TEST.md) to check glare outdoors, small signs, queues under a thumb, and frame pacing in wet scenes.
